class_name MatchController
extends Control

# MatchController.gd — Pengendali pertandingan penuh (Pangkah Tradisional / Turnamen, Adu Uri, & Latihan Pangkah).
# Kontrol 2 tangan Landscape 16:9: sentuh/geser arena + slider kurva di kiri, tahan-lepas Tarik Tali Sweet-Spot di kanan.

enum Mode {
	PANGKAH,
	ADU_URI,
	LATIHAN
}

enum Phase {
	INTRO,
	AI_SETUP,
	PLAYER_AIM,
	AI_THROW_WAIT,
	LIVE_SPIN,
	PRACTICE_SPIN,
	ROUND_END,
	MATCH_OVER
}

signal exit_requested
signal match_completed(summary: Dictionary)

var arena: ArenaWorld
var mode: Mode = Mode.PANGKAH
var stage: Dictionary = {}
var phase: Phase = Phase.INTRO

# Actors
var player_gasing: GasingBody
var ai_gasing: GasingBody
var targets: Array[TargetBambu] = []

# Match state
var round_num: int = 1
var player_score: int = 0
var ai_score: int = 0
var player_is_pemangkah: bool = true
var round_timer: float = 0.0
var uri_elapsed: float = 0.0
var pangkah_kos_match: int = 0
var perfect_throws: int = 0
var fast_forward: bool = false

# Practice state
var practice_throws_left: int = 5
var practice_hits: int = 0
var practice_score: int = 0
var practice_spin_t: float = 0.0

# Aim & String pull state
var aim_xz: Vector2 = Vector2.ZERO
var curve_bias: float = 0.0
var pulling_string: bool = false
var pull_power: float = 0.0
var pull_dir: float = 1.0
var dragging_aim: bool = false

# Slow-mo & transition timers
var _slowmo_timer: float = 0.0
var _phase_wait: float = 0.0
var _callout_timer: float = 0.0

# HUD references
var _hud_stage_lbl: Label
var _hud_score_lbl: Label
var _hud_role_lbl: Label
var _hud_timer_lbl: Label
var _p_rpm_bar: ProgressBar
var _p_rpm_lbl: Label
var _p_name_lbl: Label
var _ai_rpm_bar: ProgressBar
var _ai_rpm_lbl: Label
var _ai_name_lbl: Label
var _callout_panel: PanelContainer
var _callout_lbl: Label
var _hint_lbl: Label

var _left_ctrl_panel: PanelContainer
var _curve_slider: HSlider
var _lock_btn: Button

var _right_ctrl_panel: PanelContainer
var _pull_btn: Button
var _gauge_panel: Control
var _gauge_fill: ColorRect
var _gauge_sweet: ColorRect
var _gauge_marker: ColorRect
var _gauge_lbl: Label

