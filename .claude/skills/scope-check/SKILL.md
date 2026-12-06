---
name: scope-check
description: "Compare what has been built against the current phase in docs/PROJECT_CONTEXT.md, flag scope creep, and recommend cuts. Read-only."
argument-hint: "[task number | feature name | commit range]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Bash(git log *), Bash(git diff *), Bash(git status *)
model: haiku
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Scope Check

Read-only. For a pre-commit verdict on a staged diff, the `scope-reviewer` agent is the gate; this skill is the wider look at drift across many commits or a whole phase.

## 1. Baseline

Read `docs/PROJECT_CONTEXT.md`: the "Current phase" task list, "Phases" table and gate, "Fixed decisions", "Content targets", and "Out of scope". The baseline is the current phase's tasks in order (or the task/feature named in the argument). If the baseline lists no items for it, the result is `NOT ASSESSED`, never 0%.

## 2. Current state

`git log --oneline` (limit to the range or phase), `git diff --stat`, files under `scripts/`, `scenes/`, `data/`, `tools/`. Grep for TODO/FIXME that mark unfinished extras. If nothing can be read, `NOT ASSESSED`.

## 3. Compare

```
## Scope Check: <phase/task>
### Planned (phase tasks)  / ### Built or in progress
### Additions not in the plan
| Addition | Where (commit/file) | Justified? | Effort S/M/L |
### Out-of-scope hits (binding)
### Dropped or skipped planned items
### Bloat: planned N, added N (+X%), dropped N, net X%
### Layering and rule slips (core purity, magic numbers, autoloads beyond Tuning/RunState/Meta)
### Recommendations: Cut / Defer to a later phase / Keep (discovered requirement) / Owner decision
```

Hits on the out-of-scope list (multiplayer, walking or platforming levels, free movement in duels, knight or western theme, permanent stat upgrades, more than three duel actions, non-Windows platforms) are violations regardless of percentage. Content from a later phase (acts 2-3, more blades, Steam work during Phase 1) counts as creep. Tooling and tests that serve the current phase are in scope.

## 4. Verdict

Net change by items: <=10% PASS, >10-25% CONCERNS, >25% FAIL; any out-of-scope hit is FAIL. NOT ASSESSED (empty baseline, unreadable current state, zero denominator) outranks PASS and ranks below CONCERNS and FAIL.

```
Scope Verdict: PASS / CONCERNS / NOT ASSESSED / FAIL
Net change: +X% - <label>   (or NOT ASSESSED: which side was unreadable)
```

Prioritize cuts that protect the core bet decision (parry, bank, draw). Quantify: "+35% items" is actionable, "feels bigger" is not. Recommend `/cut` for what to drop and `/estimate` to re-baseline.
