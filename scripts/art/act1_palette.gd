class_name Act1Palette
extends RefCounted
## The shared act 1 sprite palette (P2.27, ADR 0007). One character per color; "." is
## transparent. Color reservation (PROJECT_CONTEXT): red is only for unparryable tells,
## purple only for grabs, gold only for the kill line; no sprite color comes near them.
## Grab purple has no exact color yet (grabs arrive later), so only its hue band is guarded.

const TELL_RED: Color = Color("ff4d5e")
const KILL_GOLD: Color = Color("f2c14e")

const COLORS: Dictionary = {
	"o": Color("1a1020"),  # outline
	"k": Color("2b2233"),  # ink, rope, hair
	"w": Color("e8e2d4"),  # white cloth
	"g": Color("8a8296"),  # grey
	"G": Color("5a5266"),  # grey shade
	"s": Color("e0b48a"),  # skin
	"S": Color("b8875f"),  # skin shade
	"b": Color("3d5a80"),  # blue cloth
	"B": Color("2a3f5c"),  # blue shade
	"c": Color("98c1d9"),  # blue light
	"y": Color("a87b4f"),  # wood
	"Y": Color("7a5536"),  # wood shade
	"h": Color("c9a66b"),  # straw
	"H": Color("9c7a45"),  # straw shade
	"m": Color("b8c4cc"),  # steel
	"M": Color("7d8a94"),  # steel shade
	"n": Color("6b4a3a"),  # earth
	"N": Color("4a3128"),  # earth shade
	"q": Color("4f8a8b"),  # teal (Oni skin, not red)
	"Q": Color("35606a"),  # teal shade
	"r": Color("c8743c"),  # rust orange (highlights only next to tells)
	"R": Color("8c623f"),  # muted rust (Akaoni skin, kept far from tell red)
	"v": Color("cfc8ba"),  # scarf light (Twin Kunoichi; the swap makes it rust)
}

## Hue bands (degrees) with saturation and value floors that count as reserved.
const RED_HUE_LOW: float = 15.0
const RED_HUE_HIGH: float = 340.0
const RED_FLOOR: float = 0.45
const PURPLE_HUE: Vector2 = Vector2(255.0, 300.0)
const PURPLE_FLOOR: float = 0.35
const GOLD_HUE: Vector2 = Vector2(38.0, 55.0)
const GOLD_SATURATION: float = 0.55
const GOLD_VALUE: float = 0.8


## A palette swap (P2.30): COLORS with each key in `map` painted as another key's color.
static func swap(map: Dictionary) -> Dictionary:
	var colors: Dictionary = COLORS.duplicate()
	for key: String in map:
		colors[key] = COLORS[map[key]]
	return colors


## Why a color is reserved for a tell or the kill line, or "" when it is free to use.
static func reserved_reason(c: Color) -> String:
	if c.is_equal_approx(TELL_RED):
		return "tell red"
	if c.is_equal_approx(KILL_GOLD):
		return "kill gold"
	var hue: float = c.h * 360.0
	if (hue < RED_HUE_LOW or hue > RED_HUE_HIGH) and c.s > RED_FLOOR and c.v > RED_FLOOR:
		return "red band"
	if hue >= PURPLE_HUE.x and hue <= PURPLE_HUE.y and c.s > PURPLE_FLOOR and c.v > PURPLE_FLOOR:
		return "purple band"
	if hue >= GOLD_HUE.x and hue <= GOLD_HUE.y and c.s > GOLD_SATURATION and c.v > GOLD_VALUE:
		return "gold band"
	return ""
