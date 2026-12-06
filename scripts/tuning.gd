extends Node
## Every tuning number in the game lives here (autoload "Tuning").
## Gameplay scripts must read these instead of hard-coding values.
## Starting values come from prototype v4 (see docs/PROJECT_CONTEXT.md).
## Per-foe values (HP, gap, lead, phrases, red chance, strike scale) live in data/foes/*.tres.

# --- Hero ---
const HERO_START_HP: int = 5
const HERO_MAX_HP: int = 5
const DUEL_WIN_HEAL: int = 1

# --- Strikes ---
## Strike damage = BASE * GROWTH ^ (foe index in run) * foe strike scale.
const STRIKE_BASE_DAMAGE: float = 10.0
const STRIKE_DAMAGE_GROWTH: float = 1.6
## The first phrase of a duel starts this long after the duel begins (browser demo value).
const DUEL_FIRST_PHRASE_DELAY: float = 0.8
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

# --- Overkill gold ---
## Gold = base * (1 + min(OVERKILL_MAX_BONUS, excess Ki / foe max HP)).
const OVERKILL_MAX_BONUS: float = 2.0
const GOLD_BASE_DUEL: int = 10
const GOLD_BASE_ELITE: int = 25
const GOLD_BASE_BOSS: int = 60

# --- Duel clock (ADR 0002) ---
## The view never feeds the core a frame longer than this, so a hitch cannot skip a window.
const MAX_FRAME_DT: float = 0.05
## Slow motion multiplies the duel dt by this (browser demo value; confirm against v4 in task 5).
const SLOWMO_SCALE: float = 0.35

# --- Game feel ---
const HITSTOP_GOOD: float = 0.06
const HITSTOP_PERFECT: float = 0.1
const SHAKE_GOOD: float = 2.0
const SHAKE_PERFECT: float = 5.0
const SHAKE_BUST: float = 12.0
const SHAKE_DRAW_MAX: float = 18.0
const DRAW_SLOWMO_DURATION: float = 0.3
## A hit with an empty pot (browser demo value).
const SHAKE_HIT: float = 5.0
## Draw shake = min(SHAKE_DRAW_MAX, SHAKE_DRAW_BASE + SHAKE_DRAW_PER_DECADE * log10(damage + 1)).
const SHAKE_DRAW_BASE: float = 4.0
const SHAKE_DRAW_PER_DECADE: float = 2.0
## Shake magnitude lost per real second.
const SHAKE_DECAY: float = 40.0
const FLASH_DURATION: float = 0.15
## Flashes never exceed 3 per second.
const FLASH_MIN_INTERVAL: float = 1.0 / 3.0
## Heartbeat (sound and vignette pulse) while the kill line is reached.
const HEARTBEAT_PERIOD: float = 0.84