var _fast_btn: Button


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
	# Top Center Match Header
	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(20, 14)
	top_bar.size = Vector2(1240, 84)
	top_bar.add_theme_constant_override("separation", 12)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	# Player RPM Card (Left)
	var p_card := PanelContainer.new()
	p_card.custom_minimum_size = Vector2(360, 82)
	p_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, Color(0.24, 0.82, 0.56, 0.9), 14, 2))
	top_bar.add_child(p_card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	p_card.add_child(pv)
	var p_row := HBoxContainer.new()
	pv.add_child(p_row)
	_p_name_lbl = UiTheme.make_label("ANDA", 16, Color(0.45, 0.96, 0.70))
	_p_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row.add_child(_p_name_lbl)
	_p_rpm_lbl = UiTheme.make_label("0 RPM", 16, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	p_row.add_child(_p_rpm_lbl)
	_p_rpm_bar = UiTheme.make_stat_bar(0, 3600, Color(0.22, 0.86, 0.56))
	pv.add_child(_p_rpm_bar)

	# Center Score & Mode Pill
	var mid_card := PanelContainer.new()
	mid_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS, 16, 2))
	top_bar.add_child(mid_card)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 2)
	mid_card.add_child(mv)
	_hud_stage_lbl = UiTheme.make_label("GELANGGANG NUSANTARA", 13, UiTheme.COL_SUBTEXT, HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(_hud_stage_lbl)
	var mid_row := HBoxContainer.new()
	mid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	mid_row.add_theme_constant_override("separation", 18)
	mv.add_child(mid_row)
	_hud_score_lbl = UiTheme.make_label("RONDE 1  •  0 - 0", 20, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	mid_row.add_child(_hud_score_lbl)
	_hud_timer_lbl = UiTheme.make_label("0.0 dtk", 17, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	mid_row.add_child(_hud_timer_lbl)
	_hud_role_lbl = UiTheme.make_label("GILIRAN: PEMANGKAH", 13, Color(1.0, 0.85, 0.42), HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(_hud_role_lbl)

	# Opponent RPM Card (Right) + Menu Exit button
	var ai_card := PanelContainer.new()
	ai_card.custom_minimum_size = Vector2(360, 82)
	ai_card.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, Color(0.92, 0.34, 0.24, 0.9), 14, 2))
	top_bar.add_child(ai_card)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 4)
	ai_card.add_child(av)
	var a_row := HBoxContainer.new()
	av.add_child(a_row)
	_ai_name_lbl = UiTheme.make_label("LAWAN", 16, Color(1.0, 0.56, 0.48))
	_ai_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_row.add_child(_ai_name_lbl)
	_ai_rpm_lbl = UiTheme.make_label("0 RPM", 16, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	a_row.add_child(_ai_rpm_lbl)
	_ai_rpm_bar = UiTheme.make_stat_bar(0, 3600, Color(0.92, 0.34, 0.24))
	av.add_child(_ai_rpm_bar)

	var exit_btn := Button.new()
	exit_btn.text = "✕"
	exit_btn.custom_minimum_size = Vector2(54, 54)
	exit_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(exit_btn, UiTheme.COL_CRIMSON, Color.WHITE, 14, 20)
	exit_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		Engine.time_scale = 1.0
		emit_signal("exit_requested")
	)
	top_bar.add_child(exit_btn)

	# Dramatic Center Callout Banner
	_callout_panel = PanelContainer.new()
	_callout_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.16, 0.08, 0.04, 0.94), UiTheme.COL_BRASS, 18, 3))
	_callout_panel.position = Vector2(370, 118)
	_callout_panel.size = Vector2(540, 62)
	_callout_panel.visible = false
	_callout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_callout_panel)
	_callout_lbl = UiTheme.make_label("PANGKAH TELAK!", 26, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	_callout_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_callout_panel.add_child(_callout_lbl)

	# Bottom Hint Pill
	_hint_lbl = UiTheme.make_label("Geser di gelanggang untuk membidik • Tahan TARIK TALI & lepas di Zona Emas!", 15, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_hint_lbl.position = Vector2(280, 676)
	_hint_lbl.size = Vector2(720, 32)
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hint_lbl)

	# Left Hand Controls: Curve Slider + Lock Target Assist
	_left_ctrl_panel = PanelContainer.new()
	_left_ctrl_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS_DIM, 16, 2))
	_left_ctrl_panel.position = Vector2(24, 514)
	_left_ctrl_panel.size = Vector2(276, 178)
	add_child(_left_ctrl_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 8)
	_left_ctrl_panel.add_child(lv)
	lv.add_child(UiTheme.make_label("🎯 BIDIK & KURVA", 15, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER))
	var tip_l := UiTheme.make_label("Sentuh/geser gelanggang 3D", 13, UiTheme.COL_SUBTEXT, HORIZONTAL_ALIGNMENT_CENTER)
	lv.add_child(tip_l)

	var c_row := HBoxContainer.new()
	lv.add_child(c_row)
	c_row.add_child(UiTheme.make_label("↶", 16, UiTheme.COL_CREAM))
	_curve_slider = HSlider.new()
	_curve_slider.min_value = -1.0
	_curve_slider.max_value = 1.0
	_curve_slider.step = 0.05
	_curve_slider.value = 0.0
	_curve_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_curve_slider.value_changed.connect(func(v: float) -> void: curve_bias = v)
	c_row.add_child(_curve_slider)
	c_row.add_child(UiTheme.make_label("↷", 16, UiTheme.COL_CREAM))

	_lock_btn = Button.new()
	_lock_btn.text = "🎯 KUNCI KE LAWAN"
	_lock_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_lock_btn, UiTheme.COL_TEAK_MID, UiTheme.COL_BRASS, 12, 14)
	_lock_btn.pressed.connect(_on_lock_target_pressed)
	lv.add_child(_lock_btn)

	# Right Hand Controls: Vertical String Tension Gauge + Hold-Release TARIK TALI Button
	_right_ctrl_panel = PanelContainer.new()
	_right_ctrl_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS, 18, 2))
	_right_ctrl_panel.position = Vector2(1012, 338)
	_right_ctrl_panel.size = Vector2(244, 354)
	add_child(_right_ctrl_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	_right_ctrl_panel.add_child(rv)

	_gauge_lbl = UiTheme.make_label("KETEGANGAN TALI", 14, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	rv.add_child(_gauge_lbl)

	# Custom Tension Bar container
	var g_wrap := HBoxContainer.new()
	g_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	g_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(g_wrap)

	_gauge_panel = Panel.new()
	_gauge_panel.custom_minimum_size = Vector2(56, 186)
	_gauge_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.08, 0.05, 0.03, 0.95), UiTheme.COL_BRASS_DIM, 10, 2))
	g_wrap.add_child(_gauge_panel)

	_gauge_fill = ColorRect.new()
	_gauge_fill.color = Color(0.24, 0.80, 0.50, 0.88)
	_gauge_fill.position = Vector2(6, 180)
	_gauge_fill.size = Vector2(44, 0)
	_gauge_panel.add_child(_gauge_fill)

	_gauge_sweet = ColorRect.new()
	_gauge_sweet.color = Color(1.0, 0.84, 0.22, 0.55)
	_gauge_sweet.position = Vector2(4, 16)
	_gauge_sweet.size = Vector2(48, 28)
	_gauge_panel.add_child(_gauge_sweet)

	_gauge_marker = ColorRect.new()
	_gauge_marker.color = Color.WHITE
	_gauge_marker.position = Vector2(2, 178)
	_gauge_marker.size = Vector2(52, 5)
	_gauge_panel.add_child(_gauge_marker)

	# Side legend next to gauge
	var leg := VBoxContainer.new()
	leg.alignment = BoxContainer.ALIGNMENT_CENTER
	leg.add_theme_constant_override("separation", 18)
	g_wrap.add_child(leg)
	leg.add_child(UiTheme.make_label("★ EMAS\nSempurna", 12, UiTheme.COL_BRASS))
	leg.add_child(UiTheme.make_label("● KUAT\nStabil", 12, Color(0.45, 0.92, 0.65)))
	leg.add_child(UiTheme.make_label("● PELAN\nHati-hati", 12, UiTheme.COL_SUBTEXT))

	_pull_btn = Button.new()
	_pull_btn.text = "🪢 TAHAN: TARIK TALI"
	_pull_btn.custom_minimum_size = Vector2(0, 74)
	UiTheme.style_button(_pull_btn, UiTheme.COL_AMBER, Color.WHITE, 16, 17)
	_pull_btn.button_down.connect(_on_pull_started)
	_pull_btn.button_up.connect(_on_pull_released)
	rv.add_child(_pull_btn)

	# Fast-Forward 2x button during calm Adu Uri spin
	_fast_btn = Button.new()
	_fast_btn.text = "⏩ 2× ADU URI"
	_fast_btn.position = Vector2(1060, 626)
	_fast_btn.size = Vector2(196, 56)
	UiTheme.style_button(_fast_btn, UiTheme.COL_TEAK_MID, UiTheme.COL_BRASS, 14, 16)
	_fast_btn.visible = false
	_fast_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		fast_forward = not fast_forward
		_fast_btn.text = "▶ 1× NORMAL" if fast_forward else "⏩ 2× ADU URI"
		Engine.time_scale = 2.0 if fast_forward else 1.0
	)
	add_child(_fast_btn)


