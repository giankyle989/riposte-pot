---
name: asset-spec
description: Produce per-asset visual specs (dimensions, naming, description, optional AI generation prompt) for a Riposte Pot foe, hero action set, VFX, UI element or background, anchored to PROJECT_CONTEXT and the art bible.
argument-hint: "[foe:<name> | hero | vfx:<name> | ui:<name> | bg:<act>]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Write, Edit
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Asset Spec

Turns a need ("Kitsune", "bust explosion", "Ki meter") into specs an artist (or Claude writing code-made sprite grids, ADR 0007) can build without guessing. Follow `CLAUDE.md`; edit only files the task needs. Refuse specs for anything on PROJECT_CONTEXT's "Out of scope" list (walkable levels, knight or western theme, non-Windows) and say why.

## Inputs (read before asking anything)

- `docs/PROJECT_CONTEXT.md`: "Art and audio", "Game feel", the foe table, tell types, content targets for the current phase. Spec only content in the current phase's scope; later-phase foes are noted as "later" and not specced unless asked.
- The art bible (a report under `docs/reports/art-bible-*.md` or PROJECT_CONTEXT's art section). If neither states colors, shapes and asset standards, say so at the top: "no art bible; rules below are proposals, not constraints", and offer `/art-bible` once.
- Existing specs: Glob `docs/reports/asset-spec-*.md` and the asset folders under `art/`, `audio/` (if present) so you reuse shared assets instead of duplicating.

If no argument is given, list the entities PROJECT_CONTEXT implies for the current phase (foes, hero actions, VFX, HUD elements, backgrounds, audio cues) with a status of Needed or Specced, and ask which to spec next.

## Fixed constraints

640x360 viewport, nearest filtering, side view, hero left and foe right, no walking. Animations follow timing data: specs list animation states and frame counts for art, never gameplay durations. A wind-up animation is cosmetic; the tell timing comes from foe data and `Tuning`. Required states: foes idle, wind-up, attack, hit, death; hero idle, parry, dodge, draw, hit. Each foe needs one clear tell type (Normal, Red, Feint, Double, Grab); the spec says which tell visuals it must carry. Name any pack used as inspiration (silhouette, pose only); never specify copying, tracing or recoloring pack pixels.

## Per-asset format

```
## ASSET-NNN - <name>
| Field | Value |
| Category | Sprite / VFX / Environment / UI / Audio |
| Dimensions | e.g. 64x64 per frame, 6-frame strip |
| Format | PNG (lossless), WAV/OGG for audio |
| Naming | grid set `<category>_<name>`, state `<state>` (for example `foe_oni` / `attack`) |
| Source | Original code-made grid (inspiration noted) |
Visual description: 2-3 sentences, specific enough that two artists agree.
Art bible anchors: the shape, color and tell rules applied (cite section).
Godot notes: import filter off, no mipmaps, atlas or separate; check the Godot 4.7 docs, the model's knowledge may predate 4.7.
Generation prompt (optional): style keywords, composition, palette anchors, negative prompts. Text only; never call an image API.
Status: Needed
```

Audio entries describe sonic character only (steel clash, bright ring, whiff swish, bust explosion, heartbeat; pitch rises through the parry streak), no prompts.

## Process

1. Confirm the asset list with the owner before speccing, unless the request named one asset.
2. Reuse: if an equivalent exists (hit sparks, popup font), reference its ASSET-ID instead of duplicating.
3. Assign IDs sequentially project-wide: Grep `ASSET-` in `docs/reports/`, start at highest + 1 (else `ASSET-001`).
4. Flag any conflict between art wishes and technical limits (frame size vs 640x360 readability, particle overdraw on GL Compatibility) with both positions; do not silently resolve.
5. Output in conversation. Write a file only when asked, to `docs/reports/asset-spec-<target>-YYYY-MM-DD.md`; if a spec file for that target exists, update it in place and keep its IDs.

Next: `/asset-audit` to check delivered assets against the specs. Whether an asset looks right is the owner's verdict.
