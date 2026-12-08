extends GutTest
## Ronin tutorial prompts (P2.24, PROJECT_CONTEXT "Ronin teaches by play"): each shows once
## ever, tracked in the seen list (Meta.tutorial_seen), with the current device's button glyph.


func _prompts(seen: Array[String] = []) -> TutorialPrompts:
	return TutorialPrompts.new(seen)


func _event(type: DuelEvent.Type) -> DuelEvent:
	return DuelEvent.new(type)


func test_the_strike_prompt_shows_at_the_start_once() -> void:
	var seen: Array[String] = []
	var tutorial: TutorialPrompts = _prompts(seen)
	assert_eq(tutorial.start(), TutorialPrompts.STRIKE)
	assert_eq(seen, [TutorialPrompts.STRIKE] as Array[String], "marked in the shared list")
	assert_true(tutorial.changed)
	assert_eq(_prompts(seen).start(), "", "never again")


func test_the_first_parry_teaches_the_draw() -> void:
	var tutorial: TutorialPrompts = _prompts()
	assert_eq(
		tutorial.on_event(_event(DuelEvent.Type.PARRY_GOOD), false, false), TutorialPrompts.PARRY
	)
	assert_eq(tutorial.on_event(_event(DuelEvent.Type.PARRY_PERFECT), false, false), "")


func test_a_perfect_parry_also_counts() -> void:
	var tutorial: TutorialPrompts = _prompts()
	assert_eq(
		tutorial.on_event(_event(DuelEvent.Type.PARRY_PERFECT), false, false), TutorialPrompts.PARRY
	)


func test_a_parry_that_reaches_the_kill_line_leaves_the_draw_lesson_to_the_kill_prompt() -> void:
	var seen: Array[String] = []
	var tutorial: TutorialPrompts = _prompts(seen)
	assert_eq(tutorial.on_event(_event(DuelEvent.Type.PARRY_GOOD), true, false), "")
	assert_false(seen.has(TutorialPrompts.PARRY), "still to teach")


func test_the_first_bust_explains_it() -> void:
	var tutorial: TutorialPrompts = _prompts()
	assert_eq(tutorial.on_event(_event(DuelEvent.Type.BUST), false, false), TutorialPrompts.BUST)
	assert_eq(tutorial.on_event(_event(DuelEvent.Type.BUST), false, false), "")


func test_the_first_red_strike_teaches_the_dodge() -> void:
	var tutorial: TutorialPrompts = _prompts()
	var phrase: DuelEvent = _event(DuelEvent.Type.PHRASE_START)
	assert_eq(tutorial.on_event(phrase, false, false), "", "no red strike in this phrase")
	assert_eq(tutorial.on_event(phrase, false, true), TutorialPrompts.DODGE)
	assert_eq(tutorial.on_event(phrase, false, true), "")


func test_the_kill_prompt_is_long_the_first_time_only() -> void:
	var seen: Array[String] = []
	var tutorial: TutorialPrompts = _prompts(seen)
	assert_false(tutorial.first_kill(false))
	assert_true(tutorial.first_kill(true))
	assert_true(seen.has(TutorialPrompts.KILL))
	assert_false(_prompts(seen).first_kill(true))


func test_other_events_teach_nothing() -> void:
	var tutorial: TutorialPrompts = _prompts()
	for type: DuelEvent.Type in [DuelEvent.Type.WHIFF, DuelEvent.Type.HIT, DuelEvent.Type.DODGED]:
		assert_eq(tutorial.on_event(_event(type), false, true), "")
	assert_false(tutorial.changed)


func test_texts_carry_the_glyphs() -> void:
	var glyphs: Dictionary = {&"parry": "Space", &"draw": "E", &"dodge": "Shift"}
	assert_eq(
		TutorialPrompts.text(TutorialPrompts.STRIKE, glyphs),
		"Parry when the flash hits the ring  [Space]"
	)
	assert_eq(
		TutorialPrompts.text(TutorialPrompts.PARRY, glyphs), "Ki banked. Draw to cash out  [E]"
	)
	assert_eq(TutorialPrompts.text(TutorialPrompts.BUST, glyphs), "Hit while holding Ki = BUST")
	assert_eq(TutorialPrompts.text(TutorialPrompts.DODGE, glyphs), "RED = DODGE  [Shift]")
	assert_eq(
		TutorialPrompts.kill_text(true, "E"), "KILL LINE: [E] draws to kill, or ride for more gold"
	)
	assert_eq(TutorialPrompts.kill_text(false, "E"), "KILL: [E] or ride?")


# --- Glyphs ---


func test_keyboard_glyphs_name_the_first_key() -> void:
	assert_eq(InputGlyphs.label(&"parry", false, ""), "Space")
	assert_eq(InputGlyphs.label(&"draw", false, ""), "E")
	assert_eq(InputGlyphs.label(&"dodge", false, ""), "Shift")


func test_gamepad_glyphs_follow_the_pad_family() -> void:
	assert_eq(InputGlyphs.label(&"parry", true, "Xbox Series Controller"), "A")
	assert_eq(InputGlyphs.label(&"dodge", true, "Xbox Series Controller"), "B")
	assert_eq(InputGlyphs.label(&"draw", true, "XInput Gamepad"), "X")
	assert_eq(InputGlyphs.label(&"parry", true, "PS5 Controller"), "Cross")
	assert_eq(InputGlyphs.label(&"dodge", true, "DualSense Wireless Controller"), "Circle")
	assert_eq(InputGlyphs.label(&"draw", true, "PS4 Controller"), "Square")


func test_an_unbound_action_falls_back_to_its_name() -> void:
	assert_eq(InputGlyphs.label(&"no_such_action", false, ""), "no_such_action")
	assert_eq(InputGlyphs.label(&"no_such_action", true, ""), "no_such_action")


func test_device_switches_on_real_input_only() -> void:
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	var pad: InputEventJoypadButton = InputEventJoypadButton.new()
	pad.pressed = true
	var drift: InputEventJoypadMotion = InputEventJoypadMotion.new()
	drift.axis_value = 0.1
	var stick: InputEventJoypadMotion = InputEventJoypadMotion.new()
	stick.axis_value = -0.9
	assert_true(InputGlyphs.uses_gamepad(pad, false))
	assert_false(InputGlyphs.uses_gamepad(key, true))
	assert_true(InputGlyphs.uses_gamepad(drift, true), "drift keeps the device")
	assert_false(InputGlyphs.uses_gamepad(drift, false))
	assert_true(InputGlyphs.uses_gamepad(stick, false))
