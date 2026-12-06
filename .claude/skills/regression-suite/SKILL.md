---
name: regression-suite
description: Map GUT tests to the rules in PROJECT_CONTEXT, find fixed bugs that lack a regression test, and flag coverage drift after new features.
argument-hint: "[update | audit | report]"
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Regression Suite

Every fixed bug needs a test that would have caught it, and every core rule needs a test that would catch it breaking. The suite is not a new test category: it is a curated manifest, `tests/regression-suite.md`, of tests already in `tests/unit/` that must always pass.

## Modes

- `update`: check bugs fixed since the manifest's last-updated date (from `git log`) for regression tests; add new entries.
- `audit`: map every rule in the current phase and earlier against tests; list gaps.
- `report`: read-only status, writes nothing.
- No argument: `update`.

## 1. Load

1. `tests/regression-suite.md` if present (registered tests, last updated, quarantined). Absent: say it will be created.
2. Test inventory: Glob `tests/unit/test_*.gd`. Read contents only to map names to rules.
3. Rules (audit): `docs/PROJECT_CONTEXT.md` sections for the phases built so far: strikes, parry, dodge, getting hit, draw, overkill gold, kill line, plus any formula. Core rules live in `scripts/core/` and `Tuning`.
4. Fixed bugs (update): `git log --oneline` for `fix` commits and any bug notes in `docs/`. There is no bug tracker.

If there are zero rules in scope or zero test files, do not print a percentage. Report `Coverage: NOT ASSESSED - no rules in scope | no tests found` and stop; a percentage over an empty set is not a number.

## 2. Map coverage (audit)

For each rule, grep `tests/unit/` for a test of its logic:

| Status | Meaning |
|---|---|
| COVERED | A test exercises it with exact numbers and the edge |
| PARTIAL | Happy path only, no boundary |
| MISSING | No test |
| EXEMPT | View/feel (hit stop, shake, sound, popups): the owner's verdict, not automatable |

Rank MISSING items that are formulas, windows, timers or state machines as HIGH: parry/perfect windows, whiff lockout, dodge duration and cooldown, bust, draw timing, Ki multipliers, kill line, overkill gold.

## 3. Map coverage (bugs)

For each fixed bug: is there a test that fails on the old behavior? HAS TEST or MISSING TEST. For MISSING, suggest `tests/unit/test_<system>_regression.gd` with a test named `test_<scenario>_<expected>` that reproduces the failure. Per `CLAUDE.md`, write the failing test first, then confirm the fix makes it pass.

## 4. Drift indicators

- New files in `scripts/core/` with no matching test file.
- New `Tuning` constants with no test reading them.
- Manifest last-updated older than several commits touching `scripts/core/`.
- Foe, charm, blade or omen data added without a load/validate test.

## 5. Manifest format

```markdown
# Regression Suite Manifest
> Last Updated: <date>   Registered tests: <N>   Rule coverage: <N>% (non-exempt)

## How to run
Dot-source tools/godot_path.ps1, then:
& (Get-GodotExe) --headless --path . -s addons/gut/gut_cmdln.gd -gconfig .gutconfig.json -gexit
(or tools/check.ps1)

## Registered tests
| Test file | Function | Covers | Added |

## Known gaps
| Priority | Suggested file | Covers | Why not written |

## Quarantined (flaky or disabled; fix, do not delete)
| Test file | Function | Reason | Since |
```

`update` appends only; never remove an entry without the owner's approval. `audit` rewrites coverage data and keeps existing entries. `report` writes nothing. Follow `CLAUDE.md` workflow: edit only `tests/regression-suite.md`.

## 6. Verdict

- NOT ASSESSED: no rules or no tests in scope.
- COMPLETE: manifest updated (`update`/`audit`) or report shown (`report`).

Gaps are advisory, not blocking. Run `tools/check.ps1` to confirm registered tests pass, and mention `test-helpers` for scaffolding missing ones.
