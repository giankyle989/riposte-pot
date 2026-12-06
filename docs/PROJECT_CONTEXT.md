# Riposte Pot — Project Context

Riposte Pot is a 2D side-view duel roguelite for Steam, set in feudal Japan with samurai and yokai, built in Godot. Every fight is a one-on-one duel. Parrying an enemy strike banks Ki into a pot, and every parry multiplies the pot. At any moment the player can cash out with one cinematic killing draw that deals the whole pot as damage, or keep riding for a bigger pot. Getting hit while holding Ki makes the pot explode.

The hook is the press-your-luck decision: a parry is a bet, not an attack. Every system protects that decision.

This file is the source of truth for design and scope. Build what it says. Do not add features, systems or content beyond the current phase.

## Design pillars

1. **A parry is a bet.** Banking and cashing out is the core decision in every duel.
2. **Readable tells make it fair.** Every attack announces itself with one clear tell.
3. **The run makes you absurd.** Blades, charms and omens push late-run draws into the billions.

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
| Art | Bought 2D pixel-art packs: Mattz Art (xzany.itch.io) samurai series and Oni pack as the base style. Yokai missing from those packs are made by editing and recoloring sprites from the same artist. |
| Platform | Windows, Steam. Full gamepad support. |
| Price | $7.99. |

## How to work in this repository

- Work in small steps: one feature per step, and the game must run after every step. Commit to git after each working step with a clear message.
- Use static typing in GDScript.
- Put every tuning number in `scripts/tuning.gd` (an autoload named `Tuning`). Never hard-code a tuning value in gameplay scripts.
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
  scripts/core/  pure duel logic (RefCounted, no nodes); exact files decided in Phase 1 task 3
  scripts/data/  Resource scripts for .tres content
  data/          foes/, blades/, charms/, omens/, acts/   (.tres files)
  tests/         GUT tests (tests/unit/)
  tools/         check.ps1 and other dev tooling
  addons/gut/    vendored GUT test framework
  art/ audio/
  ```
- **Autoloads:** `Tuning` (constants), `RunState` (HP, gold, blade, charms, omens, act, map position, stats), `Meta` (unlocks and Dishonor level, saved to `user://save.json`).
- **Input map:**
  | Action | Keyboard | Mouse | Gamepad |
  |---|---|---|---|
  | `parry` | Space, J | Left click | A (south) |
  | `dodge` | Shift, K | — | B (east) |
  | `draw` | E, L | Right click | X (west) and Right trigger |
  | `pause` | Esc | — | Start |

## The duel (starting values from prototype v4)

### Strikes
- The foe attacks in **phrases**: groups of 1-5 strikes with fixed offsets in seconds, for example `[0, 0.26, 0.52]`.
- When a phrase starts, each strike gets an impact time = now + lead + offset. The strike travels visibly from the foe to the hero's parry ring over `lead` seconds.
- After a phrase, the next phrase starts after the last impact plus a random gap from the foe's gap range.
- Strike damage = 10 x 1.6^(foe index in the run) x foe strike scale.
- Each strike has a chance to be **red** (unparryable). Red strikes show a red flash and a "!" mark.

### Parry
- On `parry`, find the unresolved strike whose impact time is closest to now.
  - Within ±0.14 s: **good parry**. Ki = (Ki + strike damage) x 1.25.
  - Within ±0.06 s: **perfect parry**. Ki = (Ki + strike damage) x 1.6. Every 5th perfect in a streak triggers 0.2 s slow motion.
  - Red strike: parrying it counts as getting hit.
  - No strike in range: **whiff**. Parry is locked out for 0.35 s.
- A strike that passes its impact time by more than 0.14 s unparried hits the hero.

### Dodge
- `dodge` makes the hero evasive for 0.28 s, with a 0.45 s cooldown.
- A strike that lands during a dodge is avoided. Dodging banks nothing, so dodging a normal strike costs the Ki gain but keeps the pot.

### Getting hit
- With Ki in the pot: **bust**. The pot explodes, Ki = 0, the hero loses 2 HP.
- With no Ki: the hero loses 1 HP.
- The parry streak resets on any hit.

### The draw (cash out)
- `draw` with Ki > 0 starts a cinematic draw: the screen darkens, the hero dashes through the foe, a slash line hangs in the air.
- Damage equal to the whole pot lands 0.55 s after the press; the cinematic ends at 0.95 s. All incoming strikes are cancelled. Ki resets to 0.
- After the draw, the foe's next phrase starts at least 0.7 s later.
- If the foe survives, the duel continues with an empty pot.

### Readability of the bet
- **Kill line:** the Ki meter shows a mark at the foe's remaining HP, so "enough to kill" is visible at a glance.
- When Ki ≥ foe HP: the foe's health bar glows gold and pulses, a red vignette pulses like a heartbeat, and the prompt reads "Cash out now = KILL. Or ride it higher?".
- Below the kill line, the prompt shows Ki as a percentage of the foe's HP.
- The hero glows with a radius that grows with log10(Ki).

