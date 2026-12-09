class_name DuelMusic
extends Node
## Duel music (P2.34): a calm shamisen loop and an intense taiko loop play in sync on the Music
## bus. The mix follows the pot: an empty pot is all calm, the kill line all taiko, with an
## equal-power crossfade so the sum stays level. Regular foes get Fight Action; elites and
## bosses get No Defeat. Tracks are Pixabay (see THIRD_PARTY_NOTICES.md). View only: it reads
## the model and decides nothing.

const SILENT_BLADE: String = "res://audio/music/silent_blade.mp3"
const FIGHT_ACTION: String = "res://audio/music/fight_action.mp3"
const NO_DEFEAT: String = "res://audio/music/no_defeat.mp3"
## Mix level under the sound effects, which carry the duel's information.
const BASE_DB: float = -8.0
## Extra drop while the pause menu is open.
const PAUSE_DB: float = -10.0
## Intensity per second: a quick swell as Ki builds, a faster drop when it is spent or busts.
const RISE_RATE: float = 2.0
const FALL_RATE: float = 3.0
## Seconds to fade out once the duel is won or lost.
const END_FADE: float = 1.5

var _calm: AudioStreamPlayer
var _intense: AudioStreamPlayer
var _mix: float = 0.0
var _level: float = 1.0


## 0 with an empty pot, 1 at or past the kill line.
static func intensity(draw_damage: float, target_hp: float) -> float:
	if target_hp <= 0.0:
		return 1.0
	return clampf(draw_damage / target_hp, 0.0, 1.0)


static func calm_gain(mix: float) -> float:
	return cos(mix * PI / 2.0)


static func intense_gain(mix: float) -> float:
	return sin(mix * PI / 2.0)


static func intense_track(foe: FoeData) -> String:
	return FIGHT_ACTION if foe.rank == FoeData.Rank.REGULAR else NO_DEFEAT


## Moves current toward target at RISE_RATE or FALL_RATE per second, without overshoot.
static func approach(current: float, target: float, delta: float) -> float:
	var rate: float = RISE_RATE if target > current else FALL_RATE
	return move_toward(current, target, rate * delta)


## Starts both loops from the top; a restarted duel replaces the old players.
func start(foe: FoeData) -> void:
	for child: Node in get_children():
		child.queue_free()
	_mix = 0.0
	_level = 1.0
	_calm = _player(SILENT_BLADE)
	_intense = _player(intense_track(foe))
	_apply(false)
	_calm.play()
	_intense.play()


## Called every frame with the model's state; delta is real time, not the duel clock.
func tick(model: DuelModel, paused: bool, delta: float) -> void:
	if _calm == null:
		return
	var ended: bool = model.state == DuelModel.State.WON or model.state == DuelModel.State.LOST
	if ended:
		_level = move_toward(_level, 0.0, delta / END_FADE)
	else:
		_mix = approach(_mix, intensity(model.draw_damage(), model.target_hp()), delta)
	_apply(paused)


func _apply(paused: bool) -> void:
	var offset: float = BASE_DB + (PAUSE_DB if paused else 0.0)
	_calm.volume_db = offset + linear_to_db(maxf(calm_gain(_mix) * _level, 0.0001))
	_intense.volume_db = offset + linear_to_db(maxf(intense_gain(_mix) * _level, 0.0001))


func _player(path: String) -> AudioStreamPlayer:
	var stream: AudioStreamMP3 = load(path) as AudioStreamMP3
	stream.loop = true
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"Music"
	add_child(player)
	return player
