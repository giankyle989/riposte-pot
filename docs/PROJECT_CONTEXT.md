# Riposte Pot — Project Context

Riposte Pot is a 2D side-view duel roguelite for Steam, set in feudal Japan with samurai and yokai, built in Godot. Every fight is a one-on-one duel. Parrying an enemy strike banks Ki into a pot, and every parry multiplies the pot. At any moment the player can cash out with one cinematic killing draw that deals the whole pot as damage, or keep riding for a bigger pot. Getting hit while holding Ki makes the pot explode.

The hook is the press-your-luck decision: a parry is a bet, not an attack. Every system protects that decision.

- **Player fantasy:** the calm duelist who rides a rising pot and ends it with one killing draw (an iai strike).
- **Target player:** roguelite players who like timing and risk.
- **Comparable games:** Balatro (absurd numbers, run building), Sekiro (parry timing), Punch-Out!! (readable tells, one-on-one), Slay the Spire (branching run map).

This file is the source of truth for design and scope. Build what it says. Do not add features, systems or content beyond the current phase.

## Design pillars

1. **A parry is a bet.** Banking and cashing out is the core decision in every duel.
2. **Readable tells make it fair.** Every attack announces itself with one clear tell.
3. **The run makes you absurd.** Blades, charms and omens push late-run draws into the billions.

When pillars conflict, 1 and 2 beat 3. A tell is never made harder to read for spectacle or scale.

## Fixed decisions

| Area | Decision |
|---|---|
| Engine | Godot 4.7 stable (latest 4.7.x patch). GDScript only. Do not use 4.8 pre-releases. |
| Players | Single player only. |
| Theme | Samurai and yokai: ronin, oni, kitsune, tengu, cursed shoguns. Japanese dusk and night settings. |
| View | 2D side view. Fixed duel stance: hero on the left, foe on the right, no walking. |
| Controls | Three actions only: parry, dodge, draw (cash out). |
| Run | A branching road of duels: 3 acts, 6 stops per act plus a boss, 20-30 minutes per run. |
| Post-win | Endless Champion mode for score, with a Steam leaderboard for the biggest single draw. |
| Build | 1 blade (chosen at run start) + up to 5 charms + one-use omens. |
| Meta progression | Unlocks only (blades, charms, omens) plus the Dishonor difficulty ladder (levels 1-10). No stat shop. |
| Art | Original 2D pixel art made in code (ADR 0007): sprites are written as text grids with palettes and baked to textures at load. Bought packs (Mattz Art, xzany.itch.io) are inspiration only: no pixels copied or traced. |
| Platform | Windows, Steam. Full gamepad support. |
| Price | $7.99. |

## How to work in this repository

- Work in small steps: one feature per step, and the game must run after every step. Commit to git after each working step with a clear message.
- Use static typing in GDScript.
- Put every global rule number in `scripts/tuning.gd` (an autoload named `Tuning`). Per-foe values (HP, gap, lead, phrases, red chance, strike scale) live in `data/foes/*.tres`. Per-blade, per-charm and per-omen values live in their own `.tres` files. Never hard-code a tuning value in gameplay scripts.
- Content (foes, blades, charms, omens, map stops) is data: custom `Resource` scripts saved as `.tres` files.
- Use placeholder shapes until the Phase 2 art. Timing must never depend on animation length; animations follow the timing data.
- Timing is everything in a parry game. Drive strike timing from the duel clock (accumulated `delta`), never from frame counts or animation signals.
- Tooling and test work that serves the current phase is in scope. See `CLAUDE.md` for the workflow and `docs/ARCHITECTURE.md` for the layers.

## Technical setup

