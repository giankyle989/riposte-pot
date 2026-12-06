# PROJECT_CONTEXT review - 2026-12-07

Seven specialists (game-designer, systems-designer, economy-designer, ux-designer, technical-director,
producer, creative-director) reviewed `docs/PROJECT_CONTEXT.md` read-only. Duplicates are merged.
**[DECIDE]** = the owner must choose; everything else is a clarification with a recommended text.

## A. Before Phase 1 task 3 (Ronin duel) - the core rules a builder would otherwise guess

1. **Panic draw [DECIDE].** Draw cancels all strikes at the press, so drawing just before any hit
   avoids every bust and removes the risk side of the bet.
   - (a) The draw sheathes for 0.15 s first, and strikes landing in that time resolve normally.
   - (b) The draw is instant, but strikes already within 0.14 s of impact still resolve.
   - (c) Keep it as is.

   Also: no hits until 0.95 s; inputs ignored during the cinematic; draw allowed in whiff lockout
   and dodge (it ends the dodge); draw with Ki = 0 does nothing.
2. **Parry resolution.** Candidates are strikes within ±0.14 s, bounds inclusive. Pick the closest,
   and the earlier one on a tie. Check perfect before good. A red strike chosen resolves as a hit.
   A successful parry has no lockout.
3. **Late-hit tied to the window.** A strike hits once it is more than the *current* good window
   past impact. Derive `STRIKE_LATE_HIT` from that window, so window charms and Nodachi never leave
   a gap or an overlap.
4. **Dodge.** The cooldown counts from the press. A strike is avoided if the hero is evasive at
   impact. A parry while evasive is ignored (no whiff). Dodge is allowed in whiff lockout.
5. **Streak [DECIDE: confirm].** Streak means consecutive successful parries. Whiffs, hits and
   draws reset it; dodges do not. "Every 5th perfect" counts perfects within the streak.
6. **Input timing.** A press is judged at the duel clock before this frame's `advance(dt)`; during
   hit stop it uses the frozen clock. Presses are not buffered. `advance` gives the same result
   however `dt` is split. The view clamps `dt` to `Tuning.MAX_FRAME_DT`.
7. **Hit stop and slow motion.** Durations are real seconds. Add `Tuning.SLOWMO_SCALE` (value from
   v4). Overlapping hit stops take the max, not the sum. Hit stop overrides slow motion. Amend ADR 0002.
8. **Pause.** Pause freezes the duel clock and strikes. It is ignored during the draw. Focus loss or
   a gamepad disconnect pauses. The menu has Resume, Settings and Quit run.
9. **Determinism.** Add `RunState.run_seed`; each duel is seeded from `run_seed + stop index`.
   At phrase start, draw the gap first, then one red roll per strike in order, even when the chance is 0%.
10. **Foe index.** It is the foe's fixed slot: act 1 is 0-5 (Ronin 0, Akaoni 5), and each later act
    adds 6. Champion k is 18 + k. It does not depend on the path taken.
11. **Strike data shape.** Each strike has a `kind`: normal, red, feint, double or grab. Phase 1
    builds normal and red only. The tell shows at impact - lead. Red is rolled at phrase start and
    shown for the whole lead.
12. **Folder wording.** `scripts/foe.gd` and `scripts/strike.gd` are view scripts. Per-foe stats
    live in `data/foes/*.tres`, and `Tuning` holds global rules (this matches the `tuning.gd` header).
13. **Feedback popups.** Add "EARLY", "LATE" and "LOCKED", and a bust popup that names its cause,
    so the player always knows why they were hit.
14. **Phase 1 gate checklist.** The owner compares side by side with v4: windows, lockout, hit
    stop, shake, draw timing and kill-line effects. The owner signs off in this file.

## B. Before Phase 2

15. **Red is overloaded.** Red is reserved for unparryable strikes, purple for grabs and gold for
    the kill line. The kill vignette becomes gold. Backgrounds avoid these colours. Task 4 builds
    the vignette, so decide this now.
16. **Tells by shape and sound.** Each tell also differs by shape and sound, not just colour
    (colourblind players). Add a Shape/Sound column.
17. **Accessibility settings.** Add one shake/flash intensity setting, at most 3 flashes per
    second, a "reduce flashes" option and a slow-motion toggle (visual only).
18. **Number format.** Use 3 significant figures. Ki rounds down and HP rounds up, so the display
    never lies about a kill. Suffixes run K/M/B/T/Qa/Qi, then scientific notation.
19. **Kill line and overkill math.** The kill line is *draw damage* (after blade and omen
    multipliers) ≥ remaining HP. `gold = floor(base × (1 + min(2, (dmg − remaining)/maxHP)))`, paid
    in full only on a killing draw.
