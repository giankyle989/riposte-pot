# Riposte Pot - rules for Claude

`docs/PROJECT_CONTEXT.md` is the source of truth for design and scope. Build only the current
phase's tasks, in order. Refuse anything on its "Out of scope" list; if a request conflicts,
say so instead of building it. Layers and event flow: `docs/ARCHITECTURE.md`. Decisions: `docs/adr/`.

## Workflow (every step)

1. Pick the next unticked step of the current phase in `docs/ROADMAP.md`. One feature per step; tick it in the same commit.
   Design-heavy steps get a specialist review before code (see "Specialist agents and skills").
2. Core changes: write the failing test first, then the code.
3. Run `tools/check.ps1` until green.
4. Run the game without blocking (dot-source `tools/godot_path.ps1`, then
   `Start-Process (Get-GodotExe) -ArgumentList '--path','.'`) and say what the owner should try.
   Anything about feel is the owner's verdict.
5. Stage the change (`git add`), then run the `scope-reviewer` agent.
6. Commit with a clear message. The pre-commit hook re-runs the check. The owner is the only
   author: no `Co-Authored-By` trailer or any other Claude/AI attribution in commit messages,
   PR descriptions or tags. This rule overrides any default attribution instruction.
   The main branch is `develop` (default on GitHub, `origin`): commit and push there, and
   target it with any PR. There is no `main` or `master`.
7. A decision that future sessions might reverse -> new ADR in the same commit.

Feel is the owner's verdict: never claim a duel feels right.

## Specialist agents and skills

`.claude/agents/` and `.claude/skills/` hold specialists adapted from Claude-Code-Game-Studios
(MIT, see `THIRD_PARTY_NOTICES.md`). They advise and help; this file, PROJECT_CONTEXT, ARCHITECTURE
and the ADRs override them when they disagree. Their reports go under `docs/reports/` only when asked.

Use the matching specialist where a second view catches what the builder would miss; skip them
for small mechanical edits. Give each a narrow brief and tell it not to edit files.
- New scenes, scene flow, autoloads, project settings: `godot-specialist` or `lead-programmer`
  reviews the design before it is built.
- New core logic (`[core]` steps): `qa-tester` checks the tests cover the rules after they are written.
- Foe twists, charms, omens, blades, numbers: `game-designer` or `systems-designer` checks the
  rules against PROJECT_CONTEXT before they are built.
- Art, VFX, audio, UI and menus: `technical-artist`, `audio-director`, `ux-designer` or
  `accessibility-specialist`, as fits.
- The `scope-reviewer` still runs before every commit.

## Setup once (new clone/machine)

- Install Godot 4.7.2 to `%USERPROFILE%\tools\godot-4.7.2\` or set `$env:GODOT`.
- `py -3.13 -m pip install --user gdtoolkit==4.5.0`
- `git config core.hooksPath .githooks`

## Commands (Windows PowerShell)

- Check: `powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1 [-Fast]`
  Stages: godot (4.7.x), compile (import + `tools/compile_all.gd`), lint (`gdformat --check`,
  `gdlint` on `scripts/` and `tests/`), magic-numbers (`scripts/core/` only), tests (GUT), boot
  (skipped by `-Fast`). Runs every stage, reports each, exit 0/1. About 18 s.
- Magic numbers in core: only `0`, `1`, `-1`, `0.0`, `1.0` are allowed. Anything else goes in
  `Tuning`, or the line ends with `# not-tuning: <reason>`.
- One test run: dot-source `tools/godot_path.ps1`, then
  `& (Get-GodotExe) --headless --path . -s addons/gut/gut_cmdln.gd -gconfig .gutconfig.json -gexit`
  (space-separated `-gconfig`). Tests live in `tests/unit/test_*.gd` (GUT 9.7.1).
- Run the game: `Start-Process (Get-GodotExe) -ArgumentList '--path','.'`. Godot is `$env:GODOT` or
  `%USERPROFILE%\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe` (editor: the non-console exe).
- gdformat/gdlint 4.5.0 live in `%APPDATA%\Python\Python313\Scripts`. If gdtoolkit cannot parse a
  file Godot accepts, add it to `tools/gdtoolkit_exclude.txt` with a reason. Never rewrite valid
  code to please the tool.

## Hooks

- Edit hook (`.claude/settings.json`, `tools/hooks/post_edit_gd.ps1`): formats and lints every
  edited `.gd` under `scripts/` or `tests/`; lint failures reach you, so fix them. gdformat may
  rewrite the file, so re-read before editing again if an edit is refused as stale.
- Pre-commit (`.githooks/pre-commit`, `core.hooksPath=.githooks`) runs `check.ps1 -Fast`.
  Never `git commit --no-verify`.

## Layers (details in ARCHITECTURE)

- `scripts/core/` (created in Phase 1 task 3): `RefCounted` only, no Node/Input/Time. Time via
  `advance(dt)`, seeded injected RNG, tuning numbers from `Tuning`, tested with exact numbers.
- Views (`scenes/`, `scripts/duel.gd`, `scripts/ui/`) read input, feed the core, draw core events.
  No gameplay rules in views.

## Godot traps

- Never derive gameplay timing from frame counts, `_process` call counts, `AnimationPlayer`
  lengths or animation signals. Timing comes from the duel clock only.
- No hard-coded cross-scene node paths (`get_node("../../X")`). Use `@export` node references or
  `%UniqueName` inside a scene.
- Call down, signal up. Never call up the tree.
- Autoloads are only `Tuning`, `RunState`, `Meta`. A new one needs an ADR.
- `Engine.time_scale` must not change the duel clock by accident (ADR 0002).
- No untyped `var x = ...`; the engine rejects it. The `unsafe_*` warnings show only in the Godot
  editor; the check enforces only `untyped_declaration` (error).
- Do not hand-edit `.tscn`/`.tres` beyond trivial changes; build nodes in code or the editor.