- **Viewport:** 640 x 360, stretch mode `canvas_items`, aspect `keep`, integer-friendly scaling for pixel art (texture filter: nearest).
- **Folder layout:**
  ```
  scenes/        main.tscn, duel.tscn, map.tscn, shop.tscn, ui/
  scripts/       tuning.gd, run_state.gd, meta.gd, duel.gd, foe.gd, strike.gd, map.gd, ui/
                 (foe.gd and strike.gd are view scripts: drawing only, no rules)
  scripts/core/  pure duel logic (RefCounted, no nodes); exact files decided in Phase 1 task 3
  scripts/data/  Resource scripts for .tres content
  scripts/art/   code-made sprites (view): format, palette, frame clock, sprites/ data (ADR 0007)
  data/          foes/, blades/, charms/, omens/, acts/   (.tres files)
  tests/         GUT tests (tests/unit/)
  tools/         check.ps1 and other dev tooling
  addons/gut/    vendored GUT test framework
  art/ audio/
  ```
- **Autoloads:** `Tuning` (constants), `RunState` (run seed, HP, gold, blade, charms, omens, act, map position, stats), `Meta` (unlocks, Dishonor level, settings and tutorial flags, saved to `user://save.json`; format in ADR 0006).
- **Numbers:** Ki, damage and foe HP are `float`. Hero HP, gold and counts are `int` (ADR 0005).
- **Settings menu:** master, music and SFX volume; window mode; shake and flash intensity (0-100%); reduce flashes; slow motion on or off; button prompt style. Every menu works with keyboard only and with gamepad only, with Back on Esc and B.
- **Text:** one pixel font, at least 8 px tall at 640 x 360.
- **Input map:**
  | Action | Keyboard | Mouse | Gamepad |
  |---|---|---|---|
  | `parry` | Space, J | Left click | A (south) |
  | `dodge` | Shift, K | — | B (east) |
  | `draw` | E, L | Right click | X (west) and Right trigger |
  | `pause` | Esc | — | Start |

## The duel (starting values from prototype v4)

### Duel clock and input
- The duel clock advances only through the core's `advance(dt)` (ADR 0002). `advance` gives the same result however `dt` is split: `advance(0.1)` equals ten calls of `advance(0.01)`. The view clamps `dt` to `Tuning.MAX_FRAME_DT`, so a frame hitch cannot skip a window.
- A press is judged at the duel clock value before this frame's `advance(dt)`. During hit stop the clock is frozen, so a press is judged at that frozen value. Presses are not buffered.
- Presses during the draw cinematic or pause are ignored.
- Hit stop and slow-motion durations are counted in real (unscaled) seconds. Hit stop passes `dt = 0`. Slow motion multiplies `dt` by `Tuning.SLOWMO_SCALE` (value taken from v4 in task 3). A new hit stop takes the max of the remaining and the new duration, not the sum. Hit stop overrides slow motion, and slow motion resumes afterwards.
- **Pause** freezes the duel clock and every strike. It is ignored during the draw cinematic. Losing window focus or disconnecting the gamepad pauses automatically (after the cinematic ends, if one is playing). The pause menu has Resume, Settings and Quit run.
- **Determinism:** `RunState.run_seed` is set at run start. Each duel's RNG is seeded from `run_seed` plus the stop index. At phrase start the core draws the gap first, then one red roll per strike in order, even when the red chance is 0%.

### Strikes
- The foe attacks in **phrases**: groups of 1-5 strikes with fixed offsets in seconds, for example `[0, 0.26, 0.52]`.
- When a phrase starts, each strike gets an impact time = now + lead + offset. The strike travels visibly from the foe to the hero's parry ring over `lead` seconds, and its tell shows from impact - lead.
- After a phrase, the next phrase starts after the last impact plus a random gap from the foe's gap range.
- Strike damage = 10 x 1.6^(foe index) x foe strike scale. **Foe index** is the foe's fixed slot, independent of the path taken: act 1 is 0-5 (Ronin 0 to Akaoni Warlord 5), act 2 is 6-11, act 3 is 12-17, Champion k is 18 + k.
- Each strike has a `kind`: normal, red, feint, double or grab (see Tell types). Phase 1 builds normal and red only.
- Each strike has a chance to be **red** (unparryable), rolled when the phrase starts. Red strikes show a red flash and a "!" mark for their whole lead.

