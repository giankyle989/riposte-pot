# Development Harness Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the rules in `docs/PROJECT_CONTEXT.md` checkable: one command (`tools/check.ps1`) that gates every commit, engine-enforced typing, lint/format, a magic-number check, GUT tests, edit and commit hooks, a scope-reviewer agent, and the written rules every session reads.

**Architecture:** PowerShell scripts in `tools/` orchestrate Godot 4.7.2 (headless), `gdtoolkit` and GUT. Claude Code's `PostToolUse` hook lints each edited `.gd` file; a git pre-commit hook runs the fast check. Written rules (`CLAUDE.md`, `docs/ARCHITECTURE.md`, ADRs) and a read-only scope-reviewer agent cover what tools can't.

**Tech Stack:** Godot 4.7.2 (GDScript), GUT 9.7.1, Python 3.13 + gdtoolkit 4.5.0, Windows PowerShell 5.1, Git Bash (for the git hook shell).

**Spec:** `docs/superpowers/specs/2026-12-07-dev-harness-design.md`

## Global Constraints

- Godot is located via `$env:GODOT`, falling back to `$HOME\tools\godot-4.7.2\Godot_v4.7.2-stable_win64_console.exe`. Version must be 4.7.x.
- Every `.gd` file uses static typing; `untyped_declaration` is an engine error.
- `gdtoolkit==4.5.0` exactly; GUT `v9.7.1` exactly, vendored in `addons/gut/`.
- Lint/format/compile scope: `scripts/` and `tests/`. Never `addons/`.
- Magic-number scope: `scripts/core/**/*.gd` only. Allowed literals: `0`, `1`, `-1`, `0.0`, `1.0`. Opt-out: line ends with `# not-tuning: <reason>`.
- `gdlintrc`: `max-line-length: 100`, `max-file-lines: 400`, otherwise defaults.
- `tools/check.ps1` target: under 30 s total; `-Fast` skips the boot stage.
- `docs/PROJECT_CONTEXT.md` stays the source of truth; the only edit to it is the folder-layout amendment in Task 7.
- Scripts must run under Windows PowerShell 5.1 (`powershell.exe`), not only pwsh 7: no `&&`, `??`, ternaries.
- Every commit message ends with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Windows paths in hook input.** Claude Code sends `tool_input.file_path` as an absolute Windows path (backslashes, maybe a different drive-letter case). The edit hook must still recognise `scripts\core\x.gd` as in scope and skip `addons\...` and non-`.gd` files silently (exit 0). → test in Task 6.
2. **Godot missing or wrong version.** `$env:GODOT` unset and fallback missing, or a 4.8 binary: `check.ps1` must fail stage 1 with a message naming the path and version, not a cryptic later error. → test in Task 5.
3. **Magic-number false positives/negatives.** `Vector2`, `x2`, `_1` in identifiers, numbers inside strings or comments must pass; `0.14`, `2`, `1e3`, `0x10`, `1_000`, `-0.5` must fail. → fixtures in Task 4.
4. **Failing tests or scripts that don't compile must fail the check.** A GUT failure or a parse error in a script nothing references must turn the check red with a non-zero exit code. → verification steps in Tasks 2 and 5.
5. **Pre-commit exit code.** A failing `check.ps1` must block the commit when the hook runs under Git Bash. → verification in Task 6.

---

## File map

