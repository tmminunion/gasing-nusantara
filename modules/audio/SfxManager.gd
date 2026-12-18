extends Node

# modules/audio/SfxManager.gd — Autoload Synthesizer SFX Prosedural 16-bit PCM WAV Gasing Nusantara.
# Mencakup: Spin Hum real-time, whip-snap, pangkah kayu+besi, pantulan dinding kayu, klotok-klotok sekarat,
# perisai Bertahan, CLANG Tangkis Sempurna (Parry), telegraph ancang-ancang, & ledakan Jurus Nusantara!

const MIX_RATE := 22050

var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _pool_idx: int = 0
var _hum_player: AudioStreamPlayer


func _ready() -> void:
	for i in range(14):
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_build_all_sfx()

	_hum_player = AudioStreamPlayer.new()
	_hum_player.stream = _gen_spin_hum_loop()
	_hum_player.volume_db = -40.0
	add_child(_hum_player)


func _play(key: String, volume_db: float = -4.0, pitch_scale: float = 1.0) -> void:
	if not SaveData.sfx_enabled:
		return
	if not _streams.has(key):
		return
	var p: AudioStreamPlayer = _pool[_pool_idx]
	_pool_idx = (_pool_idx + 1) % _pool.size()
	p.stream = _streams[key] as AudioStreamWAV
	p.volume_db = volume_db
	p.pitch_scale = pitch_scale
	p.play()


func update_spin_hum(rpm_ratio: float, wobble: float, active: bool) -> void:
	if _hum_player == null:
		return
	if not active or not SaveData.sfx_enabled or rpm_ratio <= 0.04:
		if _hum_player.playing:
			_hum_player.stop()
		return
	if not _hum_player.playing:
		_hum_player.play()
	var r: float = clampf(rpm_ratio, 0.05, 1.25)
	var w: float = clampf(wobble, 0.0, 1.0)
	_hum_player.pitch_scale = clampf(lerpf(0.58, 1.48, r) - w * 0.14, 0.45, 1.65)
	_hum_player.volume_db = lerpf(-26.0, -11.5, clampf(r * 0.85 + w * 0.25, 0.0, 1.0))


func stop_spin_hum() -> void:
	if _hum_player != null and _hum_player.playing:
		_hum_player.stop()


func play_ui_click() -> void:
	_play("click", -9.0, randf_range(0.96, 1.04))


func play_whip_snap(perfect: bool = false) -> void:
	_play("whip_perfect" if perfect else "whip", -3.0, randf_range(0.95, 1.05))


func play_pangkah_clash(telak: bool = false, intensity: float = 1.0) -> void:
	var db: float = lerpf(-8.5, -0.8, clampf(intensity, 0.2, 1.2))
	_play("pangkah_telak" if telak else "pangkah", db, randf_range(0.88, 1.12))


func play_wall_bounce(intensity: float = 0.7) -> void:
	var db: float = lerpf(-12.0, -3.2, clampf(intensity, 0.15, 1.1))
	_play("wall_bounce", db, randf_range(0.86, 1.14))


func play_rim_chatter(intensity: float = 0.6) -> void:
	var db: float = lerpf(-16.0, -7.5, clampf(intensity, 0.2, 1.0))
	_play("chatter", db, randf_range(0.84, 1.22))


func play_wood_thud(intensity: float = 0.6) -> void:
	_play("thud", lerpf(-14.0, -4.0, clampf(intensity, 0.1, 1.0)), randf_range(0.88, 1.12))


func play_scrape(intensity: float = 0.5) -> void:
	_play("scrape", lerpf(-18.0, -9.0, clampf(intensity, 0.1, 1.0)), randf_range(0.85, 1.15))


func play_bambu_knock() -> void:
	_play("bambu", -4.0, randf_range(0.90, 1.12))


func play_perfect_chime() -> void:
	_play("perfect", -5.0, 1.0)


func play_victory() -> void:
	_play("victory", -4.0, 1.0)


func play_defeat() -> void:
	_play("defeat", -5.0, 1.0)


func play_tick(urgent: bool = false) -> void:
	_play("tick_urgent" if urgent else "tick", -6.0, 1.0)


func play_timeout_penalty() -> void:
	_play("buzzer", -3.0, 1.0)


func play_serbu_dash() -> void:
	_play("serbu", -3.5, randf_range(0.95, 1.08))


func play_guard_up() -> void:
	_play("guard", -4.5, randf_range(0.96, 1.06))


func play_parry_clang() -> void:
	_play("parry", -1.2, randf_range(0.98, 1.05))


func play_telegraph_warn() -> void:
	_play("telegraph", -6.0, 1.0)


func play_jurus_burst() -> void:
	_play("jurus", -1.5, 1.0)