20. **Modifier order.** Window = (base + additive charms) × blade multiplier, applied to both
    windows. Gold multipliers multiply the final reward. Cursed Blade: `mult' = 1 + (mult−1)×1.5`.
    Decays compound, and Ki below 1 snaps to 0.
21. **Akaoni phases.** Phases start at 2/3 and 1/3 of max HP. Draw damage carries through. The
    30%-of-max heal applies after the draw, only if the boss survives. The kill line ignores pending heals.
22. **Economy rules.** Gold starts at 0, carries between acts and is lost at run end. Merchants
    stock 3 charms and 2 omens, plus unlimited heals, with no duplicates. With 5 charms the player
    may replace one or skip.
23. **Elite reward [DECIDE].** An elite pays 25-75 gold for about 10x the risk of a regular foe.
    Proposal: base gold ×2.5, plus choose 1 of 3 charms.
24. **Omen cap [DECIDE].** The player holds at most 2 omens, which stops stacking them all on one draw.
25. **Ronin tutorial.** One-time prompts with device glyphs: parry, then "draw to cash out", then
    bust, then the kill line. Dodge is taught on the first red strike (Masked Duelist).
26. **Pillar priority [DECIDE].** When pillars conflict, 2 beats 3 and 1 beats 3. Spectacle never
    makes a tell harder to read.
27. **Missing pot twists [DECIDE].** Masked Duelist and Twin Kunoichi have no pot twist. Proposals:
    Masked Duelist - a whiff halves the pot. Twin Kunoichi - two HP bars, and a draw hits only the
    nearer twin. Also: Tengu's "above and below" is cosmetic only, and Shogun "recombines the 5
    tells faster" (no new tells).
28. **Pacing targets.** About 15 fights per run. Regular duel 45-75 s, elite 90 s, boss 120-180 s.
    This totals about 22-28 minutes; time the v4 prototype to check.
29. **Phase 2 contents.** Add the shrine (act 1 requires one) and settle Demo = slice + 2 omens + polish.
30. **Art coverage check.** Before buying, map the 6 act 1 foes to pack sprites. Plan icon and UI art for
    charms, omens and the map. Stretch wind-ups to the lead, never the reverse. Art budget cap $100.
31. **Effort ranges and a slip rule [DECIDE].** Each phase gets a working-session range; a phase
    running past 1.5× its range triggers a scope review. Record the Next Fest date and plan back from it.
32. **Phase 2 gate numbers [DECIDE].** For example, 8+ strangers play, 5+ start a second run
    unprompted, and 3+ finish act 1.
33. **New ADRs.**
    - Large-number representation: float for Ki, HP and damage; int for gold and hero HP.
    - Save format: a version field, atomic write, a `.bak` copy and corruption fallback.
34. **Identity.** Add a one-line fantasy, target player and comparables (Balatro, Sekiro,
    Punch-Out!!). Keep "pot" and "cash out" in the UI; charms = omamori, omens = omikuji.

## C. Later (Phase 3-4)

35. **Wishlist gate.** Make it a checkpoint with an owner decision at 1,000 or fewer, logged as an
    ADR. Start the store page in Phase 2.
36. **Steam ADR.** Use GodotSteam for 4.7. Leaderboard scores are int32 (unverified), so store
    `log10(draw)` scaled, with the exact value in the details.
37. **Champion HP.** Champion 0 (600K) is far weaker than the act 3 boss (1.5B). Proposal: act 3 boss
    HP × 12^(k+1).
38. **Unlock pacing.** Three milestones cannot pace about 45 unlocks, and "draw over 1M" happens in
    run 1. Move to run-end progress plus milestones; target the full pool in 25-35 runs.
39. **Story frame.** A dishonoured ronin bets their soul on the road to the Shogun of Ash. Hand this
    to narrative-director.
40. **Smaller items.**
    - Latency and calibration (task 5): measure V-Sync and audio latency against v4.
    - Split Phase 4 into 4a and 4b.
    - Cap the charm and omen lists as the full pool per phase.
    - Add a risk register.
    - Write the trailer's 0-5 s shot list.

## Numbers the reviewers checked

- Parries to reach the kill line:

  | Foe | Good parries | Perfect parries |
  |---|---|---|
  | Ronin | 4 | 3 |
  | Masked Duelist | 10 | 6 |
  | Oni Brute | 13 | |
  | Twin Kunoichi | 22 | 12 |
  | Akaoni | 30 | 16 |

  All fit inside a duel.
- Every number in "The duel" section is present in `tuning.gd`.
- Gold per run is about 350-1,000. Act 1 is tight (one charm at the first merchant); act 3 likely has a surplus.
