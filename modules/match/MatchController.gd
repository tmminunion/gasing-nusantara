class_name MatchController
extends Control

# modules/match/MatchController.gd — Orkestrator Pertandingan Modular Gasing Nusantara (v1.3.0).
# Menghubungkan modul terpisah:
# - Physics  : ConeSurface, GasingBody, TargetBambu
# - Combat   : CombatConfig, SkillSystem, ClashResolver, AiBrain
# - World    : ArenaWorld, ArenaVfx
# - UI       : GasingHudControls (tombol kaca 3D besar), MatchHudOverlay

enum Mode {
	PANGKAH,
	ADU_URI,
	LATIHAN
}

enum Phase {
	PREP_READY,
	SIMUL_LAUNCH,
	LIVE_DUEL,
	PRACTICE_AIM,
	PRACTICE_SPIN,
	ROUND_END,
	MATCH_OVER
}

signal exit_requested
signal match_completed(summary: Dictionary)

var arena: ArenaWorld
var hud_ctrl: GasingHudControls
var hud_overlay: MatchHudOverlay
var ai_brain: AiBrain = AiBrain.new()

var mode: Mode = Mode.PANGKAH
var stage: Dictionary = {}
var phase: Phase = Phase.PREP_READY

# Actors
var player_gasing: GasingBody
var ai_gasing: GasingBody
var targets: Array[TargetBambu] = []

# Match state
var round_num: int = 1
var player_score: int = 0
var ai_score: int = 0
var player_is_attacker: bool = true
var round_timer: float = 0.0
var uri_elapsed: float = 0.0
var pangkah_kos_match: int = 0
var perfect_throws: int = 0
var parries_match: int = 0
var jurus_match: int = 0
var clash_count: int = 0
var round_clashes: int = 0
var fast_forward: bool = false

# Simultaneous Launch state
var launch_time_left: float = 4.5
var player_launched: bool = false
var ai_launched: bool = false
var ai_launch_delay: float = 1.6
var ai_will_timeout: bool = false
var _last_tick_sec: int = 5

# Player skill cooldowns
var serang_cd: float = 0.0
var bertahan_cd: float = 0.0
var _slowmo_cd: float = 0.0

# Practice state
var practice_throws_left: int = 5
var practice_hits: int = 0
var practice_score: int = 0
var practice_spin_t: float = 0.0

# Aim & String pull state
var aim_xz: Vector2 = Vector2(0.0, -0.35)
var curve_mode: int = 0  # -1 Kiri, 0 Lurus, +1 Kanan
var pulling_string: bool = false
var pull_power: float = 0.0
var pull_dir: float = 1.0

# Timers
var _slowmo_timer: float = 0.0
var _phase_wait: float = 0.0


func setup_match(p_arena: ArenaWorld, p_mode: Mode, p_stage: Dictionary) -> void:
	arena = p_arena
	mode = p_mode
	stage = p_stage
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	CombatConfig.ensure_loaded()
	_build_hud()
	arena.apply_stage_theme(stage)
	_start_new_match()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	if arena != null and arena.vfx != null:
		arena.vfx.set_aim_visible(false)
	_clear_actors()


func _clear_actors() -> void:
	if arena == null or arena.actors_root == null:
		return
	for ch in arena.actors_root.get_children():
		ch.queue_free()
	player_gasing = null
	ai_gasing = null
	targets.clear()


func _build_hud() -> void:
	hud_ctrl = GasingHudControls.new()
	hud_ctrl.primary_pressed.connect(_on_primary_pressed)
	hud_ctrl.primary_released.connect(_on_primary_released)
	hud_ctrl.secondary1_pressed.connect(_on_sec1_pressed)
	hud_ctrl.secondary2_pressed.connect(_on_sec2_pressed)
	hud_ctrl.fast_pressed.connect(_on_fast_pressed)
	hud_ctrl.exit_pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		SfxManager.stop_spin_hum()
		Engine.time_scale = 1.0
		emit_signal("exit_requested")
	)
	hud_ctrl.arena_dragged.connect(_move_aim_from_screen)
	add_child(hud_ctrl)

	hud_overlay = MatchHudOverlay.new()
	add_child(hud_overlay)


func _start_new_match() -> void:
	round_num = 1
	player_score = 0
	ai_score = 0
	pangkah_kos_match = 0
	perfect_throws = 0
	parries_match = 0
	jurus_match = 0
	clash_count = 0
	round_clashes = 0
	fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()

	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	hud_overlay.p_name_lbl.text = "ANDA • %s" % String(p_stats["name"])
	hud_overlay.p_rpm_bar.max_value = float(p_stats["max_rpm"]) * 1.12
	_sync_sweet_spot_bounds(p_stats)

	if mode == Mode.LATIHAN:
		hud_overlay.stage_lbl.text = "LATIHAN MANGKOK KERUCUT • %s" % String(stage["name"])
		hud_overlay.ai_name_lbl.text = "TARGET BAMBU"
		hud_overlay.ai_rpm_bar.max_value = 5.0
		hud_overlay.ai_jurus_bar.visible = false
		_start_practice_session()
	else:
		var ai_g: Dictionary = GasingCatalog.get_gasing(String(stage["ai_gasing"]))
		hud_overlay.stage_lbl.text = (
			"ADU URI MANGKOK KERUCUT • %s" % String(stage["name"])
			if mode == Mode.ADU_URI else
			"ADU SKILL MANGKOK • %s (%s)" % [String(stage["name"]), String(stage["region"])]
		)
		hud_overlay.ai_name_lbl.text = "%s • %s" % [String(stage["opponent"]), String(ai_g["name"])]
		hud_overlay.ai_rpm_bar.max_value = 3900.0
		hud_overlay.ai_jurus_bar.visible = true
		_begin_simul_round()


func _sync_sweet_spot_bounds(p_stats: Dictionary) -> void:
	var sw: float = float(p_stats.get("sweet_spot_width", 0.16))
	var center: float = 0.84
	hud_ctrl.bar_sweet_lo = clampf(center - sw * 0.5, 0.56, 0.88)
	hud_ctrl.bar_sweet_hi = clampf(center + sw * 0.5, hud_ctrl.bar_sweet_lo + 0.08, 0.96)


