# 0005 Large-number representation

Status: Accepted, 2026-12-07

## Context

Ki and draws reach the billions in act 3. Champion HP = 600,000 x 12^k passes the int64 limit (about 9.2e18) at k = 14. Godot's JSON parser loads every number as a float.

## Decision

- Ki, strike damage, draw damage and foe HP are `float` (64-bit).
- Hero HP, gold and counts are `int`.
- The short number format uses 3 significant figures: K, M, B, T, Qa, Qi, then scientific notation.
- Ki rounds down and foe HP rounds up when displayed.
- Kill-line and kill checks always compare exact float values, never display text.

## Consequences

- No overflow in any reachable run. Float precision (exact integers up to about 9e15) is far finer than any visible difference.
- Tests compare floats with a tolerance where a value is computed through multiplication.
- The number formatter needs tests from 0 to 1e300.
- The Steam leaderboard score encoding (int32) is decided separately before Phase 4.
