# Development Harness — Design

Date: 2026-12-07
Status: Approved pending owner read-through

## Intent

Riposte Pot is the owner's first Godot game, built mostly by Claude Code across many sessions. The risk is not one bad line of code; it is slow drift: features beyond the current phase, timing logic tied to frames or animations, tuning numbers scattered through scripts, untyped GDScript, and architecture that makes the parry timing impossible to test. The harness makes the rules in `docs/PROJECT_CONTEXT.md` checkable, so drift is caught by a tool within seconds instead of by the owner weeks later.

## Goals

1. Every session starts from the same rules: scope, architecture, workflow, Godot traps.
2. One command (`tools/check.ps1`) says whether the project is healthy. It gates every commit.
3. Duel logic (parry judging, pot math, phrase scheduling) is unit-tested with exact numbers, without running the game.
4. Style and typing are enforced by tools, not memory.
5. Scope drift is reviewed against the current phase before each commit.
6. Design decisions are written down once, so later sessions do not reverse them.

## Non-goals

- CI (no remote repository yet). Revisit when one exists.
- Export/build pipeline, Steam integration, performance profiling.
- Editor plugins beyond the test addon.
- Testing game feel automatically. Feel is judged by the owner playing.

## Anti-goals (failure even if it works)

- The check takes long enough (> ~60 s) that it gets skipped.
- Harness rules contradict `docs/PROJECT_CONTEXT.md`. That file stays the source of truth for design and scope; the harness only enforces it.
- The harness pushes layout or drawing numbers into `Tuning`, turning it into noise.
- Claude claims a duel "feels right" without the owner having played it.

## Constraints

