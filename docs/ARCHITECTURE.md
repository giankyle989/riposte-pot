# Architecture

`docs/PROJECT_CONTEXT.md` is the source of truth for design and scope. This file describes how the code is layered so the parry timing stays testable. Decisions behind it: `docs/adr/`.

## Layers

| Layer | Where | Rules |
|---|---|---|
| Data | `data/**/*.tres` + Resource scripts in `scripts/data/` | Content only: foes, blades, charms, omens, acts. No logic beyond small helpers. |
| Core (pure logic) | `scripts/core/` | `RefCounted` classes, no `Node`, no scene tree, no `Input`, no `Time`. Time is passed in (`advance(dt)`); randomness is an injected, seeded `RandomNumberGenerator`. Global rule numbers come from `Tuning`; content values (foe, blade, charm, omen) come from Resource data passed in. Reading the autoload's constants is the one allowed exception to "no Node". Fully unit-tested. |
| View (scenes) | `scenes/` + their scripts (`scripts/duel.gd`, `scripts/ui/`), and code-made sprites in `scripts/art/` (ADR 0007) | Reads input actions, feeds the core (`advance(delta)`, `press_parry()`), draws core state, plays effects from core events. Holds no gameplay rules. Layout/drawing numbers may live here. |
| Autoloads | `scripts/tuning.gd`, `run_state.gd`, `meta.gd` | `Tuning`: constants only. `RunState`: run data, no duel logic. `Meta`: save file. |

`scripts/core/` is created in Phase 1 task 3.

## The Tuning exception

Core scripts may read `Tuning` constants even though `Tuning` is an autoload Node. Nothing else in core may touch a Node. `tools/check_magic_numbers.ps1` enforces that core literals are only `0`, `1`, `-1`, `0.0`, `1.0` unless the line ends with `# not-tuning: <reason>`.

## Events

Core reports what happened as events (for example `{type: PARRY_PERFECT, strike_id, ki_after}`), returned from calls or collected in a queue the view drains each frame. The view never re-derives outcomes. The exact API is decided in the Phase 1 task 3 plan.

## One duel frame

The view's `_process(delta)` reads input actions. If `parry` was pressed it calls `model.press_parry()`; then it calls `model.advance(dt)`, where `dt` is `delta` scaled by slow motion, or `0` while hit stop is active (ADR 0002). The core advances its duel clock, resolves strikes, and returns the events that occurred. The view draws the core's state (strikes travelling to the ring, Ki meter, kill line, HP) and plays effects for each event: hit stop sets the next `dt` to 0, shake, sparks, sound, popups. The view never decides whether a parry was good or perfect, and never measures timing itself.

## Folder map

See "Folder layout" in `docs/PROJECT_CONTEXT.md`.