func _begin_simul_round() -> void:
	_clear_actors()
	fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	uri_elapsed = 0.0
	round_timer = 0.0
	round_clashes = 0
	pulling_string = false
	pull_power = 0.0
	pull_dir = 1.0
	curve_mode = 0
	player_launched = false
	ai_launched = false
	serang_cd = 0.0
	bertahan_cd = 0.0
	_slowmo_cd = 0.0

	hud_ctrl.reset_inputs()
	hud_ctrl.bar_rival_value = -1.0
	hud_ctrl.show_fast_btn = false
	hud_ctrl.fast_active = false
	hud_ctrl.primary_crit_glow = false
	hud_ctrl.sec1_active = false
	hud_ctrl.sec2_ready = false
	hud_ctrl.sec2_gauge_ratio = 0.0

	var win_target: int = CombatConfig.get_i("win_score", 3)
	player_is_attacker = (round_num % 2 == 1)
	if mode == Mode.ADU_URI:
		hud_overlay.score_lbl.text = "ADU URI  •  REKOR %.1f dtk" % SaveData.best_uri_sec
		hud_overlay.role_lbl.text = "LEMPAR BARENG! YANG BERHENTI DULUAN KALAH!"
	else:
		hud_overlay.score_lbl.text = "RONDE %d  •  %d - %d  (Target %d)" % [round_num, player_score, ai_score, win_target]
		hud_overlay.role_lbl.text = (
			"PERAN ANDA: ⚔️ PENYERANG (+10% Serang)  vs  🛡️ PENAHAN"
			if player_is_attacker else
			"PERAN ANDA: 🛡️ PENAHAN (+10% Tangkis)  vs  ⚔️ PENYERANG"
		)

	ai_brain.reset(float(stage.get("ai_skill", 0.55)))
	ai_launch_delay = ai_brain.pick_launch_delay()
	ai_will_timeout = ai_brain.should_timeout_launch()
	launch_time_left = CombatConfig.get_f("launch_window_sec", 4.5)
	_last_tick_sec = int(ceil(launch_time_left))

	aim_xz = Vector2(randf_range(-0.65, 0.65), randf_range(-0.45, 0.75))
	arena.set_cam_mode(ArenaWorld.CamMode.AIM)
	arena.vfx.set_aim_visible(true)

	# Configure Large 3D Glass Controls for Simultaneous Launch Phase
	hud_ctrl.controls_enabled = true
	hud_ctrl.is_launch_phase = true
	hud_ctrl.bar_mode_rpm = false
	hud_ctrl.bar_label_top = "KUAT"
	hud_ctrl.bar_value = 0.0
	hud_ctrl.bar_value_text = "0%"
	hud_ctrl.primary_label = "LECUT!"
	hud_ctrl.primary_color = Color(1.0, 0.68, 0.14)
	hud_ctrl.primary_cd_ratio = 0.0
	hud_ctrl.sec1_icon = "curve"
	hud_ctrl.sec1_label = "LURUS"
	hud_ctrl.sec1_cd_ratio = 0.0
	hud_ctrl.sec2_icon = "lock"
	hud_ctrl.sec2_label = "TENGAH"

	hud_overlay.countdown_panel.visible = true
	hud_overlay.countdown_lbl.text = "SIAP... LEMPAR BARENG!"
	hud_overlay.launch_status_lbl.text = "ANDA: SIAP   |   LAWAN: SIAP"
	hud_overlay.hint_lbl.text = "Bidik mangkok • Tahan Tombol Kaca Emas / Bar Kanan & LEPAS di ★ Zona Emas! (Telat = Lawan +1)"

	phase = Phase.PREP_READY
	_phase_wait = 0.65
	hud_overlay.show_callout(
		"RONDE %d — %s!" % [round_num, "PERAN PENYERANG" if player_is_attacker else "PERAN PENAHAN"],
		1.25
	)


func _start_practice_session() -> void:
	_clear_actors()
	fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	practice_throws_left = 5
	practice_hits = 0
	practice_score = 0
	curve_mode = 0
	hud_overlay.countdown_panel.visible = false
	hud_ctrl.bar_rival_value = -1.0
	hud_ctrl.show_fast_btn = false

	var layout: Array[Vector2] = [
		Vector2(-1.90, -1.25),
		Vector2(-0.95, -1.95),
		Vector2(0.00, 0.00),
		Vector2(0.95, -1.95),
		Vector2(1.90, -1.25)
	]
	for p in layout:
		var tb := TargetBambu.new()
		arena.actors_root.add_child(tb)
		tb.setup(p)
		targets.append(tb)

	aim_xz = Vector2.ZERO
	_enter_practice_aim()
	hud_overlay.show_callout("LATIHAN MANGKOK KERUCUT — 5 BAMBU!", 1.8)


func _enter_practice_aim() -> void:
	phase = Phase.PRACTICE_AIM
	pulling_string = false
	pull_power = 0.0
	pull_dir = 1.0
	hud_ctrl.controls_enabled = true
	hud_ctrl.is_launch_phase = true
	hud_ctrl.bar_mode_rpm = false
	hud_ctrl.bar_rival_value = -1.0
	hud_ctrl.bar_label_top = "KUAT"
	hud_ctrl.primary_label = "LECUT!"
	hud_ctrl.primary_color = Color(1.0, 0.68, 0.14)
	hud_ctrl.sec1_icon = "curve"
	hud_ctrl.sec1_label = _curve_label()
	hud_ctrl.sec2_icon = "lock"
	hud_ctrl.sec2_label = "TARGET"
	arena.set_cam_mode(ArenaWorld.CamMode.AIM)
	arena.vfx.set_aim_visible(true)
	_update_practice_hud()
	hud_overlay.hint_lbl.text = "Sentuh mangkok / Joystick Kiri • Tahan Tombol Emas lalu LEPAS di ★ Zona Emas!"


func _update_practice_hud() -> void:
	hud_overlay.score_lbl.text = "SKOR: %d  •  SISA LEMPAR: %d" % [practice_score, practice_throws_left]
	hud_overlay.role_lbl.text = "TARGET BAMBU JATUH: %d / %d" % [practice_hits, targets.size()]
	hud_overlay.ai_rpm_lbl.text = "%d / %d" % [practice_hits, targets.size()]
	hud_overlay.ai_rpm_bar.value = float(practice_hits)