### Parry
- On `parry`, take the unresolved strikes whose impact time is within ±0.14 s of now (bounds inclusive).
  - None: **whiff**. Parry is locked out for 0.35 s.
  - Otherwise choose the closest one; on a tie, the earlier one. Check perfect before good.
  - Within ±0.06 s: **perfect parry**. Ki = (Ki + strike damage) x 1.6. Every 5th perfect in a streak triggers 0.2 s slow motion.
  - Within ±0.14 s: **good parry**. Ki = (Ki + strike damage) x 1.25.
  - If the chosen strike is red, it resolves as a hit at once.
  - A successful parry has no lockout.
- A strike hits the hero once it is more than the current good window (after charm and blade modifiers) past its impact time. `STRIKE_LATE_HIT` is derived from that window, never set on its own, so there is never a gap or overlap between "parryable" and "hit".
- **Streak** = consecutive successful parries. Whiffs, hits and draws reset it; dodges do not. "Every 5th perfect" counts perfects within the current streak.

### Dodge
- `dodge` makes the hero evasive for 0.28 s. The 0.45 s cooldown counts from the press.
- A strike is avoided if the hero is evasive at its impact time; it then resolves with no effect. Dodging banks nothing, so dodging a normal strike costs the Ki gain but keeps the pot.
- A `parry` press while evasive is ignored (no whiff). Dodge is allowed during the whiff lockout.

### Getting hit
- With Ki in the pot: **bust**. The pot explodes, Ki = 0, the hero loses 2 HP.
- With no Ki: the hero loses 1 HP.
- Any hit resets the streak.

### The draw (cash out)
- `draw` with Ki > 0 starts a cinematic draw at once: the screen darkens, the hero dashes through the foe, a slash line hangs in the air. `draw` with Ki = 0 does nothing.
- **No panic escape:** strikes already within 0.14 s of impact at the press still resolve normally, so a bust can still happen. All other strikes are cancelled.
- Damage equal to the whole pot (after blade and omen multipliers) lands 0.55 s after the press; the cinematic ends at 0.95 s. Ki resets to 0. Apart from those late strikes, the hero cannot be hit until 0.95 s, and parry, dodge and draw presses are ignored until then.
- Draw is allowed during the whiff lockout and during a dodge, and it ends the dodge.
- After the draw, the foe's next phrase starts at least 0.7 s later.
- If the foe survives, the duel continues with an empty pot.

### Readability of the bet
- **Kill line:** the Ki meter shows a mark where draw damage (Ki after blade and omen multipliers) equals the foe's remaining HP, so "enough to kill" is visible at a glance. The kill-line state comes from exact values, never from displayed text.
- When draw damage ≥ foe remaining HP: the foe's health bar glows gold and pulses, a dark gold vignette pulses like a heartbeat (red is reserved for the unparryable tell), and the prompt reads "KILL: [draw] or ride?".
- Below the kill line, the prompt shows draw damage as a percentage of the foe's remaining HP.
- The hero glows with a radius that grows with log10(Ki).
- **Why was I hit:** a whiff shows "EARLY" when the nearest strike is still incoming. A strike that passes unparried shows "LATE". A press during the whiff lockout shows "LOCKED". A bust popup names its cause.

### Overkill pays
- Gold is paid once, on the killing draw: excess = draw damage - foe remaining HP. Gold reward = floor(base gold x (1 + min(2, excess / foe max HP)) x each gold multiplier (charms, omens)), floored once at the end. Base gold: duel 10, elite 25, boss 60.
- Example: Ronin at full HP (60) drawn with 100 Ki: excess 40, floor(10 x 1.667) = 16 gold.

### Duel end
- Winning a duel heals 1 HP (up to max). The hero starts each run with 5 HP (max 5).

## Tell types

Every attack uses exactly one tell, so players learn tells, not foes. Every tell differs by shape and sound as well as color, so it reads without color vision.

