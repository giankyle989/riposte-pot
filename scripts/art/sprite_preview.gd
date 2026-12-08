extends Node2D
## Sprite preview (P2.27): one row per library set at integer scale, each state side by side
## on a ground line, facing right then mirrored every few seconds, plus the palette swatches.
## Run: Godot --path . res://scenes/sprite_preview.tscn. It keeps its own clock: preview only.

const SCALE: int = 2
## Sets this tall or taller are already full size and draw at 1x.
const FULL_SIZE: int = 60
const FPS: float = 4.0
const FLIP_SECONDS: float = 2.0
const FIRST_GROUND_Y: float = 170.0
const ROW_GAP: float = 30.0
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
	var font: Font = ThemeDB.fallback_font
	var mirrored: bool = int(_t / FLIP_SECONDS) % 2 == 1
	var ground_y: float = FIRST_GROUND_Y
	for name: StringName in _sets:
		var sprite_set: SpriteSet = _sets[name]
		draw_line(Vector2(0.0, ground_y), Vector2(view.x, ground_y), LINE)
		var x: float = MARGIN
		var k: int = 1 if sprite_set.frame_size().y >= FULL_SIZE else SCALE
		var step: float = sprite_set.frame_size().x * k + GAP
		for state: StringName in sprite_set.states():
			var ground: Vector2 = Vector2(x + sprite_set.anchor().x * k, ground_y)
			var frame: int = SpriteClock.loop_frame(sprite_set.frame_count(state), FPS, _t)
			var tex: ImageTexture = sprite_set.texture(state, frame)
			if tex != null:
				draw_texture_rect(tex, sprite_set.draw_rect(ground, k, mirrored), false)
			var label: Vector2 = Vector2(x, ground_y + LABEL_DY)
			draw_string(font, label, String(state), 0, -1.0, LABEL_SIZE, TEXT)
			x += step
		var title: Vector2 = Vector2(x, ground_y - LABEL_DY)
		draw_string(font, title, String(name), 0, -1.0, LABEL_SIZE, TEXT)
		ground_y += sprite_set.frame_size().y * k + ROW_GAP
	_draw_swatches(font)


func _draw_swatches(font: Font) -> void:
	var x: float = MARGIN
	for key: String in Act1Palette.COLORS:
		draw_rect(Rect2(x, MARGIN, SWATCH, SWATCH), Act1Palette.COLORS[key])
		draw_string(font, Vector2(x + 3.0, MARGIN + SWATCH + 12.0), key, 0, -1.0, 12, TEXT)
		x += SWATCH + 6.0
