class_name HeroArt
extends RefCounted
## Draws the hero sprite in the duel (P2.28): the pose follows core events and the duel clock
## (HeroPose); feet on the ground point, facing right, faded while evasive. Decides nothing.

const SCALE: int = 1
const EVASIVE_ALPHA: float = 0.7

var _art: SpriteSet = SpriteSet.new(HeroSprite.STATES, Act1Palette.COLORS)
var _pose: HeroPose = HeroPose.new()


func on_event(type: DuelEvent.Type, clock: float) -> void:
	_pose.on_event(type, clock)


func draw(canvas: CanvasItem, model: DuelModel, ground: Vector2) -> void:
	var drawing: bool = model.state == DuelModel.State.DRAWING
	var state: StringName = _pose.pose(model.clock, drawing, model.is_evasive())
	var index: int = _pose.frame(state, _art.frame_count(state), model.clock, model.draw_elapsed())
	var tint: Color = Color(1.0, 1.0, 1.0, EVASIVE_ALPHA if model.is_evasive() else 1.0)
	var rect: Rect2 = _art.draw_rect(ground, SCALE, false)
	canvas.draw_texture_rect(_art.texture(state, index), rect, false, tint)
