class_name CharmData
extends Resource
## One charm: changes one rule of the pot (see "Charms" in docs/PROJECT_CONTEXT.md).
## The defaults change nothing. Numeric effects are read by DuelModifiers.for_build; effects that
## depend on what happens in a duel arrive with their charms (P2.15-P2.16).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Merchant price in gold (starting range 40-60).
@export var price: int = 0
## Added to the good parry window only, in seconds (Wide Guard: 0.03).
@export var good_window_add: float = 0.0
## Replaces the good / perfect parry multiplier when above 0 (Steady Hand 1.4, Perfect Edge 2).
@export var good_mult: float = 0.0
@export var perfect_mult: float = 0.0
## Multiplies the final gold reward (Gilded Cut: 2).
@export var gold_mult: float = 1.0
