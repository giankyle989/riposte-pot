class_name OmenData
extends Resource
## One one-use gamble (see "Omens" in docs/PROJECT_CONTEXT.md).
## Effect fields arrive with the omens themselves (P2.17). Every omen costs the same, so the
## price is a global rule for the merchant step (P2.19), not a field here.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
