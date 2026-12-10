# Riposte Pot - Roadmap

The phases, contents and gates come from `docs/PROJECT_CONTEXT.md`, which wins if the two ever
disagree. This file splits each phase into steps of about one commit each: one feature, the game
still runs, and `tools/check.ps1` is green. Work top to bottom. Tick a box in the same commit that
finishes the step.

- **Phase 1** is done (gate passed 2026-12-08).
- **Phase 2** is the binding plan. Its steps break down tasks 1-7 of "Current phase".
- **Phases 3-5 are drafts.** Each is reviewed and approved by the owner when the previous phase
  closes. A draft step is not permission to build early.
- **Tags:**
  - `[core]`: test first, in `scripts/core/`.
  - `[view]`: scenes, `scripts/duel.gd`, `scripts/ui/`.
  - `[data]`: Resource scripts and `.tres` files.
  - `[owner]`: needs the owner's hands, eyes or wallet.

## Phase 1 - The duel

Gate: the owner signs off the side-by-side checklist against v4 (PROJECT_CONTEXT, Phases).

### Task 1 - Project setup
- [x] P1.1.1 Godot 4.7 project, folder layout, autoloads, input map.

### Task 2 - Tuning
- [x] P1.2.1 `scripts/tuning.gd` with every number from "The duel".

### Task 3 - Ronin duel
Before P1.3.1, write the task 3 implementation plan (core API, events, file list).

**Data and tuning**
- [x] P1.3.1 `[data]` `scripts/data/foe_data.gd` (hp, gap range, lead, phrases, red chance,
  strike scale, foe index, base gold) and `data/foes/ronin.tres`.
- [x] P1.3.2 `[data]` Add `MAX_FRAME_DT` and `SLOWMO_SCALE` (from v4) to `Tuning`. Remove
  `STRIKE_LATE_HIT`; the late-hit time is derived from the good window.

**Core rules (`[core]`, test first)**
- [x] P1.3.3 Duel clock and phrase scheduler.
  - Uses a seeded RNG, drawing the gap first and then one red roll per strike.
  - Impact time = now + lead + offset.
  - `advance` gives the same result however `dt` is split.
- [x] P1.3.4 Parry resolution.
  - Candidates within ±window, inclusive; choose the closest, the earlier one on a tie.
  - Perfect is checked before good.
  - A chosen red strike is a hit.
  - Whiff gives a 0.35 s lockout.
  - A strike past the window is a late hit.
- [x] P1.3.5 Ki banking.
  - Good: (Ki + damage) x 1.25. Perfect: (Ki + damage) x 1.6.
  - Strike damage formula with the foe index.
  - Streak counting and its reset rules; a slow-motion event on every 5th perfect.
- [x] P1.3.6 Dodge.
  - 0.28 s evasive, 0.45 s cooldown counted from the press.
  - A parry press while evasive is ignored.
  - Dodge is allowed during the whiff lockout.
- [x] P1.3.7 Getting hit.
  - Bust: Ki to 0 and -2 HP. With no Ki: -1 HP.
  - Events carry the cause (early, late, red, locked).
- [x] P1.3.8 Draw.
  - Instant; strikes within 0.14 s of impact still land.
  - Damage at 0.55 s, end at 0.95 s.
  - Inputs ignored until the end; next phrase at least 0.7 s later.
  - Draw with Ki 0 does nothing.
- [x] P1.3.9 Duel end.
  - Foe dies only on a draw.
  - Overkill gold = floor formula, reported as an event value only (no gold state until Phase 2).
  - Win heals 1 HP up to max; hero death ends the duel.
- [x] P1.3.10 Short number formatter (ADR 0005): 3 significant figures; Ki rounds down and HP
  rounds up; tested from 0 to 1e300.

**View (`[view]`)**
- [x] P1.3.11 `scenes/duel.tscn` and `scripts/duel.gd` with placeholder shapes.
  - Input is fed to the core per the ARCHITECTURE frame order.
  - `dt` is clamped.
  - Strikes travel to the parry ring; the red strike shows "!".
