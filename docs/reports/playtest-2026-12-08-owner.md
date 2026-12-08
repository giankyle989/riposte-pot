# Playtest Report

## Session

Date 2026-12-08 / Build `8c40175` (develop) / Duration not recorded / Tester: owner /
Input not recorded / Type: targeted (ROADMAP P1.3.16, first feel notes on the Ronin duel)

## Test Focus

The Ronin duel with placeholder art, after the v4 match pass (P1.5.3) and the recorded sword sounds.

## Owner's words

> i think its okay for now, we just need to add game art style for it. the sfx and other shaking
> is good.

## Duel Flow

### What worked

- Sound effects (recorded sword steel).
- Screen shake.
- Overall: "okay for now".

### Pain points

- The duel has no art style yet (placeholder shapes). Severity: M for the game, none for Phase 1.

### Confusion points, moments of delight

Not reported.

## Bugs

None reported.

## Decision Data

Not recorded: no cash-out timing, bust, parry-count or kill-line-noticed data from this session.

## Routing

| Finding | Bucket | Next action |
|---|---|---|
| Needs an art style | Design, Phase 2 | Already planned: PROJECT_CONTEXT keeps placeholder shapes until the Phase 2 art; ROADMAP P2.27-P2.31 (coverage check, buy and import the Mattz Art packs, tells, icons). Not built in Phase 1. |
| SFX and shake are good | none | Keep current `Tuning` shake values and `audio/sfx/`. |

No pillar conflicts. No balance or bug items.

## Top 3 Priorities

1. Art style, in Phase 2 (P2.27-P2.31).
2. Collect decision data (draw timing, busts, kill-line notice) in the Phase 2 playtest.