func _start_new_match() -> void:
	round_num = 1
	player_score = 0
	ai_score = 0
	pangkah_kos_match = 0
	perfect_throws = 0
	fast_forward = false
	Engine.time_scale = 1.0

	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	_p_name_lbl.text = "ANDA • %s" % String(p_stats["name"])
	_p_rpm_bar.max_value = float(p_stats["max_rpm"]) * 1.1

	if mode == Mode.LATIHAN:
		_hud_stage_lbl.text = "LATIHAN PANGKAH • %s" % String(stage["name"])
		_ai_name_lbl.text = "TARGET BAMBU"
		_ai_rpm_bar.max_value = 5.0
		_start_practice_session()
	elif mode == Mode.ADU_URI:
		var ai_g: Dictionary = GasingCatalog.get_gasing(String(stage["ai_gasing"]))
		_hud_stage_lbl.text = "ADU URI (ADU AWET) • %s" % String(stage["name"])
		_ai_name_lbl.text = "%s • %s" % [String(stage["opponent"]), String(ai_g["name"])]
		_ai_rpm_bar.max_value = 3800.0
		_start_adu_uri_round()
	else:
		var ai_g2: Dictionary = GasingCatalog.get_gasing(String(stage["ai_gasing"]))
		_hud_stage_lbl.text = "%s (%s)" % [String(stage["name"]), String(stage["region"])]
		_ai_name_lbl.text = "%s • %s" % [String(stage["opponent"]), String(ai_g2["name"])]
		_ai_rpm_bar.max_value = 3800.0
		_start_pangkah_round()


