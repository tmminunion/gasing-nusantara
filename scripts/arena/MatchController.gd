class_name MatchController
extends Control

# MatchController.gd — Duel Gasing Nusantara Realistis di Arena Mangkok Kerucut!
# v1.2.0:
# - Adu Lempar Bareng (Simultaneous Timed Launch 4.5 dtk — telat lempar = lawan +1 skor!)
# - Bergantian peran Penyerang vs Penahan tiap ronde secara adil
# - Beradu Bebas Berkali-Kali di Mangkok Kerucut: Dinding kayu memantulkan balik ke tengah (TIDAK ada kalah Ring-Out!)
# - Aturan Kalah 100% Nyata: YANG GASINGNYA BERHENTI / TUMBANG DULUAN KALAH!
# - Kontrol 3D Translucent Glass Bullet Buttons + Full-Height Right Power/RPM Bar (dengan marker RPM lawan!)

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

const LAUNCH_WINDOW_SEC := 4.5
const WIN_SCORE := 3
const SERBU_COOLDOWN := 3.0
const IMBANG_COOLDOWN := 3.6
const SLOWMO_COOLDOWN := 1.65

var arena: ArenaWorld
var hud_ctrl: GasingHudControls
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
var clash_count: int = 0
var round_clashes: int = 0
var fast_forward: bool = false

# Simultaneous Launch state
var launch_time_left: float = LAUNCH_WINDOW_SEC
var player_launched: bool = false
var ai_launched: bool = false
var ai_launch_delay: float = 1.6
var ai_will_timeout: bool = false
var _last_tick_sec: int = 5

# Active Duel skills cooldowns
var serbu_cd: float = 0.0
var imbang_cd: float = 0.0
var ai_serbu_cd: float = 3.8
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
var _callout_timer: float = 0.0

# Top translucent HUD references
var _hud_stage_lbl: Label
var _hud_score_lbl: Label
var _hud_role_lbl: Label
var _p_rpm_bar: ProgressBar
var _p_rpm_lbl: Label
var _p_name_lbl: Label
var _ai_rpm_bar: ProgressBar
var _ai_rpm_lbl: Label
var _ai_name_lbl: Label
var _countdown_panel: PanelContainer
var _countdown_lbl: Label
var _launch_status_lbl: Label
var _callout_panel: PanelContainer
var _callout_lbl: Label
var _hint_lbl: Label


