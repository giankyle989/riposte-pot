# 0008 Gold only at the kill line

Status: Accepted, 2026-12-09

## Context

PROJECT_CONTEXT reserves gold for the kill line. The Phase 1 duel, signed off by the owner, also used kill gold for the Ki meter, the hero's Ki glow, draw damage popups, "DEFEATED", the lucky coin popup, perfect-parry sparks and the parry ring. Then gold no longer meant "a draw kills now". The P2.32 color reservation pass found this, and the owner chose to keep the rule (2026-12-09).

## Decision

- Ki has its own color, cream (`Act1Palette.KI_CREAM`). The Ki meter fill, Ki text and hero glow are cream, and they turn kill gold only while the kill line is reached (`Act1Palette.ki_color`).
- Gold appears only for the kill line: the kill marker, the foe bar's glow, the gold vignette, the KILL prompt, and the damage popup of a draw that kills.
- Perfect-parry sparks and the parry ring are cream or white. "DEFEATED" and the lucky coin popups are cream.
- The foe HP bar is bone (d8ccb4) instead of orange-red, so it cannot be confused with the tell red (also for red-green colorblind players).
- A test scans every color literal in `scripts/` outside the palette and fails on any reserved band.

## Consequences

- Reaching the kill line is now the biggest color change on screen.
- This changes the look signed off in Phase 1. The owner judges the result; if it is reversed, Ki goes back to gold and the rule in PROJECT_CONTEXT must be narrowed to match.
