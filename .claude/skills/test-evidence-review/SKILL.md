---
name: test-evidence-review
description: Review the quality of GUT tests (not just their existence) for a core system or the current phase task, and report ADEQUATE, INCOMPLETE, MISSING or NOT ASSESSED.
argument-hint: "[test file | core class | phase task number]"
allowed-tools: Read, Glob, Grep
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Test Evidence Review

`tools/check.ps1` proves tests exist and pass. This skill judges whether they would catch a real bug. It is read-only: report gaps, never edit tests.

## 1. Scope

Argument is a test file under `tests/unit/`, a core class under `scripts/core/`, or a task number from "Current phase" in `docs/PROJECT_CONTEXT.md`. No argument: the current phase's tasks that touch `scripts/core/`. If nothing in scope exists (no tests, no core classes yet), stop with `NOT ASSESSED - nothing in scope` and name what was searched. Never emit a clean-looking empty report.

## 2. Classify each item and find its evidence

| Kind | Evidence expected |
|---|---|
| Core logic (`scripts/core/*`, `Tuning` values) | `tests/unit/test_*.gd`, GUT 9.7.1, exact numbers |
| View / feel (hit stop, shake, popups, tells) | Not automatable. Evidence is the owner's playtest note; only the owner can mark feel as good. Never mark ADEQUATE on feel. |
| Data (`data/**/*.tres`, `scripts/data/`) | A load-and-validate test, or `tools/check.ps1` boot stage |

Check the requirement's source first (PROJECT_CONTEXT rule or task text), then locate tests by class name or system in `tests/unit/`.

## 3. Review core tests

For each test file, read it and check:

- **Assertions**: each `test_*` function asserts something specific. Zero asserts passes vacuously: BLOCKING. One weak assert (`assert_not_null`) on a rule with numbers: thin.
- **Exact numbers**: parry windows, Ki math, damage and gold formulas are asserted with exact values from `Tuning` (for example good parry `(ki + dmg) * 1.25`, perfect `* 1.6`, bust loses 2 HP). "Greater than zero" is not a test.
- **Boundaries**: for every window or threshold in the rule, a test at the edge and just outside it (impact +-0.14 s, +-0.06 s, whiff lockout 0.35 s, dodge 0.28 s then 0.45 s cooldown, draw damage at 0.55 s, cinematic end 0.95 s, kill-line Ki equal to foe HP, overkill gold cap).
- **Time and RNG**: time enters only through `advance(dt)`, with a fake clock or explicit steps; RNG is a seeded injected `RandomNumberGenerator`. A test that reads `Time`, uses `await get_tree()`, depends on frame counts or real `_process` is flaky: flag it.
- **Determinism**: a seeded duel replays identically.
- **Naming**: `test_<scenario>_<expected>`. Flag `test_1`, `test_basic`.
- **Traceability**: formulas in PROJECT_CONTEXT (strike damage `10 x 1.6^index x scale`, overkill gold, kill line) have a test that names them in its name or comment.
- **No magic numbers in core**: expected values in tests may be literals, but the code under test must pull from `Tuning`.

## 4. Verdicts

| Verdict | Meaning |
|---|---|
| ADEQUATE | Tests exist, pass the checks above, every rule in scope covered. Adequate for shipping, not perfect: do not nitpick. |
| INCOMPLETE | Tests exist with gaps (thin asserts, missing boundaries, untraced formula) |
| MISSING | A core rule in scope has no test |
| NOT ASSESSED | Could not check (type unclear, file unreadable, nothing in scope). Say which. Not the same as MISSING. |

Overall = worst item; NOT ASSESSED outranks ADEQUATE but not INCOMPLETE or MISSING.

## 5. Report

```
## Test Evidence Review - <scope> - <overall verdict>
| Item | Kind | Verdict | Issues |
BLOCKING: <gap that leaves a rule unverified>
ADVISORY: <should fix>
Feel items needing the owner: <list>
```

BLOCKING means a rule in the current phase is unverified. Write a file only if asked: `docs/reports/test-evidence-review-YYYY-MM-DD.md`. To scaffold missing tests, use `test-helpers`. Follow `CLAUDE.md`: core changes get the failing test first, then `tools/check.ps1` green.
