---
name: art-bible
description: Draft or audit the visual direction (identity, mood, shapes, color, characters, UI, asset standards, references) for Riposte Pot against PROJECT_CONTEXT and ADR 0007 (original pixel art made in code).
argument-hint: "[sections 1-9 | audit]"
user-invocable: true
allowed-tools: Read, Glob, Grep, Edit, Write
model: sonnet
---
<!-- Adapted from Claude-Code-Game-Studios (MIT, Donchitos). -->

# Art Bible

The art bible is a constraint document: each section should let an artist rule options out. Riposte Pot's art direction lives in `docs/PROJECT_CONTEXT.md` ("Art and audio", "Game feel", pillars). Read it first, plus the "Out of scope" list. Follow `CLAUDE.md`; edit only files the task needs. Never claim a look "feels right": the owner decides.

## Where it goes

PROJECT_CONTEXT is the single source of truth, so do not create a rival design doc. Default: draft into `docs/reports/art-bible-YYYY-MM-DD.md` and propose the lines to merge into PROJECT_CONTEXT's "Art and audio" section. Edit PROJECT_CONTEXT itself only if the owner asks. A choice future sessions might reverse (palette lock, UI font) gets an ADR in `docs/adr/` in the same commit.

## Modes

- `audit` (or an art bible already exists): list each of the 9 sections as Complete / Placeholder / Empty, then work only on the incomplete ones. Do not rewrite complete sections.
- Otherwise draft the sections asked for (default: 1-4, then 5-9 if requested). If a section needs a decision that is the owner's (style, palette), ask once with a recommendation; do not invent taste.

## Fixed inputs (do not re-decide)

2D side view, fixed duel stance (hero left, foe right), 640x360 viewport, nearest-neighbor filtering, GL Compatibility, Windows. Base style: original pixel sprites made in code (ADR 0007), about 64-112 px tall, drawn at 1x; Mattz Art packs are inspiration only, never copied, traced or recolored. Settings: act 1 dusk road (red sun, torii, sakura), act 2 haunted bamboo forest at night, act 3 burning castle. Needed animations: foes idle, wind-up, attack, hit, death; hero idle, parry, dodge, draw, hit. Animations follow timing data; they never set gameplay timing.

## How to draft every section

1. **Narrow the solution space.** "Dark and foreboding" rules nothing out; "one red sun as the only saturated light, silhouettes read at 25% scale" does.
2. **Trace to a pillar**: a parry is a bet; readable tells make it fair; the run makes you absurd. A principle no pillar needs is taste; drop it.
3. **Give a design test**: "when X is ambiguous, choose Y".
4. **Stay consistent** with locked sections: color serves mood and shapes; characters read against environment density.
5. Never rewrite a pillar. Where one fights a visual goal, present it as a trade-off for the owner.

## The 9 sections (with checks)

1. **Visual Identity Statement**: one line that settles any visual argument, plus 2-3 principles, each with a design test and its pillar.
2. **Mood and Atmosphere**: per state (duel calm, tell incoming, pot at/above kill line, bust, draw cinematic, map, shop, defeat, victory): exact emotion, lighting (warm/cool, contrast, time of day), 3-5 adjectives, energy, one visual element carrying the mood. States must differ at a glance. The kill-line state (gold glow, red heartbeat vignette) must be unmistakable.
3. **Shape Language**: silhouette rule per archetype (readable at 640x360), dominant environment geometry, UI shape grammar, hero vs recede. Tell reads dominate: the foe silhouette and wind-up pose must never be hidden by effects.
4. **Color System**: 5-7 palette colors with roles (meaning, not only hex), semantic vocabulary, per-act temperature, UI palette and how it diverges. The five tells (Normal white flash, Red flash and "!", Feint long pause, Double double flash, Grab purple glow) are a semantic vocabulary: each needs a backup cue besides hue (shape, icon, motion or sound). Name every pair that can fail (red/green, red/brown, blue/purple, green/yellow); a pair with no backup cue is a defect. Red tell vs. bust-orange vs. gold kill-line glow must stay distinguishable.
5. **Character Design Direction**: hero archetype, how foes tell apart at a glance (tells, not foes, are learned), pose style, detail level at 640x360, palette-swap rules for variants.
6. **Environment Design Language**: architecture and culture behind it, texture philosophy (pixel art, palette limits), prop density per act, storytelling without text. Backgrounds must never compete with strike travel to the parry ring.
7. **UI/HUD Visual Direction**: two blocks, art view then UX view. Art: diegetic vs screen-space, typography, icons, UI animation feel (Ki meter, kill-line mark, pot number format 1.2K/3.4M/5.6B). UX: the Ki, HP and kill line read fastest in the moments that matter; text readable at minimum size; nothing relies on color alone; no flashing without warning (the heartbeat vignette and flash on bust/draw need an intensity or reduce-flash consideration); works with keyboard and gamepad. Show conflicts with both positions; do not silently pick one. Accessibility is not traded for looks unless the owner chooses it knowingly.
8. **Asset Standards**: two blocks. Art: text-grid frames in `.gd` data files, one palette character per color, consistent frame sizes per set, palette limits, naming by foe and state (for example `oni` / `attack`). Technical: nearest filtering and no mipmaps on baked textures, GL Compatibility limits, 640x360 integer scaling, atlas sizes, particle counts and overdraw for sparks/screen shake. Use only budgets the project states; say "no budget set" otherwise. Check the Godot 4.7 docs; the model's knowledge may predate 4.7. State the ideal vs constrained standard on conflict.
9. **Reference Direction**: 3-5 sources (games, films, artists). Each: the specific thing to take (a technique, a color rule), and what to avoid so it does not read as a copy. No two point the same way.

## Sign-off pass

Re-read the written bible (not memory). Check: every principle has a pillar and a test; a UI palette exists; every semantic color has a backup cue; budgets are present or marked unset; nothing implies out-of-scope content (walkable levels, knight or western theme, non-Windows). Report findings by section, hardest on what is missing. Verdict line first: `APPROVE`, `CONCERNS [sections]`, or `REJECT [inconsistencies]`. Whether it looks right is the owner's call.

## Close

List sections not authored this run and why, so a partial bible never reads as finished. Next steps: `/asset-spec` for per-asset specs, `/ux-design` for screen specs.