func _start_pangkah_round() -> void:
	_clear_actors()
	fast_forward = false
	Engine.time_scale = 1.0
	_fast_btn.visible = false
	uri_elapsed = 0.0
	round_timer = 0.0
	pulling_string = false
	pull_power = 0.0
	curve_bias = 0.0
	_curve_slider.value = 0.0

	# Odd rounds: Player is Pemangkah (attacks AI's spinning top). Even rounds: Player is Pasang!
	player_is_pemangkah = (round_num % 2 == 1)
	_hud_score_lbl.text = "RONDE %d  •  %d - %d" % [round_num, player_score, ai_score]
	_hud_role_lbl.text = "PERAN ANDA: PEMANGKAH (HANTAM!)" if player_is_pemangkah else "PERAN ANDA: PASANG (LINGKARAN KUNING)"

	if player_is_pemangkah:
		# Spawn AI Pasang top spinning inside yellow inner circle
		_spawn_ai_gasing()
		var ai_pos := Vector2(randf_range(-1.15, 1.15), randf_range(-1.15, 0.85))
		var ai_rpm: float = float(ai_gasing.stats["max_rpm"]) * lerpf(0.76, 0.94, float(stage["ai_skill"]))
		ai_gasing.place_spinning(ai_pos, ai_rpm)
		arena.vfx.spawn_dust(ai_gasing.position, 10, 0.85)
		aim_xz = ai_pos + Vector2(randf_range(-0.45, 0.45), randf_range(-0.35, 0.35))
		_enter_player_aim(true)
		_show_callout("RONDE %d — GILIRAN MEMANGKAH!" % round_num, 1.7)
	else:
		# Player sets Pasang inside the yellow circle first!
		aim_xz = Vector2(0.0, 0.0)
		_enter_player_aim(false)
		_show_callout("RONDE %d — PASANG DI LINGKARAN KUNING!" % round_num, 1.8)


func _start_adu_uri_round() -> void:
	_clear_actors()
	fast_forward = false
	Engine.time_scale = 1.0
	_fast_btn.visible = false
	uri_elapsed = 0.0
	pulling_string = false
	pull_power = 0.0
	curve_bias = 0.0
	_curve_slider.value = 0.0
	player_is_pemangkah = false

	_hud_score_lbl.text = "ADU URI  •  REKOR %.1f dtk" % SaveData.best_uri_sec
	_hud_role_lbl.text = "LECUT SEMPURNA UNTUK PUTARAN TERLAMA!"

	_spawn_ai_gasing()
	var ai_rpm: float = float(ai_gasing.stats["max_rpm"]) * lerpf(0.80, 0.98, float(stage["ai_skill"]))
	ai_gasing.place_spinning(Vector2(1.25, -0.35), ai_rpm)
	aim_xz = Vector2(-1.15, 0.25)
	_enter_player_aim(false)
	_show_callout("ADU URI — SIAPA PALING AWET!", 1.8)


func _start_practice_session() -> void:
	_clear_actors()
	fast_forward = false
	Engine.time_scale = 1.0
	_fast_btn.visible = false
	practice_throws_left = 5
	practice_hits = 0
	practice_score = 0
	player_is_pemangkah = true

	var layout: Array[Vector2] = [
		Vector2(-1.85, -1.25),
		Vector2(-0.90, -1.85),
		Vector2(0.0, -0.35),
		Vector2(0.95, -1.80),
		Vector2(1.85, -1.20)
	]
	for p in layout:
		var tb := TargetBambu.new()
		arena.actors_root.add_child(tb)
		tb.setup(p)
		targets.append(tb)

	aim_xz = Vector2(0.0, -0.45)
	_update_practice_hud()
	_enter_player_aim(true)
	_show_callout("LATIHAN PANGKAH — 5 TARGET BAMBU!", 1.9)


func _update_practice_hud() -> void:
	_hud_score_lbl.text = "SKOR: %d  •  SISA LEMPAR: %d" % [practice_score, practice_throws_left]
	_hud_role_lbl.text = "TARGET JATUH: %d / %d" % [practice_hits, targets.size()]
	_ai_rpm_lbl.text = "%d / %d" % [practice_hits, targets.size()]
	_ai_rpm_bar.value = float(practice_hits)


func _spawn_player_gasing() -> void:
	if player_gasing != null:
		player_gasing.queue_free()
	player_gasing = GasingBody.new()
	arena.actors_root.add_child(player_gasing)
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	player_gasing.setup(true, p_stats)
	player_gasing.landed.connect(_on_gasing_landed)
	player_gasing.ring_out.connect(_on_gasing_ring_out)
	player_gasing.knocked_down.connect(_on_gasing_knocked_down)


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
	ai_gasing.landed.connect(_on_gasing_landed)
	ai_gasing.ring_out.connect(_on_gasing_ring_out)
	ai_gasing.knocked_down.connect(_on_gasing_knocked_down)


