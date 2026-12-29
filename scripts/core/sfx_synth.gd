class_name SfxSynth
extends Node

## 运行时程序合成短 PCM 音效（AudioStreamWAV）。
## 零外部素材依赖，同时完美兼容 Godot 4.8 HTML5 / Web 导出。

const SAMPLE_RATE := 22050

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player_idx := 0
const POOL_SIZE := 8


func _ready() -> void:
	for i in range(POOL_SIZE):
		var player := AudioStreamPlayer.new()
		player.volume_db = -8.0
		add_child(player)
		_players.append(player)
	_build_all_sounds()


func play(sound_id: String, pitch_jitter: float = 0.06, volume_db: float = -8.0) -> void:
	if not _streams.has(sound_id) or _players.is_empty():
		return
	var player: AudioStreamPlayer = _players[_next_player_idx]
	_next_player_idx = (_next_player_idx + 1) % _players.size()
	player.stream = _streams[sound_id]
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.volume_db = volume_db
	player.play()


func _build_all_sounds() -> void:
	_streams["spring"] = _make_sweep(210.0, 690.0, 0.22, 0.45, "sine")
	_streams["jetpack"] = _make_noise_burst(0.32, 0.30, 0.65)
	_streams["freeze"] = _make_chord([880.0, 1320.0, 1760.0], 0.28, 0.28)
	_streams["dash"] = _make_noise_burst(0.11, 0.28, 0.35)
	_streams["hit"] = _make_sweep(190.0, 52.0, 0.24, 0.55, "square")
	_streams["pickup"] = _make_sweep(520.0, 980.0, 0.14, 0.35, "triangle")
	_streams["unlock"] = _make_chord([440.0, 554.37, 659.25], 0.26, 0.30)
	_streams["door"] = _make_sweep(150.0, 420.0, 0.24, 0.40, "triangle")
	_streams["telegraph"] = _make_sweep(620.0, 310.0, 0.20, 0.24, "saw")
	_streams["gameover"] = _make_sweep(340.0, 72.0, 0.55, 0.45, "saw")
	_streams["sniper"] = _make_sweep(280.0, 38.0, 0.36, 0.72, "saw")
	_streams["pan"] = _make_chord([740.0, 1490.0, 2120.0], 0.16, 0.42)
	_streams["wall_slam"] = _make_noise_burst(0.24, 0.62, 0.48)
	_streams["tank"] = _make_chord([330.0, 440.0, 659.25, 880.0], 0.38, 0.42)
	_streams["ghost_kill"] = _make_sweep(580.0, 120.0, 0.26, 0.52, "square")
	_streams["switch"] = _make_sweep(420.0, 660.0, 0.06, 0.18, "triangle")
	_streams["blink"] = _make_sweep(980.0, 320.0, 0.14, 0.28, "sine")
	_streams["split"] = _make_sweep(300.0, 740.0, 0.11, 0.28, "triangle")
	_streams["victory"] = _make_chord([523.25, 659.25, 783.99, 1046.5], 0.60, 0.36)
	_streams["boom"] = _make_noise_burst(0.32, 0.66, 0.42)
	_streams["flush"] = _make_sweep(460.0, 95.0, 0.55, 0.46, "saw")
	_streams["quack"] = _make_sweep(560.0, 310.0, 0.14, 0.42, "square")
	_streams["click"] = _make_sweep(1150.0, 380.0, 0.045, 0.28, "triangle")
	_streams["chime"] = _make_chord([523.25, 1046.5, 1567.98], 0.42, 0.24)


func _make_sweep(start_hz: float, end_hz: float, duration: float, amp: float, wave: String) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var freq := lerpf(start_hz, end_hz, t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var env := (1.0 - t) * minf(t * 24.0, 1.0)
		var s := _sample_wave(phase, wave) * env * amp
		_write_i16(data, i, s)
	return _wrap_wav(data)


func _make_noise_burst(duration: float, amp: float, smooth: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var prev := 0.0
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var raw := randf_range(-1.0, 1.0)
		prev = lerpf(raw, prev, smooth)
		var env := (1.0 - t) * minf(t * 18.0, 1.0)
		_write_i16(data, i, prev * env * amp)
	return _wrap_wav(data)


func _make_chord(freqs: Array, duration: float, amp: float) -> AudioStreamWAV:
	var count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	var inv_n := 1.0 / float(max(freqs.size(), 1))
	for i in range(count):
		var t := float(i) / float(max(count - 1, 1))
		var env := (1.0 - t) * minf(t * 28.0, 1.0)
		var acc := 0.0
		for f in freqs:
			acc += sin(TAU * float(f) * float(i) / float(SAMPLE_RATE))
		_write_i16(data, i, acc * inv_n * env * amp)
	return _wrap_wav(data)


func _sample_wave(phase: float, wave: String) -> float:
	match wave:
		"square":
			return 1.0 if sin(phase) >= 0.0 else -1.0
		"triangle":
			return asin(sin(phase)) * (2.0 / PI)
		"saw":
			var frac := fposmod(phase / TAU, 1.0)
			return frac * 2.0 - 1.0
		_:
			return sin(phase)


func _write_i16(data: PackedByteArray, index: int, sample: float) -> void:
	var clamped := clampf(sample, -1.0, 1.0)
	var val := int(round(clamped * 32767.0))
	var byte_idx := index * 2
	data[byte_idx] = val & 0xFF
	data[byte_idx + 1] = (val >> 8) & 0xFF


func _wrap_wav(data: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.stereo = false
	wav.data = data
	return wav
