class_name CharmData
extends Resource
## One charm: changes one rule of the pot (see "Charms" in docs/PROJECT_CONTEXT.md).
## Effect fields arrive with the modifier pipeline and the charms themselves (P2.12-P2.16).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## Merchant price in gold (starting range 40-60).
@export var price: int = 0