func _enter_player_aim(is_pangkah: bool) -> void:
	phase = Phase.PLAYER_AIM
	pulling_string = false
	pull_power = 0.0
	pull_dir = 1.0
	_left_ctrl_panel.visible = true
	_right_ctrl_panel.visible = true
	_fast_btn.visible = false
	_lock_btn.visible = (mode == Mode.PANGKAH and is_pangkah and ai_gasing != null) or (mode == Mode.LATIHAN)
	_lock_btn.text = "🎯 KUNCI TARGET" if mode == Mode.LATIHAN else "🎯 KUNCI KE LAWAN"
	_pull_btn.text = "🪢 TAHAN: LECUT PANGKAH" if is_pangkah else "🪢 TAHAN: PASANG GASING"
	_hint_lbl.text = (
		"Sentuh gelanggang untuk membidik gasing lawan • Tahan TARIK TALI & lepas di Zona Emas!"
		if is_pangkah else
		"Bidik dalam lingkaran kapur kuning • Lepas di Zona Emas untuk putaran tidur lelap!"
	)
	arena.set_cam_mode(ArenaWorld.CamMode.AIM)
	arena.vfx.set_aim_visible(true)
	_update_sweet_spot_ui()


func _update_sweet_spot_ui() -> void:
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var sw: float = float(p_stats.get("sweet_spot_width", 0.16))
	var center: float = 0.85
	var lo: float = clampf(center - sw * 0.5, 0.55, 0.90)
	var hi: float = clampf(center + sw * 0.5, lo + 0.06, 0.97)
	var total_h: float = 176.0
	var y_top: float = 5.0 + (1.0 - hi) * total_h
	var h_px: float = (hi - lo) * total_h
	_gauge_sweet.position = Vector2(4, y_top)
	_gauge_sweet.size = Vector2(48, h_px)


func _on_lock_target_pressed() -> void:
	SfxManager.play_ui_click()
	if mode == Mode.LATIHAN:
		for tb in targets:
			if tb.standing:
				aim_xz = Vector2(tb.position.x, tb.position.z)
				return
	elif ai_gasing != null and ai_gasing.is_alive():
		aim_xz = Vector2(ai_gasing.position.x, ai_gasing.position.z)


func _on_pull_started() -> void:
	if phase != Phase.PLAYER_AIM:
		return
	pulling_string = true
	pull_power = 0.12
	pull_dir = 1.0
	_pull_btn.text = "⚡ LEPAS DI ZONA EMAS!"


func _on_pull_released() -> void:
	if phase != Phase.PLAYER_AIM or not pulling_string:
		return
	pulling_string = false
	_execute_player_throw()


func _execute_player_throw() -> void:
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var sw: float = float(p_stats.get("sweet_spot_width", 0.16))
	var center: float = 0.85
	var lo: float = center - sw * 0.5
	var hi: float = center + sw * 0.5

	var is_perfect: bool = (pull_power >= lo and pull_power <= hi)
	var rpm_ratio: float = 0.72
	var jitter_r: float = 0.36
	if is_perfect:
		rpm_ratio = 1.08
		jitter_r = 0.04
		perfect_throws += 1
		SfxManager.play_perfect_chime()
		_show_callout("⚡ LECUTAN SEMPURNA!", 1.15)
	elif pull_power > hi:
		rpm_ratio = 0.86
		jitter_r = 0.28
		_show_callout("TERLALU TEGANG!", 0.95)
	else:
		rpm_ratio = lerpf(0.62, 0.94, clampf(pull_power / maxf(0.1, lo), 0.0, 1.0))
		jitter_r = lerpf(0.32, 0.14, clampf(pull_power / maxf(0.1, lo), 0.0, 1.0))

	jitter_r /= float(p_stats.get("accuracy_mult", 1.0))
	var land_xz: Vector2 = aim_xz + Vector2(randf_range(-jitter_r, jitter_r), randf_range(-jitter_r, jitter_r))
	if land_xz.length() > 4.65:
		land_xz = land_xz.normalized() * 4.65

	var start_pos := Vector3(clampf(land_xz.x * 0.35, -1.8, 1.8), 2.35, 5.25)
	var launch_rpm: float = float(p_stats["max_rpm"]) * rpm_ratio

	# Pasang penalty if player lands outside yellow circle during Pasang role
	if mode == Mode.PANGKAH and not player_is_pemangkah and land_xz.length() > GasingBody.ARENA_PASANG_RADIUS + 0.15:
		launch_rpm *= 0.86
		_show_callout("KELUAR LINGKARAN PASANG (-14% RPM)", 1.3)

	_spawn_player_gasing()
	var skid: float = 2.65 if (player_is_pemangkah or mode == Mode.LATIHAN) else 0.75
	player_gasing.launch_throw(start_pos, land_xz, launch_rpm, player_is_pemangkah or mode == Mode.LATIHAN, curve_bias, skid)

	SfxManager.play_whip_snap(is_perfect)
	arena.vfx.play_whip_snap(start_pos, land_xz)
	arena.vfx.set_aim_visible(false)
	_left_ctrl_panel.visible = false
	_right_ctrl_panel.visible = false
	arena.set_cam_mode(ArenaWorld.CamMode.ACTION, Vector3(land_xz.x, 0.0, land_xz.y))

	if mode == Mode.LATIHAN:
		practice_throws_left -= 1
		if is_perfect:
			practice_score += 50
		practice_spin_t = 0.0
		phase = Phase.PRACTICE_SPIN
		_update_practice_hud()
	elif mode == Mode.PANGKAH and not player_is_pemangkah:
		# Player just threw Pasang — wait for landing, then AI Pemangkah strikes!
		phase = Phase.AI_THROW_WAIT
		_phase_wait = 1.35
	else:
		phase = Phase.LIVE_SPIN
		round_timer = 0.0


