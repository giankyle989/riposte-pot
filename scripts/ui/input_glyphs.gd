class_name InputGlyphs
extends RefCounted
## Text button glyphs for prompts (P2.24) until glyph art lands: the action's first binding on
## the last-used device. Keyboard: the key's name. Gamepad: the face button's label for the pad
## family (PlayStation names, else Xbox letters). An unbound action shows its own name.

## Stick motion below this does not count as using the gamepad (drift).
const STICK_DEADZONE: float = 0.5
const XBOX: Array[String] = ["A", "B", "X", "Y"]
const PLAYSTATION: Array[String] = ["Cross", "Circle", "Square", "Triangle"]
const PS_NAMES: Array[String] = ["ps3", "ps4", "ps5", "playstation", "dualshock", "dualsense"]
const OTHER_BUTTONS: Dictionary = {
	JOY_BUTTON_BACK: "Back",
	JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
}


static func label(action: StringName, gamepad: bool, joy_name: String) -> String:
	if not InputMap.has_action(action):
		return String(action)
	for event: InputEvent in InputMap.action_get_events(action):
		if gamepad and event is InputEventJoypadButton:
			return _button((event as InputEventJoypadButton).button_index, joy_name)
		if not gamepad and event is InputEventKey:
			var key: InputEventKey = event as InputEventKey
			var code: Key = (
				key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
			)
			return OS.get_keycode_string(code)
	return String(action)


## The device glyphs show for a prompt style (Meta.PromptStyle): {"gamepad", "joy"}. AUTO
## keeps the last-used device and pad name; the others force keyboard, Xbox or PlayStation.
static func device_for(style: int, gamepad: bool, joy_name: String) -> Dictionary:
	match style:
		Meta.PromptStyle.KEYBOARD:
			return {"gamepad": false, "joy": ""}
		Meta.PromptStyle.XBOX:
			return {"gamepad": true, "joy": "xbox"}
		Meta.PromptStyle.PLAYSTATION:
			return {"gamepad": true, "joy": "playstation"}
	return {"gamepad": gamepad, "joy": joy_name}


## Whether the last-used device is a gamepad after this input event; was_gamepad otherwise.
static func uses_gamepad(event: InputEvent, was_gamepad: bool) -> bool:
	if event is InputEventJoypadButton:
		return true
	if event is InputEventJoypadMotion:
		return was_gamepad or absf((event as InputEventJoypadMotion).axis_value) >= STICK_DEADZONE
	if event is InputEventKey or event is InputEventMouseButton:
		return false
	return was_gamepad


static func _button(index: int, joy_name: String) -> String:
	if index >= 0 and index < XBOX.size():
		var lower: String = joy_name.to_lower()
		for ps: String in PS_NAMES:
			if lower.contains(ps):
				return PLAYSTATION[index]
		return XBOX[index]
	return OTHER_BUTTONS.get(index, "Button %d" % index)
