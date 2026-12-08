class_name FoeArt
extends RefCounted
## Draws a foe's bodies in the duel (P2.29): the code-made sprite for its art_id, mirrored to
## face the hero, posed by FoePose from core strikes, events and the duel clock, with the
## tell flash as a tinted silhouette. Foes without art keep the placeholder. Decides nothing.

const SCALE: int = 1
## How strongly the tell flash covers the body.
const FLASH_ALPHA: float = 0.85

var _art: SpriteSet
var _pose: FoePose


func _init(art_id: StringName, bodies: int) -> void:
	_art = SpriteLibrary.get_set(art_id) if art_id != &"" else null
	_pose = FoePose.new(bodies)


func has_art() -> bool:
	return _art != null


## Call before the model advances so resolution events can name the striking body.
func watch(strikes: Array[DuelStrike]) -> void:
	_pose.watch(strikes)


func on_event(event: DuelEvent, clock: float) -> void:
	_pose.on_event(event, clock)


## flash.a > 0 tints the body with the tell color (white or the reserved red).
func draw(canvas: CanvasItem, model: DuelModel, body: int, ground: Vector2, flash: Color) -> void:
	var state: StringName = _pose.pose(body, model.clock, model.strikes)
	var index: int = _pose.frame(body, state, _art.frame_count(state), model.clock, model.strikes)
	var rect: Rect2 = _art.draw_rect(ground, SCALE, true)
	canvas.draw_texture_rect(_art.texture(state, index), rect, false)
	if flash.a > 0.0:
		var tint: Color = Color(flash, FLASH_ALPHA)
		canvas.draw_texture_rect(_art.silhouette(state, index), rect, false, tint)
