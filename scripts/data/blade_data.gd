class_name BladeData
extends Resource
## One blade, chosen at run start (see "Blades" and "Modifier rules" in docs/PROJECT_CONTEXT.md).
## The defaults change nothing: they are the Katana's baseline. The core reads these values;
## the rules that use them live in the modifier pipeline (ROADMAP P2.12).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## How many draws the pot splits into (Twin Blades: 2).
@export var draw_splits: int = 1
## Multiplies draw damage (Nodachi: 2).
@export var draw_mult: float = 1.0
## Multiplies both parry windows after additive charms (Nodachi: 0.8).
@export var window_mult: float = 1.0
## Scales each parry multiplier's bonus: 1 + (mult - 1) x this (Cursed Blade: 1.5).
@export var ki_growth_mult: float = 1.0
## Fraction of Ki lost per second while held (Cursed Blade: 0.05).
@export_range(0.0, 1.0) var ki_decay_rate: float = 0.0
