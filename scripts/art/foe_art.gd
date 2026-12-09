class_name FoeArt
extends RefCounted
## Draws a foe's bodies in the duel (P2.29): the code-made sprite for its art_id, mirrored to
## face the hero, posed by FoePose from core strikes, events and the duel clock, with the
## tell flash as a tinted silhouette. Foes without art keep the placeholder. Decides nothing.

const SCALE: int = 1
## How strongly the tell flash covers the body.
const FLASH_ALPHA: float = 0.85
## The red tell's "!" sits this high over the ground at least, and clears taller sprites.
const MARK_MIN_HEIGHT: float = 110.0
const MARK_CLEARANCE: float = 14.0

## One set per body (the second twin is a palette swap); empty when the foe has no art.
var _arts: Array[SpriteSet] = []
var _pose: FoePose


func _init(art_id: StringName, bodies: int) -> void:
	if art_id != &"" and SpriteLibrary.get_set(art_id) != null:
		for i: int in bodies:
			_arts.append(SpriteLibrary.body_set(art_id, i))
	_pose = FoePose.new(bodies)


func has_art() -> bool:
	return not _arts.is_empty()


## How far above the ground the red tell's "!" mark goes, so it never covers the head.
func mark_height() -> float:
	if _arts.is_empty():
		return MARK_MIN_HEIGHT
	return maxf(MARK_MIN_HEIGHT, _arts[0].frame_size().y * SCALE + MARK_CLEARANCE)


## Call before the model advances so resolution events can name the striking body.
func watch(strikes: Array[DuelStrike]) -> void:
	_pose.watch(strikes)


func on_event(event: DuelEvent, clock: float) -> void:
	_pose.on_event(event, clock)


## flash.a > 0 tints the body with the tell color (white or the reserved red).
func draw(canvas: CanvasItem, model: DuelModel, body: int, ground: Vector2, flash: Color) -> void:
	var art: SpriteSet = _arts[body]
	var state: StringName = _pose.pose(body, model.clock, model.strikes)
	if art.frame_count(state) == 0:
		state = &"hit"
	var index: int = _pose.frame(body, state, art.frame_count(state), model.clock, model.strikes)
	var rect: Rect2 = art.draw_rect(ground, SCALE, true)
	canvas.draw_texture_rect(art.texture(state, index), rect, false)
	if flash.a > 0.0:
		var tint: Color = Color(flash, FLASH_ALPHA)
		canvas.draw_texture_rect(art.silhouette(state, index), rect, false, tint)