- [x] P1.3.12 HUD: Ki meter with kill line, hero HP, foe HP bar, and the percent and kill prompt.
- [x] P1.3.13 Popups: PERFECT, good, WHIFF, EARLY, LATE, LOCKED, BUST with cause, DEFEATED.
- [x] P1.3.14 Draw cinematic placeholder: darken, dash, hanging slash line, damage number.
- [x] P1.3.15 Pause.
  - Freezes the clock and strikes; ignored during the draw.
  - Focus loss and gamepad disconnect pause.
  - No pause menu yet (Phase 2, P2.26): a plain "Paused" overlay; pressing `pause` again resumes.
- [x] P1.3.16 `[owner]` Play the Ronin duel; first feel notes go into the playtest-report skill
  (`docs/reports/playtest-2026-12-08-owner.md`).

### Task 4 - Feel and readability
- [x] P1.4.1 `[view]` Hit stop and slow motion in one place in the view (ADR 0002): real-second
  durations, max-not-sum, and hit stop overrides slow motion.
- [x] P1.4.2 `[view]` Screen shake (2 / 5 / 12 / up to 18), routed through one intensity value for
  the later setting.
- [x] P1.4.3 `[view]` Parry sparks, bust explosion and draw flash (at most 3 flashes per second).
- [x] P1.4.4 `[view]` Placeholder sounds: good clash, perfect ring, pitch rising through the streak,
  whiff, bust, sheathe and slash.
- [x] P1.4.5 `[view]` Kill-line effects: gold glow and pulse on the foe bar, dark gold heartbeat
  vignette, heartbeat sound, and a hero glow sized by log10(Ki).
- [x] P1.4.6 `[view]` Draw damage number sized by log10(damage); 0.3 s slow motion after the draw.

### Task 5 - Match v4
- [x] P1.5.1 Write the side-by-side checklist in `docs/reports/`: windows, lockout, hit stop, shake,
  draw timing, kill-line effects.
- [x] P1.5.2 `[owner]` Measure input and audio latency, with V-Sync on and off, against v4.
  Owner, by feel: same as v4 (checklist, Latency).
- [x] P1.5.3 Tune `Tuning` values until the checklist matches. Each change has its reason in the
  commit message.
- [x] P1.5.4 `[owner]` Gate sign-off, recorded in PROJECT_CONTEXT (2026-12-08).
- [x] P1.5.5 Close the phase (2026-12-08):
  - real effort figure for Phase 1;
  - re-estimate Phases 2-5;
  - owner approves the Phase 2 steps below and moves them into PROJECT_CONTEXT as the current
    phase.

## Phase 2 - Vertical slice (current, approved 2026-12-08)

Gate: itch.io playtest with 8+ strangers; 5+ start a second run unprompted; 3+ finish act 1.

**Run skeleton**
- [x] P2.1 `[data]` Resource scripts for blades, charms, omens and act maps; the Katana `.tres`.
- [x] P2.2 `RunState.run_seed`, run start and reset; the duel RNG is seeded from the seed plus
  the stop index.
- [x] P2.3 `[view]` Scene flow from main to map to stop to map, then run end, with no hard-coded
  cross-scene paths.
- [x] P2.4 `[core]` Act map generator: 6 columns, 2-3 lanes, then the boss. At least 1 shrine,
  merchant, rest and elite. Seeded and tested.
- [x] P2.5 `[view]` Map screen: lanes, stop icons, path choice, keyboard and gamepad.
- [x] P2.6 `[view]` Run end screen: foes defeated, furthest stop, biggest draw, blade and charms.

**Foes (one step each: data, twist in core with tests, then view)**
- [x] P2.7 Masked Duelist: a whiff halves the pot.
- [x] P2.7.1 `[core]` Foe order on the act map: column 0 is a duel against the Ronin; later
  duels draw from foes whose act slot is at most the column. Seeded and tested.
- [x] P2.8 Ashigaru Archer: red arrows at 25%.
- [x] P2.9 Oni Brute: a bust costs 3 HP.
- [x] P2.10 Twin Kunoichi: two HP bars of 20,000; strikes alternate; a draw hits the twin that
  struck last.
