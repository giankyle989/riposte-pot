---
name: test-helpers
description: "Create GUT 9.7.1 test helpers (fake clock, seeded RNG, strike and event builders, Tuning-based assertions) under tests/helpers/ for the pure core classes."
argument-hint: "[system-name | all | scaffold]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Test Helpers

Reduce boilerplate for tests of `scripts/core/` (RefCounted, no Node, time via `advance(dt)`, injected seeded RNG). Modes: `scaffold` (base helpers only; default when none exist), `<system>` (for example `parry`, `strikes`, `draw`), `all`.

## Ground rules

- Helpers live in `tests/helpers/` and are plain `RefCounted` classes with `class_name`. They must not extend `GutTest`. `.gutconfig.json` scans `res://tests/unit/` for `test_*.gd` only, so helpers in `tests/helpers/` are never run as suites; do not name a helper `test_*`.
- Never overwrite an existing file; report "Skipping <path> - already exists".
- Helpers must pass `tools/check.ps1` (gdformat, gdlint, static typing: no untyped `var`, tabs for indentation). The magic-number rule applies to `scripts/core/` only, but build test values from `Tuning` anyway so a retune does not silently break tests.
- Helpers that assert must take the running test as a parameter and call GUT's assertion on it (`t.assert_eq(...)`, `t.assert_between(...)`), because a static helper has no assertions of its own and a bare `assert()` aborts instead of failing the test and is stripped from release builds. Check the GUT 9.7.1 API in `addons/gut/` before using any method; if you cannot confirm it, write the helper without it.
- Never test timing with real time, `await get_tree().create_timer`, or frame counts. Advance the fake clock with exact numbers; the duel clock is the only clock (ADR 0002).

## 1. Read first

- `CLAUDE.md`, `docs/ARCHITECTURE.md` (events), `scripts/tuning.gd`.
- Existing `tests/unit/test_*.gd` for style (tabs, `extends GutTest`, `before_each`).
- `scripts/core/*.gd` for the real class names and event API. If `scripts/core/` does not exist yet (it is created in Phase 1 task 3), the result is `NOT ASSESSED`: say the core API is not there to build helpers against, and offer only the `scaffold` helpers that do not depend on it (seeded RNG, number helpers).

## 2. Scaffold set

`tests/helpers/seeded_rng.gd`
```gdscript
class_name SeededRng
extends RefCounted
## A seeded RandomNumberGenerator so tests are deterministic.

const DEFAULT_SEED: int = 12345


static func make(rng_seed: int = DEFAULT_SEED) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	return rng
```

`tests/helpers/fake_clock.gd`: drives `advance(dt)` in exact steps.
```gdscript
class_name FakeClock
extends RefCounted
## Steps a core model forward in exact increments; never uses real time.

var now: float = 0.0


## Advance `model` (anything with advance(dt)) by `total` in steps of `step`.
## Returns the events from every step, in order.
func run(model: Object, total: float, step: float) -> Array:
	var events: Array = []
	var remaining: float = total
	while remaining > 0.0:
		var dt: float = minf(step, remaining)
		now += dt
		remaining -= dt
		events.append_array(model.advance(dt))
	return events
```
Adjust to the real API (whether `advance` returns events or the model queues them). Use a step that divides the span exactly to avoid float drift at window edges, or assert with a tolerance.

`tests/helpers/event_assert.gd`: find events by type in an array of event dictionaries or objects (match the real event shape), count them, assert order, assert none. Fail messages should name the type and the count found.

## 3. System helpers

For a named system, read its `scripts/core/` class and its PROJECT_CONTEXT section, then write `tests/helpers/<system>_factory.gd`: builders for a model in a known state (a duel with one strike at a chosen impact time, with `Tuning` values, a Ronin-like foe, a given pot of Ki), and constants derived from Tuning, for example `edge_inside_good()` returning `Tuning.PARRY_GOOD_WINDOW - EPSILON`. Typical scenarios to support (all exact numbers): press at exactly the window edge, just inside and just outside good and perfect, whiff lockout of 0.35 s, dodge 0.28 s then 0.45 s cooldown, bust with and without Ki, draw damage at 0.55 s and cinematic end at 0.95 s with strikes cancelled, hit stop (`dt = 0`) freezing the clock, slow motion scaling `dt`, red strike parried counts as a hit. Values trace to PROJECT_CONTEXT, never invented.

## 4. Output

List the files to create, create only new ones, then tell the owner: run `tools/check.ps1`, and use helpers via their `class_name` in `tests/unit/test_*.gd`. Generated code is a starting point; adapt to the real class shapes once they exist.
