extends GutTest
## Settings reach the game (P2.25): a duel reads effects intensity, reduce flashes and slow
## motion when it starts; sound plays on the SFX bus; the prompt style overrides the device;
## the kill-line vignette follows the comfort settings.

const DUEL_SCENE: PackedScene = preload("res://scenes/duel.tscn")
const RONIN: FoeData = preload("res://data/foes/ronin.tres")

var _saved: Dictionary = {}


func before_each() -> void:
	_saved = {
		"effects_intensity": Meta.effects_intensity,
		"reduce_flashes": Meta.reduce_flashes,
		"slow_motion": Meta.slow_motion,
		"prompt_style": Meta.prompt_style,
	}


func after_each() -> void:
	for key: String in _saved:
		Meta.set(key, _saved[key])


func _duel() -> DuelView:
	var duel: DuelView = DUEL_SCENE.instantiate() as DuelView
	duel.foe = RONIN
	add_child_autofree(duel)
	return duel


func test_a_duel_takes_the_comfort_settings() -> void:
	Meta.effects_intensity = 30
	Meta.reduce_flashes = true
	Meta.slow_motion = false
	var duel: DuelView = _duel()
	assert_almost_eq(duel._fx.intensity, 0.3, 0.0001)
	assert_true(duel._fx.reduce_flashes)
	assert_false(duel._time.slow_motion_enabled)


func test_sound_plays_on_the_sfx_bus() -> void:
	var duel: DuelView = _duel()
	for player: AudioStreamPlayer in duel._sound._players:
		assert_eq(player.bus, &"SFX")
	assert_true(AudioServer.get_bus_index(&"SFX") >= 0, "the bus exists")
	assert_true(AudioServer.get_bus_index(&"Music") >= 0)


func test_prompt_style_overrides_the_device() -> void:
	var style: Dictionary = InputGlyphs.device_for(Meta.PromptStyle.KEYBOARD, true, "Xbox")
	assert_false(style["gamepad"])
	style = InputGlyphs.device_for(Meta.PromptStyle.XBOX, false, "")
	assert_true(style["gamepad"])
	assert_eq(InputGlyphs.label(&"parry", style["gamepad"], style["joy"]), "A")
	style = InputGlyphs.device_for(Meta.PromptStyle.PLAYSTATION, false, "")
	assert_eq(InputGlyphs.label(&"parry", style["gamepad"], style["joy"]), "Cross")
	style = InputGlyphs.device_for(Meta.PromptStyle.AUTO, true, "PS4 Controller")
	assert_true(style["gamepad"])
	assert_eq(style["joy"], "PS4 Controller")


func test_the_vignette_follows_the_comfort_settings() -> void:
	assert_almost_eq(DuelFx.vignette(0.25, 1.0, false), 0.12 + 0.1, 0.0001, "full pulse")
	assert_almost_eq(DuelFx.vignette(0.25, 0.5, false), 0.12 + 0.05, 0.0001, "half intensity")
	assert_almost_eq(DuelFx.vignette(0.25, 1.0, true), 0.12, 0.0001, "reduce flashes: steady")
	assert_almost_eq(DuelFx.vignette(0.75, 1.0, false), 0.12, 0.0001, "the pulse rests")
