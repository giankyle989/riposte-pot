---
name: estimate
description: "Estimate effort for a Riposte Pot task as an optimistic / expected / pessimistic range with confidence, risks and a breakdown. Read-only."
argument-hint: "[task description]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(git log *)
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Estimate

Solo developer, part-time-sized tasks. Read-only; output goes in the reply. Judge fit to the plan, not just size: check the task against PROJECT_CONTEXT's current phase and out-of-scope list and say so if it is out of phase or out of scope (then the estimate is moot).

## 1. Understand

If the task is too vague to estimate, ask. Read `CLAUDE.md`, the relevant `docs/PROJECT_CONTEXT.md` section, `docs/ARCHITECTURE.md`, and ADRs that touch it.

## 2. Measure the code it touches

Per affected file, Grep for counts (non-blank lines: pattern `[^[:space:]]`, output_mode count; branch lines: `\b(if|elif|for|while|match)\b|\band\b|\bor\b`). Report them as approximations. Find dependencies (`preload`, `load(`, `@export` references, signals), what references the file, and existing GUT tests. Note unreadable files rather than dropping them. For history, `git log --oneline` for similar past steps; if none, say the estimate is uncalibrated to this developer's pace and let that lower confidence.

## 3. Complexity factors

- Layer: core rule (needs failing test first, exact-number tests, no magic numbers) vs view effect vs data (`.tres`) vs tuning only. Core and timing work cost more; data and tuning cost less.
- Systems touched, new vs modified code, integration points (events, signals), test count.
- Risk: timing feel needing iteration with the owner (feel is the owner's verdict; budget playtest-and-retune rounds), Godot 4.7 behavior you cannot confirm (check the docs; knowledge may predate 4.7), gdtoolkit unable to parse something, art/audio dependencies, undecided requirements, a needed ADR.
- Each workflow step also costs a `tools/check.ps1` run (about 18 s), scope-reviewer pass and commit; small.

## 4. Output

```
## Task Estimate: <name>
Task: <1-2 sentences>   Phase fit: <in current phase task N / later phase / out of scope>
| Factor | Assessment | Notes |   (systems, files, branch/size counts, new vs modified, integration, tests, patterns available)
Key files: path - what changes
| Scenario | Days | Assumption |   Optimistic / Expected / Pessimistic
Recommended budget: <expected>
Confidence: High / Medium / Low - why
Risks: | Risk | Likelihood | Impact | Mitigation |
Dependencies: | Dependency | Status | If delayed |
Breakdown: | # | Sub-task | Estimate | (spike if needed, failing test, core, view, data, feel iteration, docs/ADR)
Assumptions
```

Rules: always a range, never one number; budget = expected, not optimistic; round to half days; do not pad silently, name the risk; Low confidence whenever the approach or requirements are undecided. Low confidence: suggest a time-boxed spike (the `prototyper` agent). Over 10 days: split it into steps of one feature each, per `CLAUDE.md`.
