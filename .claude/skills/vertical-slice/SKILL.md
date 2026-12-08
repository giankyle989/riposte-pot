---
name: vertical-slice
description: Plan, check and debrief the Phase 2 vertical slice (act 1 start to boss, near-final quality) with a falsifiable validation question and a PROCEED, PIVOT, KILL or NOT ASSESSED verdict.
argument-hint: "[plan | debrief | report]"
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Vertical Slice

The slice answers: can this loop be built at near-final quality, and does the fun survive the full design? In PROJECT_CONTEXT this is **Phase 2**: act 1 map, 6 act 1 foes, Katana, 12 charms, 4 omens, merchant and rest, original code-made art in (ADR 0007). Its gate is an itch.io playtest where strangers replay without being asked. It is the highest-risk moment for scope creep: cut content, never quality, and never add anything not on the Phase 2 list.

Only valid when Phase 1 (the duel) has passed its gate. If the current phase in PROJECT_CONTEXT is not 2, say so and stop; do not pull Phase 2 work into Phase 1. The slice is built in this repo under the normal layout (`scripts/core/` for rules, views for drawing), task by task per `CLAUDE.md`, not in a throwaway folder. Code that is not production quality does not enter `scripts/core/`.

## 1. Load context

Read `docs/PROJECT_CONTEXT.md` (pillars, Phase 2 row and gate, "Content targets", out of scope), `docs/ARCHITECTURE.md`, and the ADR filenames in `docs/adr/`. Read the current phase's task list. Findings from any earlier playtest in `docs/reports/`.

## 2. Validation question (plan)

Write one falsifiable question with both halves:

> Does a stranger, starting from nothing, make the parry-bet decision (ride or cash out) within [N] minutes of starting a run, without guidance, and can we build one act at this quality in [X] weeks?

Pillars to test: "a parry is a bet", "readable tells make it fair", "the run makes you absurd". Define measurable success criteria, for example: the tester reaches the first cash-out unprompted, can name what a red strike means, reaches act 1's boss, and chooses to start a second run.

Scope discipline: all systems needed for one complete loop (start run, duels, shrine, merchant, rest, act boss, end screen) and nothing else. Anything on the "Out of scope" list is refused. If scope feels bigger than weeks, the slice is trying to prove too much; cut content (fewer foes or charms), not quality. Placeholder art is acceptable until the code-made art steps land; representative art preferred. Set a hard time limit; passing it means the scope was wrong, so stop and reassess.

Get the owner's confirmation before building. Log progress day by day (what was built and how long), because the velocity log is the most honest production-rate data available.

## 3. Build

Follow the `CLAUDE.md` workflow for every task: failing test first for core changes, `tools/check.ps1` green, launch the game without blocking, stage, `scope-reviewer`, commit. No hard-coded gameplay values: everything in `Tuning` or `data/*.tres`. No timing from frames or animations.

**Sunk-cost checkpoint at day 3**: if the whole loop is not yet playable, stop and surface the blocker (scope too large, or an architecture assumption is wrong) instead of iterating.

Playtest as early as the loop runs. Best signal: someone who has never seen it, watched silently without explanation, optionally thinking aloud; or a recorded session sent by a stranger. Solo: step away 2-3 days, then play one sitting without stopping to fix anything and log every moment of hesitation. Wizard of Oz is useful for a foe pattern not yet implemented.

## 4. Debrief (owner plays the full loop from scratch, no dev shortcuts)

Ask one question at a time, and press vague answers for the specific moment:

1. Did you complete start, challenge and resolution on your own?
2. How long until the first meaningful action (the first real parry or cash-out)?
3. The game should make you feel the bet. Did it, and when exactly?
4. What stopped, confused or pulled you out? Any bug that blocked fun?
5. As the developer: is this achievable at this quality for the full game? What took longer than expected?
6. PROCEED, PIVOT or KILL, and the specific reason.

**PROCEED is unavailable if a validation item is NO**: a player finished without guidance, learned what to do in the first 2 minutes, the core mechanic feels good (the owner's verdict, never yours), no critical fun-blocking bug. Any NO means PIVOT or KILL, named in the report.

**NOT ASSESSED** is a verdict: nobody has played the complete loop from scratch yet. It ranks above PROCEED and below PIVOT and KILL, and is never recorded as PROCEED.

## 5. Report

Write `docs/reports/vertical-slice-YYYY-MM-DD.md` only when the owner asks:

```
## Vertical Slice Report - <date>
Verdict: PROCEED | PIVOT | KILL | NOT ASSESSED  (reason)
Validation question and result
Core loop validation: what was tested, passed, failed
Feel assessment (owner's words, not yours)
Technical findings: performance, engine issues, architecture risks
Velocity log: day by day, actual not estimated
Lessons learned: assumptions broken, surprises, what to change in the next slice
Recommended next steps
```

## 6. After the verdict

- **PROCEED**: Phase 2 gate input, not the gate itself; the gate is the stranger playtest. Next: Phase 3 tasks in PROJECT_CONTEXT. Update the doc's phase section only when the owner confirms.
- **PIVOT**: ask what worked and should be kept, and what specifically failed (loop, architecture, pipeline, fun). Record it in the report. Revise design via `quick-design` and decisions via `architecture-decision`, then re-run.
- **KILL**: sound only if two or more apply: the loop exceeds 5 minutes even for an experienced player; no moment of delight or surprise in any session; half or more of testers stuck at the same point after 2+ attempts; architecture issues would rebuild over half of what exists; this is the third attempt. Otherwise one targeted PIVOT may recover it. Record in the report.
- **NOT ASSESSED**: say why, finish the debrief, and do not treat the slice as passed.

Constraints: slice work respects ADR 0001 (core/view split). Single player and Windows only, so latency and platform testing are not part of the slice.