func _spawn_player_gasing() -> void:
	if player_gasing != null:
		player_gasing.queue_free()
	player_gasing = GasingBody.new()
	arena.actors_root.add_child(player_gasing)
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	player_gasing.setup(true, p_stats)
	if mode == Mode.PANGKAH:
		player_gasing.set_role_buffs(1.10 if player_is_attacker else 0.98, 0.98 if player_is_attacker else 1.10)
	player_gasing.landed.connect(_on_gasing_landed)
	player_gasing.wall_hit.connect(_on_gasing_wall_hit)
	player_gasing.rim_scraped.connect(_on_gasing_rim_scraped)
	player_gasing.toppled.connect(_on_gasing_toppled)


func _spawn_ai_gasing() -> void:
	if ai_gasing != null:
		ai_gasing.queue_free()
	ai_gasing = GasingBody.new()
	arena.actors_root.add_child(ai_gasing)
	var a_stats: Dictionary = GasingCatalog.compute_stats(
		String(stage["ai_gasing"]),
		String(stage["ai_paku"]),
		String(stage["ai_tali"])
	)
	ai_gasing.setup(false, a_stats)
	if mode == Mode.PANGKAH:
		ai_gasing.set_role_buffs(0.98 if player_is_attacker else 1.10, 1.10 if player_is_attacker else 0.98)
	ai_gasing.landed.connect(_on_gasing_landed)
	ai_gasing.wall_hit.connect(_on_gasing_wall_hit)
	ai_gasing.rim_scraped.connect(_on_gasing_rim_scraped)
	ai_gasing.toppled.connect(_on_gasing_toppled)


func _curve_value() -> float:
	return float(curve_mode) * 0.72


func _curve_label() -> String:
	if curve_mode < 0:
		return "↶ KIRI"
	if curve_mode > 0:
		return "KANAN ↷"
	return "LURUS"


func _on_primary_pressed() -> void:
	if (phase == Phase.SIMUL_LAUNCH and not player_launched) or phase == Phase.PRACTICE_AIM:
		pulling_string = true
		pull_power = 0.14
		pull_dir = 1.0
		hud_ctrl.primary_label = "LEPAS!"
	elif phase == Phase.LIVE_DUEL:
		_try_player_serang()


func _on_primary_released() -> void:
	if not pulling_string:
		return
	pulling_string = false
	if phase == Phase.SIMUL_LAUNCH and not player_launched:
		_launch_player_gasing()
	elif phase == Phase.PRACTICE_AIM:
		_launch_practice_gasing()


func _on_sec1_pressed() -> void:
	if phase == Phase.SIMUL_LAUNCH or phase == Phase.PRACTICE_AIM:
		SfxManager.play_ui_click()
		curve_mode = -1 if curve_mode == 0 else (1 if curve_mode == -1 else 0)
		hud_ctrl.sec1_label = _curve_label()
	elif phase == Phase.LIVE_DUEL:
		_try_player_bertahan()


func _on_sec2_pressed() -> void:
	if phase == Phase.SIMUL_LAUNCH:
		SfxManager.play_ui_click()
		if ai_gasing != null and ai_gasing.is_alive():
			aim_xz = Vector2(ai_gasing.position.x, ai_gasing.position.z) * 0.65
		else:
			aim_xz = Vector2.ZERO
	elif phase == Phase.PRACTICE_AIM:
		SfxManager.play_ui_click()
		for tb in targets:
			if tb.standing:
				aim_xz = Vector2(tb.position.x, tb.position.z)
				return
	elif phase == Phase.LIVE_DUEL:
		_try_player_jurus()


func _on_fast_pressed() -> void:
	if phase != Phase.LIVE_DUEL:
		return
	SfxManager.play_ui_click()
	fast_forward = not fast_forward
	hud_ctrl.fast_active = fast_forward
	Engine.time_scale = 2.0 if fast_forward else 1.0


func _try_player_serang() -> void:
	if serang_cd > 0.0 or player_gasing == null:
		return
	var res: Dictionary = SkillSystem.activate_serang(player_gasing, ai_gasing)
	if bool(res.get("ok", false)):
		serang_cd = CombatConfig.get_f("serang_cooldown", 2.35)
		var is_crit: bool = bool(res.get("crit", false))
		SfxManager.play_serbu_dash()
		arena.vfx.spawn_shockwave(player_gasing.position, Color(1.0, 0.84, 0.22) if is_crit else Color(1.0, 0.56, 0.16), 1.8 if is_crit else 1.45)
		arena.vfx.spawn_sparks(player_gasing.position + Vector3(0, 0.48, 0), 12 if is_crit else 7, is_crit)
		arena.add_shake(0.24 if is_crit else 0.16)
		hud_overlay.show_callout(
			"⚡ SERANG KRITIS!" if is_crit else "⚡ SERANG PANGKAH!",
			0.75,
			Color(1.0, 0.88, 0.24) if is_crit else Color(1.0, 0.66, 0.20)
		)


func _try_player_bertahan() -> void:
	if bertahan_cd > 0.0 or player_gasing == null:
		return
	var res: Dictionary = SkillSystem.activate_bertahan(player_gasing)
	if bool(res.get("ok", false)):
		bertahan_cd = CombatConfig.get_f("bertahan_cooldown", 2.75)
		SfxManager.play_guard_up()
		arena.vfx.spawn_shockwave(player_gasing.position, Color(0.24, 0.90, 1.0), 1.65)
		hud_overlay.show_callout("🛡️ BERTAHAN — SIAP TANGKIS!", 0.72, Color(0.36, 0.94, 1.0))


func _try_player_jurus() -> void:
	if player_gasing == null or player_gasing.jurus_gauge < 0.999:
		SfxManager.play_ui_click()
		return
	var res: Dictionary = SkillSystem.activate_jurus(player_gasing, ai_gasing)
	if bool(res.get("ok", false)):
		jurus_match += 1
		SfxManager.play_jurus_burst()
		arena.vfx.spawn_jurus_burst(player_gasing.position + Vector3(0, 0.4, 0))
		arena.add_shake(0.42)
		hud_overlay.show_callout("🔥 JURUS: %s!" % String(res.get("jurus_name", "PANGKAH")), 1.15, Color(1.0, 0.64, 1.0))


