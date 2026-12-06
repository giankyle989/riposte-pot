---
name: smoke-check
description: Run tools/check.ps1, report each stage, launch the game, and list the manual things the owner should try before a step is called done.
argument-hint: "[quick]"
allowed-tools: Read, Glob, Grep, PowerShell
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Smoke Check

A change that fails smoke check is not done. This skill runs the automated gate, checks coverage of what changed, launches the game without blocking, and hands the owner a short list to try. It never fixes failures and never claims anything feels right; feel is the owner's verdict.

`quick`: use `-Fast` (skips the boot stage) and skip the coverage scan.

## 1. Automated gate

Run, from the repo root:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1
```

(add `-Fast` for `quick`). It runs every stage and reports each: `godot` (4.7.x), `compile` (import + `tools/compile_all.gd`), `lint` (`gdformat --check`, `gdlint` on `scripts/` and `tests/`), `magic-numbers` (`scripts/core/`), `tests` (GUT), `boot` (skipped by `-Fast`). Takes about 18 s. Use a timeout; a timeout is a FAIL, not a pass.

Read the output stage by stage:

| Result | Verdict for that stage |
|---|---|
| Stage passes | PASS |
| Stage fails | FAIL: list the failing test or lint rows (up to 10) with the line |
| GUT ran zero tests | NOT ASSESSED - no tests found. Exit 0 over zero tests is not a pass |
| Godot not found, gdtoolkit missing, script could not run | NOT ASSESSED, with the fix: set `$env:GODOT` or install Godot 4.7.2 to `%USERPROFILE%\tools\godot-4.7.2\`; `py -3.13 -m pip install --user gdtoolkit==4.5.0` |

If gdtoolkit cannot parse a file Godot accepts, the answer is `tools/gdtoolkit_exclude.txt` with a reason, never rewriting valid code.

## 2. Coverage of the change (skip on `quick`)

For files changed (`git diff --stat HEAD`, or the staged diff):

- Each changed file in `scripts/core/` has a matching `tests/unit/test_*.gd` that exercises the change: COVERED, or MISSING (advisory warning).
- View, scene and data changes (`scenes/`, `scripts/duel.gd`, `scripts/ui/`, `data/`): MANUAL, covered by Section 3.
- Tooling and docs: EXPECTED.
- A changed file you cannot read: UNKNOWN, which makes the verdict NOT ASSESSED.

## 3. Launch and manual checks

Launch without blocking (a blocking launch hangs the session):

```powershell
. tools/godot_path.ps1
Start-Process (Get-GodotExe) -ArgumentList '--path','.'
```

Then give the owner a short checklist tailored to the change. Always include core stability: the game launches to the duel without a crash, the duel starts, Esc pauses, the three actions respond (parry: Space/J/left click/A; dodge: Shift/K/B; draw: E/L/right click/X or right trigger). Add items for what changed, for example:

- Parry feel: a good parry (within 0.14 s) and a perfect (within 0.06 s) show different popups and Ki gains; a whiff locks parry for 0.35 s.
- Bust and draw: getting hit with Ki in the pot explodes it and costs 2 HP; draw lands 0.55 s after the press and cancels incoming strikes.
- Readability: kill-line mark, gold glow at Ki >= foe HP, tell visibility.
- Regression: one neighboring feature from an earlier step still works.
- Save/load: only if `Meta` or `user://save.json` changed.
- Performance: only if drawing or per-frame code changed; hitches the owner notices are reported, not measured by feel.

Ask the owner what failed. Not launched or not answered: the manual rows are NOT RUN, and the verdict cannot be PASS.

## 4. Verdict (first match wins)

- **FAIL**: any automated stage failed or timed out, a Batch 1 stability item failed, or the changed feature's manual check failed.
- **NOT ASSESSED**: gate could not run, ran zero tests, a coverage row is UNKNOWN, or the owner has not yet launched and answered. It ranks above PASS and below FAIL.
- **PASS WITH WARNINGS**: automated stages pass and manual checks pass, but a core file has MISSING test coverage.
- **PASS**: all stages pass, no MISSING coverage, manual checks passed. A `quick` run reads `PASS (quick - coverage and boot not checked)`.

## 5. Report

```
## Smoke Check - <date>
Gate: godot <P/F> | compile | lint | magic-numbers | tests <N passing> | boot
Coverage: <table or "not checked (quick)">
Manual (owner): <items and answers, or NOT RUN>
Verdict: <verdict>   Next: <what must be fixed>
```

Write a report file only if asked: `docs/reports/smoke-check-YYYY-MM-DD.md`. The pre-commit hook re-runs `check.ps1 -Fast`; never `git commit --no-verify`.