func setup_match(p_arena: ArenaWorld, p_mode: Mode, p_stage: Dictionary) -> void:
	arena = p_arena
	mode = p_mode
	stage = p_stage
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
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
	# 1. Translucent 3D Glass Controls + Full-Height Right Power/RPM Bar
	hud_ctrl = GasingHudControls.new()
	hud_ctrl.primary_pressed.connect(_on_primary_pressed)
	hud_ctrl.primary_released.connect(_on_primary_released)
	hud_ctrl.secondary1_pressed.connect(_on_sec1_pressed)
	hud_ctrl.secondary2_pressed.connect(_on_sec2_pressed)
	hud_ctrl.exit_pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		SfxManager.stop_spin_hum()
		Engine.time_scale = 1.0
		emit_signal("exit_requested")
	)
	hud_ctrl.arena_dragged.connect(_move_aim_from_screen)
	add_child(hud_ctrl)

	# 2. Compact Translucent Glass Top Bar (responsive across 16:9 / 20:9 Android screens!)
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 20.0
	top_bar.offset_top = 12.0
	top_bar.offset_right = -88.0
	top_bar.offset_bottom = 84.0
	top_bar.add_theme_constant_override("separation", 12)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	# Player Glass Card
	var p_card := PanelContainer.new()
	p_card.custom_minimum_size = Vector2(346, 72)
	p_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.08, 0.14, 0.12, 0.56), Color(0.26, 0.92, 0.62, 0.85), 16, 2))
	p_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(p_card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	p_card.add_child(pv)
	var p_row := HBoxContainer.new()
	pv.add_child(p_row)
	_p_name_lbl = UiTheme.make_label("ANDA", 14, Color(0.52, 0.98, 0.74))
	_p_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row.add_child(_p_name_lbl)
	_p_rpm_lbl = UiTheme.make_label("SIAP", 14, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	p_row.add_child(_p_rpm_lbl)
	_p_rpm_bar = UiTheme.make_stat_bar(0, 3600, Color(0.24, 0.90, 0.58))
	pv.add_child(_p_rpm_bar)

	# Center Score & Clash Counter Glass Pill
	var mid_card := PanelContainer.new()
	mid_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.10, 0.07, 0.05, 0.58), Color(0.95, 0.78, 0.30, 0.88), 18, 2))
	mid_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(mid_card)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 1)
	mid_card.add_child(mv)
	_hud_stage_lbl = UiTheme.make_label("MANGKOK KERUCUT NUSANTARA", 12, UiTheme.COL_SUBTEXT, HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(_hud_stage_lbl)
	_hud_score_lbl = UiTheme.make_label("RONDE 1  •  0 - 0  (Target 3)", 19, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(_hud_score_lbl)
	_hud_role_lbl = UiTheme.make_label("BERADU BEBAS • YANG BERHENTI DULUAN KALAH!", 12, Color(1.0, 0.88, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(_hud_role_lbl)

	# Opponent Glass Card
	var ai_card := PanelContainer.new()
	ai_card.custom_minimum_size = Vector2(346, 72)
	ai_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.16, 0.08, 0.08, 0.56), Color(0.96, 0.34, 0.24, 0.85), 16, 2))
	ai_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(ai_card)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 4)
	ai_card.add_child(av)
	var a_row := HBoxContainer.new()
	av.add_child(a_row)
	_ai_name_lbl = UiTheme.make_label("LAWAN", 14, Color(1.0, 0.56, 0.48))
	_ai_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_row.add_child(_ai_name_lbl)
	_ai_rpm_lbl = UiTheme.make_label("SIAP", 14, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	a_row.add_child(_ai_rpm_lbl)
	_ai_rpm_bar = UiTheme.make_stat_bar(0, 3600, Color(0.96, 0.34, 0.24))
	av.add_child(_ai_rpm_bar)

	# 3. Simultaneous Launch Countdown Pill (Top Center below HUD)
	_countdown_panel = PanelContainer.new()
	_countdown_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.12, 0.06, 0.04, 0.72), UiTheme.COL_BRASS, 18, 2))
	_countdown_panel.anchor_left = 0.5
	_countdown_panel.anchor_right = 0.5
	_countdown_panel.offset_left = -215.0
	_countdown_panel.offset_right = 215.0
	_countdown_panel.offset_top = 92.0
	_countdown_panel.offset_bottom = 166.0
	_countdown_panel.visible = false
	_countdown_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_countdown_panel)

	var cdv := VBoxContainer.new()
	cdv.alignment = BoxContainer.ALIGNMENT_CENTER
	cdv.add_theme_constant_override("separation", 2)
	_countdown_panel.add_child(cdv)
	_countdown_lbl = UiTheme.make_label("⏱ LEMPAR BARENG: 4.5 dtk", 23, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	cdv.add_child(_countdown_lbl)
	_launch_status_lbl = UiTheme.make_label("ANDA: SIAP   |   LAWAN: SIAP", 13, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	cdv.add_child(_launch_status_lbl)

	# 4. Dramatic Center Callout Banner
	_callout_panel = PanelContainer.new()
	_callout_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.14, 0.07, 0.04, 0.84), UiTheme.COL_BRASS, 20, 3))
	_callout_panel.anchor_left = 0.5
	_callout_panel.anchor_right = 0.5
	_callout_panel.offset_left = -300.0
	_callout_panel.offset_right = 300.0
	_callout_panel.offset_top = 176.0
	_callout_panel.offset_bottom = 238.0
	_callout_panel.visible = false
	_callout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_callout_panel)
	_callout_lbl = UiTheme.make_label("BENTROK TELAK!", 24, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	_callout_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout_panel.add_child(_callout_lbl)

	# 5. Subtle Bottom Instruction Strip
	_hint_lbl = UiTheme.make_label("", 14, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_hint_lbl.anchor_left = 0.0
	_hint_lbl.anchor_right = 1.0
	_hint_lbl.anchor_top = 1.0
	_hint_lbl.anchor_bottom = 1.0
	_hint_lbl.offset_left = 220.0
	_hint_lbl.offset_right = -300.0
	_hint_lbl.offset_top = -34.0
	_hint_lbl.offset_bottom = -8.0
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint_lbl)


func _start_new_match() -> void:
	round_num = 1
	player_score = 0
	ai_score = 0
	pangkah_kos_match = 0
	perfect_throws = 0
	clash_count = 0
	round_clashes = 0
	fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()

	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	_p_name_lbl.text = "ANDA • %s" % String(p_stats["name"])
	_p_rpm_bar.max_value = float(p_stats["max_rpm"]) * 1.12
	_sync_sweet_spot_bounds(p_stats)

	if mode == Mode.LATIHAN:
		_hud_stage_lbl.text = "LATIHAN MANGKOK KERUCUT • %s" % String(stage["name"])
		_ai_name_lbl.text = "TARGET BAMBU"
		_ai_rpm_bar.max_value = 5.0
		_start_practice_session()
	else:
		var ai_g: Dictionary = GasingCatalog.get_gasing(String(stage["ai_gasing"]))
		_hud_stage_lbl.text = (
			"ADU URI MANGKOK KERUCUT • %s" % String(stage["name"])
			if mode == Mode.ADU_URI else
			"ADU BEBAS MANGKOK • %s (%s)" % [String(stage["name"]), String(stage["region"])]
		)
		_ai_name_lbl.text = "%s • %s" % [String(stage["opponent"]), String(ai_g["name"])]
		_ai_rpm_bar.max_value = 3900.0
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
	serbu_cd = 0.0
	imbang_cd = 0.0
	_slowmo_cd = 0.0
	hud_ctrl.reset_inputs()
	hud_ctrl.bar_rival_value = -1.0

	# Alternate strategic roles every round, while BOTH sides launch simultaneously!
	player_is_attacker = (round_num % 2 == 1)
	if mode == Mode.ADU_URI:
		_hud_score_lbl.text = "ADU URI  •  REKOR %.1f dtk" % SaveData.best_uri_sec
		_hud_role_lbl.text = "LEMPAR BARENG! YANG BERHENTI DULUAN KALAH!"
	else:
		_hud_score_lbl.text = "RONDE %d  •  %d - %d  (Target %d)" % [round_num, player_score, ai_score, WIN_SCORE]
		_hud_role_lbl.text = (
			"PERAN ANDA: ⚔️ PENYERANG (+12% Pangkah)  vs  🛡️ PENAHAN"
			if player_is_attacker else
			"PERAN ANDA: 🛡️ PENAHAN (+12% Stabil)  vs  ⚔️ PENYERANG"
		)

	var skill: float = float(stage.get("ai_skill", 0.55))
	ai_launch_delay = randf_range(lerpf(1.75, 0.95, skill), lerpf(3.35, 2.10, skill))
	ai_will_timeout = (randf() < maxf(0.0, (0.58 - skill) * 0.24))
	launch_time_left = LAUNCH_WINDOW_SEC
	_last_tick_sec = int(ceil(LAUNCH_WINDOW_SEC))

	aim_xz = Vector2(randf_range(-0.65, 0.65), randf_range(-0.45, 0.75))
	arena.set_cam_mode(ArenaWorld.CamMode.AIM)
	arena.vfx.set_aim_visible(true)

	# Configure 3D Glass HUD for Simultaneous Launch Phase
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
	hud_ctrl.sec2_active = false

	_countdown_panel.visible = true
	_countdown_lbl.text = "SIAP... LEMPAR BARENG!"
	_launch_status_lbl.text = "ANDA: SIAP   |   LAWAN: SIAP"
	_hint_lbl.text = "Bidik lereng mangkok • Tahan Tombol Kaca Emas / Bar Kanan & LEPAS di ★ Zona Emas! (Telat = Lawan +1)"

	phase = Phase.PREP_READY
	_phase_wait = 0.65
	_show_callout(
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
	_countdown_panel.visible = false
	hud_ctrl.bar_rival_value = -1.0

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

	aim_xz = Vector2(0.0, 0.0)
	_enter_practice_aim()
	_show_callout("LATIHAN MANGKOK KERUCUT — 5 BAMBU!", 1.8)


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
	hud_ctrl.sec2_active = false
	arena.set_cam_mode(ArenaWorld.CamMode.AIM)
	arena.vfx.set_aim_visible(true)
	_update_practice_hud()
	_hint_lbl.text = "Sentuh mangkok / Joystick Kiri • Tahan Tombol Bulat Emas lalu LEPAS di ★ Zona Emas!"


func _update_practice_hud() -> void:
	_hud_score_lbl.text = "SKOR: %d  •  SISA LEMPAR: %d" % [practice_score, practice_throws_left]
	_hud_role_lbl.text = "TARGET BAMBU JATUH: %d / %d" % [practice_hits, targets.size()]
	_ai_rpm_lbl.text = "%d / %d" % [practice_hits, targets.size()]
	_ai_rpm_bar.value = float(practice_hits)


func _spawn_player_gasing() -> void:
	if player_gasing != null:
		player_gasing.queue_free()
	player_gasing = GasingBody.new()
	arena.actors_root.add_child(player_gasing)
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	player_gasing.setup(true, p_stats)
	if mode == Mode.PANGKAH:
		player_gasing.set_role_buffs(1.12 if player_is_attacker else 0.97, 0.97 if player_is_attacker else 1.12)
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
		ai_gasing.set_role_buffs(0.97 if player_is_attacker else 1.12, 1.12 if player_is_attacker else 0.97)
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
	if phase == Phase.SIMUL_LAUNCH and not player_launched:
		pulling_string = true
		pull_power = 0.14
		pull_dir = 1.0
		hud_ctrl.primary_label = "LEPAS!"
	elif phase == Phase.PRACTICE_AIM:
		pulling_string = true
		pull_power = 0.14
		pull_dir = 1.0
		hud_ctrl.primary_label = "LEPAS!"
	elif phase == Phase.LIVE_DUEL:
		_try_player_serbu()


func _on_primary_released() -> void:
	if not pulling_string:
		return
	pulling_string = false
	if phase == Phase.SIMUL_LAUNCH and not player_launched:
		_launch_player_gasing()
	elif phase == Phase.PRACTICE_AIM:
		_launch_practice_gasing()


func _on_sec1_pressed() -> void:
	SfxManager.play_ui_click()
	if phase == Phase.SIMUL_LAUNCH or phase == Phase.PRACTICE_AIM:
		if curve_mode == 0:
			curve_mode = -1
		elif curve_mode == -1:
			curve_mode = 1
		else:
			curve_mode = 0
		hud_ctrl.sec1_label = _curve_label()
	elif phase == Phase.LIVE_DUEL:
		_try_player_imbang()


func _on_sec2_pressed() -> void:
	SfxManager.play_ui_click()
	if phase == Phase.SIMUL_LAUNCH:
		if ai_gasing != null and ai_gasing.is_alive():
			aim_xz = Vector2(ai_gasing.position.x, ai_gasing.position.z) * 0.65
		else:
			aim_xz = Vector2(0.0, 0.0)
	elif phase == Phase.PRACTICE_AIM:
		for tb in targets:
			if tb.standing:
				aim_xz = Vector2(tb.position.x, tb.position.z)
				return
	elif phase == Phase.LIVE_DUEL:
		fast_forward = not fast_forward
		hud_ctrl.sec2_active = fast_forward
		hud_ctrl.sec2_label = "1×" if fast_forward else "2×"
		Engine.time_scale = 2.0 if fast_forward else 1.0


func _try_player_serbu() -> void:
	if serbu_cd > 0.0 or player_gasing == null or not player_gasing.is_alive():
		return
	var target_xz := Vector2.ZERO
	if ai_gasing != null and ai_gasing.is_alive():
		target_xz = Vector2(ai_gasing.position.x, ai_gasing.position.z)
	if player_gasing.trigger_serbu(target_xz):
		serbu_cd = SERBU_COOLDOWN
		SfxManager.play_serbu_dash()
		arena.vfx.spawn_shockwave(player_gasing.position, Color(1.0, 0.72, 0.20), 1.5)
		arena.vfx.spawn_sparks(player_gasing.position + Vector3(0, 0.45, 0), 8, false)
		arena.add_shake(0.20)
		_show_callout("⚡ SERBU PANGKAH!", 0.75)


func _try_player_imbang() -> void:
	if imbang_cd > 0.0 or player_gasing == null or not player_gasing.is_alive():
		return
	if player_gasing.trigger_imbang():
		imbang_cd = IMBANG_COOLDOWN
		SfxManager.play_perfect_chime()
		arena.vfx.spawn_shockwave(player_gasing.position, Color(0.24, 0.86, 1.0), 1.4)
		_show_callout("🛡️ IMBANG STABIL!", 0.75)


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
		_show_callout("⚡ LECUTAN SEMPURNA!", 1.0)
	elif pull_power > hi:
		rpm_ratio = 0.90
		jitter_r = 0.26
		_show_callout("TERLALU TEGANG!", 0.85)
	else:
		rpm_ratio = lerpf(0.68, 0.97, clampf(pull_power / maxf(0.1, lo), 0.0, 1.0))
		jitter_r = lerpf(0.28, 0.12, clampf(pull_power / maxf(0.1, lo), 0.0, 1.0))

	jitter_r /= float(p_stats.get("accuracy_mult", 1.0))
	var land_xz: Vector2 = aim_xz + Vector2(randf_range(-jitter_r, jitter_r), randf_range(-jitter_r, jitter_r))
	if land_xz.length() > 4.20:
		land_xz = land_xz.normalized() * 4.20

	var start_pos := Vector3(clampf(land_xz.x * 0.35, -2.0, 2.0), 3.10, 5.65)
	var launch_rpm: float = float(p_stats["max_rpm"]) * rpm_ratio

	_spawn_player_gasing()
	var skid: float = 3.6 if player_is_attacker else 2.7
	player_gasing.launch_throw(start_pos, land_xz, launch_rpm, player_is_attacker, _curve_value(), skid)

	SfxManager.play_whip_snap(is_perfect)
	arena.vfx.play_whip_snap(start_pos, land_xz)
	arena.vfx.set_aim_visible(false)

	if not ai_launched and not ai_will_timeout:
		var elapsed: float = LAUNCH_WINDOW_SEC - launch_time_left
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
	var launch_rpm: float = float(ai_gasing.stats["max_rpm"]) * lerpf(0.82, 1.05, skill)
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
	serbu_cd = 1.1
	imbang_cd = 1.0
	ai_serbu_cd = lerpf(5.4, 3.3, float(stage.get("ai_skill", 0.55)))
	_countdown_panel.visible = false
	arena.vfx.set_aim_visible(false)
	arena.set_cam_mode(ArenaWorld.CamMode.ACTION, Vector3.ZERO, 3.8)

	# Switch 3D Glass Controls into Free Multi-Clash Duel Mode!
	hud_ctrl.is_launch_phase = false
	hud_ctrl.bar_mode_rpm = true
	hud_ctrl.bar_label_top = "RPM"
	hud_ctrl.primary_label = "SERBU!"
	hud_ctrl.primary_color = Color(1.0, 0.44, 0.14)
	hud_ctrl.sec1_icon = "shield"
	hud_ctrl.sec1_label = "IMBANG"
	hud_ctrl.sec2_icon = "fast"
	hud_ctrl.sec2_label = "2×"
	hud_ctrl.sec2_active = false
	_update_live_duel_banner()
	_hint_lbl.text = "Gasing beradu bebas di mangkok! Pantulan dinding TIDAK kalah — yang berhenti duluan kalah! (Garis merah = RPM Lawan)"


func _update_live_duel_banner() -> void:
	if mode == Mode.ADU_URI:
		_hud_role_lbl.text = "💥 BENTROK: %d×  •  ⏱ %.1f dtk  •  SIAPA PALING AWET!" % [round_clashes, uri_elapsed]
	else:
		_hud_role_lbl.text = "💥 BENTROK RONDE INI: %d×  •  YANG BERHENTI DULUAN KALAH!" % round_clashes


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
		_show_callout("⚡ LECUTAN SEMPURNA! +50", 1.0)

	var land_xz: Vector2 = aim_xz
	if land_xz.length() > 4.20:
		land_xz = land_xz.normalized() * 4.20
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
	hud_ctrl.primary_label = "SERBU!"
	arena.set_cam_mode(ArenaWorld.CamMode.ACTION, Vector3(land_xz.x, 0.0, land_xz.y), 3.4)
	phase = Phase.PRACTICE_SPIN
	_update_practice_hud()


func _handle_launch_timeout() -> void:
	pulling_string = false
	arena.vfx.set_aim_visible(false)
	_countdown_panel.visible = false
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
	# Realistic wooden rim bounce! Never eliminates the top — bounces back down into the cone bowl!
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

	# Photo-finish guard: if the rival ALSO already toppled in the same split-second, compare remaining RPM!
	var rival: GasingBody = ai_gasing if body.is_player else player_gasing
	if rival != null and not rival.is_alive():
		var p_rpm: float = player_gasing.rpm if player_gasing != null else 0.0
		var a_rpm: float = ai_gasing.rpm if ai_gasing != null else 0.0
		if p_rpm >= a_rpm:
			pangkah_kos_match += 1
			SaveData.record_pangkah_ko()
			_finish_round(true, "⚡ PHOTO-FINISH! ANDA MASIH BERPUTAR LEBIH LAMA! (%d× BENTROK)" % round_clashes)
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
	_countdown_panel.visible = false

	if player_gasing != null:
		SaveData.record_uri_time(player_gasing.spin_time)

	if mode == Mode.ADU_URI:
		_show_callout(banner, 2.3)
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
	_hud_score_lbl.text = "RONDE %d  •  %d - %d  (Target %d)" % [round_num, player_score, ai_score, WIN_SCORE]
	_show_callout(banner, 2.2)
	_phase_wait = 2.3


func _complete_match_now() -> void:
	phase = Phase.MATCH_OVER
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	hud_ctrl.controls_enabled = false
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
		reward = int(round(float(stage["reward"]) * 0.75)) if won else 30
		SaveData.add_coins(reward)
		subtitle = "Durasi Adu Uri: %.1f dtk  •  Bentrok: %d×  (Rekor %.1f dtk)" % [uri_elapsed, clash_count, SaveData.best_uri_sec]
	else:
		won = player_score > ai_score
		if won:
			reward = int(stage["reward"]) + pangkah_kos_match * 20
			SaveData.record_stage_win(int(stage["index"]), reward)
		else:
			reward = 30
			SaveData.add_coins(reward)
		subtitle = "Skor %d - %d  •  Total Bentrok: %d×  •  Menang Putaran: %d  •  Lecutan ★: %d" % [
			player_score, ai_score, clash_count, pangkah_kos_match, perfect_throws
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


func _show_callout(text: String, duration: float = 1.3) -> void:
	_callout_lbl.text = text
	_callout_panel.visible = true
	_callout_timer = duration


func _move_aim_from_screen(screen_pos: Vector2) -> void:
	if phase != Phase.SIMUL_LAUNCH and phase != Phase.PRACTICE_AIM:
		return
	if phase == Phase.SIMUL_LAUNCH and player_launched:
		return
	var res: Dictionary = arena.screen_to_arena_xz(screen_pos)
	if not bool(res["hit"]):
		return
	var xz: Vector2 = res["xz"] as Vector2
	if xz.length() > 4.20:
		xz = xz.normalized() * 4.20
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


func _update_top_rpm_cards() -> void:
	if player_gasing != null:
		_p_rpm_bar.value = player_gasing.rpm
		var st_p: String = player_gasing.get_status_text()
		_p_rpm_lbl.text = "%d RPM • %s" % [int(round(player_gasing.rpm)), st_p]
		_p_rpm_lbl.add_theme_color_override(
			"font_color",
			Color(1.0, 0.34, 0.24) if player_gasing.is_wobbling_hard() else UiTheme.COL_BRASS
		)
	else:
		_p_rpm_bar.value = 0.0
		_p_rpm_lbl.text = "TERLECUT" if player_launched else "SIAP"
		_p_rpm_lbl.add_theme_color_override("font_color", UiTheme.COL_BRASS)

	if mode != Mode.LATIHAN:
		if ai_gasing != null:
			_ai_rpm_bar.value = ai_gasing.rpm
			var st_a: String = ai_gasing.get_status_text()
			_ai_rpm_lbl.text = "%d RPM • %s" % [int(round(ai_gasing.rpm)), st_a]
			_ai_rpm_lbl.add_theme_color_override(
				"font_color",
				Color(1.0, 0.72, 0.22) if ai_gasing.is_wobbling_hard() else UiTheme.COL_BRASS
			)
		else:
			_ai_rpm_bar.value = 0.0
			_ai_rpm_lbl.text = "TERLECUT" if ai_launched else "SIAP"
			_ai_rpm_lbl.add_theme_color_override("font_color", UiTheme.COL_BRASS)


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
	var allow_hum: bool = spinning_any and (phase == Phase.LIVE_DUEL or phase == Phase.PRACTICE_SPIN)
	SfxManager.update_spin_hum(best_ratio, max_wob, allow_hum)


func _process(delta: float) -> void:
	var unscaled_dt: float = delta / maxf(0.05, Engine.time_scale)

	if _slowmo_timer > 0.0:
		_slowmo_timer -= unscaled_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 2.0 if fast_forward else 1.0

	if _slowmo_cd > 0.0:
		_slowmo_cd = maxf(0.0, _slowmo_cd - unscaled_dt)

	if _callout_timer > 0.0:
		_callout_timer -= unscaled_dt
		if _callout_timer <= 0.0:
			_callout_panel.visible = false

	# Step physics (freeze decay until both are in LIVE_DUEL so early thrower isn't unfairly drained!)
	var live_decay: bool = (phase == Phase.LIVE_DUEL or phase == Phase.PRACTICE_SPIN or phase == Phase.ROUND_END)
	if player_gasing != null:
		player_gasing.step_physics(delta, live_decay)
	if ai_gasing != null:
		ai_gasing.step_physics(delta, live_decay)
	for tb in targets:
		tb.step_physics(delta)

	_update_top_rpm_cards()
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
			var elapsed: float = LAUNCH_WINDOW_SEC - launch_time_left

			var ceil_s: int = int(ceil(maxf(0.0, launch_time_left)))
			if ceil_s < _last_tick_sec and ceil_s > 0:
				_last_tick_sec = ceil_s
				SfxManager.play_tick(ceil_s <= 2)

			if not ai_launched and not ai_will_timeout and elapsed >= ai_launch_delay:
				_launch_ai_gasing()

			var urgent: bool = launch_time_left <= 1.8
			_countdown_lbl.text = "⏱ LEMPAR BARENG: %.1f dtk" % maxf(0.0, launch_time_left)
			_countdown_lbl.add_theme_color_override("font_color", Color(1.0, 0.30, 0.22) if urgent else UiTheme.COL_BRASS)
			_launch_status_lbl.text = "ANDA: %s   |   LAWAN: %s" % [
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

			# Update skill cooldowns & Full-Height RPM Bar (including Rival RPM red marker!)
			serbu_cd = maxf(0.0, serbu_cd - delta)
			imbang_cd = maxf(0.0, imbang_cd - delta)
			hud_ctrl.primary_cd_ratio = serbu_cd / SERBU_COOLDOWN
			hud_ctrl.sec1_cd_ratio = imbang_cd / IMBANG_COOLDOWN
			if player_gasing != null:
				var ref_rpm: float = maxf(player_gasing.max_rpm, ai_gasing.max_rpm if ai_gasing != null else 3200.0)
				hud_ctrl.bar_value = clampf(player_gasing.rpm / maxf(1.0, ref_rpm), 0.0, 1.0)
				hud_ctrl.bar_value_text = "%d" % int(round(player_gasing.rpm))
				if ai_gasing != null:
					hud_ctrl.bar_rival_value = clampf(ai_gasing.rpm / maxf(1.0, ref_rpm), 0.0, 1.0)
			_update_live_duel_banner()

			# Subtle player lean bias on the cone bowl (authentic free-spin feel!)
			var steer: Vector2 = _get_steer_input()
			if player_gasing != null:
				player_gasing.apply_lean_steer(steer, delta)

			# Natural AI physics: mostly lets the cone bowl carry free clashes, with occasional tactical lunges!
			if ai_gasing != null and player_gasing != null and ai_gasing.state == GasingBody.State.SPINNING and player_gasing.state == GasingBody.State.SPINNING:
				var skill: float = float(stage.get("ai_skill", 0.55))
				var to_player := Vector2(player_gasing.position.x - ai_gasing.position.x, player_gasing.position.z - ai_gasing.position.z)
				if to_player.length() > 1.8:
					ai_gasing.apply_lean_steer(to_player.normalized() * lerpf(0.18, 0.44, skill), delta)
				ai_serbu_cd -= delta
				if ai_serbu_cd <= 0.0 and to_player.length() > 1.2 and to_player.length() < 3.8 and ai_gasing.rpm > 950.0:
					ai_serbu_cd = lerpf(5.6, 3.3, skill)
					if ai_gasing.trigger_serbu(Vector2(player_gasing.position.x, player_gasing.position.z)):
						SfxManager.play_serbu_dash()
						arena.vfx.spawn_shockwave(ai_gasing.position, Color(1.0, 0.34, 0.22), 1.45)

			# Free Multi-Clash Cone Bowl Collision!
			if player_gasing != null and ai_gasing != null:
				var col: Dictionary = GasingBody.resolve_pair_collision(player_gasing, ai_gasing)
				if bool(col["hit"]):
					clash_count += 1
					round_clashes += 1
					var telak: bool = bool(col["telak"])
					var pos: Vector3 = col["pos"] as Vector3
					var inten: float = float(col["intensity"])
					SfxManager.play_pangkah_clash(telak, inten)
					arena.vfx.spawn_sparks(pos, 14 if telak else 9, telak)
					arena.vfx.spawn_dust(Vector3(pos.x, GasingBody.bowl_y(Vector2(pos.x, pos.z).length()), pos.z), 9, 1.05 if telak else 0.72)
					arena.add_shake(0.58 if telak else 0.30)
					_update_live_duel_banner()
					if telak:
						arena.vfx.spawn_shockwave(pos, Color(1.0, 0.72, 0.20), 2.5)
						_show_callout("💥 BENTROK #%d TELAK!" % round_clashes, 0.95)
						if not fast_forward and _slowmo_cd <= 0.0:
							Engine.time_scale = 0.36
							_slowmo_timer = 0.13
							_slowmo_cd = SLOWMO_COOLDOWN
					elif round_clashes >= 3 and (round_clashes % 3 == 0):
						_show_callout("🔥 ADU BEBAS #%d!" % round_clashes, 0.85)

			# Dynamic zoom camera follows midpoint & closes in dramatically when both tops clash/wobble closely!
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
						_show_callout("🎯 KENA TARGET! +120", 0.95)
						_update_practice_hud()

			var all_down: bool = (practice_hits >= targets.size())
			if all_down or practice_spin_t > 2.8 or (player_gasing != null and not player_gasing.is_alive()):
				if all_down:
					practice_score += practice_throws_left * 80
					SfxManager.play_victory()
					_show_callout("🔥 SEMUA TARGET BAMBU JATUH!", 1.8)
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
				if mode == Mode.LATIHAN or mode == Mode.ADU_URI:
					_complete_match_now()
				elif player_score >= WIN_SCORE or ai_score >= WIN_SCORE:
					_complete_match_now()
				else:
					round_num += 1
					_begin_simul_round()


func _update_aim_visuals(unscaled_dt: float) -> void:
	var steer: Vector2 = _get_steer_input()
	if steer.length() > 0.05:
		aim_xz += steer * unscaled_dt * 4.4
		if aim_xz.length() > 4.20:
			aim_xz = aim_xz.normalized() * 4.20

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
