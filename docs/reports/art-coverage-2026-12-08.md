# Art reference: Mattz Art packs (inspiration only)

**Superseded as a shopping list (2026-12-08, ADR 0007).** The owner decided our art is original
and made in code. No pack is bought, and no pack pixels are copied, traced or recolored. This
page stays as reference for silhouette, size, pose and which actions each character needs. The
"recolor" and "match" verdicts below now mean "a useful reference", and the cost section is void.

The source is the pack pages on xzany.itch.io (Mattz Art), read on 2026-12-08.

**Needs (PROJECT_CONTEXT "Art"):**
- Each foe needs idle, wind-up, attack, hit and death.
- The hero needs idle, parry, dodge, draw and hit.
- No pack lists a separate wind-up. The plan is to use the first frames of Attack, stretched to
  the strike lead.

## Characters

| Who | Pack (price alone) | Idle | Wind-up / attack | Hit | Death | Extra | Verdict |
|---|---|---|---|---|---|---|---|
| Hero | Samurai 2D Pixel Art (free tier has ~4 anims; full $3) | Idle | Defend = parry, Dash = dodge, Special Attack = draw | Hurt | Death | 19 anims | **Match** (full version needed) |
| Ronin | Samurai #4 ($3) | Idle | Attack 1-3 | Hurt | Death | Defend | **Match** |
| Masked Duelist | Samurai #3 ($3) | Idle | Attack 1-3, Strong Attack, Dash Attack (good for the feint) | Hurt | Death | | **Match**; a mask is a small edit if wanted |
| Ashigaru Archer | Samurai Archer ($4) | Idle | Attack (bow), Special Attack | Hurt | Death | Block | **Match** |
| Oni Brute | Oni 2D Pixel Art ($4) | Idle | Attack (one only) | Hurt | Death | Walk | **Match, recolor**: red skin clashes with the red = unparryable rule; make it blue (ao-oni) or grey |
| Twin Kunoichi (2 bodies) | Samurai #2 ($3) | Idle | Attack 1-3, Dash Attack, Throw | Hurt | Death | Dash | **Recolor**: no ninja or female pack; two palette swaps of one sprite tell the twins apart |
| Akaoni Warlord (boss) | Demon Samurai ($3) | Idle | Attack 1-3, Jump Attack; Normal and Flaming Sword variants | Hurt | Death | Shout (good for phase change) | **Match**; check that its colors avoid pure red and purple |

The only unmatched foe is the Twin Kunoichi, which is a recolor. No foe needs "cut/replace".

## Background

| Need | Source | Verdict |
|---|---|---|
| Act 1 dusk road: torii gate, sakura, sun (muted or orange, never red) | Autumn Forest ($3): 3 parallax layers 320x192, torii, lamp, flag. Spring Forest ($5): 4 layers 384x216, trees. | **Recolor**: neither page shows a dusk sky; shift the layers to dusk and add the sun and sakura petals as an edit or a particle |

## Icons and UI (not covered)

This artist has no UI or icon packs. These still need a source before the buy:

- 12 charm icons and 4 omen icons;
- 5 map stop icons plus the boss;
- the Ki meter frame and fill, and the kill-line marker.

Options, cheapest first:
1. Draw them in-house at 16x16 in the pack's palette (about 22 small icons and a meter).
2. Buy a generic pixel icon or RPG UI pack and recolor it. Pick one whose palette and pixel size
   match (sprites here are 32-48 px).

## Cost (USD, before tax)

| Item | Price |
|---|---|
| Samurai Bundle (17 packs, every pack above incl. both forests) | 32.99 (regularly 54.00) |
| Buying only the 7 needed packs plus Autumn Forest instead | 3+3+3+4+4+3+3+3 = 26.00 |
| Icons and UI | 0 in-house, or the rest of the cap |
| **Cap** | **100.00** |

**Licence:** the same text is on every pack: use in any game, personal or commercial. Reselling or
redistributing the assets alone is not allowed, nor are NFTs. Credit is optional, and editing is
allowed.

## Recommendation

- Buy the bundle at $32.99. It costs $7 more than the eight packs alone and adds spare samurai
  sprites for acts 2-3 (Wolf Samurai, Panda, Executioner, Kappa, Sumo, Rifleman). It leaves about
  $67 under the cap for icons.

## For the owner to check

- **Sprite size.** Pages say 32x32, but buyer comments say Samurai 2D is really 48x48. Sizes mix
  32 and 48 px across packs, so check the scale side by side after import.
- **Bundle end date.** The bundle page states none.
- **Wind-ups.** Check that stretching the first attack frames over a 1 s lead still reads as a tell.
