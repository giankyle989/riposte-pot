class_name IconArt
extends RefCounted
## Charm, omen and map icons (P2.33, ADR 0007): one code-made sprite set whose states are icon
## ids (a charm or omen id, or "stop_<type>" / "stop_boss"), one 15x15 frame each, drawn at 1x.
## Icons label text; the text stays, so nothing reads by icon alone.

const SIZE: int = 15
## Space between an icon and the text it labels.
const GAP: float = 5.0
## How far above a text baseline the icon's top sits, so it centres on 14-17 px text.
const BASELINE_LIFT: float = 12.0
## Icons of rows that are not highlighted.
const DIM_ALPHA: float = 0.6
const BOSS: StringName = &"stop_boss"
const STOP_IDS: Dictionary = {
	MapStop.Type.DUEL: &"stop_duel",
	MapStop.Type.ELITE: &"stop_elite",
	MapStop.Type.SHRINE: &"stop_shrine",
	MapStop.Type.MERCHANT: &"stop_merchant",
	MapStop.Type.REST: &"stop_rest",
}


static func stop_id(type: int) -> StringName:
	return STOP_IDS[type]


static func has(id: StringName) -> bool:
	return _icons().frame_count(id) > 0


static func texture(id: StringName) -> Texture2D:
	return _icons().texture(id, 0) if has(id) else null


## Top-left of the icon for a label centred on `text_center` (x centre, y baseline).
static func row_position(text_center: Vector2, text_width: float) -> Vector2:
	return Vector2(text_center.x - text_width / 2.0 - GAP - SIZE, text_center.y - BASELINE_LIFT)


## Draws the icon left of a centred label and returns how much wider the row became, so a
## cursor can move past it. Draws nothing and returns 0 for an id with no icon.
static func draw_row(
	canvas: CanvasItem, id: StringName, text_center: Vector2, text_width: float, alpha: float
) -> float:
	if not has(id):
		return 0.0
	var at: Vector2 = row_position(text_center, text_width)
	canvas.draw_texture(texture(id), at, Color(1.0, 1.0, 1.0, alpha))
	return GAP + SIZE


## Draws the icon centred on a point (map stops).
static func draw_centered(
	canvas: CanvasItem, id: StringName, center: Vector2, alpha: float
) -> void:
	if has(id):
		var half: Vector2 = Vector2(SIZE, SIZE) / 2.0
		canvas.draw_texture(texture(id), (center - half).floor(), Color(1.0, 1.0, 1.0, alpha))


static func _icons() -> SpriteSet:
	return SpriteLibrary.get_set(&"icons")
