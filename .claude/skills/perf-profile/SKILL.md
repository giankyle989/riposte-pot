---
name: perf-profile
description: "Find Riposte Pot performance risks (hot _process code, per-frame allocation, draw cost, load and save time) and rank fixes; static analysis that names what needs runtime profiling."
argument-hint: "[system-name | full]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Performance Profile

Static analysis finds candidates; only runtime profiling confirms them. Never optimize without measuring, and never report headroom you did not measure.

## Inputs and budgets

- Scope from the argument: one system or `full`.
- Budgets come from the owner or `docs/PROJECT_CONTEXT.md` (none stated beyond Windows, GL Compatibility renderer, 640x360 canvas). A metric with no committed budget is `NOT ASSESSED - no budget set`, not a pass. Do not invent a 16.67 ms budget; ask the owner if one is needed. If there is no profiler data, say the estimates are static.
- If there is no code in scope (zero files read), the result is `NOT ASSESSED - NO DATA`.

## What to look for (GDScript, Godot 4.7 GL Compatibility)

- **CPU**: every `_process`/`_physics_process`; work per frame over strikes, particles, popups and the Ki readout; string formatting (the short-number formatter) every frame instead of on change; nested loops; repeated `get_node`/`find_child` instead of cached `@onready`/`@export` references; node-group scans; untyped code that is slow (static typing helps the VM). The core duel model should do O(strikes) work per `advance(dt)` with no allocation of new objects in steady state.
- **Memory and allocation**: events created per frame, arrays rebuilt each frame, signals never disconnected, nodes created for each strike or popup and never freed (consider pooling for sparks and damage numbers), textures larger than needed, whole sprite-sheets loaded per foe, resources not released between acts.
- **Rendering (GL Compatibility)**: draw calls from many separate sprites and `Label` nodes, overdraw from full-screen overlays (the draw cinematic darken, the red heartbeat vignette), `CanvasItem` shaders on large areas, particle counts (`GPUParticles2D` vs `CPUParticles2D`; CPU particles are often safer on Compatibility), custom `_draw` redrawn every frame without `queue_redraw` need, post effects. Check the Godot 4.7 docs for renderer limits; the model's knowledge may predate 4.7.
- **I/O**: `Meta` save/load of `user://save.json` (size, sync cost at quit), `load()` vs `preload` of scenes during a duel (hitches during a parry game are timing bugs), resource loading when entering a duel; prefer loading at map or loading screens.
- **Hitches vs average**: this is a timing game. A single long frame during a strike's approach distorts the duel clock feel more than a low average. Gameplay timing must still come from the duel clock, never from frame counts or `_process` counts; do not "fix" a hitch by changing time handling, and never let `Engine.time_scale` alter the duel clock by accident (ADR 0002).

## Report (save to `docs/reports/perf-<scope>-YYYY-MM-DD.md` only if asked)

```
## Performance Profile: <scope>
### Budgets
| Metric | Budget | Estimate | Status OK / WARNING / OVER / NOT ASSESSED |
### Hotspots
| # | Location file:line | Issue | Est. impact | Fix effort S/M/L |
### Recommendations (ranked)
1. Title - location, expected gain, risk, approach
### Quick wins (< 1 hour)
### Needs runtime profiling (Godot profiler / monitors / Visual Profiler)
```

Close with the top 3 hotspots and the next action. For M or L fixes, ask the owner: do it now, defer, or cut scope (`/scope-check`). Keep NOT ASSESSED rows in any saved file. For a design-level change, write an ADR (`docs/adr/`) rather than burying it in a patch.