func _build_all_sfx() -> void:
	_streams["click"] = _gen_tone_burst(0.055, 620.0, 880.0, 0.45)
	_streams["whip"] = _gen_whip(0.24, false)
	_streams["whip_perfect"] = _gen_whip(0.28, true)
	_streams["pangkah"] = _gen_pangkah(0.28, false)
	_streams["pangkah_telak"] = _gen_pangkah(0.42, true)
	_streams["wall_bounce"] = _gen_wall_bounce(0.20)
	_streams["chatter"] = _gen_rim_chatter(0.11)
	_streams["thud"] = _gen_thud(0.18)
	_streams["scrape"] = _gen_scrape(0.16)
	_streams["bambu"] = _gen_bambu(0.26)
	_streams["perfect"] = _gen_melody([523.25, 659.25, 783.99, 1046.5], 0.085)
	_streams["victory"] = _gen_melody([392.0, 440.0, 523.25, 659.25, 783.99], 0.115)
	_streams["defeat"] = _gen_melody([440.0, 392.0, 329.63, 261.63], 0.14)
	_streams["tick"] = _gen_tone_burst(0.05, 740.0, 740.0, 0.35)
	_streams["tick_urgent"] = _gen_tone_burst(0.08, 1080.0, 880.0, 0.58)
	_streams["buzzer"] = _gen_melody([220.0, 185.0, 146.83], 0.13)
	_streams["serbu"] = _gen_tone_burst(0.18, 280.0, 1180.0, 0.65)
	_streams["guard"] = _gen_tone_burst(0.20, 440.0, 960.0, 0.58)
	_streams["parry"] = _gen_parry_clang(0.42)
	_streams["telegraph"] = _gen_tone_burst(0.14, 980.0, 1420.0, 0.42)
	_streams["jurus"] = _gen_jurus_burst(0.48)


func _pack_wav(samples: PackedFloat32Array, loop: bool = false) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in range(samples.size()):
		var v: int = clampi(int(round(clampf(samples[i], -1.0, 1.0) * 32767.0)), -32768, 32767)
		data[i * 2] = v & 0xFF
		data[i * 2 + 1] = (v >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = samples.size()
	return wav


func _gen_spin_hum_loop() -> AudioStreamWAV:
	var n: int = int(MIX_RATE * 0.5)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var lp: float = 0.0
	for i in range(n):
		var u: float = float(i) / float(n)
		var mod: float = 0.84 + 0.16 * sin(TAU * 9.0 * u)
		var tone: float = (
			0.44 * sin(TAU * 55.0 * u)
			+ 0.28 * sin(TAU * 110.0 * u + 0.4)
			+ 0.16 * sin(TAU * 165.0 * u + 1.1)
			+ 0.09 * sin(TAU * 275.0 * u)
		)
		var air: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, air, 0.18)
		buf[i] = clampf((tone * mod * 0.52 + lp * 0.18), -1.0, 1.0)
	return _pack_wav(buf, true)


func _gen_parry_clang(dur: float) -> AudioStreamWAV:
	# Crisp metallic "CLANG-SHING!" bell ring when executing a Perfect Parry!
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var ring1: float = sin(TAU * 1320.0 * t) * exp(-t * 6.2) * 0.48
		var ring2: float = sin(TAU * 1980.0 * t) * exp(-t * 7.5) * 0.40
		var ring3: float = sin(TAU * 2970.0 * t) * exp(-t * 10.0) * 0.30
		var punch: float = sin(TAU * 260.0 * t) * exp(-t * 28.0) * 0.52
		var spark: float = rng.randf_range(-1.0, 1.0) * exp(-t * 50.0) * 0.42
		buf[i] = clampf((ring1 + ring2 + ring3 + punch + spark) * 0.72, -1.0, 1.0)
	return _pack_wav(buf)


func _gen_jurus_burst(dur: float) -> AudioStreamWAV:
	# Deep Nusantara gong boom + ascending lightning surge!
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var tn: float = float(i) / float(n)
		var sweep_f: float = lerpf(210.0, 1560.0, pow(tn, 1.3))
		ph += TAU * sweep_f / float(MIX_RATE)
		var gong: float = (sin(TAU * 130.8 * t) + 0.65 * sin(TAU * 196.0 * t) + 0.4 * sin(TAU * 392.0 * t)) * exp(-t * 5.2) * 0.58
		var surge: float = sin(ph) * sin(tn * PI) * 0.46
		buf[i] = clampf((gong + surge) * 0.80, -1.0, 1.0)
	return _pack_wav(buf)


