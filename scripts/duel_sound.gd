class_name DuelSound
extends Node
## Placeholder duel sounds, synthesized at startup until the Phase 2 audio pass.
## Parry pitch rises through the streak. Plays from a small pool of players.

enum Wave { SINE, TRIANGLE, SAW, SQUARE, NOISE }

const MIX_RATE: int = 22050
const PLAYERS: int = 8
const PITCH_STEP: float = 0.07
const PITCH_MAX: float = 2.5
const SAMPLE_MAX: float = 32767.0

var _clash: AudioStreamWAV
var _ring: AudioStreamWAV
var _whiff: AudioStreamWAV
var _hit: AudioStreamWAV
var _bust: AudioStreamWAV
var _sheathe: AudioStreamWAV
var _slash: AudioStreamWAV
var _heart: AudioStreamWAV
var _dodge: AudioStreamWAV
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	_clash = _tone(440.0, 0.16, Wave.TRIANGLE, 0.5)
	_ring = _mix(_tone(660.0, 0.3, Wave.SINE, 0.5), _tone(1320.0, 0.2, Wave.SINE, 0.2))
	_whiff = _tone(180.0, 0.12, Wave.SAW, 0.2)
	_hit = _tone(140.0, 0.2, Wave.NOISE, 0.5)
	_bust = _mix(_tone(0.0, 0.5, Wave.NOISE, 0.7), _tone(70.0, 0.5, Wave.SAW, 0.4))
	_sheathe = _tone(900.0, 0.05, Wave.SQUARE, 0.25)
	_slash = _mix(_tone(0.0, 0.35, Wave.NOISE, 0.6), _tone(110.0, 0.4, Wave.SAW, 0.4))
	_heart = _tone(55.0, 0.14, Wave.SINE, 0.8)
	_dodge = _tone(300.0, 0.08, Wave.SINE, 0.2)
	for i: int in PLAYERS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func parry(perfect: bool, streak: int) -> void:
	var pitch: float = minf(PITCH_MAX, 1.0 + PITCH_STEP * maxi(0, streak - 1))
	_play(_ring if perfect else _clash, pitch)


func whiff() -> void:
	_play(_whiff)


func hit() -> void:
	_play(_hit)


func bust() -> void:
	_play(_bust)


func sheathe() -> void:
	_play(_sheathe)


func slash() -> void:
	_play(_slash)


func heartbeat() -> void:
	_play(_heart)


func dodge() -> void:
	_play(_dodge)


func _play(stream: AudioStreamWAV, pitch: float = 1.0) -> void:
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = pitch
	player.play()


## One decaying tone. Frequency is ignored for noise.
func _tone(freq: float, seconds: float, wave: Wave, volume: float) -> AudioStreamWAV:
	var count: int = int(seconds * MIX_RATE)
	var data: PackedByteArray = PackedByteArray()
	data.resize(count * 2)
	for i: int in count:
		var t: float = float(i) / MIX_RATE
		var phase: float = fmod(t * freq, 1.0)
		var value: float = 0.0
		match wave:
			Wave.SINE:
				value = sin(phase * TAU)
			Wave.TRIANGLE:
				value = 4.0 * absf(phase - 0.5) - 1.0
			Wave.SAW:
				value = 2.0 * phase - 1.0
			Wave.SQUARE:
				value = 1.0 if phase < 0.5 else -1.0
			Wave.NOISE:
				value = randf_range(-1.0, 1.0)
		var envelope: float = pow(1.0 - float(i) / count, 2.0)
		data.encode_s16(i * 2, int(clampf(value * envelope * volume, -1.0, 1.0) * SAMPLE_MAX))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream


## Sums two tones into one stream (length of the longer one).
func _mix(a: AudioStreamWAV, b: AudioStreamWAV) -> AudioStreamWAV:
	var long: PackedByteArray = a.data if a.data.size() >= b.data.size() else b.data
	var short: PackedByteArray = b.data if a.data.size() >= b.data.size() else a.data
	var out: PackedByteArray = long.duplicate()
	for i: int in range(0, short.size(), 2):
		var sum: int = long.decode_s16(i) + short.decode_s16(i)
		out.encode_s16(i, clampi(sum, -int(SAMPLE_MAX), int(SAMPLE_MAX)))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = out
	return stream
