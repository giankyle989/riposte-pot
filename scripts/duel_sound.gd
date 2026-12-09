class_name DuelSound
extends Node
## Duel sounds, including one cue per tell (P2.32). Sword steel is recorded (DRAGON-STUDIO on
## Pixabay, trimmed to the attack; see THIRD_PARTY_NOTICES.md). Dodge, heartbeat and the tell
## cues are still synthesized placeholders.
## Parry pitch rises through the streak.

const MIX_RATE: int = 44100
const PLAYERS: int = 8
const PITCH_STEP: float = 0.05
const PITCH_MAX: float = 2.0
const SAMPLE_MAX: float = 32767.0
const PEAK: float = 0.9
const WHIFF_DB: float = -6.0

var _block: AudioStream = preload("res://audio/sfx/sword_block.wav")
var _block_perfect: AudioStream = preload("res://audio/sfx/sword_perfect.wav")
var _whiff: AudioStream = preload("res://audio/sfx/sword_whiff.wav")
var _hit: AudioStream = preload("res://audio/sfx/sword_hit.wav")
var _bust: AudioStream = preload("res://audio/sfx/sword_break.wav")
var _sheathe: AudioStream = preload("res://audio/sfx/sword_unsheathe.wav")
var _slash: AudioStream = preload("res://audio/sfx/sword_slash.wav")
var _heart: AudioStream
var _dodge: AudioStream
var _tell_normal: AudioStream
var _tell_red: AudioStream
var _players: Array[AudioStreamPlayer] = []
var _next_player: int = 0


func _ready() -> void:
	_dodge = _stream([_band_noise(0.12, 300.0, 900.0, 1.2, 0.04, 30.0)], [1.0], 0.25)
	# Tell cues (P2.32, placeholders until the P2.34 audio pass). Normal: a short dry steel
	# "shing" (the bright ring belongs to the perfect parry). Red: a mid-low gong, short enough
	# not to run into the next tell or mask the heartbeat.
	var shing: PackedFloat32Array = _band_noise(0.2, 6000.0, 3500.0, 4.0, 0.005, 22.0)
	_tell_normal = _stream([shing, _drop(0.18, 2600.0, 2500.0, 30.0)], [1.0, 0.25], 0.5)
	_tell_red = _stream(
		[
			_drop(0.55, 170.0, 158.0, 7.0),
			_drop(0.55, 372.0, 360.0, 9.0),
			_drop(0.4, 610.0, 600.0, 14.0)
		],
		[1.0, 0.5, 0.25],
		0.7
	)
	var beat: PackedFloat32Array = _drop(0.12, 70.0, 40.0, 25.0)
	_heart = _stream([beat, _offset(beat, 0.18)], [1.0, 0.7], 0.8)
	for i: int in PLAYERS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.bus = &"SFX"
		add_child(player)
		_players.append(player)


func parry(perfect: bool, streak: int) -> void:
	var pitch: float = minf(PITCH_MAX, 1.0 + PITCH_STEP * maxi(0, streak - 1))
	_play(_block_perfect if perfect else _block, pitch)


func whiff() -> void:
	_play(_whiff, 1.0, WHIFF_DB)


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


## A tell began: normal or red (dodge) strike.
func tell(red: bool) -> void:
	_play(_tell_red if red else _tell_normal)


func dodge() -> void:
	_play(_dodge)


func _play(stream: AudioStream, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	var player: AudioStreamPlayer = _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.play()


# --- Synthesis (mono float buffers at MIX_RATE) ---


## Sine whose pitch falls from start to end: thuds, booms and heartbeats.
func _drop(seconds: float, start: float, end: float, decay: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(seconds)
	var phase: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		var freq: float = lerpf(start, end, t / seconds)
		phase += freq / MIX_RATE
		out[i] = sin(TAU * phase) * exp(-t * decay)
	return out


## Noise through a band-pass whose center glides from f_from to f_to (exponentially):
## swishes, whooshes and edge scrapes. Linear attack, then exponential decay.
func _band_noise(
	seconds: float, f_from: float, f_to: float, q: float, attack: float, decay: float
) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(seconds)
	var low: float = 0.0
	var band: float = 0.0
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		var center: float = f_from * pow(f_to / f_from, t / seconds)
		var f: float = 2.0 * sin(PI * center / MIX_RATE)
		var high: float = randf_range(-1.0, 1.0) - low - band / q
		band += f * high
		low += f * band
		var envelope: float = t / attack if t < attack else exp(-(t - attack) * decay)
		out[i] = band * envelope
	return out


func _offset(buffer: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(seconds)
	out.append_array(buffer)
	return out


func _silence(seconds: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(int(seconds * MIX_RATE))
	return out


## Mixes buffers with gains, normalizes to `peak` x PEAK, and packs 16-bit mono.
func _stream(buffers: Array, gains: Array, peak: float) -> AudioStreamWAV:
	var length: int = 0
	for b: PackedFloat32Array in buffers:
		length = maxi(length, b.size())
	var mix: PackedFloat32Array = PackedFloat32Array()
	mix.resize(length)
	for j: int in buffers.size():
		var b: PackedFloat32Array = buffers[j]
		var gain: float = gains[j]
		for i: int in b.size():
			mix[i] += b[i] * gain
	var loudest: float = 0.0
	for v: float in mix:
		loudest = maxf(loudest, absf(v))
	var scale: float = peak * PEAK / maxf(loudest, 0.0001)
	var data: PackedByteArray = PackedByteArray()
	data.resize(length * 2)
	for i: int in length:
		data.encode_s16(i * 2, int(clampf(mix[i] * scale, -1.0, 1.0) * SAMPLE_MAX))
	var stream: AudioStreamWAV = AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
