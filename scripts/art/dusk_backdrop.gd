class_name DuskBackdrop
extends RefCounted
## The act 1 dusk road (P2.31, ADR 0007): banded indigo sky, a muted orange sun half behind the
## mountains, a treeline, the road the fighters stand on, a dark torii and a sakura tree. It is
## baked once into one image that covers the view plus the shake margin. Falling petals are
## placed from the duel clock (ADR 0002) and stay left of the strike lane. Decides nothing.

const VIEW: Vector2i = Vector2i(640, 360)
const MARGIN: int = 24
const ORIGIN: Vector2 = Vector2(-MARGIN, -MARGIN)
## Where tells show (ring, strike path, foe bodies): the backdrop here keeps the red tell at
## MIN_TELL_CONTRAST or more.
const STRIKE_LANE: Rect2i = Rect2i(190, 150, 350, 120)
const MIN_TELL_CONTRAST: float = 3.0

const SUN: Vector2i = Vector2i(320, 0)
const SUN_RADIUS: int = 20
const TORII_FOOT: Vector2i = Vector2i(596, 246)
const TREE_FOOT: Vector2i = Vector2i(61, 252)
const FAR_GROUND_Y: int = 236
const ROAD_TOP: int = 255
const ROAD_BOTTOM: int = 285
const TUFT_WIDTH: int = 6
const TUFT_HEIGHTS: PackedInt32Array = [0, 2, 4, 3, 1, 0]

## Sky bands top to bottom: [palette key, last row], with a dithered row pair between bands.
const SKY_BANDS: Array = [["a", 30], ["A", 70], ["e", 104], ["E", 122], ["j", 160]]
const DITHER_ROWS: int = 6

const PETALS: int = 12
const PETAL_SIZE: Vector2 = Vector2(2.0, 1.0)
const PETAL_TOP: float = 60.0
const PETAL_FALL: float = 240.0

static var _texture: ImageTexture


static func texture() -> ImageTexture:
	if _texture == null:
		_texture = ImageTexture.create_from_image(bake())
	return _texture


## Draws the backdrop and the petals; call first, before the fighters.
static func draw(canvas: CanvasItem, clock: float) -> void:
	canvas.draw_texture(texture(), ORIGIN)
	var color: Color = Act1Palette.COLORS["p"]
	for i: int in PETALS:
		canvas.draw_rect(Rect2(petal(i, clock).floor(), PETAL_SIZE), color)


## Petal i's place at duel time t: it falls from under the canopy, drifting left and swaying,
## and loops. Every petal starts left of the strike lane and only drifts further left.
static func petal(i: int, t: float) -> Vector2:
	var fall_speed: float = 8.0 + (i % 4) * 3.0
	var drift: float = 0.4 + (i % 3) * 0.25
	var fallen: float = fmod(t * fall_speed + i * 29.0, PETAL_FALL)
	var sway: float = 4.0 * sin(t * 1.3 + i)
	var x: float = 20.0 + i * 13.0 - fallen * drift + sway
	return Vector2(x, PETAL_TOP + fallen)


## The mountain ridge's top row at view column x.
static func ridge(x: int) -> int:
	return int(136.0 + 9.0 * sin(x / 37.0) + 5.0 * sin(x / 13.0 + 1.0))


static func treeline(x: int) -> int:
	return int(204.0 + 6.0 * sin(x / 9.0) + 4.0 * sin(x / 23.0 + 2.0))


static func bake() -> Image:
	var size: Vector2i = VIEW + Vector2i(2 * MARGIN, 2 * MARGIN)
	var img: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var c: Dictionary = Act1Palette.COLORS
	for iy: int in size.y:
		var y: int = iy - MARGIN
		for ix: int in size.x:
			var x: int = ix - MARGIN
			img.set_pixel(ix, iy, c[_land_key(x, y)])
	_stamp(img, &"torii", TORII_FOOT)
	_stamp(img, &"sakura_tree", TREE_FOOT)
	return img


## Palette key of the land and sky at view pixel (x, y), back to front.
static func _land_key(x: int, y: int) -> String:
	if y >= ROAD_BOTTOM:
		return "Q" if _tuft(x, y) else "z"
	if y >= ROAD_TOP:
		if y < ROAD_TOP + 2 or (y == ROAD_TOP + 12 and (x / 7) % 3 != 0):
			return "F" if (x + y) % 2 == 0 else "f"
		return "f"
	if y >= FAR_GROUND_Y:
		return "D"
	if y >= treeline(x):
		return "D"
	var top: int = ridge(x)
	if y >= top:
		return "l" if y == top else "d"
	var sun: Vector2i = Vector2i(SUN.x, ridge(SUN.x))
	var d2: int = (x - sun.x) * (x - sun.x) + (y - sun.y) * (y - sun.y)
	if d2 <= SUN_RADIUS * SUN_RADIUS:
		return "u"
	if d2 <= (SUN_RADIUS + 3) * (SUN_RADIUS + 3) and (x + y) % 2 == 0:
		return "U"
	return _sky_key(x, y)


static func _sky_key(x: int, y: int) -> String:
	for i: int in SKY_BANDS.size():
		var band: Array = SKY_BANDS[i]
		var last: int = band[1]
		if y <= last:
			var next_starts: bool = i + 1 < SKY_BANDS.size() and y > last - DITHER_ROWS
			if next_starts and (x + y) % 2 == 0:
				return SKY_BANDS[i + 1][0]
			return band[0]
	return SKY_BANDS[-1][0]


## Sparse grass clumps in the foreground, below the road, at scattered depths.
static func _tuft(x: int, y: int) -> bool:
	var clump: int = x / TUFT_WIDTH
	var hash: int = (clump * 7919) % 23
	if hash >= 7:
		return false
	var base: int = ROAD_BOTTOM + 8 + (hash * 5) % 20
	var blade: int = TUFT_HEIGHTS[x % TUFT_WIDTH]
	return y <= base and y > base - blade


## Blends a one-frame scenery sprite with its feet pixel on view point foot.
static func _stamp(img: Image, id: StringName, foot: Vector2i) -> void:
	var art: SpriteSet = SpriteLibrary.get_set(id)
	var frame: Image = art.texture(&"idle", 0).get_image()
	var at: Vector2i = foot - art.anchor() + Vector2i(MARGIN, MARGIN)
	img.blend_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), at)