func _execute_ai_pangkah_throw() -> void:
	_spawn_ai_gasing()
	var skill: float = float(stage.get("ai_skill", 0.55))
	var target_pos: Vector2 = Vector2.ZERO
	if player_gasing != null:
		target_pos = Vector2(player_gasing.position.x, player_gasing.position.z)
	var spread: float = lerpf(0.75, 0.12, skill)
	var land_xz: Vector2 = target_pos + Vector2(randf_range(-spread, spread), randf_range(-spread, spread))
	var start_pos := Vector3(clampf(land_xz.x * 0.35, -1.6, 1.6), 2.35, -5.25)
	var launch_rpm: float = float(ai_gasing.stats["max_rpm"]) * lerpf(0.80, 1.04, skill)

	ai_gasing.launch_throw(start_pos, land_xz, launch_rpm, true, randf_range(-0.35, 0.35), 2.55)
	SfxManager.play_whip_snap(skill > 0.78)
	arena.vfx.play_whip_snap(start_pos, land_xz)
	_show_callout("%s MEMANGKAH!" % String(stage["opponent"]).to_upper(), 1.2)
	phase = Phase.LIVE_SPIN
	round_timer = 0.0


func _on_gasing_landed(body: GasingBody, pos: Vector3, is_pangkah: bool) -> void:
	SfxManager.play_wood_thud(0.85 if is_pangkah else 0.55)
	arena.vfx.spawn_dust(pos, 14 if is_pangkah else 9, 1.1 if is_pangkah else 0.85)
	if is_pangkah:
		arena.vfx.spawn_shockwave(pos, Color(1.0, 0.82, 0.34), 1.8)
		arena.add_shake(0.32)


func _on_gasing_ring_out(body: GasingBody) -> void:
	if phase != Phase.LIVE_SPIN:
		return
	arena.vfx.spawn_shockwave(body.position, Color(1.0, 0.30, 0.22), 2.6)
	arena.add_shake(0.55)
	if body.is_player:
		_finish_round(false, "GASING ANDA TERPANGKAH KELUAR (RING-OUT)!")
	else:
		pangkah_kos_match += 1
		SaveData.record_pangkah_ko()
		_finish_round(true, "🔥 PANGKAH KELUAR! LAWAN TERPENTAL!")


func _on_gasing_knocked_down(body: GasingBody) -> void:
	if phase != Phase.LIVE_SPIN:
		return
	arena.vfx.spawn_dust(body.position, 14, 1.1)
	if body.is_player:
		_finish_round(false, "GASING ANDA TUMBANG!")
	else:
		if round_timer < 4.0 and player_is_pemangkah:
			pangkah_kos_match += 1
			SaveData.record_pangkah_ko()
			_finish_round(true, "💥 PANGKAH MATI! LAWAN LANGSUNG TUMBANG!")
		else:
			_finish_round(true, "🏆 MENANG ADU URI (%.1f dtk)!" % uri_elapsed)


func _finish_round(player_won: bool, banner: String) -> void:
	if phase == Phase.ROUND_END or phase == Phase.MATCH_OVER:
		return
	phase = Phase.ROUND_END
	fast_forward = false
	Engine.time_scale = 1.0
	_fast_btn.visible = false

	if player_gasing != null:
		SaveData.record_uri_time(player_gasing.spin_time)

	if mode == Mode.ADU_URI:
		_show_callout(banner, 2.2)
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
	_hud_score_lbl.text = "RONDE %d  •  %d - %d" % [round_num, player_score, ai_score]
	_show_callout(banner, 2.2)
	_phase_wait = 2.3


