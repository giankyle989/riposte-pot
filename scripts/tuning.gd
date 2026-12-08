extends Node
## Every tuning number in the game lives here (autoload "Tuning").
## Gameplay scripts must read these instead of hard-coding values.
## Starting values come from prototype v4 (see docs/PROJECT_CONTEXT.md).
## Per-foe values (HP, gap, lead, phrases, red chance, strike scale) live in data/foes/*.tres.

# --- Hero ---
const HERO_START_HP: int = 5
const HERO_MAX_HP: int = 5
## Highest Dishonor level (PROJECT_CONTEXT "Meta progression"); the save clamps to it.
const DISHONOR_MAX: int = 10
const DUEL_WIN_HEAL: int = 1

# --- Build ---
## Charms held at once; a new charm when full replaces one or is skipped.
const CHARM_SLOTS: int = 5
## Omens held at once; a third needs a replace (or is skipped).
const OMEN_SLOTS: int = 2
## Charms offered at a shrine or elite reward, and stocked by a merchant.
const CHARM_OFFER_SIZE: int = 3
## Omens a merchant stocks.
const OMEN_OFFER_SIZE: int = 2
## Merchant prices in gold (charms carry their own price in CharmData). A heal buys HEAL_HP.
const OMEN_PRICE: int = 20
const HEAL_PRICE: int = 15
const HEAL_HP: int = 1
## HP a rest heals (capped at max HP), the other choice being to remove a charm.
const REST_HEAL: int = 2

# --- Strikes ---
## Strike damage = BASE * GROWTH ^ (foe's fixed slot, FoeData.foe_index) * foe strike scale.
const STRIKE_BASE_DAMAGE: float = 10.0
const STRIKE_DAMAGE_GROWTH: float = 1.6
## The first phrase of a duel starts this long after the duel begins (v4).
const DUEL_FIRST_PHRASE_DELAY: float = 1.4
# An unparried strike hits once it is more than the good parry window past impact;
# that time is derived from the window, so there is no separate constant.

# --- Parry ---
const PARRY_GOOD_WINDOW: float = 0.14
const PARRY_PERFECT_WINDOW: float = 0.06
const PARRY_GOOD_MULT: float = 1.25
const PARRY_PERFECT_MULT: float = 1.6
const WHIFF_LOCKOUT: float = 0.35
## Every Nth perfect in a streak triggers slow motion.
const PERFECT_SLOWMO_EVERY: int = 5
const PERFECT_SLOWMO_DURATION: float = 0.2

# --- Dodge ---
const DODGE_DURATION: float = 0.28
const DODGE_COOLDOWN: float = 0.45

# --- Getting hit ---
const BUST_HP_LOSS: int = 2
const HIT_HP_LOSS: int = 1

# --- Draw (cash out) ---
const DRAW_DAMAGE_DELAY: float = 0.55
const DRAW_CINEMATIC_DURATION: float = 0.95
## Minimum time after the draw before the foe's next phrase starts.
const DRAW_NEXT_PHRASE_DELAY: float = 0.7

# --- Act map (P2.4) ---
## Stop type weights for columns after the first (the first column is all duels). Sum to 1.
## Fights per path ~ 1 + 5 x (duel + elite) = 4.25, matching "about 4 fights plus the boss".
const MAP_WEIGHT_DUEL: float = 0.53
const MAP_WEIGHT_ELITE: float = 0.12
const MAP_WEIGHT_SHRINE: float = 0.12
const MAP_WEIGHT_MERCHANT: float = 0.12
const MAP_WEIGHT_REST: float = 0.11
## Chance a stop gets one extra link to the next lane down, when that cannot cross another link.
const MAP_EXTRA_LINK_CHANCE: float = 0.5
## Elites never appear before this column (0-based) or in the last column before the boss.
const MAP_ELITE_MIN_COLUMN: int = 2

# --- Overkill gold ---
## Gold = floor(base * (1 + min(OVERKILL_MAX_BONUS, excess Ki / foe max HP))); gold multipliers
## from charms apply to that final reward (P2.12).
const OVERKILL_MAX_BONUS: float = 2.0
const GOLD_BASE_DUEL: int = 10
const GOLD_BASE_ELITE: int = 25
const GOLD_BASE_BOSS: int = 60

# --- Duel clock (ADR 0002) ---
## The view never feeds the core a frame longer than this, so a hitch cannot skip a window.
const MAX_FRAME_DT: float = 0.033
## Slow motion multiplies the duel dt by this (v4).
const SLOWMO_SCALE: float = 0.25

# --- Game feel ---
const HITSTOP_GOOD: float = 0.06
const HITSTOP_PERFECT: float = 0.1
const SHAKE_GOOD: float = 2.0
const SHAKE_PERFECT: float = 5.0
const SHAKE_BUST: float = 12.0
const SHAKE_DRAW_MAX: float = 18.0
const DRAW_SLOWMO_DURATION: float = 0.3
## A hit with an empty pot (v4 shakes every hit like a bust).
const SHAKE_HIT: float = 12.0
## Draw shake = min(SHAKE_DRAW_MAX, SHAKE_DRAW_BASE + SHAKE_DRAW_PER_DECADE * log10(damage + 1)).
const SHAKE_DRAW_BASE: float = 6.0
const SHAKE_DRAW_PER_DECADE: float = 2.0
## Shake magnitude lost per real second.
const SHAKE_DECAY: float = 30.0
## A flash of strength s starts at s x FLASH_ALPHA opacity and loses FLASH_DECAY strength per
## real second (v4).
const FLASH_ALPHA: float = 0.35
const FLASH_DECAY: float = 2.5
const FLASH_BUST: float = 0.5
const FLASH_DRAW: float = 0.8
## Flashes never exceed 3 per second.
const FLASH_MIN_INTERVAL: float = 1.0 / 3.0
## Heartbeat (sound and vignette pulse) while the kill line is reached: v4 pulses at sin(7t).
const HEARTBEAT_PERIOD: float = TAU / 7.0