- [x] P2.11 Akaoni Warlord:
  - phases at 2/3 and 1/3;
  - the 30% heal comes after the draw, only if the boss survives;
  - damage carries over.

**Build**
- [x] P2.12 `[core]` Modifier pipeline:
  - windows = (base + additive) x blade;
  - Ki multipliers;
  - gold multipliers on the final reward.
- [x] P2.13 `[core]` Charm slots (5); replace or skip a charm when full.
- [x] P2.14 12 charms, part 1: Perfect x2, Good window +30 ms, Overkill gold x2, Steady Hand.
- [x] P2.15 12 charms, part 2: Dodge red x1.2, every 5th parry automatic, kill-line heal, Ride the Line.
- [x] P2.16 12 charms, part 3: Bust keeps 20%, first bust 1 HP, Blood Price, Last Stand.
- [x] P2.17 `[core]` Omens: hold at most 2; 4 omens with tests.
- [x] P2.17.1 Arm a held omen on the map before a duel stop (owner ruling, 2026-12-08).

**Stops**
- [x] P2.18 Shrine: choose 1 of 3 charms (uniform draw, no duplicates).
- [x] P2.19 Merchant: 3 charms, 2 omens, heals; prices; no restock.
- [x] P2.20 Rest: heal 2 HP or remove a charm.
- [x] P2.21 Elite reward: elite gold, then a choice of 1 of 3 charms.
- [x] P2.22 Gold rules: starts at 0, carries between acts, lost at run end.

**Meta, menus, accessibility**
- [x] P2.23 `Meta` save (ADR 0006):
  - version, atomic write, `.bak` copy;
  - corrupt-file fallback;
  - tests for missing, corrupt and old files.
- [x] P2.24 Ronin tutorial prompts with device glyphs, seen once, stored in `Meta`; dodge is taught
  on the first red strike.
- [x] P2.25 `[view]` Settings menu:
  - volumes, window mode, shake and flash intensity;
  - reduce flashes, slow motion on or off, prompt style.
- [x] P2.26 `[view]` Full pause menu (Resume, Settings, Quit run); every menu works with keyboard
  only and with gamepad only.

**Art and audio**
Art is our own, made in code (ADR 0007, owner decision 2026-12-08). Packs are inspiration only.
- [x] P2.27 `[view]` Sprite format and palette:
  - frames as text grids with a palette, baked to nearest-filtered textures at load;
  - an animation player driven by the duel clock (wind-ups spread over the lead);
  - the act 1 palette with the color reservation; a sprite preview scene; tests.
- [x] P2.28 `[view]` Hero sprite: idle, parry, dodge, draw, hit.
- [x] P2.29 `[view]` Act 1 foes, part 1: Ronin, Masked Duelist, Ashigaru Archer (idle, wind-up,
  attack, hit, death).
- [x] P2.30 `[view]` Act 1 foes, part 2: Oni Brute (not red), Twin Kunoichi (palette swap),
  Akaoni Warlord (with a phase-change pose).
- [x] P2.31 `[view]` Act 1 dusk background: road, torii, sakura, a muted or orange sun.
- [x] P2.32 `[view]` Tells by shape and sound (normal and red); color reservation pass.
- [x] P2.33 `[view]` Charm, omen and map icons; Ki meter art.
- [x] P2.34 Audio pass: SFX set and taiko/shamisen music that rises with the pot.

**Art pass** (owner review of the art board, 2026-12-11; store work waits for it)
- [x] P2.35a Longer arms on the hero and every humanoid foe (Ronin, Masked Duelist, Ashigaru
  Archer, both Twin Kunoichi), in every frame.
- [ ] P2.35b Oni Brute and Akaoni Warlord in deep oxblood skin, kept dark and outside the tell red
  band (the reservation test still passes).
- [ ] P2.35c Normal tell as a detailed steel slash wave: crescent, bright edge, motion trail; one
  shape for every foe.