func _complete_match_now() -> void:
	phase = Phase.MATCH_OVER
	Engine.time_scale = 1.0
	arena.vfx.set_aim_visible(false)

	var won: bool = false
	var reward: int = 0
	var subtitle: String = ""

	if mode == Mode.LATIHAN:
		won = practice_hits >= 3
		reward = 25 + practice_hits * 18 + perfect_throws * 10
		SaveData.add_coins(reward)
		SaveData.record_practice_score(practice_score)
		subtitle = "Target Bambu Jatuh: %d / %d  •  Skor: %d" % [practice_hits, targets.size(), practice_score]
	elif mode == Mode.ADU_URI:
		won = player_score > ai_score
		reward = int(round(float(stage["reward"]) * 0.7)) if won else 25
		SaveData.add_coins(reward)
		subtitle = "Durasi Adu Uri Anda: %.1f detik  (Rekor: %.1f dtk)" % [uri_elapsed, SaveData.best_uri_sec]
	else:
		won = player_score > ai_score
		if won:
			reward = int(stage["reward"]) + pangkah_kos_match * 20
			SaveData.record_stage_win(int(stage["index"]), reward)
		else:
			reward = 25
			SaveData.add_coins(reward)
		subtitle = "Skor Akhir %d - %d  •  Pangkah KO: %d  •  Lecutan Emas: %d" % [
			player_score, ai_score, pangkah_kos_match, perfect_throws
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


func _show_callout(text: String, duration: float = 1.5) -> void:
	_callout_lbl.text = text
	_callout_panel.visible = true
	_callout_timer = duration


func _input(event: InputEvent) -> void:
	if phase != Phase.PLAYER_AIM:
		return

	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_SPACE:
			if ke.pressed and not ke.echo and not pulling_string:
				_on_pull_started()
			elif not ke.pressed and pulling_string:
				_on_pull_released()

	# Touch or Mouse aiming directly on the 3D clay arena!
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and not _is_point_over_controls(mb.position):
				dragging_aim = true
				_move_aim_from_screen(mb.position)
			elif not mb.pressed:
				dragging_aim = false
	elif event is InputEventMouseMotion and dragging_aim:
		var mm := event as InputEventMouseMotion
		_move_aim_from_screen(mm.position)


func _is_point_over_controls(pos: Vector2) -> bool:
	if _left_ctrl_panel.visible and _left_ctrl_panel.get_global_rect().has_point(pos):
		return true
	if _right_ctrl_panel.visible and _right_ctrl_panel.get_global_rect().has_point(pos):
		return true
	if pos.y < 105.0:
		return true
	return false


func _move_aim_from_screen(screen_pos: Vector2) -> void:
	var res: Dictionary = arena.screen_to_arena_xz(screen_pos)
	if not bool(res["hit"]):
		return
	var xz: Vector2 = res["xz"] as Vector2
	var max_r: float = GasingBody.ARENA_PASANG_RADIUS if (mode == Mode.PANGKAH and not player_is_pemangkah) else 4.55
	if xz.length() > max_r:
		xz = xz.normalized() * max_r
	aim_xz = xz


func _process(delta: float) -> void:
	var unscaled_dt: float = delta / maxf(0.05, Engine.time_scale)

	# Slow-motion recovery
	if _slowmo_timer > 0.0:
		_slowmo_timer -= unscaled_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 2.0 if fast_forward else 1.0

	# Callout banner auto-hide
	if _callout_timer > 0.0:
		_callout_timer -= unscaled_dt
		if _callout_timer <= 0.0:
			_callout_panel.visible = false

	# Step all actors physics (freeze RPM decay while waiting for player's throw!)
	var live_decay: bool = (phase == Phase.LIVE_SPIN or phase == Phase.PRACTICE_SPIN or phase == Phase.ROUND_END)
	if player_gasing != null:
		player_gasing.step_physics(delta, live_decay)
	if ai_gasing != null:
		ai_gasing.step_physics(delta, live_decay)
	for tb in targets:
		tb.step_physics(delta)

	# Update HUD RPM readouts
	if player_gasing != null:
		_p_rpm_bar.value = player_gasing.rpm
		_p_rpm_lbl.text = "%d RPM" % int(round(player_gasing.rpm))
	else:
		_p_rpm_bar.value = 0.0
		_p_rpm_lbl.text = "SIAP"

	if mode != Mode.LATIHAN:
		if ai_gasing != null:
			_ai_rpm_bar.value = ai_gasing.rpm
			_ai_rpm_lbl.text = "%d RPM" % int(round(ai_gasing.rpm))
		else:
			_ai_rpm_bar.value = 0.0
			_ai_rpm_lbl.text = "MENUNGGU"

	# Phase-specific updates
	match phase:
		Phase.PLAYER_AIM:
			# Keyboard WASD/Arrow aim support
			var kb := Vector2.ZERO
			if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
				kb.x -= 1.0
			if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
				kb.x += 1.0
			if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
				kb.y -= 1.0
			if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				kb.y += 1.0
			if kb.length() > 0.0:
				aim_xz += kb.normalized() * unscaled_dt * 3.8
				var mr: float = GasingBody.ARENA_PASANG_RADIUS if (mode == Mode.PANGKAH and not player_is_pemangkah) else 4.55
				if aim_xz.length() > mr:
					aim_xz = aim_xz.normalized() * mr

			# Animate string pull gauge (ping-pong!)
			if pulling_string:
				pull_power += pull_dir * unscaled_dt * 1.18
				if pull_power >= 1.0:
					pull_power = 1.0
					pull_dir = -1.0
				elif pull_power <= 0.12:
					pull_power = 0.12
					pull_dir = 1.0
			else:
				pull_power = lerpf(pull_power, 0.0, unscaled_dt * 8.0)

			var total_h: float = 176.0
			var fh: float = clampf(pull_power, 0.0, 1.0) * total_h
			_gauge_fill.position = Vector2(6, 5.0 + (total_h - fh))
			_gauge_fill.size = Vector2(44, fh)
			_gauge_marker.position = Vector2(2, 3.0 + (total_h - fh))

			# Check if reticle is locked right over target!
			var locked: bool = false
			if ai_gasing != null and ai_gasing.is_alive():
				var d: float = aim_xz.distance_to(Vector2(ai_gasing.position.x, ai_gasing.position.z))
				locked = d < (ai_gasing.get_radius() + 0.32)
			elif mode == Mode.LATIHAN:
				for tb in targets:
					if tb.standing and aim_xz.distance_to(Vector2(tb.position.x, tb.position.z)) < 0.65:
						locked = true
						break

			var start_p := Vector3(clampf(aim_xz.x * 0.35, -1.8, 1.8), 2.35, 5.25)
			arena.vfx.update_aim(start_p, aim_xz, player_is_pemangkah or mode == Mode.LATIHAN, curve_bias, locked)

		Phase.AI_THROW_WAIT:
			_phase_wait -= unscaled_dt
			if _phase_wait <= 0.0:
				_execute_ai_pangkah_throw()

		Phase.LIVE_SPIN:
			round_timer += delta
			if player_gasing != null and player_gasing.state == GasingBody.State.SPINNING:
				uri_elapsed = player_gasing.spin_time
			_hud_timer_lbl.text = "%.1f dtk" % uri_elapsed

			# Pair collision detection & dramatic Pangkah Telak slow-mo!
			if player_gasing != null and ai_gasing != null:
				var col: Dictionary = GasingBody.resolve_pair_collision(player_gasing, ai_gasing)
				if bool(col["hit"]):
					var telak: bool = bool(col["telak"])
					var pos: Vector3 = col["pos"] as Vector3
					var inten: float = float(col["intensity"])
					SfxManager.play_pangkah_clash(telak, inten)
					arena.vfx.spawn_sparks(pos, 16, telak)
					arena.vfx.spawn_dust(Vector3(pos.x, 0.0, pos.z), 12, 1.15 if telak else 0.85)
					arena.add_shake(0.75 if telak else 0.35)
					if telak:
						arena.vfx.spawn_shockwave(pos, Color(1.0, 0.72, 0.20), 2.8)
						_show_callout("💥 PANGKAH TELAK!", 1.35)
						if not fast_forward:
							Engine.time_scale = 0.24
							_slowmo_timer = 0.24

			# Enable fast-forward button once both tops settle into calm Adu Uri spin
			if round_timer > 3.2 and player_gasing != null and ai_gasing != null:
				if player_gasing.state == GasingBody.State.SPINNING and ai_gasing.state == GasingBody.State.SPINNING:
					_fast_btn.visible = true
					var mid: Vector3 = (player_gasing.position + ai_gasing.position) * 0.5
					if round_timer > 6.0 and arena.cam_mode != ArenaWorld.CamMode.URI_ORBIT:
						arena.set_cam_mode(ArenaWorld.CamMode.URI_ORBIT, mid)
					elif arena.cam_mode == ArenaWorld.CamMode.ACTION:
						arena.set_cam_mode(ArenaWorld.CamMode.ACTION, mid)

		Phase.PRACTICE_SPIN:
			practice_spin_t += delta
			_hud_timer_lbl.text = "%.1f dtk" % practice_spin_t
			if player_gasing != null:
				for tb in targets:
					if tb.check_hit(player_gasing):
						practice_hits += 1
						practice_score += 120
						SfxManager.play_bambu_knock()
						arena.vfx.spawn_dust(tb.position, 12, 1.0)
						arena.vfx.spawn_sparks(tb.position + Vector3(0, 0.5, 0), 10, false)
						arena.add_shake(0.35)
						_show_callout("🎯 KENA TARGET! +120", 1.0)
						_update_practice_hud()

			var all_down: bool = (practice_hits >= targets.size())
			if all_down or practice_spin_t > 2.6 or (player_gasing != null and not player_gasing.is_alive()):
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
					_enter_player_aim(true)

		Phase.ROUND_END:
			_phase_wait -= unscaled_dt
			if _phase_wait <= 0.0:
				if mode == Mode.LATIHAN or mode == Mode.ADU_URI:
					_complete_match_now()
				elif player_score >= 2 or ai_score >= 2:
					_complete_match_now()
				else:
					round_num += 1
					_start_pangkah_round()