### Overkill pays
- Ki above the kill line converts to gold: gold reward = base gold x (1 + min(2, excess Ki / foe max HP)). Base gold: duel 10, elite 25, boss 60.

### Duel end
- Winning a duel heals 1 HP (up to max). The hero starts each run with 5 HP (max 5).

## Tell types

Every attack uses exactly one tell, so players learn tells, not foes.

| Tell | Look | Correct answer |
|---|---|---|
| Normal | White wind-up flash | Parry |
| Red | Red flash and "!" | Dodge |
| Feint | Long pause before the strike | Wait, then parry; early presses whiff |
| Double | Double flash | Two hits, parry both |
| Grab | Purple glow | Dodge; a successful grab steals half the pot |

## Foes

Each foe is a timing profile plus one twist on the pot decision. Stage values from prototype v4 (hp, gap range in seconds, lead in seconds, phrases, red chance, strike scale):

| Foe | Act | Role | HP | Gap | Lead | Phrases | Red | Scale | Twist |
|---|---|---|---|---|---|---|---|---|---|
| Ronin | 1 | Regular | 60 | 0.9-1.3 | 1.05 | [0], [0], [0, 0.4] | 0% | 1.0 | Tutorial foe, no twist |
| Masked Duelist | 1 | Regular | 500 | 0.7-1.1 | 0.95 | [0], [0, 0.32], [0, 0.26, 0.52] | 8% | 0.9 | Fast combos; perfects come often |
| Ashigaru Archer | 1 | Regular | 1,200 | 0.8-1.2 | 1.1 | [0], [0, 0.45] | 25% | 1.0 | Red arrows force dodges, which pause banking |
| Oni Brute | 1 | Regular | 4,000 | 0.75-1.15 | 0.9 | [0], [0, 0.5], [0, 0.24, 0.48] | 18% | 1.4 | Parries add a lot of Ki, but a bust costs 3 HP |
| Twin Kunoichi | 1 | Elite | 40,000 | 0.55-0.9 | 0.8 | [0, 0.2], [0, 0.2, 0.4], [0, 0.16, 0.32, 0.62] | 15% | 1.0 | Two foes, strikes alternate sides |
| Akaoni Warlord | 1 | Boss | 600,000 | 0.5-0.85 | 0.72 | [0, 0.22, 0.44], [0, 0.17, 0.34, 0.51], [0, 0.3, 0.46, 0.62, 0.92] | 22% | 1.6 | 3 phases; each phase change heals the boss 30%, so a draw just before it is the big decision |
| Kitsune | 2 | Regular | scales | | | | | | Feints and delayed strikes punish early presses |
| Tanuki Ki Thief | 2 | Regular | scales | | | | | | Grabs steal half the pot |
| Tengu | 2 | Regular | scales | | | | | | Strikes from above and below; red rate 30% |
| Kappa | 2 | Regular | scales | | | | | | Doubles only; parrying both refunds 1 HP once per duel |
| Yuki-onna | 2 | Elite | scales | | | | | | Pot slowly freezes: Ki decays 3% per second |
| Raijin's Herald | 2 | Boss | scales | | | | | | Lightning phrases speed up the longer the pot rides |
| Gashadokuro | 3 | Regular | scales | | | | | | Huge single strikes; a parry adds x2 instead of x1.25 |
| Nue | 3 | Regular | scales | | | | | | Mixes all tell types |
| Rokurokubi | 3 | Regular | scales | | | | | | Strike lead shrinks after each parry |
| Onryo | 3 | Regular | scales | | | | | | A bust also removes one charm for the duel |
| Shadow Twin | 3 | Elite | scales | | | | | | Copies the hero's last 5 parries back as its phrase |
| Shogun of Ash | 3 | Boss | scales | | | | | | Final boss; phases with new tells; phase changes heal |

- Act 2 and 3 foes use the same stage format; their numbers are tuned in Phase 4 using the act 1 values as the base (HP roughly x10 per regular foe step).
- Foe HP within a run also scales by act: act 2 x50, act 3 x2,500 relative to act 1 values.
- **Champion mode** (after a win): Champion k has HP = 600,000 x 12^k, lead = max(0.5, 0.72 - 0.04 x k), and the boss phrase set.

## Run structure

- A run is 3 acts. Each act is a branching map of 6 columns of stops, 2-3 lanes wide, followed by the act boss.
- **Stop types:** Duel, Elite duel (better reward), Shrine (choose 1 of 3 charms), Merchant (buy charms, omens, healing with gold), Rest (heal 2 HP or remove a charm).
- Each act map has at least 1 shrine, 1 merchant, 1 rest and 1 elite.
- The run ends when HP hits 0 or the act 3 boss falls. A win unlocks Champion mode for that run.
- The end screen shows foes defeated, furthest stop, biggest draw, and blade and charms used.
- **Merchant prices (starting values):** charm 40-60 gold, omen 20 gold, heal 1 HP 15 gold.

