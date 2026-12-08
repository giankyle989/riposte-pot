class_name PixelGrid
extends RefCounted
## Sprite frame format (P2.27, ADR 0007): a frame is an Array of equal-length Strings, one
## character per pixel; each character is a palette key and "." is transparent. Frames are
## baked to RGBA8 images once at load, with no mipmaps, and drawn with nearest filtering.

const TRANSPARENT: String = "."


## Every problem with a frame, as readable lines; empty when the frame is valid.
static func validate(frame: Array, palette: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	if frame.is_empty() or String(frame[0]).is_empty():
		errors.append("empty frame")
		return errors
	var width: int = String(frame[0]).length()
	for y: int in frame.size():
		var row: String = frame[y]
		if row.length() != width:
			errors.append("row %d is %d wide, not %d" % [y, row.length(), width])
			continue
		for x: int in width:
			var key: String = row[x]
			if key != TRANSPARENT and not palette.has(key):
				errors.append("unknown key '%s' at %d,%d" % [key, x, y])
	return errors


## The frame as an RGBA8 image. Call validate first: unknown keys bake as transparent.
static func bake(frame: Array, palette: Dictionary) -> Image:
	var width: int = String(frame[0]).length()
	var img: Image = Image.create_empty(width, frame.size(), false, Image.FORMAT_RGBA8)
	for y: int in frame.size():
		var row: String = frame[y]
		for x: int in mini(width, row.length()):
			var key: String = row[x]
			if palette.has(key):
				img.set_pixel(x, y, palette[key])
	return img


## The frame as opaque white wherever it is not transparent.
static func silhouette(frame: Array) -> ImageTexture:
	var white: Dictionary = {}
	for row: String in frame:
		for key: String in row:
			if key != TRANSPARENT:
				white[key] = Color.WHITE
	return texture(frame, white)


static func texture(frame: Array, palette: Dictionary) -> ImageTexture:
	return ImageTexture.create_from_image(bake(frame, palette))