func _launch_player_gasing() -> void:
	player_launched = true
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var lo: float = hud_ctrl.bar_sweet_lo
	var hi: float = hud_ctrl.bar_sweet_hi

	var is_perfect: bool = (pull_power >= lo and pull_power <= hi)
	var rpm_ratio: float = 0.78
	var jitter_r: float = 0.34
	if is_perfect:
		rpm_ratio = 1.08
		jitter_r = 0.05
		perfect_throws += 1
		SfxManager.play_perfect_chime()
		hud_overlay.show_callout("⚡ LECUTAN SEMPURNA! (+25% JURUS)", 1.05, Color(1.0, 0.88, 0.26))
	elif pull_power > hi:
		rpm_ratio = 0.90
		jitter_r = 0.26
		hud_overlay.show_callout("TERLALU TEGANG!", 0.85, Color(1.0, 0.44, 0.28))
	else:
		rpm_ratio = lerpf(0.68, 0.97, clampf(pull_power / maxf(0.1, lo), 0.0, 1.0))
		jitter_r = lerpf(0.28, 0.12, clampf(pull_power / maxf(0.1, lo), 0.0, 1.0))

	jitter_r /= float(p_stats.get("accuracy_mult", 1.0))
	var land_xz: Vector2 = aim_xz + Vector2(randf_range(-jitter_r, jitter_r), randf_range(-jitter_r, jitter_r))
	if land_xz.length() > ConeSurface.AIM_MAX_RADIUS:
		land_xz = land_xz.normalized() * ConeSurface.AIM_MAX_RADIUS

	var start_pos := Vector3(clampf(land_xz.x * 0.35, -2.0, 2.0), 3.10, 5.65)
	var launch_rpm: float = float(p_stats["max_rpm"]) * rpm_ratio

	_spawn_player_gasing()
	if is_perfect:
		player_gasing.add_jurus_gauge(CombatConfig.get_f("gauge_perfect_launch", 0.25))
	var skid: float = 3.6 if player_is_attacker else 2.7
	player_gasing.launch_throw(start_pos, land_xz, launch_rpm, player_is_attacker, _curve_value(), skid)

	SfxManager.play_whip_snap(is_perfect)
	arena.vfx.play_whip_snap(start_pos, land_xz)
	arena.vfx.set_aim_visible(false)

	if not ai_launched and not ai_will_timeout:
		var elapsed: float = CombatConfig.get_f("launch_window_sec", 4.5) - launch_time_left
		ai_launch_delay = minf(ai_launch_delay, elapsed + 0.30)

	_check_enter_live_duel()


func _launch_ai_gasing() -> void:
	if ai_launched:
		return
	ai_launched = true
	_spawn_ai_gasing()
	var skill: float = float(stage.get("ai_skill", 0.55))
	var spread: float = lerpf(1.7, 0.65, skill)
	var land_xz := Vector2(randf_range(-spread, spread), randf_range(-1.6, 0.55))
	var start_pos := Vector3(clampf(land_xz.x * 0.35, -2.0, 2.0), 3.10, -5.65)
	var launch_rpm: float = float(ai_gasing.stats["max_rpm"]) * lerpf(0.84, 1.04, skill)
	var skid: float = 3.5 if not player_is_attacker else 2.7

	ai_gasing.launch_throw(start_pos, land_xz, launch_rpm, not player_is_attacker, randf_range(-0.72, 0.72), skid)
	SfxManager.play_whip_snap(skill > 0.78)
	arena.vfx.play_whip_snap(start_pos, land_xz)

	_check_enter_live_duel()


func _check_enter_live_duel() -> void:
	if not (player_launched and ai_launched):
		return
	phase = Phase.LIVE_DUEL
	round_timer = 0.0
	round_clashes = 0
	serang_cd = 0.75
	bertahan_cd = 0.60
	hud_overlay.countdown_panel.visible = false
	arena.vfx.set_aim_visible(false)
	arena.set_cam_mode(ArenaWorld.CamMode.ACTION, Vector3.ZERO, 3.8)

	# Switch Large 3D Glass Controls into Full Skill Combat Mode!
	hud_ctrl.is_launch_phase = false
	hud_ctrl.show_fast_btn = true
	hud_ctrl.fast_active = false
	hud_ctrl.bar_mode_rpm = true
	hud_ctrl.bar_label_top = "RPM"
	hud_ctrl.primary_label = "SERANG"
	hud_ctrl.primary_color = Color(1.0, 0.44, 0.14)
	hud_ctrl.sec1_icon = "shield"
	hud_ctrl.sec1_label = "BERTAHAN"
	hud_ctrl.sec2_icon = "jurus"
	hud_ctrl.sec2_label = "JURUS 0%"
	_update_live_duel_banner()
	hud_overlay.hint_lbl.text = "⚡ SERANG dekat = Kritis! • 🛡️ BERTAHAN saat lawan nyala merah = TANGKIS SEMPURNA! • 🔥 JURUS saat 100%!"


func _update_live_duel_banner() -> void:
	if mode == Mode.ADU_URI:
		hud_overlay.role_lbl.text = "💥 BENTROK: %d×  •  ⏱ %.1f dtk  •  YANG BERHENTI DULUAN KALAH!" % [round_clashes, uri_elapsed]
	else:
		hud_overlay.role_lbl.text = "💥 BENTROK: %d×  •  TANGKIS: %d  •  YANG BERHENTI DULUAN KALAH!" % [round_clashes, parries_match]