func _gen_tone_burst(dur: float, f0: float, f1: float, amp: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(f0, f1, t)
		ph += TAU * freq / float(MIX_RATE)
		var env: float = sin(minf(1.0, t * 8.0) * PI * 0.5) * exp(-t * 6.5)
		buf[i] = sin(ph) * env * amp
	return _pack_wav(buf)


func _gen_whip(dur: float, perfect: bool) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var ph: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 42 if not perfect else 99
	for i in range(n):
		var t: float = float(i) / float(n)
		var freq: float = lerpf(240.0, 1450.0, pow(t, 1.6))
		ph += TAU * freq / float(MIX_RATE)
		var whoosh: float = sin(ph) * sin(t * PI) * 0.28
		var noise: float = rng.randf_range(-1.0, 1.0)
		var crack_env: float = exp(-pow((t - 0.64) * 16.0, 2.0)) * 0.92
		var tail: float = sin(ph * 1.5) * exp(-maxf(0.0, t - 0.64) * 14.0) * (0.45 if perfect else 0.15)
		buf[i] = clampf(whoosh + noise * (0.18 * sin(t * PI) + crack_env) + tail, -1.0, 1.0)
	return _pack_wav(buf)


func _gen_pangkah(dur: float, telak: bool) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777 if telak else 333
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var tn: float = float(i) / float(n)
		var wood: float = (sin(TAU * 420.0 * t) + 0.6 * sin(TAU * 710.0 * t)) * exp(-t * 26.0) * 0.65
		var metal: float = (sin(TAU * 1680.0 * t) + 0.55 * sin(TAU * 2540.0 * t)) * exp(-t * (10.0 if telak else 16.0)) * (0.55 if telak else 0.30)
		var sub: float = sin(TAU * lerpf(155.0, 58.0, tn) * t) * exp(-t * 12.0) * (0.80 if telak else 0.42)
		var snap: float = rng.randf_range(-1.0, 1.0) * exp(-t * 65.0) * 0.72
		buf[i] = clampf((wood + metal + sub + snap) * 0.68, -1.0, 1.0)
	return _pack_wav(buf)


func _gen_wall_bounce(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 612
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var hollow1: float = sin(TAU * 265.0 * t) * exp(-t * 24.0) * 0.62
		var hollow2: float = sin(TAU * 540.0 * t) * exp(-t * 36.0) * 0.42
		var knock: float = rng.randf_range(-1.0, 1.0) * exp(-t * 58.0) * 0.48
		buf[i] = clampf((hollow1 + hollow2 + knock) * 0.72, -1.0, 1.0)
	return _pack_wav(buf)


func _gen_rim_chatter(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 808
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var hit1: float = (sin(TAU * 360.0 * t) + 0.5 * sin(TAU * 690.0 * t)) * exp(-t * 48.0)
		var t2: float = maxf(0.0, t - 0.048)
		var hit2: float = (sin(TAU * 395.0 * t2) + 0.4 * sin(TAU * 760.0 * t2)) * exp(-t2 * 52.0) * (1.0 if t > 0.048 else 0.0)
		var grit: float = rng.randf_range(-1.0, 1.0) * exp(-t * 40.0) * 0.25
		buf[i] = clampf((hit1 * 0.6 + hit2 * 0.48 + grit) * 0.62, -1.0, 1.0)
	return _pack_wav(buf)


func _gen_thud(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 123
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var body: float = sin(TAU * lerpf(190.0, 68.0, t / dur) * t) * exp(-t * 22.0) * 0.72
		var grit: float = rng.randf_range(-1.0, 1.0) * exp(-t * 48.0) * 0.35
		buf[i] = clampf(body + grit, -1.0, 1.0)
	return _pack_wav(buf)


func _gen_scrape(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	var lp: float = 0.0
	for i in range(n):
		var t: float = float(i) / float(n)
		var raw: float = rng.randf_range(-1.0, 1.0)
		lp = lerpf(lp, raw, 0.25)
		var mod: float = 0.6 + 0.4 * sin(TAU * 28.0 * float(i) / float(MIX_RATE))
		buf[i] = lp * sin(t * PI) * mod * 0.48
	return _pack_wav(buf)


func _gen_bambu(dur: float) -> AudioStreamWAV:
	var n: int = int(dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for i in range(n):
		var t: float = float(i) / float(MIX_RATE)
		var h1: float = sin(TAU * 520.0 * t) * exp(-t * 18.0)
		var h2: float = sin(TAU * 1060.0 * t) * exp(-t * 24.0) * 0.55
		var h3: float = sin(TAU * 285.0 * t) * exp(-t * 15.0) * 0.45
		buf[i] = clampf((h1 + h2 + h3) * 0.52, -1.0, 1.0)
	return _pack_wav(buf)


func _gen_melody(notes: Array, step_dur: float) -> AudioStreamWAV:
	var total_dur: float = step_dur * float(notes.size()) + 0.24
	var n: int = int(total_dur * MIX_RATE)
	var buf := PackedFloat32Array()
	buf.resize(n)
	for idx in range(notes.size()):
		var freq: float = float(notes[idx])
		var start_s: int = int(float(idx) * step_dur * float(MIX_RATE))
		var note_len: int = int((step_dur + 0.22) * float(MIX_RATE))
		for k in range(note_len):
			var pos: int = start_s + k
			if pos >= n:
				break
			var t: float = float(k) / float(MIX_RATE)
			var env: float = minf(1.0, t / 0.008) * exp(-t * 6.8)
			var s: float = (sin(TAU * freq * t) + 0.35 * sin(TAU * freq * 2.0 * t)) * env * 0.34
			buf[pos] = clampf(buf[pos] + s, -1.0, 1.0)
	return _pack_wav(buf)
