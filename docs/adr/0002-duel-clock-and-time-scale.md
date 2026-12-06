# 0002 Duel clock and time scale

Status: Accepted, 2026-12-07

## Context

The game uses hit stop (60 ms good, 100 ms perfect) and slow motion (0.2 s on every 5th perfect, 0.3 s after a draw). `Engine.time_scale` would change `delta` globally and could silently distort the duel clock and timing windows.

## Decision

The duel clock advances by the `delta` the view passes to `advance(dt)`. Hit stop passes `dt = 0` to the core: the whole duel freezes, so gaps between strikes in a phrase are kept and only delayed together. Slow motion scales `dt`. Both happen in one place in the view. `Engine.time_scale` is not used for them. This is Claude's call and is checked against the v4 prototype in Phase 1 task 5.

## Consequences

- Timing windows stay exact and testable; effects cannot desync strikes.
- One view location owns time scaling; effect code must not scale time elsewhere.
- If the prototype comparison shows a different feel, this ADR is revisited, not silently bypassed.