- [ ] P2.35d Red tell redesigned as a spirit flame wave: a low wall of red ki fire rolling along the
  ground at the hero. It stays the one red, dodge-only tell, with its own shape and sound.
- [ ] P2.35e Ki meter redesign with more impact, building to the kill line (gold only at the line,
  ADR 0008).
- [ ] P2.35f Killing draw slash redesign with more impact.

**Ship the slice**
- [x] P2.35 Windows export preset and itch.io build (release-checklist skill).
- [ ] P2.36 Store page and trailer work starts now so wishlists can build (see Phase 3).
- [ ] P2.37 `[owner]` Run the playtest; turn the notes into a report with the playtest-report skill.
- [ ] P2.38 Fix the top playtest issues; gate review; write the Phase 3 steps.

## Phase 3 - Steam page and demo (draft)

Gate: 2,000+ wishlists before Next Fest.

- [ ] P3.1 `[owner]` Pick the Next Fest date and plan this phase back from it.
- [ ] P3.2 `[owner]` Steamworks account, Steam Direct fee, app ID.
- [ ] P3.3 Store page: capsule art, description, screenshots; the hook is shown in the first image.
- [ ] P3.4 Trailer. The 0-5 s shot list:
  1. the pot crosses the kill line;
  2. the kill prompt;
  3. one more perfect;
  4. a draw in the billions;
  5. a bust by 10 s.
- [ ] P3.5 Proposal, needs owner approval: Steam integration spike, with an ADR:
  - GodotSteam for 4.7.x;
  - offline and no-Steam behavior;
  - (leaderboard score encoding is decided in P4.24).
- [ ] P3.6 Proposal, needs owner approval: input remapping before the demo.
- [ ] P3.7 Demo content: the slice plus 2 omens (6 total), polished. No new foes or charms.
- [ ] P3.8 Demo build through Steam; release-checklist and security-audit skills.
- [ ] P3.9 Track wishlists weekly. Proposal: at 1,000 or fewer, the owner decides whether to delay or enter
  Next Fest, logged as an ADR.

## Phase 4 - Full content (draft)

Gate: the top Next Fest complaints are fixed. Split into 4a and 4b so a slip shows early.

**4a - Act 2**
- [ ] P4.1 `[core]` Tell kinds feint, double and grab, with tests.
- [ ] P4.2 Act 2 stage values (HP x50 by act) with a balance-check pass.
- [ ] P4.3-P4.8 Kitsune, Tanuki Ki Thief, Tengu, Kappa, Yuki-onna and Raijin's Herald, one step each.
- [ ] P4.9 Haunted bamboo forest art; act 2 foe sprites (code-made, ADR 0007).

**4b - Act 3, build and meta**
- [ ] P4.10-P4.15 Gashadokuro, Nue, Rokurokubi, Onryo, Shadow Twin and Shogun of Ash, one step each.
- [ ] P4.16 Burning castle art; act 3 foe sprites (code-made, ADR 0007).
- [ ] P4.17-P4.19 Twin Blades, Nodachi and Cursed Blade, one step each.
- [ ] P4.20 Charms up to about 40 and omens up to about 12, in batches of 4 with tests.
- [ ] P4.21 Meta unlocks: run-end progress plus milestones; the full pool unlocked in about 25-35
  runs.
- [ ] P4.22 Dishonor 1-10, one rule each.
- [ ] P4.23 Champion mode with the PROJECT_CONTEXT HP and lead formulas; run a balance check and raise any change with the owner.
- [ ] P4.24 Steam leaderboard for the biggest draw, with an ADR for the score encoding. It is the first cut if the phase slips.
- [ ] P4.25 `[owner]` Steam Next Fest; collect complaints in a playtest report.
- [ ] P4.26 Fix the top complaints; gate review.

## Phase 5 - Launch (draft)

Gate: launched.

- [ ] P5.1 Launch-checklist skill, final security audit and save migration test.
- [ ] P5.2 Release build, store page final, launch-day patch notes.
- [ ] P5.3 `[owner]` Launch.
- [ ] P5.4 At most 1 patch and 1 content update before an owner go or no-go review.
