# Phase 1 gate: side-by-side checklist against v4

ROADMAP P1.5.1. Source for v4: the "Verb Prototypes v4" artifact, tab "A. Riposte Pot"
(`RP` object, shared `FX` helpers and the `frame` loop). Godot values are `Tuning` and the duel
view as of this report. The owner plays both and ticks each row (P1.5.4). Feel is the owner's
verdict; this table only says whether the numbers agree. The Godot column is the value before
P1.5.3; the Status column says what P1.5.3 changes.

Legend: **=** same value. **Tuned** = changed to the v4 value in P1.5.3. **Spec** = differs on
purpose because PROJECT_CONTEXT or an owner decision says so; the owner confirms it stays.

## Timing (core)

| Item | v4 | Godot | Status | Owner |
|---|---|---|---|---|
| Good parry window | ±0.14 s | `PARRY_GOOD_WINDOW` 0.14 | = | [ ] |
| Perfect parry window | ±0.06 s | `PARRY_PERFECT_WINDOW` 0.06 | = | [ ] |
| Parry multipliers | x1.25 / x1.6 after adding strike damage | 1.25 / 1.6, same order | = | [ ] |
| Parry picks | nearest unresolved strike within the good window | same | = | [ ] |
| Whiff lockout | 0.35 s | `WHIFF_LOCKOUT` 0.35 | = | [ ] |
| Late hit | strike hits once clock > impact + 0.14 | derived from good window | = | [ ] |
| Red strike parried | counts as a hit (bust if Ki > 0) | same | = | [ ] |
| Dodge | 0.28 s active, 0.45 s cooldown | 0.28 / 0.45 | = | [ ] |
| Hit / bust HP | 1 empty, 2 with Ki | `HIT_HP_LOSS` 1, `BUST_HP_LOSS` 2 | = | [ ] |
| Strike damage | 10 x 1.6^foe x scale | same | = | [ ] |
| Ronin profile | hp 60, gap 0.9-1.3, lead 1.05, phrases [0],[0],[0,0.4] | `ronin.tres` same | = | [ ] |
| First phrase after duel start | 1.4 s (`loadStage`) | `DUEL_FIRST_PHRASE_DELAY` 0.8 | Tuned → 1.4 | [ ] |
| Frame clamp | 0.033 s | `MAX_FRAME_DT` 0.05 | Tuned → 0.033 | [ ] |

## Draw (cash out)

| Item | v4 | Godot | Status | Owner |
|---|---|---|---|---|
| Damage lands | 0.55 s | `DRAW_DAMAGE_DELAY` 0.55 | = | [ ] |
| Cinematic ends | 0.95 s | `DRAW_CINEMATIC_DURATION` 0.95 | = | [ ] |
| Next phrase after draw | ≥ 0.7 s | `DRAW_NEXT_PHRASE_DELAY` 0.7 | = | [ ] |
| Strikes in flight at draw | cancelled | late strikes land (no panic escape) | Spec | [ ] |
| Dash out | 0.2 s, hold to 0.8, back by 0.95 | out 0.3 s | Tuned → 0.2 | [ ] |
| Darken | ramps to 0.6 over 0.15 s, fades 0.8-0.95 | ramps over 0.2 s, no fade-out | Tuned | [ ] |
| Slash line | appears at 0.2 s, grows over 0.1 s | appears at 0.25 s at full length | Tuned → 0.2, grows | [ ] |
| Draw shake | min(18, 6 + 2·log10(d+1)) | base 4 | Tuned → base 6 | [ ] |
| Draw flash | strength 0.8 (alpha 0.28, gone in 0.32 s) | alpha 0.4, 0.15 s | Tuned | [ ] |
| Draw slow motion | 0.3 s | `DRAW_SLOWMO_DURATION` 0.3 | = | [ ] |

## Hit stop, slow motion, shake, flash

| Item | v4 | Godot | Status | Owner |
|---|---|---|---|---|
| Hit stop | none | 0.06 good / 0.10 perfect | Spec (PROJECT_CONTEXT "Game feel") | [ ] |
| Slow-motion scale | dt x 0.25 | `SLOWMO_SCALE` 0.35 | Tuned → 0.25 | [ ] |
| Slow motion on 5th perfect | 0.2 s | 0.2 s | = | [ ] |
| Shake, good / perfect | 2 / 5 | 2 / 5 | = | [ ] |
| Shake, bust | 12 | 12 | = | [ ] |
| Shake, hit with empty Ki | 12 (same `hit()` path) | `SHAKE_HIT` 5 | Tuned → 12 | [ ] |
| Shake decay | 30 px/s (slowed by slow motion) | 40 px/s real time | Tuned → 30, real time (ADR 0002) | [ ] |
| Bust flash | strength 0.5 (alpha 0.175, 0.2 s) | alpha 0.4, 0.15 s | Tuned | [ ] |
| Flash rate limit | none | max 3 per second | Spec (comfort rule) | [ ] |
| Parry sparks | 8 white / 20 gold | 10 / 18 | close; left as is | [ ] |

## Kill-line effects

| Item | v4 | Godot | Status | Owner |
|---|---|---|---|---|
| Foe bar | gold, outline pulses at sin(10t) | gold pulse at sin(8t) | Tuned → 10 | [ ] |
| Vignette colour | red | dark gold | Spec (red is reserved for the unparryable tell) | [ ] |
| Vignette pulse | 0.12 + 0.1·max(0, sin 7t), period 0.90 s | 0.18 + 0.3·(1-phase)², period 0.84 s | Tuned → v4 shape and period | [ ] |
| Heartbeat sound | none | one beat per pulse | Spec (PROJECT_CONTEXT "Audio") | [ ] |
| Hero glow radius | min(70, 10 + 10·log10(Ki+1)) + 24 | 2·(14 + 10·log10(Ki+1)) | Tuned → v4 formula | [ ] |
| Prompt | "Cash out now = KILL. Or ride it higher?" | "KILL: [draw] or ride?" | Spec (PROJECT_CONTEXT wording) | [ ] |

## Latency (P1.5.2, owner)

Measured by feel, not with a tool (owner, 2026-12-08): "godot feels the same". The owner did not
report V-Sync on and off separately, so one verdict covers both columns.

| Item | v4 (browser) | Godot V-Sync on | Godot V-Sync off | Owner |
|---|---|---|---|---|
| Input to parry feedback | baseline | same as v4 | same as v4 | [x] |
| Input to parry sound | baseline | same as v4 | same as v4 | [x] |

## Sign-off

The owner ticks every row, decides each **Spec** row stays, and records the sign-off in
PROJECT_CONTEXT (P1.5.4).
