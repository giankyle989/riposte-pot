extends Node2D
## Sprite preview (P2.27): draws every library set at integer scale, each state side by side,
## facing right and mirrored, over a ground line, plus the act 1 palette swatches.
## Run: Godot --path . res://scenes/sprite_preview.tscn. It keeps its own clock: preview only.

const SCALE: int = 3
const FPS: float = 4.0
const GROUND_Y: float = 250.0
const MARGIN: float = 24.0
const GAP: float = 12.0
const SWATCH: float = 14.0
const LABEL_DY: float = 14.0
const LABEL_SIZE: int = 10
const BACK: Color = Color("2a1b47")
const LINE: Color = Color("6b5f86")
const TEXT: Color = Color("e8e2d4")

var _sets: Dictionary = SpriteLibrary.all()
var _t: float = 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for name: StringName in _sets:
		var errors: PackedStringArray = (_sets[name] as SpriteSet).errors()
		for line: String in errors:
			push_warning("%s: %s" % [name, line])


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().quit()


func _draw() -> void:
	var view: Vector2 = get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, view), BACK)
	draw_line(Vector2(0.0, GROUND_Y), Vector2(view.x, GROUND_Y), LINE)
	var font: Font = ThemeDB.fallback_font
	var x: float = MARGIN
	for name: StringName in _sets:
		var sprite_set: SpriteSet = _sets[name]
		var start: float = x
		var step: float = sprite_set.frame_size().x * SCALE + GAP
		for state: StringName in sprite_set.states():
			for mirrored: bool in [false, true]:
				var ground: Vector2 = Vector2(x + sprite_set.anchor().x * SCALE, GROUND_Y)
				var frame: int = SpriteClock.loop_frame(sprite_set.frame_count(state), FPS, _t)
				var tex: ImageTexture = sprite_set.texture(state, frame)
				if tex != null:
					draw_texture_rect(tex, sprite_set.draw_rect(ground, SCALE, mirrored), false)
				x += step
			var label: Vector2 = Vector2(x - 2.0 * step, GROUND_Y + LABEL_DY)
			draw_string(font, label, String(state), 0, -1.0, LABEL_SIZE, TEXT)
		draw_string(
			font, Vector2(start, GROUND_Y + 2.0 * LABEL_DY), String(name), 0, -1.0, LABEL_SIZE, TEXT
		)
	_draw_swatches(font)


func _draw_swatches(font: Font) -> void:
	var x: float = MARGIN
	for key: String in Act1Palette.COLORS:
		draw_rect(Rect2(x, MARGIN, SWATCH, SWATCH), Act1Palette.COLORS[key])
		draw_string(font, Vector2(x + 3.0, MARGIN + SWATCH + 12.0), key, 0, -1.0, 12, TEXT)
		x += SWATCH + 6.0