- Windows 11, PowerShell primary, Git Bash available.
- Godot 4.7.2 at `%USERPROFILE%\tools\godot-4.7.2\`. Scripts read `$env:GODOT` first, falling back to that path.
- Python is **not installed**. `gdtoolkit` (linter/formatter) needs Python 3.7+.
- `gdtoolkit` latest is 4.5.0; it may not parse syntax added in Godot 4.6/4.7. Our code uses no such syntax today.
- GUT 9.7.1 (released 2026-07-10) supports Godot 4.7.

## Approaches considered

| Approach | Trade-off | Verdict |
|---|---|---|
| A. Rules only (`CLAUDE.md`, architecture doc) | Cheapest; relies on every session remembering | Too weak alone: drift happens exactly when rules are forgotten |
| **B. Rules + automated checks + tests + hooks + scope reviewer** | One-time setup of about an afternoon; check runs in seconds | **Chosen** (owner approved the proposal) |
| C. B plus CI and a custom Godot editor plugin | Catches more, but no remote exists and plugins add maintenance | Deferred |

Test framework: **GUT** over gdUnit4. Both work headless; GUT is plain GDScript, has the larger body of tutorials for a first-time Godot developer, and has an explicit 4.7 release. (Claude's call.)

## Design

### 1. Rules every session reads

**`CLAUDE.md`** (repo root, short):
- `docs/PROJECT_CONTEXT.md` is the source of truth. Build only the current phase's tasks, in order. Refuse anything on its "Out of scope" list; if a request conflicts, say so instead of building it.
- The step workflow (section 6).
- Pointers to `docs/ARCHITECTURE.md` and `docs/adr/`.
- Godot traps to avoid:
  - Gameplay timing from frame counts, `_process` call counts, `AnimationPlayer` lengths or animation signals. Timing comes from the duel clock only.
  - Hard-coded node paths across scenes (`get_node("../../X")`). Use `@export` node references or `%UniqueName` inside a scene.
  - Calling up the tree. Rule: call down, signal up.
  - Autoloads growing into dumping grounds. Only `Tuning`, `RunState`, `Meta` exist; adding one needs an ADR.
  - `Engine.time_scale` for hit stop or slow motion affecting the duel clock unintentionally (see ADR 0002).
  - Untyped `var x = ...` (enforced by the engine, section 2).
  - Editing `.tscn`/`.tres` by hand beyond trivial changes; prefer building nodes in code or the editor.

**`docs/ARCHITECTURE.md`**: the layers and their rules (below), the folder map, and the data flow of one duel frame.

### Layers

| Layer | Where | Rules |
|---|---|---|
| Data | `data/**/*.tres` + Resource scripts in `scripts/data/` | Content only: foes, blades, charms, omens, acts. No logic beyond small helpers. |
| Core (pure logic) | `scripts/core/` | `RefCounted` classes, no `Node`, no scene tree, no `Input`, no `Time`. Time is passed in (`advance(dt)`); randomness is an injected, seeded `RandomNumberGenerator`. Every tuning number comes from `Tuning` (reading the autoload's constants is the one allowed exception to "no Node"). Fully unit-tested. |
| View (scenes) | `scenes/` + their scripts (`scripts/duel.gd`, `scripts/ui/`) | Reads input actions, feeds the core (`advance(delta)`, `press_parry()`), draws core state, plays effects from core events. Holds no gameplay rules. Layout/drawing numbers may live here. |
| Autoloads | `scripts/tuning.gd`, `run_state.gd`, `meta.gd` | `Tuning`: constants only. `RunState`: run data, no duel logic. `Meta`: save file. |

Core reports what happened as events (e.g. `{type: PARRY_PERFECT, strike_id, ki_after}`) returned from calls or collected in a queue the view drains each frame, so the view never re-derives outcomes. Exact API is left to the Phase 1 task 3 plan.

The fixed folder layout in PROJECT_CONTEXT gains three subfolders: `scripts/core/`, `scripts/data/`, `tests/`, plus `tools/` and `addons/gut/` at the root. (Claude's call; recorded in ADR 0001.)

### 2. Engine-enforced typing

In `project.godot`:
- `debug/gdscript/warnings/untyped_declaration=2` (error)
- `debug/gdscript/warnings/unsafe_property_access=1`, `unsafe_method_access=1`, `unsafe_cast=1`, `unsafe_call_argument=1` (warning)
- `debug/gdscript/warnings/directory_rules={"res://addons": 0}` (Godot 4.7's replacement for `exclude_addons`; this is already the default, set explicitly so it stays visible)

`check.ps1` treats any `SCRIPT ERROR` / `Parse Error` in Godot's output as failure. Warnings are reported but do not fail the check (they fire on legitimate dynamic code; tightening is a later ADR if they get ignored).

Implementation note: the `unsafe_*` warnings show only in the Godot editor, not in headless output, so the check enforces only `untyped_declaration` (an error).

### 3. Lint and format (`gdtoolkit`)

- `gdformat` formats; `gdformat --check` in the check script.
- `gdlint` with a committed `gdlintrc`: default rules, `max-line-length` 100, `max-file-lines` 400 (a file over 400 lines is a split signal), function length default.
- Runs on `scripts/` and `tests/`, never `addons/`.
- If `gdtoolkit` fails to parse a file that Godot accepts, that is a tool limitation: the file is added to `tools/gdtoolkit_exclude.txt` (one path per line, with a reason comment), not rewritten to please the tool. `check.ps1` and the edit hook both read that list, because `gdformat` ignores `gdlintrc`.

### 4. Magic-number check (`tools/check_magic_numbers.ps1`)

Scans `scripts/core/**/*.gd` only. After stripping comments and strings, any numeric literal other than `0`, `1`, `-1`, `0.0`, `1.0` fails, unless the line ends with `# not-tuning: <reason>`. `scripts/tuning.gd` and views are not scanned (views may hold layout numbers; gameplay rules can't live there by the layer rule).

### 5. Tests (GUT)

- GUT 9.7.1 vendored in `addons/gut/` (committed, so the project works offline).
- Tests in `tests/unit/test_*.gd`; config `.gutconfig.json`.
- Run headless: `godot --headless -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit`.
- Core code is written test-first. First tests (with task 3): good/perfect window edges at ±0.14/±0.06, whiff lockout 0.35 s, Ki formulas ×1.25/×1.6, bust −2 HP and pot reset, hit with empty pot −1 HP, late-hit at +0.14 s, dodge window 0.28 s and cooldown 0.45 s, draw damage at 0.55 s and cancel of incoming strikes, next phrase ≥ 0.7 s after draw, strike damage formula.
- A test that a seeded duel produces the same event sequence twice (determinism).