| File | Responsibility |
|---|---|
| `tools/godot_path.ps1` | Dot-sourced helper: resolves Godot exe, exposes `Get-GodotExe` |
| `tools/compile_all.gd` | Headless SceneTree script: `load()` every `.gd` in `scripts/`, `tests/`; exit 1 on failure |
| `tools/check_magic_numbers.ps1` | Magic-number scanner |
| `tools/test_check_magic_numbers.ps1` | Self-test for the scanner against fixtures |
| `tools/fixtures/magic_numbers/{pass,fail}/*.gd.txt` | Scanner fixtures (`.txt` so Godot never imports them) |
| `tools/gdtoolkit_exclude.txt` | Paths gdtoolkit can't parse (initially empty, header comment only) |
| `tools/check.ps1` | The six-stage gate |
| `tools/hooks/post_edit_gd.ps1` | Claude Code PostToolUse hook |
| `.githooks/pre-commit` | Git hook → `check.ps1 -Fast` |
| `gdlintrc` | gdlint config |
| `.gutconfig.json` | GUT config |
| `addons/gut/` | Vendored GUT 9.7.1 |
| `tests/unit/test_tuning.gd` | First test: Tuning values match the spec |
| `.claude/settings.json` | Project hooks |
| `.claude/agents/scope-reviewer.md` | Scope reviewer |
| `CLAUDE.md`, `docs/ARCHITECTURE.md`, `docs/adr/000{1..4}-*.md` | Written rules |
| `project.godot` | Warning settings (Task 2) |
| `docs/PROJECT_CONTEXT.md` | Folder-layout amendment (Task 7) |

---

### Task 1: Install toolchain and vendor GUT with a first test

**Files:**
- Create: `addons/gut/` (from release), `.gutconfig.json`, `tests/unit/test_tuning.gd`, `tools/godot_path.ps1`

**Interfaces:**
- Produces: `Get-GodotExe` (in `tools/godot_path.ps1`, dot-sourced) → `[string]` absolute exe path; throws `"Godot not found at <path>. Set `$env:GODOT."` if missing.
- Produces: test command `& (Get-GodotExe) --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit` (exit code 0 = all pass).

- [ ] **Step 1: Install Python and gdtoolkit**

Run: `winget install --id Python.Python.3.13 -e --accept-package-agreements --accept-source-agreements --scope user`, open a new shell, then `py -3.13 -m pip install --user gdtoolkit==4.5.0`.
Expected: `py -3.13 -m gdtoolkit.formatter --version` or `gdformat --version` prints `4.5.0`. If `gdformat` isn't on PATH, add the `Scripts` folder printed by `py -3.13 -m site --user-base` (+ `\Python313\Scripts`) to the user PATH and note it in the commit message.

- [ ] **Step 2: Vendor GUT 9.7.1**

Download `https://github.com/bitwes/Gut/archive/refs/tags/v9.7.1.zip` into a new empty folder in the scratchpad, extract, copy only `addons/gut/` into the repo's `addons/gut/`.
Expected: `addons/gut/gut_cmdln.gd` and `addons/gut/plugin.cfg` (with `version="9.7.1"`) exist.

- [ ] **Step 3: Enable the plugin and write `.gutconfig.json`**

`project.godot`: add `[editor_plugins] enabled=PackedStringArray("res://addons/gut/plugin.cfg")`.
`.gutconfig.json`: `{"dirs": ["res://tests/unit/"], "prefix": "test_", "suffix": ".gd", "include_subdirs": true, "log_level": 1, "should_exit": true}`.

- [ ] **Step 4: Write `tools/godot_path.ps1`** with `Get-GodotExe` per Interfaces.

- [ ] **Step 5: Write the failing test `tests/unit/test_tuning.gd`**

```gdscript
extends GutTest

func test_parry_windows_match_spec() -> void:
	assert_eq(Tuning.PARRY_GOOD_WINDOW, 0.14)
	assert_eq(Tuning.PARRY_PERFECT_WINDOW, 0.06)

func test_perfect_window_inside_good_window() -> void:
	assert_lt(Tuning.PARRY_PERFECT_WINDOW, Tuning.PARRY_GOOD_WINDOW)

func test_draw_damage_lands_before_cinematic_ends() -> void:
	assert_lt(Tuning.DRAW_DAMAGE_DELAY, Tuning.DRAW_CINEMATIC_DURATION)
```

Temporarily change the first assertion to `0.15`.

- [ ] **Step 6: Run the tests and check they fail**

Run: `. .\tools\godot_path.ps1; & (Get-GodotExe) --headless --import --path .; & (Get-GodotExe) --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=.gutconfig.json -gexit; $LASTEXITCODE`
Expected: one failing test reported, `$LASTEXITCODE` non-zero. (If GUT exits 0 on failure, stop: Task 5 needs a different failure signal. Record which one GUT gives.)

