class_name SpriteSet
extends RefCounted
## One character's frames (P2.27, ADR 0007): state name -> Array of frames, baked once with
## one palette (a palette swap is the same states with another palette). Conventions:
## - every frame shares one canvas, and its width is odd;
## - the feet pixel is the bottom row's centre column (anchor), placed on the ground point;
## - art faces right; draw_rect mirrors it for foes, so asymmetric details flip too.

var _states: Dictionary = {}
var _textures: Dictionary = {}
var _silhouettes: Dictionary = {}
var _errors: PackedStringArray = []
var _size: Vector2i = Vector2i.ZERO


func _init(states: Dictionary, palette: Dictionary) -> void:
	_states = states
	for state: String in states:
		var baked: Array[ImageTexture] = []
		var flat: Array[ImageTexture] = []
		var frames: Array = states[state]
		for i: int in frames.size():
			var frame: Array = frames[i]
			var problems: PackedStringArray = PixelGrid.validate(frame, palette)
			for problem: String in problems:
				_errors.append("%s[%d]: %s" % [state, i, problem])
			if not problems.is_empty():
				baked.append(null)
				flat.append(null)
				continue
			var frame_size: Vector2i = Vector2i(String(frame[0]).length(), frame.size())
			if _size == Vector2i.ZERO:
				_size = frame_size
			elif frame_size != _size:
				_errors.append("%s[%d]: size %s, not %s" % [state, i, frame_size, _size])
			baked.append(PixelGrid.texture(frame, palette))
			flat.append(PixelGrid.silhouette(frame))
		_textures[StringName(state)] = baked
		_silhouettes[StringName(state)] = flat
	if _size.x > 0 and _size.x % 2 == 0:
		_errors.append("width %d is even; the feet column needs an odd width" % _size.x)


func errors() -> PackedStringArray:
	return _errors


func states() -> Array:
	return _textures.keys()


func frame_count(state: StringName) -> int:
	if not _textures.has(state):
		return 0
	return (_textures[state] as Array).size()


func texture(state: StringName, index: int) -> ImageTexture:
	if index < 0 or index >= frame_count(state):
		return null
	return _textures[state][index]


## The frame as opaque white where the sprite has pixels, for tinted tell flashes.
func silhouette(state: StringName, index: int) -> ImageTexture:
	if index < 0 or index >= frame_count(state):
		return null
	return _silhouettes[state][index]


func frame_size() -> Vector2i:
	return _size


## The feet pixel: bottom row, centre column.
func anchor() -> Vector2i:
	return Vector2i(_size.x / 2, _size.y - 1)


## Where to draw at integer scale so the feet pixel's bottom-left corner is the ground
## point. A mirrored rect has the same position and a negative width: draw_texture_rect
## draws it flipped over the same pixels, so the odd-width centre column stays put.
func draw_rect(ground: Vector2, scale: int, mirrored: bool) -> Rect2:
	var pos: Vector2 = (ground - Vector2(anchor().x * scale, _size.y * scale)).floor()
	var full: Vector2 = Vector2(_size * scale)
	if mirrored:
		return Rect2(pos, Vector2(-full.x, full.y))
	return Rect2(pos, full)
