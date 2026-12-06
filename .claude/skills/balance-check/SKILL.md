---
name: balance-check
description: "Check Riposte Pot tuning and foe data for outliers, degenerate strategies and broken progression against docs/PROJECT_CONTEXT.md."
argument-hint: "[parry|economy|foes|build|path-to-data-file]"
user-invocable: true
allowed-tools: Read, Glob, Grep
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Balance Check

Read-only analysis. Feel is the owner's verdict: report numbers and risks, never claim a duel feels right. Write a report to `docs/reports/balance-check-<domain>-YYYY-MM-DD.md` only if asked.

## 1. Inputs (record FOUND or ABSENT for each)

- `scripts/tuning.gd` (every number), `data/foes/*.tres`, `data/blades|charms|omens|acts/*.tres`.
- Targets: `docs/PROJECT_CONTEXT.md` (duel rules, foe table, build system, content targets, merchant prices, overkill gold).
- A section whose input is ABSENT, or whose value has no stated target, is `NOT ASSESSED - NO DATA`. Do not estimate it. Zero data means a verdict of NOT ASSESSED, which is a valid answer. Content that is not built yet (for example act 2 foes marked "scales") is not an outlier.

## 2. Domain (from the argument; ask if none)

- **parry**: windows (good 0.14 s, perfect 0.06 s), multipliers (1.25, 1.6), whiff lockout, dodge duration and cooldown, bust HP loss, draw timing. Check perfect window < good window, draw damage lands before the cinematic ends, and that dodge does not dominate parrying (dodge keeps the pot but banks nothing; a dodge-only line must not out-earn parrying). Check the tightest phrase offsets in foe data against windows and lockout: offsets closer than the whiff lockout, or than twice the good window, may make a phrase unanswerable.
- **economy** (Ki, gold): Ki growth per parry is `(Ki + dmg) x mult`, so it is exponential in streak length. Check strike damage growth `10 x 1.6^index x scale` against foe HP per index so a perfect streak of N kills at a plausible N (the kill line is the design lever). Check overkill gold cap, base gold (10/25/60) against merchant prices (charm 40-60, omen 20, heal 15) and gold income per act: sinks must scale with faucets, no stop sells something that is never worth buying, no infinite gold loop (Overkill charm x2 plus omens).
- **foes**: HP curve across the run vs expected pot size, gap/lead/red chance/scale monotonic with act and role (regular < elite < boss), phase heals on bosses, red chance vs dodge cooldown (back-to-back reds with a 0.45 s cooldown can be unavoidable), foe HP that a single good parry streak trivially exceeds or can never reach.
- **build**: blades, charms and omens as options. Hunt strictly dominant choices (a charm always taken), strictly useless ones, charm stacks that compound without limit (x2 perfect plus bust keep plus overkill gold x2), omens whose EV is clearly positive or negative, and anything that creates an unkillable or un-bustable state. Remember: no permanent stat upgrades exist; bust protection exists only as charms.
- **file path**: load it and infer the domain.

## 3. Method

Compare each named value with its target: a value outside it is a row in Outliers. A value with no target is listed under "Values That Need Attention" as `no stated range - not judged`. Show arithmetic (for example Ki after a streak of 5 perfects at index 0) so the owner can check it. Remember numbers live in `Tuning` or foe `.tres`; recommend changing them there, never hard-coding in gameplay scripts or `scripts/core/`.

## 4. Output

```
## Balance Check: <domain>
### Data Sources (FOUND / ABSENT)
### Health: NOT ASSESSED / HEALTHY / CONCERNS / CRITICAL ISSUES
### Outliers
| Value | Target | Actual | Issue |
### Degenerate Strategies
### Progression (table of Ki / HP / gold by foe index)
### Recommendations
| Priority | Issue | Suggested change in Tuning or .tres | Impact |
### Needs Owner Playtest
```

Health by worst finding, first match wins: CRITICAL (one choice dominates, a foe is unwinnable or trivial by arithmetic, or a gold/Ki loop has no sink), CONCERNS (outliers a tuning pass fixes), NOT ASSESSED (no data or no stated range; name which), HEALTHY (every value judged, none outside target).

Any change to a number that PROJECT_CONTEXT states needs a doc update in the same change; the owner confirms by playing.