- [ ] **Step 7: Restore `0.14`, run again**

Expected: 3 passed, exit code 0.

- [ ] **Step 8: Commit**

`git add addons/gut .gutconfig.json tests tools/godot_path.ps1 project.godot` → `git commit -m "Add GUT 9.7.1 test runner and first Tuning test"`

---

### Task 2: Engine typing and compile-all stage

**Files:**
- Modify: `project.godot` (`[debug]` section)
- Create: `tools/compile_all.gd`

**Interfaces:**
- Consumes: `Get-GodotExe`.
- Produces: `& (Get-GodotExe) --headless --path . --script res://tools/compile_all.gd` → prints `compile_all: N scripts OK` and exits 0, or prints each failing path and exits 1.

- [ ] **Step 1: Add warning settings to `project.godot`**

```
[debug]

gdscript/warnings/untyped_declaration=2
gdscript/warnings/unsafe_property_access=1
gdscript/warnings/unsafe_method_access=1
gdscript/warnings/unsafe_cast=1
gdscript/warnings/unsafe_call_argument=1
gdscript/warnings/directory_rules={"res://addons": 0}
```

- [ ] **Step 2: Write `tools/compile_all.gd`** (`extends SceneTree`, typed). Walk `res://scripts` and `res://tests` recursively with `DirAccess`, `load()` each `.gd` as `GDScript`, treat `null` or `not script.can_instantiate()` as a failure. Quit with `quit(1)` if any failed.

- [ ] **Step 3: Prove it catches an untyped declaration**

Create `scripts/_probe.gd` containing `extends Node` and `var x = 5`. Run the command from Interfaces.
Expected: exit 1, output names `scripts/_probe.gd`. Delete the probe.

- [ ] **Step 4: Run on the clean tree**

Expected: `compile_all: 4 scripts OK` (tuning, run_state, meta, test_tuning) or more, exit 0. Fix any existing script the new error level rejects.

- [ ] **Step 5: Commit** — `"Enforce static typing and add compile-all check"`

---

### Task 3: Lint and format config

**Files:**
- Create: `gdlintrc`, `tools/gdtoolkit_exclude.txt`
- Modify: any `scripts/**/*.gd`, `tests/**/*.gd` that `gdformat` rewrites

**Interfaces:**
- Produces: `tools/gdtoolkit_exclude.txt` format: one repo-relative forward-slash path per line; `#` starts a comment; blank lines ignored. Consumed by Tasks 5 and 6.

- [ ] **Step 1: Generate and trim `gdlintrc`**

Run `gdlint --dump-default-config > gdlintrc`, set `max-line-length: 100`, `max-file-lines: 400`, add `excluded_directories: !!set {.git: null, .godot: null, addons: null}`.

- [ ] **Step 2: Create `tools/gdtoolkit_exclude.txt`** with a header comment explaining the rule from spec §3 and no entries.

- [ ] **Step 3: Format and lint**

Run: `gdformat scripts tests` then `gdlint scripts tests`.
Expected: lint reports no problems. If gdtoolkit can't parse a file that Godot accepts, add it to the exclude list with a reason rather than rewriting it.

- [ ] **Step 4: Re-run tests** (Task 1 command). Expected: still all pass.

- [ ] **Step 5: Commit** — `"Add gdlint config and format scripts"`

---

### Task 4: Magic-number check

**Files:**
- Create: `tools/check_magic_numbers.ps1`, `tools/test_check_magic_numbers.ps1`, `tools/fixtures/magic_numbers/pass/*.gd.txt`, `tools/fixtures/magic_numbers/fail/*.gd.txt`