func _launch_practice_gasing() -> void:
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var lo: float = hud_ctrl.bar_sweet_lo
	var hi: float = hud_ctrl.bar_sweet_hi
	var is_perfect: bool = (pull_power >= lo and pull_power <= hi)
	var rpm_ratio: float = 1.08 if is_perfect else lerpf(0.72, 0.96, clampf(pull_power, 0.0, 1.0))
	if is_perfect:
		perfect_throws += 1
		practice_score += 50
		SfxManager.play_perfect_chime()
		hud_overlay.show_callout("⚡ LECUTAN SEMPURNA! +50", 1.0)

	var land_xz: Vector2 = aim_xz
	if land_xz.length() > ConeSurface.AIM_MAX_RADIUS:
		land_xz = land_xz.normalized() * ConeSurface.AIM_MAX_RADIUS
	var start_pos := Vector3(clampf(land_xz.x * 0.35, -2.0, 2.0), 3.10, 5.65)
	_spawn_player_gasing()
	player_gasing.launch_throw(start_pos, land_xz, float(p_stats["max_rpm"]) * rpm_ratio, true, _curve_value(), 3.6)
	SfxManager.play_whip_snap(is_perfect)
	arena.vfx.play_whip_snap(start_pos, land_xz)
	arena.vfx.set_aim_visible(false)

	practice_throws_left -= 1
	practice_spin_t = 0.0
	hud_ctrl.is_launch_phase = false
	hud_ctrl.bar_mode_rpm = true
	hud_ctrl.bar_label_top = "RPM"
	hud_ctrl.primary_label = "SERANG"
	arena.set_cam_mode(ArenaWorld.CamMode.ACTION, Vector3(land_xz.x, 0.0, land_xz.y), 3.4)
	phase = Phase.PRACTICE_SPIN
	_update_practice_hud()


func _handle_launch_timeout() -> void:
	pulling_string = false
	arena.vfx.set_aim_visible(false)
	hud_overlay.countdown_panel.visible = false
	SfxManager.play_timeout_penalty()
	arena.add_shake(0.55)

	if not player_launched and ai_launched:
		_finish_round(false, "⏰ TELAT LEMPAR! PENALTI SKOR +1 LAWAN!")
	elif player_launched and not ai_launched:
		_finish_round(true, "⚡ LAWAN TELAT LEMPAR! ANDA +1 SKOR!")
	else:
		_finish_round(false, "⏰ WAKTU HABIS! TELAT MELEMPAR!")


func _on_gasing_landed(_body: GasingBody, pos: Vector3, is_pangkah: bool) -> void:
	SfxManager.play_wood_thud(0.85 if is_pangkah else 0.55)
	arena.vfx.spawn_dust(pos, 12, 1.0)
	if is_pangkah:
		arena.vfx.spawn_shockwave(pos, Color(1.0, 0.82, 0.34), 1.5)
		arena.add_shake(0.24)


func _on_gasing_wall_hit(_body: GasingBody, pos: Vector3, speed: float) -> void:
	var inten: float = clampf(speed / 7.5, 0.22, 1.05)
	SfxManager.play_wall_bounce(inten)
	arena.vfx.spawn_wood_chips(pos, 8 if speed > 3.5 else 4)
	arena.vfx.spawn_dust(pos, 6, 0.8)
	arena.add_shake(inten * 0.28)


func _on_gasing_rim_scraped(_body: GasingBody, pos: Vector3, intensity: float) -> void:
	arena.vfx.spawn_dust(pos, 4, clampf(intensity, 0.45, 0.95))


func _on_gasing_toppled(body: GasingBody) -> void:
	if phase != Phase.LIVE_DUEL:
		return
	arena.vfx.spawn_dust(body.position, 16, 1.2)
	arena.add_shake(0.32)

	var rival: GasingBody = ai_gasing if body.is_player else player_gasing
	if rival != null and not rival.is_alive():
		var p_rpm: float = player_gasing.rpm if player_gasing != null else 0.0
		var a_rpm: float = ai_gasing.rpm if ai_gasing != null else 0.0
		if p_rpm >= a_rpm:
			pangkah_kos_match += 1
			SaveData.record_pangkah_ko()
			_finish_round(true, "⚡ PHOTO-FINISH! ANDA BERPUTAR LEBIH LAMA! (%d× BENTROK)" % round_clashes)
		else:
			_finish_round(false, "💥 PHOTO-FINISH! GASING ANDA BERHENTI DULUAN! (%d× BENTROK)" % round_clashes)
		return

	if body.is_player:
		_finish_round(false, "💥 GASING ANDA BERHENTI DULUAN! (%d× BENTROK)" % round_clashes)
	else:
		pangkah_kos_match += 1
		SaveData.record_pangkah_ko()
		_finish_round(true, "🏆 LAWAN BERHENTI DULUAN! (%d× BENTROK)" % round_clashes)


func _finish_round(player_won: bool, banner: String) -> void:
	if phase == Phase.ROUND_END or phase == Phase.MATCH_OVER:
		return
	phase = Phase.ROUND_END
	fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	hud_ctrl.controls_enabled = false
	hud_ctrl.show_fast_btn = false
	hud_overlay.countdown_panel.visible = false

	if player_gasing != null:
		SaveData.record_uri_time(player_gasing.spin_time)

	if mode == Mode.ADU_URI:
		hud_overlay.show_callout(banner, 2.3, UiTheme.COL_BRASS if player_won else Color(1.0, 0.42, 0.32))
		if player_won:
			player_score = 1
			SfxManager.play_victory()
		else:
			ai_score = 1
			SfxManager.play_defeat()
		_phase_wait = 2.3
		return

	if player_won:
		player_score += 1
		SfxManager.play_victory()
	else:
		ai_score += 1
		SfxManager.play_defeat()
	var win_target: int = CombatConfig.get_i("win_score", 3)
	hud_overlay.score_lbl.text = "RONDE %d  •  %d - %d  (Target %d)" % [round_num, player_score, ai_score, win_target]
	hud_overlay.show_callout(banner, 2.2, UiTheme.COL_BRASS if player_won else Color(1.0, 0.42, 0.32))
	_phase_wait = 2.3