| Tell | Look | Shape / Sound | Correct answer |
|---|---|---|---|
| Normal | White wind-up flash | Slim white streak, single flash / short steel "shing" (the bright ring is the perfect parry's) | Parry |
| Red | Red flash and "!" | Fat notched spearhead with "!" / mid-low gong | Dodge |
| Feint | Long pause before the strike | Wind-up held with a tremble / breath-in | Wait, then parry; early presses whiff |
| Double | Double flash | Two flash pulses / two rings | Two hits, parry both |
| Grab | Purple glow | Open-hand icon / rattling chain | Dodge; a successful grab steals half the pot |

- **Feint:** the wind-up holds an extra `feint_hold` seconds (foe data) before travel starts.
- **Double:** two strikes that share one tell.
- **Grab:** only a dodge avoids it. A parried or undodged grab lands: it removes floor(Ki / 2), with no HP loss and no bust.

## Foes

Each foe is a timing profile plus one twist on the pot decision. Stage values from prototype v4 (hp, gap range in seconds, lead in seconds, phrases, red chance, strike scale):

| Foe | Act | Role | HP | Gap | Lead | Phrases | Red | Scale | Twist |
|---|---|---|---|---|---|---|---|---|---|
| Ronin | 1 | Regular | 60 | 0.9-1.3 | 1.05 | [0], [0], [0, 0.4] | 0% | 1.0 | Tutorial foe, no twist |
| Masked Duelist | 1 | Regular | 500 | 0.7-1.1 | 0.95 | [0], [0, 0.32], [0, 0.26, 0.52] | 8% | 0.9 | Fast combos; perfects come often; a whiff halves the pot |
| Ashigaru Archer | 1 | Regular | 1,200 | 0.8-1.2 | 1.1 | [0], [0, 0.45] | 25% | 1.0 | Red arrows force dodges, which pause banking |
| Oni Brute | 1 | Regular | 4,000 | 0.75-1.15 | 0.9 | [0], [0, 0.5], [0, 0.24, 0.48] | 18% | 1.4 | Parries add a lot of Ki, but a bust costs 3 HP |
| Twin Kunoichi | 1 | Elite | 40,000 | 0.55-0.9 | 0.8 | [0, 0.2], [0, 0.2, 0.4], [0, 0.16, 0.32, 0.62] | 15% | 1.0 | Two foes with two HP bars (20,000 each, 40,000 total); strikes alternate between them; a draw hits only the twin that struck last |
| Akaoni Warlord | 1 | Boss | 600,000 | 0.5-0.85 | 0.72 | [0, 0.22, 0.44], [0, 0.17, 0.34, 0.51], [0, 0.3, 0.46, 0.62, 0.92] | 22% | 1.6 | 3 phases; each phase change heals the boss 30%, so a draw just before it is the big decision |
| Kitsune | 2 | Regular | scales | | | | | | Feints and delayed strikes punish early presses |
| Tanuki Ki Thief | 2 | Regular | scales | | | | | | Grabs steal half the pot |
| Tengu | 2 | Regular | scales | | | | | | Strikes from above and below (cosmetic only, no directional input); red rate 30% |
| Kappa | 2 | Regular | scales | | | | | | Doubles only; parrying both refunds 1 HP once per duel |
| Yuki-onna | 2 | Elite | scales | | | | | | Pot slowly freezes: Ki decays 3% per second |
| Raijin's Herald | 2 | Boss | scales | | | | | | Lightning phrases speed up the longer the pot rides |
| Gashadokuro | 3 | Regular | scales | | | | | | Huge single strikes; a parry adds x2 instead of x1.25 |
| Nue | 3 | Regular | scales | | | | | | Mixes all tell types |
| Rokurokubi | 3 | Regular | scales | | | | | | Strike lead shrinks after each parry |
| Onryo | 3 | Regular | scales | | | | | | A bust also removes one charm for the duel |
| Shadow Twin | 3 | Elite | scales | | | | | | Copies the hero's last 5 parries back as its phrase |
| Shogun of Ash | 3 | Boss | scales | | | | | | Final boss; each phase recombines the five tells faster (no new tells); phase changes heal |

- **Ronin teaches by play.** One-time prompts, each with the current device's button glyph: "Parry when the flash hits the ring" (first strike), "Ki banked. Draw to cash out" (first parry), "Hit while holding Ki = BUST" (first bust), and the kill prompt (first time the kill line is reached). Dodge is taught on the first red strike (Masked Duelist). Seen prompts are stored in `Meta`.
- **Akaoni Warlord phases:** phases change at 2/3 and 1/3 of max HP. Draw damage carries through thresholds. Each threshold fires once (at or below it) and never re-arms. Each heal (30% of max HP, capped at max) applies after the draw resolves, and only if the boss survives; one draw crossing both thresholds heals twice (owner decision, 2026-12-08). Phases change nothing else. The kill line shows current HP and ignores pending heals.
- Act 2 and 3 foes use the same stage format; their numbers are tuned in Phase 4 using the act 1 values as the base (HP roughly x10 per regular foe step).
- Foe HP within a run also scales by act: act 2 x50, act 3 x2,500 relative to act 1 values.
- **Champion mode** (after a win): Champion k has HP = 600,000 x 12^k, lead = max(0.5, 0.72 - 0.04 x k), and the boss phrase set.

## Run structure

- A run is 3 acts. Each act is a branching map of 6 columns of stops, 2-3 lanes wide, followed by the act boss.
- **Stop types:** Duel, Elite duel (elite base gold, then choose 1 of 3 charms as at a Shrine), Shrine (choose 1 of 3 charms), Merchant (buy charms, omens, healing with gold), Rest (heal 2 HP or remove a charm).
- Each act map has at least 1 shrine, 1 merchant, 1 rest and 1 elite.
- **Foe order:** column 0 is always a duel against the act's first regular foe (the Ronin in act 1). Duels in column c draw uniformly from the act's other regular foes whose slot within the act is at most c (act 1: Masked Duelist from column 1, Ashigaru Archer from 2, Oni Brute from 3), so harder foes come later.
- The run ends when HP hits 0 or the act 3 boss falls. A win unlocks Champion mode for that run.
- The end screen shows foes defeated, furthest stop, biggest draw, and blade and charms used.
- **Gold** starts at 0 each run, carries between acts and is lost when the run ends.
- **Merchant stock:** 3 charms and 2 omens drawn uniformly from the unlocked pools, with no duplicates and no charms already owned, plus unlimited heals. No restock. Shrine and elite offers use the same draw rule. Held omens may be stocked (omens may be held twice), but one stock never lists the same omen twice. Heals stop at max HP. Buying with full slots replaces a held charm or omen.
- **Merchant prices (starting values):** charm 40-60 gold, omen 20 gold, heal 1 HP 15 gold.
- **Pacing:** a path holds about 4 fights plus the boss per act (about 15 per run). Time targets: regular duel 45-75 s, elite 90 s, boss 120-180 s, map and shop about 20 s per stop, about 22-28 minutes per run. These are estimates; check them against the v4 prototype's Ronin and Akaoni fights.

## Build system

### Blades (choose 1 at run start)
| Blade | Draw rule | Play style |
|---|---|---|
| Katana (default) | One strike for the whole pot | Baseline, all-in |
| Twin Blades | The pot splits into 2 draws; draw half now and keep riding the rest | Safer, steady |
| Nodachi | Draw deals x2, but parry windows are 20% tighter | High skill |
| Cursed Blade | Ki grows x1.5 faster, but decays 5% every second you hold it | Fast, aggressive |

### Modifier rules
- **Parry windows:** effective window = (base + additive charms) x blade multiplier, applied to both the good and the perfect window.
- **Gold multipliers** multiply the final reward (see Overkill pays).
- **Cursed Blade:** each parry multiplier becomes 1 + (mult - 1) x 1.5 (good 1.375, perfect 1.9).
- **Decay:** Ki x (1 - rate)^dt, and decay rates multiply (Yuki-onna with Cursed Blade gives (0.97 x 0.95)^dt). Ki below 1 snaps to 0.
- These constants live in `Tuning` or the blade's `.tres`.
- **Parry multiplier order:** a foe's change applies first, then a charm's (a charm wins a conflict), then the Cursed Blade transform last ("Perfect x2" with Cursed gives x2.5).
- **Additive window charms** add to the good window only ("Good parry window +30 ms": good 0.17 s, perfect stays 0.06 s). The effective good window is used everywhere: parry, late hit and the no-panic check at a draw press.
- **"Overkill gold x2"** is a gold multiplier: it doubles the whole final reward, not only the overkill bonus.
- **"A bust keeps 20% of the pot"** keeps 20% of the Ki lost (of the draw pot, if the bust breaks a draw); the HP cost is unchanged.
- **"The first bust each duel costs only 1 HP"** overrides any foe's bust cost for that bust (Oni Brute included); later busts cost the foe's amount.
- These five rulings are owner decisions (2026-12-08).
- **"Every 5th parry in a row is automatic":** the 5th, 10th, 15th strike of a streak parries itself at the end of its good window (where it would hit), so a press inside the window still wins and can be perfect. It is graded good, never takes a red strike, never triggers slow motion, and never fires during a draw. Owner decision (2026-12-08).
- **"Dodging a red strike multiplies Ki by x1.2"** applies per red strike dodged and leaves the streak alone. **Ride the Line** checks the kill line at the press, before the strike's damage and before a twin retargets. Neither x1.2 nor x1.1 is a parry multiplier, so the Cursed transform never applies to them.
- **"Drawing with Ki within 10% above the kill line heals 1 HP":** draw damage (after draw multipliers) between the target's HP and 1.1 x that HP, both inclusive, checked when the damage lands (a busted draw heals nothing). The heal is capped at max HP and comes before the win heal.

### Charms (up to 5 slots)
With 5 charms, a new charm offer may replace one or be skipped.

Each charm changes one rule of the pot. Starting set:
- Perfect parries multiply Ki by x2 instead of x1.6.
- A bust keeps 20% of the pot.
- Every 5th parry in a row is automatic.
- Drawing with Ki within 10% above the kill line heals 1 HP.
- Dodging a red strike multiplies Ki by x1.2.
- Good parry window +30 ms.
- The first bust each duel costs only 1 HP.
- Overkill gold x2.

Four more complete the Phase 2 set of 12 (owner approved, 2026-12-08):
- Steady Hand: good parries multiply Ki by x1.4 instead of x1.25.
- Ride the Line: a parry made while draw damage is at or past the kill line multiplies Ki by an extra x1.1, after the parry multiplier.
- Blood Price: draws deal x1.5, but every bust costs 1 more HP, added after the other bust rules.
- Last Stand: at exactly 1 HP, parry multipliers grow x1.5 faster (the Cursed transform; with the Cursed Blade the factors multiply to 2.25).

If two charms set the same parry multiplier, the larger one applies. Window adds stack; gold multipliers multiply.

Bust protection exists only as charms, never as a default rule.

### Omens (one-use gambles)
Hold at most 2 omens (the same omen may be held twice); getting a third requires discarding one, or skipping it. Before a duel stop the player may arm one held omen on the map; it is used up when that duel starts and lasts only that duel. No duel key uses omens. The Phase 2 four (owner approved, 2026-12-08):
- **Coin Slip:** the first draw deals x3 or x0.5, 50/50, rolled on the duel's seeded RNG at the press. The kill line ignores the coin.
- **Double Stakes:** the foe has x2 HP (every body, phase threshold and heal follows) and pays x2 gold (a gold multiplier). Strike damage is unchanged.
- **Five-Fold:** the first draw deals x5 (shown on the kill line until that draw), but the first hit of the duel that costs HP (bust or plain hit) costs 3 HP. Blood Price still adds to it; Paper Ward cannot lower it.
- "First draw" means the first draw pressed: a draw a hit breaks still spends the x5 and the coin.
- **Thin Edge:** parry growth x2 faster (like the Cursed transform; with Cursed the factors multiply) but both parry windows x0.75.

### Content targets
| Content | Phase 2 slice | Demo | Release 1.0 |
|---|---|---|---|
| Acts | 1 | 1 | 3 |
| Foes (incl. elites and bosses) | 6 | 6 | 18 |
| Blades | 1 | 1 | 4 |
| Charms | 12 | 12 | about 40 |
| Omens | 4 | 6 | about 12 |
| Dishonor levels | 0 | 0 | 10 |

Demo = Phase 2 slice + 2 omens + polish. No new foes or charms.

## Meta progression

- Wins and milestones (first elite killed, first act cleared, draw over 1 million) unlock new blades, charms and omens into the pools.
- **Dishonor 1-10:** unlocked after the first win. Each level adds one rule (for example tighter perfect window, more red strikes, merchants cost more).
- No permanent stat upgrades of any kind.

## Game feel

- Every parry: hit stop (60 ms good, 100 ms perfect), screen shake (2 good, 5 perfect), sparks, and a sound with rising pitch through the streak.
- Bust: big orange explosion, 12 screen shake, flash.
- Draw: darken, dash, hanging slash line, then damage number sized by log10(damage), shake up to 18, flash, 0.3 s slow motion.
- Popups: "PERFECT x1.6", "good x1.25", "WHIFF", "EARLY", "LATE", "LOCKED", "BUST! <Ki> Ki exploded", "<FOE> DEFEATED".
- **Number format:** short, with 3 significant figures (999, 1.20K, 3.45M, 5.67B, 8.90T, then Qa, Qi, then scientific notation). Ki rounds down and foe HP rounds up, so the display never shows a kill that is not there.
- **Comfort and accessibility:** all shake and flash route through one intensity setting (0-100%). Flashes never exceed 3 per second. "Reduce flashes" swaps flashes for a darken. Slow motion can be turned off; it is visual feedback and never changes the rules (ADR 0002).

## Art and audio

- **Art (owner decision 2026-12-08, ADR 0007):** every sprite is our own, made in code. A sprite frame is a grid of characters, one per palette color, in a `.gd` data file; frames are baked into textures at load and drawn with nearest filtering. Characters are about 64-112 px tall, drawn at 1x so faces and blades have room for detail (the hero is 96 px). Every foe needs idle, wind-up, attack, hit and death animations; the hero needs idle, parry, dodge, draw and hit. Variants (the Twin Kunoichi) are palette swaps.
- **Inspiration, not copies:** the Mattz Art (xzany.itch.io) samurai and Oni packs are reference for silhouette, size and pose only (`docs/reports/art-coverage-2026-12-08.md`). No pack pixels are copied, traced or recolored. No art is bought, so there is no art budget.
- **Palette:** one shared act 1 palette keeps the color reservation: no foe, background or effect uses the tell red or the grab purple (the oni are deep oxblood, kept dark and outside the tell red band; owner decision 2026-12-11).
- **Animation timing:** wind-up frames are spread over the strike lead, never the reverse.
- **Color reservation:** red is only for unparryable strikes, purple only for grabs, gold only for the kill line. Ki has its own cream: the meter and hero glow turn gold only once the kill line is reached, and only the killing draw's damage popup is gold (owner decision 2026-12-09, ADR 0008). The foe HP bar is bone. Backgrounds and other effects avoid these colors (the act 1 sun is muted or orange).
- **Settings:** act 1 dusk road with a muted orange sun, torii gate and falling sakura; act 2 haunted bamboo forest at night; act 3 burning castle.
- **Names:** "pot" and "cash out" stay in the UI because they make the hook clear. The draw is an iai strike. Charms are omamori; omens are omikuji fortune slips.
- **Audio:** steel clash (good), bright ring (perfect), whiff swish, bust explosion, sheathe click and draw slash, heartbeat when Ki ≥ kill line, one sound per tell (see Tell types). Music: taiko and shamisen, intensity rises with the pot; licensed Pixabay tracks chosen by the owner (ADR 0009).

## Phases

A phase is done only when its gate passes.

| Phase | Contents | Gate | Effort (working sessions) |
|---|---|---|---|
| 1. The duel | Project setup; one foe with strikes, parry, dodge, Ki meter with kill line, bust and draw, using placeholder art; hit stop, shake and sound | The Godot duel feels as good as the v4 browser prototype (checklist below) | 15-25 guessed; about 2 actual (passed 2026-12-08) |
| 2. Vertical slice | Act 1 map, 6 act 1 foes, Katana, 12 charms, 4 omens, shrine, merchant and rest; settings and pause menus; original code-made art in | itch.io playtest: 8+ strangers play; 5+ start a second run unprompted; 3+ finish act 1 | 10-20 (was 60-100) |
| 3. Steam page and demo | Store page and trailer early; polish act 1 into the public demo | 2,000+ wishlists before Next Fest | 10-20 (was 30-50) |
| 4. Full content | Acts 2-3, 4 blades, about 40 charms, Dishonor, Champion mode, leaderboard, meta unlocks; Steam Next Fest | Top Next Fest complaints fixed | 30-60 (was 150-250) |
| 5. Launch | Release, then patches and new charms | Launched | 5-10 (was 20-30) |

- **Phase 1 gate checklist:** the owner compares the Godot duel side by side with v4 and checks that these match: parry windows (0.14 / 0.06 s), whiff lockout, hit stop, shake, draw timing (0.55 / 0.95 s) and the kill-line effects. The owner then records the sign-off in this file.
  - **Signed off 2026-12-08 by the owner:** the Godot duel matches v4, latency feels the same, and every intended difference stays (hit stop, late strikes during the draw, flash rate limit, gold vignette, heartbeat, prompt wording). Checklist: `docs/reports/v4-side-by-side-checklist.md`.
- **Effort** figures for Phases 2-5 were re-estimated at the Phase 1 close (2026-12-08) from Phase 1's real effort: about 2 sessions against a 15-25 guess. Code is no longer the bottleneck; owner steps are (art direction verdicts, outside playtesters, store art, the Next Fest date). If a phase passes 1.5x its upper figure, the owner reviews scope (see the `cut` skill) before continuing.
- **Next Fest registration date:** not yet chosen. Steam needs the page live and approved weeks ahead, so plan Phase 3 back from it.
- The next phase's task list is written at the end of the current phase and approved by the owner. `docs/ROADMAP.md` splits every phase into commit-sized steps (the current phase binding, later phases drafts).

Steam Direct fee: $100. Art budget: none (art is made in code, ADR 0007).

The store page and trailer show the cash-out decision in the first 5 seconds.

## Current phase: 2 (Vertical slice)

Phase 1 (The duel) closed on 2026-12-08 when its gate passed. Phase 2 steps were approved by the owner the same day; `docs/ROADMAP.md` P2.1-P2.38 is the binding step list (art steps re-planned 2026-12-08, ADR 0007).

Gate: itch.io playtest with 8+ strangers; 5+ start a second run unprompted; 3+ finish act 1.

Tasks, in order:
1. Run skeleton: blade, charm, omen and act-map data; run seed, start and reset; scene flow map -> stop -> map -> run end; seeded act map generator; map and run end screens (P2.1-P2.6).
2. Act 1 foes: Masked Duelist, Ashigaru Archer, Oni Brute, Twin Kunoichi and the Akaoni Warlord boss, each with its twist in core with tests; foe order on the act map (P2.7-P2.11).
3. Build: modifier pipeline, 5 charm slots, 12 charms, 4 omens (P2.12-P2.17).
4. Stops: shrine, merchant, rest, elite reward, gold rules (P2.18-P2.22).
5. Meta save, Ronin tutorial prompts, settings menu, full pause menu (P2.23-P2.26).
6. Art and audio: sprite format and palette, hero, act 1 foes, dusk background, tells, icons, audio pass (P2.27-P2.34).
7. Ship the slice: Windows export and itch.io build, store page and trailer start, owner playtest, fix top issues, write the Phase 3 steps (P2.35-P2.38).

## Out of scope (do not build)

Multiplayer, walking or platforming levels, free movement in duels, a knight or western fantasy theme, permanent stat upgrades, more than three duel actions, platforms other than Windows.
