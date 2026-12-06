---
name: playtest-report
description: "Create a blank Riposte Pot playtest template, or turn raw playtest notes into a structured report routed to design, balance, bug and polish buckets."
argument-hint: "[new | analyze <path-to-notes>]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Playtest Report

Modes: `new` (blank template, ends there, nothing saved) and `analyze <path>` (fill the template from raw notes). No argument: ask which.

The owner plays and judges feel. Record what testers said and did; do not rule on whether something feels good.

## Template

```markdown
# Playtest Report
## Session
Date / Build (commit) / Duration / Tester / Input (KB+M, gamepad) / Type (first time, returning, targeted)
## Test Focus
## First Five Minutes
- Understood parry, dodge, draw? Understood that a parry is a bet? Understood the kill line?
- Emotional response; notes
## Duel Flow
### What worked
### Pain points (severity H/M/L)
### Confusion points (tell reading, red vs normal, feint, grab, kill line, bust)
### Moments of delight (first big draw, near-bust, overkill)
## Bugs
| # | Description | Severity | Reproducible |
## Decision Data
- Cash-out timing: did they draw at the kill line, early, or greedily bust?
- Busts per duel, perfect/good/whiff counts, deaths and foe, dodges vs reds
- Did they notice the glow, vignette and prompt at Ki >= foe HP?
## Overall
Would play again / Difficulty (too easy, right, too hard) / Pacing / Run length
## Top 3 Priorities
```

## Analyze

Read the notes. Cross-check against `docs/PROJECT_CONTEXT.md` (pillars: a parry is a bet, readable tells make it fair, the run makes you absurd) and flag observations that conflict with them. A defect (crash, softlock, wrong timing result) goes in Bugs, not Pain points. Pain points are about how it plays.

Route findings into four buckets and name the next action:
- **Design change**: fun issues, confusion, a pillar not holding. Check the change against PROJECT_CONTEXT's current phase and out-of-scope list before proposing it; refuse items on that list and say so.
- **Balance**: numbers feel off. Run `/balance-check <domain>`; changes go in `scripts/tuning.gd` or `data/foes/*.tres`.
- **Bugs**: use `/bug-report`.
- **Polish**: friction for later; keep out of the current phase's task list.

Save only if asked, to `docs/reports/playtest-YYYY-MM-DD-<tester>.md`. Note anything the owner should verify personally.