func _complete_match_now() -> void:
	phase = Phase.MATCH_OVER
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	hud_ctrl.controls_enabled = false
	hud_ctrl.show_fast_btn = false
	arena.vfx.set_aim_visible(false)

	var won: bool = false
	var reward: int = 0
	var subtitle: String = ""

	if mode == Mode.LATIHAN:
		won = practice_hits >= 3
		reward = 30 + practice_hits * 18 + perfect_throws * 10
		SaveData.add_coins(reward)
		SaveData.record_practice_score(practice_score)
		subtitle = "Target Bambu: %d / %d  •  Skor: %d" % [practice_hits, targets.size(), practice_score]
	elif mode == Mode.ADU_URI:
		won = player_score > ai_score
		reward = int(round(float(stage["reward"]) * 0.75)) + parries_match * 12 if won else 30 + parries_match * 8
		SaveData.add_coins(reward)
		subtitle = "Durasi: %.1f dtk  •  Bentrok: %d×  •  Tangkis: %d" % [uri_elapsed, clash_count, parries_match]
	else:
		won = player_score > ai_score
		var skill_bonus: int = parries_match * 15 + jurus_match * 10
		if won:
			reward = int(stage["reward"]) + pangkah_kos_match * 15 + skill_bonus
			SaveData.record_stage_win(int(stage["index"]), reward)
		else:
			reward = 30 + skill_bonus
			SaveData.add_coins(reward)
		subtitle = "Skor %d - %d  •  Bentrok: %d×  •  Tangkis ★: %d  •  Jurus: %d" % [
			player_score, ai_score, clash_count, parries_match, jurus_match
		]

	emit_signal("match_completed", {
		"won": won,
		"mode": mode,
		"stage_index": int(stage["index"]),
		"stage_name": String(stage["name"]),
		"opponent": String(stage["opponent"]),
		"reward": reward,
		"subtitle": subtitle
	})


func _move_aim_from_screen(screen_pos: Vector2) -> void:
	if phase != Phase.SIMUL_LAUNCH and phase != Phase.PRACTICE_AIM:
		return
	if phase == Phase.SIMUL_LAUNCH and player_launched:
		return
	var res: Dictionary = arena.screen_to_arena_xz(screen_pos)
	if not bool(res["hit"]):
		return
	var xz: Vector2 = res["xz"] as Vector2
	if xz.length() > ConeSurface.AIM_MAX_RADIUS:
		xz = xz.normalized() * ConeSurface.AIM_MAX_RADIUS
	aim_xz = xz


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_SPACE:
			if ke.pressed and not ke.echo:
				_on_primary_pressed()
			elif not ke.pressed:
				_on_primary_released()
		elif ke.keycode == KEY_E and ke.pressed and not ke.echo:
			_on_sec1_pressed()
		elif ke.keycode == KEY_Q and ke.pressed and not ke.echo:
			_on_sec2_pressed()
		elif ke.keycode == KEY_F and ke.pressed and not ke.echo:
			_on_fast_pressed()


func _get_steer_input() -> Vector2:
	var v: Vector2 = hud_ctrl.get_joy_vector()
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v.limit_length(1.0)


func _update_audio_spin_hum() -> void:
	var best_ratio: float = 0.0
	var max_wob: float = 0.0
	var spinning_any: bool = false
	if player_gasing != null and player_gasing.state == GasingBody.State.SPINNING:
		spinning_any = true
		best_ratio = maxf(best_ratio, player_gasing.rpm / 3200.0)
		max_wob = maxf(max_wob, clampf(player_gasing.tilt_angle / 0.85, 0.0, 1.0))
	if ai_gasing != null and ai_gasing.state == GasingBody.State.SPINNING:
		spinning_any = true
		best_ratio = maxf(best_ratio, ai_gasing.rpm / 3200.0)
		max_wob = maxf(max_wob, clampf(ai_gasing.tilt_angle / 0.85, 0.0, 1.0))
	SfxManager.update_spin_hum(best_ratio, max_wob, spinning_any and (phase == Phase.LIVE_DUEL or phase == Phase.PRACTICE_SPIN))


func _handle_ai_event(ai_ev: Dictionary) -> void:
	var ev: String = String(ai_ev.get("event", "none"))
	if ev == "telegraph":
		SfxManager.play_telegraph_warn()
		var is_j: bool = bool(ai_ev.get("is_jurus", false))
		hud_overlay.show_callout(
			"⚠ AWAS JURUS LAWAN! TEKAN 🛡️ BERTAHAN!" if is_j else "⚠ LAWAN ANCANG SERANG! SIAP 🛡️ BERTAHAN!",
			0.75,
			Color(1.0, 0.34, 0.24)
		)
	elif ev == "serang":
		SfxManager.play_serbu_dash()
		if ai_gasing != null:
			arena.vfx.spawn_shockwave(ai_gasing.position, Color(1.0, 0.34, 0.22), 1.5)
	elif ev == "bertahan":
		SfxManager.play_guard_up()
		if ai_gasing != null:
			arena.vfx.spawn_shockwave(ai_gasing.position, Color(0.28, 0.88, 1.0), 1.45)
	elif ev == "jurus":
		SfxManager.play_jurus_burst()
		if ai_gasing != null:
			arena.vfx.spawn_jurus_burst(ai_gasing.position + Vector3(0, 0.4, 0))
			var d: Dictionary = ai_ev.get("data", {}) as Dictionary
			hud_overlay.show_callout("🔥 JURUS LAWAN: %s!" % String(d.get("jurus_name", "PANGKAH")), 1.0, Color(1.0, 0.38, 0.32))