### 6. Step workflow (in `CLAUDE.md`)

1. Pick the next unfinished task of the current phase. One feature per step.
2. Core changes: write the failing test first, then the code.
3. Run `tools/check.ps1` until green.
4. Run the game (`godot --path .`) and say what the owner should try. Anything about feel is the owner's verdict.
5. Run the `scope-reviewer` agent on the diff.
6. Commit with a clear message. The pre-commit hook re-runs the check.
7. A decision that future sessions might reverse → new ADR in the same commit.

### 7. `tools/check.ps1`

Runs, in order, stopping at the first failure, printing a one-line PASS/FAIL per stage and total time:
1. Godot version is 4.7.x.
2. Headless import (`--headless --import`), then `tools/compile_all.gd` run headless: it `load()`s every `.gd` under `scripts/` and `tests/` and fails on any script that does not compile. Import alone does not compile scripts nothing references.
3. `gdformat --check`, `gdlint`.
4. Magic-number check.
5. GUT tests.
6. Main scene boots headless for 60 frames without errors.

Flag `-Fast` skips stage 6. Target: under 30 s total.

### 8. Hooks

- **Claude Code** (`.claude/settings.json`, project scope, committed): a `PostToolUse` hook on `Edit|Write` runs `tools/hooks/post_edit_gd.ps1`, which, for `.gd` files under `scripts/` or `tests/`, runs `gdformat` then `gdlint` on that file (skipping excluded paths) and, on lint failure, writes the output to stderr and exits 2 so Claude fixes it immediately. Because `gdformat` may rewrite the file, Claude re-reads it before the next edit if the edit is refused as stale.
- **Git** (`.githooks/pre-commit`, committed; enabled with `git config core.hooksPath .githooks`): runs `tools/check.ps1 -Fast`. Bypassing it with `--no-verify` is not allowed in `CLAUDE.md`.

### 9. Scope reviewer agent

`.claude/agents/scope-reviewer.md` (project scope; no user-scoped agent covers this game's scope). Read-only (Read, Grep, Glob, Bash for `git diff`). Given the staged diff, it checks against PROJECT_CONTEXT: is every change part of the current phase's task list; anything on the out-of-scope list; new systems/content beyond the phase; tuning numbers outside `Tuning`; core layer touching nodes/Input/Time; new autoloads without an ADR. Output: `PASS` or a numbered list of violations with file:line. It does not edit.

### 10. Decision records (`docs/adr/`)

One page each: context, decision, consequences. Seeded with:
- 0001 Core/view split with injected time and RNG; folder additions.
- 0002 Duel clock and time scale: the duel clock advances by `delta`. Hit stop passes `dt = 0` to the core (the whole duel freezes, so gaps between strikes in a phrase are kept, just delayed together); slow motion scales `dt`. Both happen in one place in the view. (Claude's call; checked against the v4 prototype in Phase 1 task 5.)
- 0003 GUT as the test framework.
- 0004 Compatibility renderer.

## Setup actions this needs

- Install Python 3 (see open question) and `pip install gdtoolkit==4.5.0`.
- Download GUT 9.7.1 from its GitHub release into `addons/gut/`.
- Set `core.hooksPath` in the repo's local git config.

## Left to the builder

- Exact wording of `CLAUDE.md` and the agent prompt.
- Core event API shape (decided in the task 3 plan).
- `gdlint` rule tweaks beyond the ones above, if defaults clash with Godot's own style guide.

## Owner decisions

- **Python:** install Python 3.13 via `winget install Python.Python.3.13`, then `gdtoolkit`.
- **Folder layout:** amend `docs/PROJECT_CONTEXT.md`'s folder layout to add `scripts/core/`, `scripts/data/`, `tests/`, `tools/`, `addons/gut/`, plus one line: tooling and test work that serves the current phase is in scope. The scope reviewer checks against the amended file.
