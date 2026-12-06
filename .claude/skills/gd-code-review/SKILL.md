---
name: gd-code-review
description: Review GDScript files or the current diff against CLAUDE.md, docs/ARCHITECTURE.md, ADRs and the Godot traps, and return a findings list. Not the built-in /code-review.
argument-hint: "[file | directory | omit for the staged/working diff]"
allowed-tools: Read, Glob, Grep, Bash(git diff*), Bash(git log*), Bash(git status*)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# GDScript Code Review

Read-only. Output is a findings list; do not edit files. Layer and scope questions (current phase, out-of-scope list) belong to the `scope-reviewer` agent; this skill reviews code quality and rule compliance.

## 0. Inputs

No target files: use `git diff --cached`, else `git diff HEAD`. If there is nothing to review, report `NOT ASSESSED - nothing to review` and stop. Read every target file in full, plus `CLAUDE.md` and `docs/ARCHITECTURE.md`. Scan `docs/adr/` filenames and read the ADRs that touch the code under review (Decision and Consequences sections). An ADR you could not read is `NOT ASSESSED`, not compliant.

Engine API claims: check the Godot 4.7 docs; the model's knowledge may predate 4.7. Mark any version-specific API claim you could not verify as unverified.

## 1. Layer rules (BLOCKING when violated)

- `scripts/core/`: `RefCounted` only. No `Node`, `Input`, `Time`, `get_tree()`, `OS`, `Engine`. Time arrives through `advance(dt)`. RNG is an injected, seeded `RandomNumberGenerator`. Tuning numbers come from `Tuning`.
- Magic numbers in core: only `0`, `1`, `-1`, `0.0`, `1.0` allowed. Any other literal goes in `scripts/tuning.gd` or the line ends with `# not-tuning: <reason>`.
- Views (`scenes/`, `scripts/duel.gd`, `scripts/ui/`): read input, feed the core, draw core events. No gameplay rules, no judging good/perfect parry, no measuring timing. Layout and drawing numbers may live here.
- Autoloads are only `Tuning`, `RunState`, `Meta`. A new one needs an ADR. `Tuning` holds constants only; `RunState` holds run data, no duel logic; `Meta` is the save file.

## 2. Godot traps (BLOCKING)

- Gameplay timing derived from frame counts, `_process` call counts, `AnimationPlayer` lengths or animation signals. Timing comes from the duel clock only.
- `Engine.time_scale` changed in a way that moves the duel clock (ADR 0002). Hit stop and slow motion go through `dt` scaling.
- Hard-coded cross-scene paths (`get_node("../../X")`, `get_parent().get_parent()`). Use `@export` node references or `%UniqueName`.
- Calling up the tree. Call down, signal up.
- Untyped `var x = ...` (the engine rejects it). Untyped parameters and returns.
- Godot 3 syntax: `yield`, string-based `connect`, `onready` without `@`.
- Hand-edited `.tscn` / `.tres` beyond trivial changes.

## 3. Correctness and robustness

- Delta use: every rate or timer in `_process` / `_physics_process` is scaled by delta; none is a fixed step per frame.
- Lifetime: freed nodes held across frames checked with `is_instance_valid`; signals connected once, disconnected when the listener goes first; nothing fires after `queue_free()`.
- Hot paths: no allocation, `get_node()`, `$Path` or `instantiate()` inside per-frame code; cache in `_ready` or `@onready`.
- Empty and edge states: zero Ki, no strikes in range, pot at 0 on draw, foe dead mid-cinematic, HP 0.
- Save/load (`Meta`, `user://save.json`): parse failures, missing keys, wrong types handled.
- Methods that are long or deeply nested, or classes with more than one reason to change: note, do not nitpick.

Verify each finding before reporting: quote the code and, for a claimed bug, the input that triggers it. Enumerate inputs before calling a guarded pattern a defect. An unverifiable claim is reported as `UNVERIFIED` or dropped.

## 4. Testability (core only)

- Are the seams a test needs public (injected RNG, `advance(dt)`, event queue)?
- Does each rule have a path a unit test can reach without a scene tree?
- Is a hard-coded value blocking a test? Per `CLAUDE.md`, core changes get a failing test first; flag core code with no test in `tests/unit/`.

## 5. Output

```
## GDScript Review: <target>
Verdict: APPROVED | APPROVED WITH SUGGESTIONS | CHANGES REQUIRED | NOT ASSESSED
Required changes
1. file:line - rule - quoted code - why
Suggestions
Not assessed: <ADR unread, API unverified, ...>
Positive notes: <one or two lines>
```

First match wins: any Required change gives CHANGES REQUIRED; else a skipped check gives NOT ASSESSED; else suggestions give APPROVED WITH SUGGESTIONS; else APPROVED. Never judge how the game feels; that is the owner's verdict. If a violation contradicts an existing ADR, fix the code or revise the ADR; if no ADR covers the pattern, suggest the `architecture-decision` skill. Run `tools/check.ps1` for the mechanical checks (format, lint, magic numbers) rather than redoing them by eye.
