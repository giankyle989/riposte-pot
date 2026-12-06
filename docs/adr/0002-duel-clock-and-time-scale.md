# 0002 Duel clock and time scale

Status: Accepted, 2026-12-07 (amended 2026-12-07: effect durations, overlap, input timing)

## Context

The game uses hit stop (60 ms good, 100 ms perfect) and slow motion (0.2 s on every 5th perfect, 0.3 s after a draw). `Engine.time_scale` would change `delta` globally and could silently distort the duel clock and timing windows. The 5th perfect triggers hit stop and slow motion at once, so their overlap must be defined.

## Decision

The duel clock advances by the `delta` the view passes to `advance(dt)`. Hit stop passes `dt = 0` to the core: the whole duel freezes, so gaps between strikes in a phrase are kept and only delayed together. Slow motion multiplies `dt` by `Tuning.SLOWMO_SCALE`. Both happen in one place in the view. `Engine.time_scale` is not used for them.

- Hit stop and slow-motion durations are real (unscaled) seconds.
- A new hit stop takes the max of the remaining and the new duration, not the sum.
- Hit stop overrides slow motion; slow motion resumes afterwards.
- The view clamps `dt` to `Tuning.MAX_FRAME_DT`.
- A press is judged at the duel clock before this frame's `advance(dt)`; during hit stop, at the frozen clock.
- `advance` gives the same result however `dt` is split.

This is Claude's call and is checked against the v4 prototype in Phase 1 task 5.

## Consequences

- Timing windows stay exact and testable; effects cannot desync strikes.
- One view location owns time scaling; effect code must not scale time elsewhere.
- Turning slow motion off in settings changes only how fast the duel plays during those moments, not any rule.
- If the prototype comparison shows a different feel, this ADR is revisited, not silently bypassed.