func _handle_clash_result(col: Dictionary) -> void:
	clash_count += 1
	round_clashes += 1
	var outcome: String = String(col.get("outcome", "normal"))
	var telak: bool = bool(col.get("telak", false))
	var pos: Vector3 = col["pos"] as Vector3
	var inten: float = float(col.get("intensity", 0.7))

	_update_live_duel_banner()

	if outcome == "perfect_parry":
		var parrier: GasingBody = col.get("parrier") as GasingBody
		SfxManager.play_parry_clang()
		arena.vfx.spawn_parry_burst(pos)
		arena.add_shake(0.72)
		if parrier != null and parrier.is_player:
			parries_match += 1
			SaveData.record_parry()
			hud_overlay.show_callout("🛡️⚡ TANGKIS SEMPURNA! +145 RPM & +42% JURUS!", 1.25, Color(0.36, 0.96, 1.0))
		else:
			hud_overlay.show_callout("🛡️ LAWAN MENANGKIS SERANGAN!", 1.05, Color(1.0, 0.48, 0.28))
		_trigger_slowmo(0.28, 0.18)
		return

	if outcome == "guard_block":
		SfxManager.play_pangkah_clash(false, inten * 0.8)
		arena.vfx.spawn_shockwave(pos, Color(0.28, 0.86, 1.0), 1.8)
		arena.vfx.spawn_sparks(pos, 10, false, Color(0.36, 0.90, 1.0))
		arena.add_shake(0.28)
		var blocker: GasingBody = col.get("blocker") as GasingBody
		if blocker != null and blocker.is_player:
			hud_overlay.show_callout("🛡️ TAHAN KOKOH! (+22% JURUS)", 0.85, Color(0.42, 0.92, 1.0))
		return

	if outcome == "clash_explosion":
		SfxManager.play_pangkah_clash(true, 1.25)
		arena.vfx.spawn_jurus_burst(pos)
		arena.add_shake(0.75)
		hud_overlay.show_callout("💥 ADU SERANG DAHSYAT! #%d!" % round_clashes, 1.05, Color(1.0, 0.84, 0.24))
		_trigger_slowmo(0.32, 0.15)
		return

	SfxManager.play_pangkah_clash(telak, inten)
	arena.vfx.spawn_sparks(pos, 14 if telak else 9, telak)
	arena.vfx.spawn_dust(Vector3(pos.x, ConeSurface.bowl_y(Vector2(pos.x, pos.z).length()), pos.z), 9, 1.05 if telak else 0.72)
	arena.add_shake(0.62 if telak else 0.30)

	if outcome == "jurus":
		arena.vfx.spawn_jurus_burst(pos)
		hud_overlay.show_callout("🔥 HANTAMAN JURUS TELAK! #%d!" % round_clashes, 1.10, Color(1.0, 0.56, 1.0))
		_trigger_slowmo(0.30, 0.16)
	elif outcome == "crit":
		arena.vfx.spawn_shockwave(pos, Color(1.0, 0.82, 0.18), 2.7)
		hud_overlay.show_callout("⚡ SERANG KRITIS! #%d!" % round_clashes, 1.00, Color(1.0, 0.88, 0.22))
		_trigger_slowmo(0.36, 0.13)
	elif outcome == "telak":
		arena.vfx.spawn_shockwave(pos, Color(1.0, 0.72, 0.20), 2.4)
		hud_overlay.show_callout("💥 BENTROK #%d TELAK!" % round_clashes, 0.95)
		_trigger_slowmo(0.38, 0.12)
	elif round_clashes >= 3 and (round_clashes % 3 == 0):
		hud_overlay.show_callout("🔥 ADU BEBAS #%d!" % round_clashes, 0.82)


func _trigger_slowmo(scale_val: float, dur: float) -> void:
	if fast_forward or _slowmo_cd > 0.0:
		return
	Engine.time_scale = scale_val
	_slowmo_timer = dur
	_slowmo_cd = CombatConfig.get_f("slowmo_cooldown", 1.55)


