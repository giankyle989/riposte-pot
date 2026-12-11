class_name Act1Palette
extends RefCounted
## The shared act 1 sprite palette (P2.27, ADR 0007). One character per color; "." is
## transparent. Color reservation (PROJECT_CONTEXT): red is only for unparryable tells,
## purple only for grabs, gold only for the kill line; no sprite color comes near them.
## Grab purple has no exact color yet (grabs arrive later), so only its hue band is guarded.

const TELL_RED: Color = Color("ff4d5e")
const KILL_GOLD: Color = Color("f2c14e")
## Ki's own color (P2.32, ADR 0008): the meter, glow and popups are cream, and turn gold only
## once the kill line is reached, so gold always means "a draw kills now".
const KI_CREAM: Color = Color("f0e2c0")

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
	"q": Color("4f8a8b"),  # teal
	"Q": Color("35606a"),  # teal shade (grass tufts)
	"x": Color("6e2b31"),  # deep oxblood (oni skin; dark, so it stays out of the tell red band)
	"X": Color("4a1c24"),  # oxblood shade
	"r": Color("c8743c"),  # rust orange (highlights only next to tells)
	"R": Color("8c623f"),  # muted rust
	"v": Color("cfc8ba"),  # scarf light (Twin Kunoichi; the swap makes it rust)
	# Dusk backdrop (P2.31): blue-indigo, kept away from grab purple; the sun is muted.
	"a": Color("1b1d3a"),  # sky top
	"A": Color("252a4d"),  # sky
	"e": Color("34375c"),  # sky low
	"E": Color("5c5a6e"),  # horizon haze
	"j": Color("7a6468"),  # dusk glow near the sun
	"u": Color("b88a6a"),  # sun (muted orange)
	"U": Color("8e7068"),  # sun halo
	"d": Color("1f2238"),  # far mountains
	"l": Color("2c3150"),  # mountain rim light
	"D": Color("161827"),  # treeline
	"f": Color("2e2a36"),  # road
	"F": Color("3a3542"),  # road edge and ruts
	"z": Color("17121d"),  # foreground earth
	"p": Color("e8c4cc"),  # sakura blossom (pale, low saturation)
	"P": Color("c49aa8"),  # sakura shade
	"i": Color("f2dde0"),  # sakura highlight
	"K": Color("f0e2c0"),  # Ki cream (icons; same as KI_CREAM)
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


static func ki_color(kill_reached: bool) -> Color:
	return KILL_GOLD if kill_reached else KI_CREAM


## A palette swap (P2.30): COLORS with each key in `map` painted as another key's color.
static func swap(map: Dictionary) -> Dictionary:
	var colors: Dictionary = COLORS.duplicate()
	for key: String in map:
		colors[key] = COLORS[map[key]]
	return colors


## WCAG contrast ratio between two colors (1 to 21), for tell readability checks.
static func contrast(a: Color, b: Color) -> float:
	var la: float = _luminance(a)
	var lb: float = _luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


static func _luminance(c: Color) -> float:
	var lin: Color = c.srgb_to_linear()
	return 0.2126 * lin.r + 0.7152 * lin.g + 0.0722 * lin.b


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
