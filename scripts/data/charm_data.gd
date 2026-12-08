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
## Multiplies Ki for each red strike dodged (Red Dodge: 1.2).
@export var red_dodge_mult: float = 1.0
## Every nth parry in a row is automatic; 0 is off (Fifth Parry: 5).
@export var auto_parry_every: int = 0
## A draw dealing kill line to kill line x (1 + band) heals kill_heal_hp (Line Heal: 0.1, 1).
@export var kill_heal_band: float = 0.0
@export var kill_heal_hp: int = 0
## Extra Ki multiplier on a parry made at the kill line (Ride the Line: 1.1).
@export var ride_line_mult: float = 1.0
## Share of the pot a bust keeps (Bust Keep: 0.2).
@export var bust_keep: float = 0.0
## HP the first bust of each duel costs instead of the foe's; 0 is off (First Bust: 1).
@export var first_bust_hp: int = 0
## Multiplies draw damage, and HP every bust costs on top (Blood Price: 1.5 and 1).
@export var draw_mult: float = 1.0
@export var bust_hp_add: int = 0
## At exactly 1 HP, parry multipliers grow this much faster (Last Stand: 1.5).
@export var last_stand_growth: float = 1.0