func _process(delta: float) -> void:
	var unscaled_dt: float = delta / maxf(0.05, Engine.time_scale)

	if _slowmo_timer > 0.0:
		_slowmo_timer -= unscaled_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 2.0 if fast_forward else 1.0
	if _slowmo_cd > 0.0:
		_slowmo_cd = maxf(0.0, _slowmo_cd - unscaled_dt)
	hud_overlay.step_callout(unscaled_dt)

	var live_decay: bool = (phase == Phase.LIVE_DUEL or phase == Phase.PRACTICE_SPIN or phase == Phase.ROUND_END)
	if player_gasing != null:
		player_gasing.step_physics(delta, live_decay)
	if ai_gasing != null:
		ai_gasing.step_physics(delta, live_decay)
	for tb in targets:
		tb.step_physics(delta)

	hud_overlay.update_rpm_cards(player_gasing, ai_gasing, player_launched, ai_launched, mode == Mode.LATIHAN)
	_update_audio_spin_hum()

	match phase:
		Phase.PREP_READY:
			_phase_wait -= unscaled_dt
			_update_aim_visuals(unscaled_dt)
			if _phase_wait <= 0.0:
				phase = Phase.SIMUL_LAUNCH
				SfxManager.play_tick(false)

		Phase.SIMUL_LAUNCH:
			launch_time_left -= unscaled_dt
			var elapsed: float = CombatConfig.get_f("launch_window_sec", 4.5) - launch_time_left

			var ceil_s: int = int(ceil(maxf(0.0, launch_time_left)))
			if ceil_s < _last_tick_sec and ceil_s > 0:
				_last_tick_sec = ceil_s
				SfxManager.play_tick(ceil_s <= 2)

			if not ai_launched and not ai_will_timeout and elapsed >= ai_launch_delay:
				_launch_ai_gasing()

			var urgent: bool = launch_time_left <= 1.8
			hud_overlay.countdown_lbl.text = "⏱ LEMPAR BARENG: %.1f dtk" % maxf(0.0, launch_time_left)
			hud_overlay.countdown_lbl.add_theme_color_override("font_color", Color(1.0, 0.30, 0.22) if urgent else UiTheme.COL_BRASS)
			hud_overlay.launch_status_lbl.text = "ANDA: %s   |   LAWAN: %s" % [
				"✓ TERLECUT" if player_launched else "SIAP...",
				"✓ TERLECUT" if ai_launched else "SIAP..."
			]

			if not player_launched:
				_update_aim_visuals(unscaled_dt)
				_step_power_bar(unscaled_dt)
			else:
				hud_ctrl.bar_value = clampf(pull_power, 0.0, 1.0)

			if launch_time_left <= 0.0 and not (player_launched and ai_launched):
				_handle_launch_timeout()

		Phase.PRACTICE_AIM:
			_update_aim_visuals(unscaled_dt)
			_step_power_bar(unscaled_dt)

		Phase.LIVE_DUEL:
			round_timer += delta
			if player_gasing != null and player_gasing.state == GasingBody.State.SPINNING:
				uri_elapsed = player_gasing.spin_time

			var s_cd_max: float = CombatConfig.get_f("serang_cooldown", 2.35)
			var b_cd_max: float = CombatConfig.get_f("bertahan_cooldown", 2.75)
			serang_cd = maxf(0.0, serang_cd - delta)
			bertahan_cd = maxf(0.0, bertahan_cd - delta)
			hud_ctrl.primary_cd_ratio = serang_cd / maxf(0.1, s_cd_max)
			hud_ctrl.sec1_cd_ratio = bertahan_cd / maxf(0.1, b_cd_max)

			# Live Skill Button indicators (Crit-Ready Glow on SERANG, Active Shield on BERTAHAN, Gauge on JURUS!)
			if player_gasing != null:
				var ref_rpm: float = maxf(player_gasing.max_rpm, ai_gasing.max_rpm if ai_gasing != null else 3200.0)
				hud_ctrl.bar_value = clampf(player_gasing.rpm / maxf(1.0, ref_rpm), 0.0, 1.0)
				hud_ctrl.bar_value_text = "%d" % int(round(player_gasing.rpm))
				if ai_gasing != null:
					hud_ctrl.bar_rival_value = clampf(ai_gasing.rpm / maxf(1.0, ref_rpm), 0.0, 1.0)
					var my_xz := Vector2(player_gasing.position.x, player_gasing.position.z)
					var dist_r: float = my_xz.distance_to(Vector2(ai_gasing.position.x, ai_gasing.position.z))
					var in_crit: bool = (serang_cd <= 0.0) and (dist_r <= CombatConfig.get_f("serang_crit_dist", 2.55) or my_xz.length() >= CombatConfig.get_f("serang_crit_slope_r", 1.85))
					hud_ctrl.primary_crit_glow = in_crit
					hud_ctrl.primary_label = "KRITIS!" if in_crit else "SERANG"
				hud_ctrl.sec1_active = player_gasing.is_guarding()
				hud_ctrl.sec1_label = "TANGKIS!" if player_gasing.is_in_parry_window() else ("PERISAI" if player_gasing.is_guarding() else "BERTAHAN")
				hud_ctrl.sec2_gauge_ratio = player_gasing.jurus_gauge
				hud_ctrl.sec2_ready = (player_gasing.jurus_gauge >= 0.999)
				hud_ctrl.sec2_label = "JURUS!" if hud_ctrl.sec2_ready else "JURUS %d%%" % int(round(player_gasing.jurus_gauge * 100.0))

			_update_live_duel_banner()

			# Player lean steering
			if player_gasing != null:
				player_gasing.apply_lean_steer(_get_steer_input(), delta)

			# Modular AI Brain tick (Telegraph -> Serang / Bertahan / Jurus!)
			var ai_ev: Dictionary = ai_brain.step(delta, ai_gasing, player_gasing)
			if String(ai_ev.get("event", "none")) != "none":
				_handle_ai_event(ai_ev)

			# Modular Clash Resolution (Newtonian + Skill Combat!)
			if player_gasing != null and ai_gasing != null:
				var col: Dictionary = ClashResolver.resolve(player_gasing, ai_gasing)
				if bool(col.get("hit", false)):
					_handle_clash_result(col)

			# Dynamic Auto-Zoom Camera tracking midpoint & distance!
			if player_gasing != null and ai_gasing != null:
				var mid: Vector3 = (player_gasing.position + ai_gasing.position) * 0.5
				var spread: float = Vector2(
					player_gasing.position.x - ai_gasing.position.x,
					player_gasing.position.z - ai_gasing.position.z
				).length()
				arena.set_cam_mode(ArenaWorld.CamMode.ACTION, mid, spread)

		Phase.PRACTICE_SPIN:
			practice_spin_t += delta
			if player_gasing != null:
				player_gasing.apply_lean_steer(_get_steer_input(), delta)
				hud_ctrl.bar_value = clampf(player_gasing.rpm / maxf(1.0, player_gasing.max_rpm), 0.0, 1.0)
				hud_ctrl.bar_value_text = "%d" % int(round(player_gasing.rpm))
				for tb in targets:
					if tb.check_hit(player_gasing):
						practice_hits += 1
						practice_score += 120
						SfxManager.play_bambu_knock()
						arena.vfx.spawn_dust(tb.position, 12, 1.0)
						arena.vfx.spawn_sparks(tb.position + Vector3(0, 0.5, 0), 10, false)
						arena.add_shake(0.35)
						hud_overlay.show_callout("🎯 KENA TARGET! +120", 0.95)
						_update_practice_hud()

			var all_down: bool = (practice_hits >= targets.size())
			if all_down or practice_spin_t > 2.8 or (player_gasing != null and not player_gasing.is_alive()):
				if all_down:
					practice_score += practice_throws_left * 80
					SfxManager.play_victory()
					hud_overlay.show_callout("🔥 SEMUA TARGET BAMBU JATUH!", 1.8)
					phase = Phase.ROUND_END
					_phase_wait = 1.9
				elif practice_throws_left <= 0:
					phase = Phase.ROUND_END
					_phase_wait = 1.4
				else:
					_enter_practice_aim()

		Phase.ROUND_END:
			_phase_wait -= unscaled_dt
			if _phase_wait <= 0.0:
				var win_target: int = CombatConfig.get_i("win_score", 3)
				if mode == Mode.LATIHAN or mode == Mode.ADU_URI:
					_complete_match_now()
				elif player_score >= win_target or ai_score >= win_target:
					_complete_match_now()
				else:
					round_num += 1
					_begin_simul_round()


func _update_aim_visuals(unscaled_dt: float) -> void:
	var steer: Vector2 = _get_steer_input()
	if steer.length() > 0.05:
		aim_xz += steer * unscaled_dt * 4.4
		if aim_xz.length() > ConeSurface.AIM_MAX_RADIUS:
			aim_xz = aim_xz.normalized() * ConeSurface.AIM_MAX_RADIUS

	var locked: bool = (aim_xz.length() < 0.85)
	if mode == Mode.LATIHAN:
		locked = false
		for tb in targets:
			if tb.standing and aim_xz.distance_to(Vector2(tb.position.x, tb.position.z)) < 0.65:
				locked = true
				break

	var start_p := Vector3(clampf(aim_xz.x * 0.35, -2.0, 2.0), 3.10, 5.65)
	arena.vfx.update_aim(start_p, aim_xz, true, _curve_value(), locked)


func _step_power_bar(unscaled_dt: float) -> void:
	if pulling_string:
		pull_power += pull_dir * unscaled_dt * 1.25
		if pull_power >= 1.0:
			pull_power = 1.0
			pull_dir = -1.0
		elif pull_power <= 0.14:
			pull_power = 0.14
			pull_dir = 1.0
	else:
		pull_power = lerpf(pull_power, 0.0, unscaled_dt * 8.0)
	hud_ctrl.bar_value = clampf(pull_power, 0.0, 1.0)
	hud_ctrl.bar_value_text = "%d%%" % int(round(pull_power * 100.0))
