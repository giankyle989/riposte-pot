---
name: bug-report
description: "Draft, analyze, verify or close a Riposte Pot bug report with reproduction steps, layer and likely root cause."
argument-hint: "[description | analyze <path> | verify <BUG-ID> | close <BUG-ID>]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit, Bash(powershell -NoProfile -ExecutionPolicy Bypass -File tools/check.ps1*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Bug Report

Reports are drafts. Write a file only when asked, to `docs/bugs/BUG-NNNN.md` (next number after the highest existing, four digits; create the folder if needed). When the cause is in Godot, GUT or a vendored addon, put a draft for their tracker under Notes and stop: never file or comment on an issue in their repository.

Modes by argument: description (default), `analyze <path>`, `verify <BUG-ID>`, `close <BUG-ID>`. No argument: ask for a description.

## Description mode

Parse what broke, when, how to reproduce, expected result. Grep for the affected files and classify the layer (a core rule in `scripts/core/`, a view in `scenes/` or `scripts/duel.gd` or `scripts/ui/`, data in `data/`, an autoload). A view that decides a gameplay outcome is itself a bug (rules belong in core).

```markdown
# BUG-NNNN: <title>
Severity: S1 crash/softlock/lost run or save | S2 wrong gameplay result (wrong parry grade, wrong damage, Ki not reset) | S3 visible defect | S4 cosmetic
Priority: P1 now | P2 soon | P3 backlog | P4 won't fix
Status: Open   Reported: <date>   Reporter: <name as given or ->
## Classification
Category: Gameplay / Timing / UI / Audio / Visual / Performance / Save / Crash
System: <parry, dodge, draw, strikes, map, shop, meta ...>   Layer: core / view / data / autoload
Frequency: Always / Often / Sometimes / Rare   Regression: Yes / No / Unknown
## Environment
Build (commit), Windows version, GL Compatibility, input device, foe and act, run seed if any, HP / Ki / gold / charms
## Reproduction
Preconditions; numbered steps; Expected; Actual
## Technical Context
Likely files, related systems, possible root cause
## Evidence
Log output, screenshot or clip description, failing test name
## Notes
```

Timing bugs: record the exact timestamps if known (strike impact time, press time, offset in seconds) and whether it reproduces under slow motion or hit stop, since the duel clock and `Engine.time_scale` interplay (ADR 0002) is a common cause. Do not blame frame rate unless the rule really depends on it (it must not).

## Analyze mode

Read the target and look for: null or freed references, off-by-one in strike resolution, state transitions (parry lockout, dodge cooldown, draw cinematic cancelling strikes, bust resetting streak and Ki), float comparisons at window edges, untyped variables, time derived from frames or animation signals, `get_node("../../X")` paths, signals connected twice, resources loaded from `user://` without validation, magic numbers in core. One report per finding, consecutive IDs, each with a trigger scenario and a fix idea.

## Verify mode

Find `BUG-NNNN` by number. Re-check that the cause code path changed, run `tools/check.ps1`, and grep for the same pattern elsewhere. If a GUT test covers the case, say which. A fix with no test needs a regression test written first for core bugs (failing test, then fix, per `CLAUDE.md`). For Visual, UI or feel bugs, ask the owner to play the repro steps on a named build. Verdict:
- VERIFIED FIXED: checks pass and (where asked) the owner confirmed on a named build; record `Verified by`.
- STILL PRESENT: reopen, Status Open.
- CANNOT VERIFY: owner has not played it; say what is missing.
Update the Status line only when asked.

## Close mode

Only a Verified Fixed bug can close. Append a Closure Record: date, one-line resolution, fix commit, verified by, regression test path (or "manual"), Status Closed.

Never claim something feels right: feel is the owner's verdict.
