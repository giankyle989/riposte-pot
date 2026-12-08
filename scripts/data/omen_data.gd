class_name OmenData
extends Resource
## One one-use gamble (see "Omens" in docs/PROJECT_CONTEXT.md).
## Effect fields arrive with the omens themselves (P2.17). Every omen costs the same, so the
## price is a global rule for the merchant step (P2.19), not a field here.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Every field lasts the one duel the omen is armed for; the defaults change nothing.
## Coin: the first draw deals coin_win_mult with coin_chance, else coin_lose_mult (0 = off).
@export var coin_chance: float = 0.0
@export var coin_win_mult: float = 0.0
@export var coin_lose_mult: float = 0.0
## Double Stakes: foe HP and gold multipliers.
@export var foe_hp_mult: float = 1.0
@export var gold_mult: float = 1.0
## Five-Fold: the first draw's multiplier, and the HP the first HP-costing hit costs (0 = off).
@export var first_draw_mult: float = 1.0
@export var first_hit_hp: int = 0
## Thin Edge: parry growth and window multipliers (like a blade's).
@export var ki_growth_mult: float = 1.0
@export var window_mult: float = 1.0