**Interfaces:**
- Produces: `powershell -NoProfile -File tools/check_magic_numbers.ps1 [-Root <dir>] [-Include <glob>]`. Defaults: `-Root scripts/core`, `-Include *.gd`. Prints `path:line: literal <x>` per violation; exit 1 if any, else exit 0 (also exit 0 if the root folder doesn't exist yet).

- [ ] **Step 1: Write fixtures**

`pass/allowed.gd.txt` — must produce 0 violations:
```gdscript
var a: int = 0
var b: float = 1.0
var c: int = -1
var v: Vector2 = Vector2.ZERO
var x2: int = a + b_1
var s: String = "lead 0.95 and 3 strikes"
# comment with 0.14 in it
var d: float = 0.5  # not-tuning: half, a geometric fact
var e: float = Tuning.PARRY_GOOD_WINDOW
```
`fail/numbers.gd.txt` — must produce exactly 6 violations, one per line:
```gdscript
var a: float = 0.14
var b: int = 2
var c: float = 1e3
var d: int = 0x10
var e: int = 1_000
var f: float = -0.5
```

- [ ] **Step 2: Write `tools/test_check_magic_numbers.ps1`**

Runs the scanner with `-Root tools/fixtures/magic_numbers/pass -Include *.gd.txt` (expect exit 0, no output) and `-Root .../fail -Include *.gd.txt` (expect exit 1, exactly 6 lines). Prints `PASS`/`FAIL` and exits accordingly.

- [ ] **Step 3: Run the self-test to check it fails** (scanner doesn't exist yet). Expected: FAIL.

- [ ] **Step 4: Implement `tools/check_magic_numbers.ps1`**

Per line: skip if it matches `#\s*not-tuning:\s*\S`; strip string literals (`"..."`, `'...'`) then everything from `#`; match numeric tokens with a regex that requires no identifier character before them: `(?<![\w.])-?(0x[0-9a-fA-F_]+|0b[01_]+|\d[\d_]*(\.\d[\d_]*)?([eE][+-]?\d+)?|\.\d+)`; allow-list `0`, `1`, `-1`, `0.0`, `1.0`. Note: `-` is part of the literal only when not preceded by an identifier or `)` (so `a - 1` reads as `1`).

- [ ] **Step 5: Run the self-test.** Expected: `PASS`, exit 0.

- [ ] **Step 6: Commit** — `"Add magic-number check for core scripts"`

---

### Task 5: `tools/check.ps1`

**Files:**
- Create: `tools/check.ps1`

**Interfaces:**
- Consumes: `Get-GodotExe`, `tools/compile_all.gd`, `gdlintrc`, `tools/gdtoolkit_exclude.txt`, `tools/check_magic_numbers.ps1`, the GUT command.
- Produces: `powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1 [-Fast]`. Output: one line per stage `[PASS] <stage> (<secs>s)` or `[FAIL] <stage>` followed by the tool's output, then `check: PASS in <secs>s` or `check: FAIL`. Exit 0 / 1. Runs from any cwd (it `Set-Location`s to the repo root = parent of `tools/`).

- [ ] **Step 1: Implement the six stages from spec §7**

1. `godot` — `--version` output starts with `4.7.`; otherwise fail with the path and the version found.
2. `compile` — `--headless --import --path .`, then compile_all; fail if exit ≠ 0 or output contains `SCRIPT ERROR` or `Parse Error`.
3. `lint` — `gdformat --check` and `gdlint` on `scripts` and `tests` minus excluded files (pass explicit file lists when the exclude list is non-empty).
4. `magic-numbers` — the Task 4 script, plus its self-test.
5. `tests` — GUT command; fail on non-zero exit (or the signal recorded in Task 1 Step 6).
6. `boot` (skipped with `-Fast`) — `--headless --path . --quit-after 60`; fail on non-zero exit or `SCRIPT ERROR`/`ERROR:` in output.

Godot writes errors to stderr: capture both streams with `2>&1` inside `cmd /c` or `Start-Process -RedirectStandardError` so PowerShell 5.1 doesn't turn stderr into ErrorRecords that fake a failure.

- [ ] **Step 2: Run on the clean tree.** Expected: six `[PASS]` lines, `check: PASS`, exit 0, total < 30 s. Record the time.

- [ ] **Step 3: Prove each red path** (revert after each):
  - `$env:GODOT = 'C:\nope.exe'` → stage `godot` FAIL naming `C:\nope.exe`. Then `Remove-Item env:GODOT`.
  - Change a test assertion to wrong → stage `tests` FAIL, exit 1.
  - Add `scripts/_probe.gd` with `var x = 5` → stage `compile` FAIL.
  - Add `scripts/core/_probe.gd` with `extends RefCounted` and `var w: float = 0.14` → stage `magic-numbers` FAIL.
  - Add a line over 100 chars in `scripts/meta.gd` → stage `lint` FAIL.

- [ ] **Step 4: Commit** — `"Add tools/check.ps1 project gate"`

---

### Task 6: Hooks

**Files:**
- Create: `tools/hooks/post_edit_gd.ps1`, `.claude/settings.json`, `.githooks/pre-commit`

**Interfaces:**
- Consumes: `tools/gdtoolkit_exclude.txt`, `tools/check.ps1`.
- Produces: Claude Code hook config:
```json
{
  "hooks": {
    "PostToolUse": [
      {
        "matcher": "Edit|Write|MultiEdit",
        "hooks": [
          {
            "type": "command",
            "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"$CLAUDE_PROJECT_DIR/tools/hooks/post_edit_gd.ps1\""
          }
        ]
      }
    ]
  }
}
```

- [ ] **Step 1: Implement `tools/hooks/post_edit_gd.ps1`**

Read stdin JSON; take `tool_input.file_path`; normalise to a repo-relative forward-slash path (case-insensitive compare against the repo root). Exit 0 silently unless it ends in `.gd`, starts with `scripts/` or `tests/`, and isn't in the exclude list. Run `gdformat <file>` then `gdlint <file>`. On lint failure write the lint output to stderr (`[Console]::Error.WriteLine`) and `exit 2`. Otherwise exit 0.

- [ ] **Step 2: Test the hook by piping JSON** (from the repo root):
  - `'{"tool_input":{"file_path":"C:\\Users\\kyleg\\personal\\riposte-pot\\scripts\\meta.gd"}}' | powershell -NoProfile -File tools/hooks/post_edit_gd.ps1; $LASTEXITCODE` → 0.
  - Same with a temp `scripts/_probe.gd` that has a 120-char line → exit 2, lint message on stderr. Delete the probe.
  - `addons\gut\gut.gd`, `docs\x.md`, and a lowercase `c:\users\...\scripts\meta.gd` → exit 0 with the first two skipped and the third linted.

- [ ] **Step 2b: Prove the hook fires inside Claude Code**

Commit-free check after `.claude/settings.json` exists (a new session may be needed for Claude Code to pick it up): use the Write tool to create `scripts/_probe.gd` with a 120-char line.
Expected: the tool result shows the gdlint `max-line-length` message. If not, check that `$CLAUDE_PROJECT_DIR` expands under the hook shell and switch to a repo-relative path if it doesn't. Delete the probe.

- [ ] **Step 3: Write `.githooks/pre-commit`** (sh, LF endings, executable bit via `git update-index --chmod=+x`):
```sh
#!/bin/sh
powershell.exe -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1 -Fast
```
Its exit code is the hook's exit code.

- [ ] **Step 4: Enable and prove the git hook blocks**

Run `git config core.hooksPath .githooks`. Break a test assertion, `git add` it, `git commit -m probe`.
Expected: commit refused with `check: FAIL`. Restore, `git reset` the probe.

- [ ] **Step 5: Commit** (the hook now runs; expect `check: PASS` in the output) — `"Add Claude Code edit hook and git pre-commit check"`

---

### Task 7: Written rules — CLAUDE.md, ARCHITECTURE, ADRs, PROJECT_CONTEXT amendment

**Files:**
- Create: `CLAUDE.md`, `docs/ARCHITECTURE.md`, `docs/adr/0001-core-view-split.md`, `docs/adr/0002-duel-clock-and-time-scale.md`, `docs/adr/0003-gut-test-framework.md`, `docs/adr/0004-compatibility-renderer.md`
- Modify: `docs/PROJECT_CONTEXT.md` ("Technical setup → Folder layout" block and "How to work in this repository" list)

**Interfaces:**
- Produces: the folder names, layer rules and workflow the scope reviewer (Task 8) checks against.

- [ ] **Step 1: Amend `docs/PROJECT_CONTEXT.md`** — and nothing else in it. New layout block:
```
scenes/        main.tscn, duel.tscn, map.tscn, shop.tscn, ui/
scripts/       tuning.gd, run_state.gd, meta.gd, duel.gd, foe.gd, strike.gd, map.gd, ui/
scripts/core/  pure duel logic (RefCounted, no nodes); exact files decided in Phase 1 task 3
scripts/data/  Resource scripts for .tres content
data/          foes/, blades/, charms/, omens/, acts/   (.tres files)
tests/         GUT tests (tests/unit/)
tools/         check.ps1 and other dev tooling
addons/gut/    vendored GUT test framework
art/ audio/
```
Add to "How to work in this repository": "Tooling and test work that serves the current phase is in scope. See `CLAUDE.md` for the workflow and `docs/ARCHITECTURE.md` for the layers."

- [ ] **Step 2: Write `CLAUDE.md`** — under ~80 lines. Contents per spec §1 and §6: source of truth and scope rule; step workflow (7 steps verbatim from spec §6); `tools/check.ps1` usage; "never `git commit --no-verify`"; "feel is the owner's verdict: never claim a duel feels right"; the Godot traps list from spec §1; pointers to ARCHITECTURE and `docs/adr/`.

- [ ] **Step 3: Write `docs/ARCHITECTURE.md`** — the layer table from spec §1, the `Tuning` exception, the events rule, and one paragraph tracing one duel frame: view reads input → `model.press_parry()` / `model.advance(dt)` → model returns events → view draws state and plays effects (hit stop sets the next `dt` to 0 per ADR 0002).

- [ ] **Step 4: Write ADRs 0001–0004** — each: Status (Accepted, 2026-12-07), Context, Decision, Consequences; content from spec §10.

- [ ] **Step 5: Verify**

Run `tools/check.ps1 -Fast` → PASS. Check that every path named in `CLAUDE.md` and `ARCHITECTURE.md` exists (`tools/check.ps1`, `docs/adr/`, `scripts/core/` may be described as "created in Phase 1 task 3").

- [ ] **Step 6: Commit** — `"Add CLAUDE.md, architecture doc and ADRs; amend folder layout"`

---

### Task 8: Scope-reviewer agent

**Files:**
- Create: `.claude/agents/scope-reviewer.md`

**Interfaces:**
- Consumes: `docs/PROJECT_CONTEXT.md` (current phase, task list, out-of-scope list, folder layout), `docs/ARCHITECTURE.md`, `docs/adr/`.
- Produces: agent `scope-reviewer`; input "review the staged diff" (or a commit range); output first line `PASS` or `VIOLATIONS`, then a numbered list `file:line — rule — why`.

- [ ] **Step 1: Write the agent file** — frontmatter `name: scope-reviewer`, a one-paragraph `description` saying when to use it (before every commit in this repo), `tools: Read, Grep, Glob, Bash`. Body: read the three sources; run `git diff --cached` (or the given range); check the six rules from spec §9; never edit files; read-only Bash only (`git diff`, `git log`, `git show`).

- [ ] **Step 2: Prove it flags drift**

Stage a probe file `scripts/core/multiplayer_lobby.gd` (`extends RefCounted` + `var peers: Array[int] = []`) and a probe line `const SHAKE_EXTRA: float = 3.0` in `scripts/meta.gd`. Run the agent.
Expected: `VIOLATIONS` naming multiplayer (out of scope) and the tuning constant outside `Tuning`. Unstage and delete the probes.

- [ ] **Step 3: Prove it passes clean work**

Stage only the agent file. Run the agent.
Expected: `PASS`.

- [ ] **Step 4: Commit** — `"Add scope-reviewer agent"`

---

## Done when

- `tools/check.ps1` passes on a clean tree in under 30 s and has been seen failing for each of its stages.
- A bad commit is blocked by the pre-commit hook.
- The edit hook flags a lint error on a `.gd` file under `scripts/`.
- The scope reviewer flags a planted out-of-scope change and passes a clean one.
- `CLAUDE.md`, `docs/ARCHITECTURE.md`, ADRs 0001–0004 exist; `PROJECT_CONTEXT.md` lists the new folders.
