class_name DuelSound
extends Node
## Placeholder duel sounds, synthesized at startup until the Phase 2 audio pass.
## Parries are blade-on-blade blocks: a sharp impact click, an inharmonic steel clang and a
## short body thump. A perfect adds a bright ringing tail. Parry pitch rises through the streak.

const MIX_RATE: int = 22050
const PLAYERS: int = 8
const PITCH_STEP: float = 0.05
const PITCH_MAX: float = 2.0
const SAMPLE_MAX: float = 32767.0
const PEAK: float = 0.9
## Steel partial ratios (inharmonic, like a struck blade).
const CLANG_RATIOS: PackedFloat32Array = [1.0, 2.32, 3.87, 5.41]
const RING_RATIOS: PackedFloat32Array = [1.0, 2.76, 4.2, 5.93]
const CLICK_RATIOS: PackedFloat32Array = [1.0, 1.5, 2.9]

var _block: AudioStreamWAV
var _block_perfect: AudioStreamWAV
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
	_block = _stream(
		[
			_noise(0.03, 120.0, 6000.0, true),
			_metal(0.2, 820.0, CLANG_RATIOS, 22.0),
			_drop(0.08, 180.0, 90.0, 40.0)
		],
		[0.7, 0.55, 0.6],
		0.8
	)
	_block_perfect = _stream(
		[
			_noise(0.03, 120.0, 7000.0, true),
			_metal(0.15, 820.0, CLANG_RATIOS, 25.0),
			_metal(0.55, 1150.0, RING_RATIOS, 6.0),
			_drop(0.08, 200.0, 95.0, 40.0),
		],
		[0.7, 0.35, 0.6, 0.5],
		0.9
	)
	_whiff = _stream([_swish(0.16, 2500.0)], [1.0], 0.35)
	_dodge = _stream([_swish(0.12, 1500.0)], [1.0], 0.25)
	_hit = _stream(
		[_drop(0.22, 140.0, 45.0, 14.0), _noise(0.08, 50.0, 1200.0, false)], [0.8, 0.5], 0.75
	)
	_bust = _stream(
		[
			_drop(0.6, 90.0, 30.0, 6.0),
			_noise(0.6, 6.0, 900.0, false),
			_noise(0.05, 80.0, 6000.0, true)
		],
		[0.8, 0.7, 0.4],
		0.9
	)
	_sheathe = _stream(
		[_metal(0.06, 2400.0, CLICK_RATIOS, 60.0), _noise(0.02, 200.0, 6000.0, true)],
		[0.6, 0.5],
		0.35
	)
	_slash = _stream(
		[
			_swish(0.3, 5000.0),
			_metal(0.6, 1600.0, CLANG_RATIOS, 6.0),
			_drop(0.3, 120.0, 40.0, 10.0)
		],
		[0.6, 0.3, 0.5],
		0.85
	)
	var beat: PackedFloat32Array = _drop(0.12, 70.0, 40.0, 25.0)
	_heart = _stream([beat, _offset(beat, 0.18)], [1.0, 0.7], 0.8)
	for i: int in PLAYERS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		add_child(player)
		_players.append(player)


func parry(perfect: bool, streak: int) -> void:
	var pitch: float = minf(PITCH_MAX, 1.0 + PITCH_STEP * maxi(0, streak - 1))
	_play(_block_perfect if perfect else _block, pitch)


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


# --- Synthesis (mono float buffers at MIX_RATE) ---


## Struck metal: decaying sine partials; higher partials die faster.
func _metal(
	seconds: float, base: float, ratios: PackedFloat32Array, decay: float
) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(seconds)
	for i: int in out.size():
		var t: float = float(i) / MIX_RATE
		var value: float = 0.0
		for k: int in ratios.size():
			value += sin(TAU * base * ratios[k] * t) * exp(-t * decay * (1.0 + 0.5 * k)) / (1.0 + k)
		out[i] = value
	return out


## Decaying noise through a one-pole filter: low-pass, or high-pass for a sharp click.
func _noise(seconds: float, decay: float, cutoff: float, high_pass: bool) -> PackedFloat32Array:
	var out: PackedFloat32Array = _silence(seconds)
	var alpha: float = 1.0 - exp(-TAU * cutoff / MIX_RATE)
	var low: float = 0.0
	for i: int in out.size():
		var raw: float = randf_range(-1.0, 1.0)
		low += alpha * (raw - low)
		var value: float = raw - low if high_pass else low
		out[i] = value * exp(-float(i) / MIX_RATE * decay)
	return out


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


## Filtered noise that swells and fades: a blade cutting air.
func _swish(seconds: float, cutoff: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = _noise(seconds, 0.0, cutoff, false)
	for i: int in out.size():
		out[i] *= pow(sin(PI * float(i) / out.size()), 2.0)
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
