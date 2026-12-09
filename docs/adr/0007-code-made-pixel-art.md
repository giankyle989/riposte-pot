# 0007 Code-made pixel art

Status: Accepted, 2026-12-08

## Context

The plan was to buy Mattz Art (xzany.itch.io) samurai and Oni packs and recolor them for foes the packs lack. The owner decided on 2026-12-08 that the game's art must be our own: the packs are inspiration only. The game is 2D pixel art, so sprites can be authored without an art tool.

## Decision

- Every sprite is original and lives in code. A frame is a grid of characters in a `.gd` data file; each character maps to a palette color, `.` is transparent.
- Frames are baked into `ImageTexture`s once at load and drawn with nearest filtering. No image files are imported for characters.
- Animation frames are chosen from the duel clock (ADR 0002), never from `AnimationPlayer` lengths. Wind-up frames are spread over the strike lead.
- Variants are palette swaps of one grid set. A foe body past the first uses the set `<art_id>_<n>` when one exists (the second Twin Kunoichi is `twin_kunoichi_2`), else the foe's own set (P2.30).
- Conventions (P2.27): every frame of a set shares one canvas with an odd width; the feet pixel is the bottom row's centre column and sits on the ground line; art faces right and foes are drawn mirrored (a negative-width draw rect), so asymmetric details flip with them. Sprites draw only at integer scale; characters are authored at 1x (owner asked for more detail, 2026-12-08), so a 96 px hero is a 96-row grid.
- Pose priority is death, then phase change, hit, wind-up, attack, idle. The boss phase-change pose plays only for the rest of the draw cinematic after the draw lands, so it never hides the next tell (P2.30).
- Sprite data files turn off the file-length and line-length lints: a row is pixels, and canvases wider than about 95 px pass 100 characters.
- Backgrounds (P2.31) are code too: sky bands, ridges and the road are drawn from rules into one image baked at load (view plus the shake margin), with scenery sprites (torii, sakura tree) stamped in. Behind the tells (ring, strike path, foe bodies) the backdrop keeps at least 3:1 contrast with the tell red, checked by a test. The shake offset snaps to whole pixels so the dither does not shimmer.
- One shared act 1 palette keeps the color reservation: the tell red and grab purple appear only on tells.
- Pack pages are reference for silhouette, size, pose and action lists. No pack pixels are copied, traced or recolored. No art is bought.

## Consequences

- No art budget and no licence questions; the look is ours.
- Art is diffable text, reviewable in commits and testable (grid sizes, palette keys, no reserved colors).
- More effort than importing packs: the art steps (P2.27-P2.33) grow, and the owner's feel playtest, which waits for the art, moves later.
- The quality ceiling is set by hand-authored grids; if it falls short, a later ADR may add drawn image files (still original).
