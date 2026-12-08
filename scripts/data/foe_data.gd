class_name FoeData
extends Resource
## One foe's stage values (see "Foes" in docs/PROJECT_CONTEXT.md).

enum Rank { REGULAR, ELITE, BOSS }

@export var display_name: String = ""
## Which code-made sprite set draws this foe (SpriteLibrary); empty keeps the placeholder.
@export var art_id: StringName = &""
## Fixed slot: act 1 is 0-5, act 2 is 6-11, act 3 is 12-17, Champion k is 18 + k.
@export var foe_index: int = 0
@export var rank: Rank = Rank.REGULAR
@export var hp: float = 1.0
@export var gap_min: float = 1.0
@export var gap_max: float = 1.0
## Seconds a strike travels from the foe to the parry ring.
@export var lead: float = 1.0
## Each phrase is a list of strike offsets in seconds, for example [0, 0.26, 0.52].
@export var phrases: Array[PackedFloat64Array] = []
@export_range(0.0, 1.0) var red_chance: float = 0.0
@export var strike_scale: float = 1.0
## Twin Kunoichi: 2 bodies share hp evenly; strikes alternate and a draw hits one body.
@export_range(1, 2) var bodies: int = 1
## Boss phases (Akaoni Warlord: 3): thresholds at k/phase_count of max HP. 0 = no phases.
@export var phase_count: int = 0
## Share of max HP healed per phase threshold a surviving draw crosses (Akaoni: 0.3).
@export_range(0.0, 1.0) var phase_heal: float = 0.0
## HP a bust costs against this foe; the default equals Tuning.BUST_HP_LOSS. Oni Brute: 3.
@export var bust_hp_loss: int = 2
## Twist (Masked Duelist): the pot is multiplied by this on a whiff. 1.0 means no twist.
@export_range(0.0, 1.0) var whiff_pot_mult: float = 1.0
