# 0001 Core/view split with injected time and RNG

Status: Accepted, 2026-12-07

## Context

Riposte Pot is a parry-timing game: windows of ±0.14 s and ±0.06 s decide every duel. If that logic lives in scene scripts tied to `_process`, frames, or animations, it cannot be unit-tested with exact numbers and it drifts with frame rate.

## Decision

Duel logic lives in `scripts/core/` as `RefCounted` classes with no `Node`, scene tree, `Input` or `Time`. Time enters only through `advance(dt)`; randomness through an injected, seeded `RandomNumberGenerator`. Tuning numbers come from `Tuning` (the one allowed read of an autoload). Views in `scenes/` feed input to the core and draw its state and events. The fixed folder layout gains `scripts/core/`, `scripts/data/`, `tests/`, `tools/` and `addons/gut/`; `docs/PROJECT_CONTEXT.md` was amended to match.

## Consequences

- Parry judging, pot math and phrase scheduling are tested headless with exact numbers, and a seeded duel is deterministic.
- Views must not hold gameplay rules; the scope reviewer and magic-number check enforce this.
- The core needs an event API so the view does not re-derive outcomes (decided in Phase 1 task 3).
