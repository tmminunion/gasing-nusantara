extends Node

# BgmManager.gd — Loop BGM prosedural hangat bergaya Pentatonis Slendro Nusantara (marimba/saron + kenong lembut).

const MIX_RATE := 22050

var _player: AudioStreamPlayer
var _stream: AudioStreamWAV


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.volume_db = -14.5
	add_child(_player)
	_stream = _build_slendro_loop()
	_player.stream = _stream
	apply_enabled()


func apply_enabled() -> void:
	if SaveData.bgm_enabled:
		if not _player.playing:
			_player.play()
	else:
		if _player.playing:
			_player.stop()


func _build_slendro_loop() -> AudioStreamWAV:
	# 16-beat calm Nusantara Slendro melody (C4, D4, E4, G4, A4, C5, D5, E5)
	var step_sec: float = 0.42
	var steps: int = 16
	var total_sec: float = step_sec * float(steps)
	var n: int = int(total_sec * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)

	var mel: Array[float] = [
		392.0, 440.0, 523.25, 440.0,
		392.0, 329.63, 293.66, 329.63,
		392.0, 523.25, 587.33, 523.25,
		440.0, 392.0, 329.63, 293.66
	]
	var bass: Array[float] = [
		130.81, 0.0, 0.0, 0.0,
		146.83, 0.0, 0.0, 0.0,
		164.81, 0.0, 0.0, 0.0,
		146.83, 0.0, 130.81, 0.0
	]

	for idx in range(steps):
		var start_s: int = int(float(idx) * step_sec * float(MIX_RATE))
		var f_m: float = mel[idx]
		var f_b: float = bass[idx]
		var dur_m: int = int(0.85 * MIX_RATE)
		for k in range(dur_m):
			var pos: int = (start_s + k) % n
			var t: float = float(k) / float(MIX_RATE)
			var env: float = minf(1.0, t / 0.012) * exp(-t * 4.2)
			# Soft wooden marimba + bronze saron shimmer
			var s: float = (sin(TAU * f_m * t) + 0.24 * sin(TAU * f_m * 2.0 * t) * exp(-t * 6.0)) * env * 0.24
			buf[pos] = clampf(buf[pos] + s, -1.0, 1.0)
		if f_b > 0.0:
			var dur_b: int = int(1.45 * MIX_RATE)
			for k2 in range(dur_b):
				var pos2: int = (start_s + k2) % n
				var t2: float = float(k2) / float(MIX_RATE)
				var env2: float = minf(1.0, t2 / 0.04) * exp(-t2 * 2.1)
				var g: float = (sin(TAU * f_b * t2) + 0.30 * sin(TAU * f_b * 1.5 * t2)) * env2 * 0.22
				buf[pos2] = clampf(buf[pos2] + g, -1.0, 1.0)

	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v: int = clampi(int(round(clampf(buf[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	wav.data = data
	return wav