## Build system

### Blades (choose 1 at run start)
| Blade | Draw rule | Play style |
|---|---|---|
| Katana (default) | One strike for the whole pot | Baseline, all-in |
| Twin Blades | The pot splits into 2 draws; draw half now and keep riding the rest | Safer, steady |
| Nodachi | Draw deals x2, but parry windows are 20% tighter | High skill |
| Cursed Blade | Ki grows x1.5 faster, but decays 5% every second you hold it | Fast, aggressive |

### Charms (up to 5 slots)
Each charm changes one rule of the pot. Starting set:
- Perfect parries multiply Ki by x2 instead of x1.6.
- A bust keeps 20% of the pot.
- Every 5th parry in a row is automatic.
- Drawing with Ki within 10% above the kill line heals 1 HP.
- Dodging a red strike multiplies Ki by x1.2.
- Good parry window +30 ms.
- The first bust each duel costs only 1 HP.
- Overkill gold x2.

Bust protection exists only as charms, never as a default rule.

### Omens (one-use gambles)
Examples:
- 50%: Ki x3. 50%: Ki halves.
- Next duel: foe has double HP and drops double gold.
- Next draw deals x5, but the next hit costs 3 HP.

### Content targets
| Content | Phase 2 slice | Demo | Release 1.0 |
|---|---|---|---|
| Acts | 1 | 1 | 3 |
| Foes (incl. elites and bosses) | 6 | 6 | 18 |
| Blades | 1 | 1 | 4 |
| Charms | 12 | 12 | about 40 |
| Omens | 4 | 6 | about 12 |
| Dishonor levels | 0 | 0 | 10 |

## Meta progression

- Wins and milestones (first elite killed, first act cleared, draw over 1 million) unlock new blades, charms and omens into the pools.
- **Dishonor 1-10:** unlocked after the first win. Each level adds one rule (for example tighter perfect window, more red strikes, merchants cost more).
- No permanent stat upgrades of any kind.

## Game feel

- Every parry: hit stop (60 ms good, 100 ms perfect), screen shake (2 good, 5 perfect), sparks, and a sound with rising pitch through the streak.
- Bust: big orange explosion, 12 screen shake, flash.
- Draw: darken, dash, hanging slash line, then damage number sized by log10(damage), shake up to 18, flash, 0.3 s slow motion.
- Popups: "PERFECT x1.6", "good x1.25", "WHIFF", "BUST! <Ki> Ki exploded", "<FOE> DEFEATED".
- Ki display uses short number format (1.2K, 3.4M, 5.6B).

## Art and audio

- **Art:** Mattz Art (xzany.itch.io) samurai packs and Oni pack. Buy the Samurai bundle from the same artist in Phase 2 once its contents are checked against the foe list. Every foe needs idle, wind-up, attack, hit and death animations; the hero needs idle, parry, dodge, draw and hit.
- **Settings:** act 1 dusk road with red sun, torii gate and falling sakura; act 2 haunted bamboo forest at night; act 3 burning castle.
- **Audio:** steel clash (good), bright ring (perfect), whiff swish, bust explosion, sheathe click and draw slash, heartbeat when Ki ≥ kill line. Music: taiko and shamisen, intensity rises with the pot.

## Phases

A phase is done only when its gate passes.

| Phase | Contents | Gate |
|---|---|---|
| 1. The duel | Project setup; one foe with strikes, parry, dodge, Ki meter with kill line, bust and draw, using placeholder art; hit stop, shake and sound | The Godot duel feels as good as the v4 browser prototype |
| 2. Vertical slice | Act 1 map, 6 act 1 foes, Katana, 12 charms, 4 omens, merchant and rest; art packs in | itch.io playtest: strangers replay without being asked |
| 3. Steam page and demo | Store page and trailer early; polish act 1 into the public demo | 2,000+ wishlists before Next Fest |
| 4. Full content | Acts 2-3, 4 blades, about 40 charms, Dishonor, Champion mode, leaderboard, meta unlocks; Steam Next Fest | Top Next Fest complaints fixed |
| 5. Launch | Release, then patches and new charms | Launched |

Steam Direct fee: $100. Art budget: $50-100.

The store page and trailer show the cash-out decision in the first 5 seconds.

## Current phase: 1 (The duel)

Tasks, in order:
1. Create the Godot 4.7 project with the folder layout, autoloads and input map above.
2. Create `tuning.gd` with every number from "The duel".
3. Build one duel against the Ronin: phrases, strikes travelling to the parry ring, good and perfect windows, whiff lockout, dodge, Ki meter with kill line, bust, and the draw cinematic.
4. Add hit stop, screen shake and a sound on every parry, and the kill-line readability effects.
5. Compare side by side with the v4 browser prototype and tune until it matches.

## Out of scope (do not build)

Multiplayer, walking or platforming levels, free movement in duels, a knight or western fantasy theme, permanent stat upgrades, more than three duel actions, platforms other than Windows.
