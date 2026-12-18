class_name LobbyOverlay
extends Control

# modules/ui/LobbyOverlay.gd — Modul UI Lobi 3D Nusantara yang Jelas & Intuitif (1. Gasing → 2. Mode → 3. Map → Main!).
# Memberi ruang tengah 100% lega bagi pameran Gasing 3D & Gelanggang Pendopo Nusantara!

signal play_requested(mode: MatchController.Mode, stage_idx: int)
signal bengkel_requested
signal help_requested
signal map_changed(stage_idx: int)
signal gasing_cycled(step: int)

var selected_stage_idx: int = 0
var selected_mode: MatchController.Mode = MatchController.Mode.PANGKAH

var _stats_lbl: Label
var _sfx_btn: Button
var _bgm_btn: Button

var _gasing_name_lbl: Label
var _gasing_jurus_lbl: Label
var _gasing_parts_lbl: Label
var _mini_atk_bar: ProgressBar
var _mini_uri_bar: ProgressBar
var _mini_def_bar: ProgressBar
var _bengkel_btn: Button

var _mode_cards: Array[Button] = []
var _carousel_row: HBoxContainer
var _dots_row: HBoxContainer
var _play_btn: Button
var _play_sub_lbl: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_ui()
	refresh()


func set_selection(stage_idx: int, mode: MatchController.Mode) -> void:
	selected_stage_idx = clampi(stage_idx, 0, maxi(0, GasingCatalog.STAGES.size() - 1))
	selected_mode = mode
	if is_node_ready():
		refresh()


func _build_ui() -> void:
	_build_top_header()
	_build_left_gasing_card()
	_build_right_mode_card()
	_build_bottom_carousel_and_play()


func _build_top_header() -> void:
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.10, 0.07, 0.05, 0.84), UiTheme.COL_BRASS, 16, 2))
	top_panel.anchor_left = 0.0
	top_panel.anchor_right = 1.0
	top_panel.offset_left = 16.0
	top_panel.offset_top = 10.0
	top_panel.offset_right = -16.0
	top_panel.offset_bottom = 74.0
	add_child(top_panel)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	top_panel.add_child(th)

	var brand_vb := VBoxContainer.new()
	brand_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	brand_vb.add_theme_constant_override("separation", 0)
	th.add_child(brand_vb)
	brand_vb.add_child(UiTheme.make_label("GASING NUSANTARA 3D", 21, UiTheme.COL_BRASS))
	brand_vb.add_child(UiTheme.make_label("Adu Gasing Tradisional  •  Semua Gasing & Map Terbuka", 11, Color(0.62, 0.96, 0.78)))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(spacer)

	var rec_pill := PanelContainer.new()
	rec_pill.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.17, 0.12, 0.08, 0.90), UiTheme.COL_BRASS_DIM, 12, 1))
	th.add_child(rec_pill)
	_stats_lbl = UiTheme.make_label("🏆 0 Menang  •  🛡️ 0 Tangkis", 13, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rec_pill.add_child(_stats_lbl)

	var help_btn := Button.new()
	help_btn.text = "❓ CARA MAIN"
	help_btn.custom_minimum_size = Vector2(138, 42)
	UiTheme.style_button(help_btn, Color(0.14, 0.46, 0.72, 0.96), Color.WHITE, 12, 14)
	help_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("help_requested")
	)
	th.add_child(help_btn)

	_sfx_btn = Button.new()
	_sfx_btn.custom_minimum_size = Vector2(82, 42)
	_sfx_btn.pressed.connect(func() -> void:
		SaveData.sfx_enabled = not SaveData.sfx_enabled
		SaveData.save_now()
		SfxManager.play_ui_click()
		refresh()
	)
	th.add_child(_sfx_btn)

	_bgm_btn = Button.new()
	_bgm_btn.custom_minimum_size = Vector2(86, 42)
	_bgm_btn.pressed.connect(func() -> void:
		SaveData.bgm_enabled = not SaveData.bgm_enabled
		SaveData.save_now()
		BgmManager.apply_enabled()
		SfxManager.play_ui_click()
		refresh()
	)
	th.add_child(_bgm_btn)


func _build_left_gasing_card() -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.10, 0.07, 0.05, 0.82), UiTheme.COL_BRASS_DIM, 16, 2))
	card.anchor_left = 0.0
	card.anchor_right = 0.0
	card.anchor_top = 0.0
	card.anchor_bottom = 0.0
	card.offset_left = 16.0
	card.offset_right = 294.0
	card.offset_top = 86.0
	card.offset_bottom = 372.0
	add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	card.add_child(vb)

	vb.add_child(UiTheme.make_label("1. GASING KAMU", 12, UiTheme.COL_BRASS))

	var pick_row := HBoxContainer.new()
	pick_row.add_theme_constant_override("separation", 6)
	vb.add_child(pick_row)

	var prev_g := Button.new()
	prev_g.text = "◀"
	prev_g.custom_minimum_size = Vector2(36, 40)
	UiTheme.style_button(prev_g, UiTheme.COL_TEAK_MID, UiTheme.COL_CREAM, 10, 15)
	prev_g.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("gasing_cycled", -1)
	)
	pick_row.add_child(prev_g)

	_gasing_name_lbl = UiTheme.make_label("Panggal Nangka", 15, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_gasing_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gasing_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pick_row.add_child(_gasing_name_lbl)

	var next_g := Button.new()
	next_g.text = "▶"
	next_g.custom_minimum_size = Vector2(36, 40)
	UiTheme.style_button(next_g, UiTheme.COL_TEAK_MID, UiTheme.COL_CREAM, 10, 15)
	next_g.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("gasing_cycled", 1)
	)
	pick_row.add_child(next_g)

	_gasing_jurus_lbl = UiTheme.make_label("🔥 Jurus: PANGKAH KILAT", 12, Color(0.98, 0.72, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(_gasing_jurus_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	vb.add_child(grid)

	grid.add_child(UiTheme.make_label("⚔️ Serang", 12, UiTheme.COL_SUBTEXT))
	_mini_atk_bar = UiTheme.make_stat_bar(82, 100, Color(0.95, 0.38, 0.22), 9)
	_mini_atk_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_mini_atk_bar)

	grid.add_child(UiTheme.make_label("🌀 Awet", 12, UiTheme.COL_SUBTEXT))
	_mini_uri_bar = UiTheme.make_stat_bar(84, 100, Color(0.24, 0.86, 0.56), 9)
	_mini_uri_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_mini_uri_bar)

	grid.add_child(UiTheme.make_label("🛡️ Tangkis", 12, UiTheme.COL_SUBTEXT))
	_mini_def_bar = UiTheme.make_stat_bar(84, 100, Color(0.32, 0.78, 0.98), 9)
	_mini_def_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_mini_def_bar)

	_gasing_parts_lbl = UiTheme.make_label("Paku: Besi Tumpul • Tali: Rami", 11, UiTheme.COL_SUBTEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_gasing_parts_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_gasing_parts_lbl)

	_bengkel_btn = Button.new()
	_bengkel_btn.text = "🔧 GANTI / RAKIT (11)"
	_bengkel_btn.custom_minimum_size = Vector2(0, 44)
	UiTheme.style_button(_bengkel_btn, Color(0.62, 0.36, 0.12, 0.96), Color.WHITE, 12, 14)
	_bengkel_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("bengkel_requested")
	)
	vb.add_child(_bengkel_btn)


func _build_right_mode_card() -> void:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.10, 0.07, 0.05, 0.82), UiTheme.COL_BRASS_DIM, 16, 2))
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_top = 0.0
	card.anchor_bottom = 0.0
	card.offset_left = -294.0
	card.offset_right = -16.0
	card.offset_top = 86.0
	card.offset_bottom = 372.0
	add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	vb.add_child(UiTheme.make_label("2. PILIH MODE MAIN", 12, UiTheme.COL_BRASS))

	_mode_cards.clear()
	var mode_defs: Array = [
		{
			"mode": MatchController.Mode.PANGKAH,
			"title": "⚔️ DUEL SKILL (3 Poin)",
			"desc": "Lempar bareng, serang & tangkis"
		},
		{
			"mode": MatchController.Mode.ADU_URI,
			"title": "🌀 ADU URI (Tahan Lama)",
			"desc": "Putar paling awet jadi pemenang"
		},
		{
			"mode": MatchController.Mode.LATIHAN,
			"title": "🎯 LATIHAN LEMPAR",
			"desc": "Latih Zona Emas & bidik bambu"
		}
	]
	for md in mode_defs:
		var m_val: MatchController.Mode = md["mode"]
		var mb := Button.new()
		mb.text = "%s\n%s" % [String(md["title"]), String(md["desc"])]
		mb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		mb.custom_minimum_size = Vector2(0, 68)
		mb.pressed.connect(func() -> void:
			SfxManager.play_ui_click()
			selected_mode = m_val
			refresh()
		)
		vb.add_child(mb)
		_mode_cards.append(mb)


func _build_bottom_carousel_and_play() -> void:
	# Explicit full remaining rect + ALIGNMENT_END (terjamin 100% tampil di semua rasio layar HP!)
	var bot_holder := MarginContainer.new()
	bot_holder.anchor_left = 0.0
	bot_holder.anchor_right = 1.0
	bot_holder.anchor_top = 0.0
	bot_holder.anchor_bottom = 1.0
	bot_holder.offset_left = 0.0
	bot_holder.offset_right = 0.0
	bot_holder.offset_top = 82.0
	bot_holder.offset_bottom = 0.0
	bot_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_holder.add_theme_constant_override("margin_left", 16)
	bot_holder.add_theme_constant_override("margin_right", 16)
	bot_holder.add_theme_constant_override("margin_bottom", 10)
	add_child(bot_holder)

	var bot_vb := VBoxContainer.new()
	bot_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_vb.alignment = BoxContainer.ALIGNMENT_END
	bot_vb.add_theme_constant_override("separation", 6)
	bot_holder.add_child(bot_vb)

	# 3-Card Map Carousel + Left/Right Arrows
	var car_shell := HBoxContainer.new()
	car_shell.alignment = BoxContainer.ALIGNMENT_CENTER
	car_shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	car_shell.add_theme_constant_override("separation", 10)
	bot_vb.add_child(car_shell)

	var btn_prev_map := Button.new()
	btn_prev_map.text = "◀"
	btn_prev_map.custom_minimum_size = Vector2(50, 102)
	UiTheme.style_button(btn_prev_map, Color(0.15, 0.11, 0.08, 0.92), UiTheme.COL_BRASS, 14, 24)
	btn_prev_map.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_pick_map((selected_stage_idx - 1 + GasingCatalog.STAGES.size()) % GasingCatalog.STAGES.size())
	)
	car_shell.add_child(btn_prev_map)

	_carousel_row = HBoxContainer.new()
	_carousel_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_carousel_row.add_theme_constant_override("separation", 10)
	car_shell.add_child(_carousel_row)

	var btn_next_map := Button.new()
	btn_next_map.text = "▶"
	btn_next_map.custom_minimum_size = Vector2(50, 102)
	UiTheme.style_button(btn_next_map, Color(0.15, 0.11, 0.08, 0.92), UiTheme.COL_BRASS, 14, 24)
	btn_next_map.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_pick_map((selected_stage_idx + 1) % GasingCatalog.STAGES.size())
	)
	car_shell.add_child(btn_next_map)

	# Bottom Row: Dots + Main Play CTA Dock
	var action_dock := PanelContainer.new()
	action_dock.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	action_dock.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.10, 0.07, 0.05, 0.90), UiTheme.COL_BRASS, 18, 2))
	bot_vb.add_child(action_dock)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 16)
	action_dock.add_child(dock_row)

	var left_info := VBoxContainer.new()
	left_info.alignment = BoxContainer.ALIGNMENT_CENTER
	left_info.add_theme_constant_override("separation", 2)
	dock_row.add_child(left_info)

	_dots_row = HBoxContainer.new()
	_dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_row.add_theme_constant_override("separation", 6)
	left_info.add_child(_dots_row)

	_play_sub_lbl = UiTheme.make_label("3. ARENA: Halaman Pendopo Jawa • DUEL SKILL", 12, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	left_info.add_child(_play_sub_lbl)

	_play_btn = Button.new()
	_play_btn.text = "▶   MAIN SEKARANG"
	_play_btn.custom_minimum_size = Vector2(300, 56)
	UiTheme.style_button(_play_btn, Color(0.10, 0.68, 0.40, 1.0), Color.WHITE, 14, 21)
	_play_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("play_requested", selected_mode, selected_stage_idx)
	)
	dock_row.add_child(_play_btn)


func _pick_map(idx: int) -> void:
	selected_stage_idx = clampi(idx, 0, maxi(0, GasingCatalog.STAGES.size() - 1))
	emit_signal("map_changed", selected_stage_idx)
	refresh()


func _mode_short_name(m: MatchController.Mode) -> String:
	if m == MatchController.Mode.ADU_URI:
		return "ADU URI"
	if m == MatchController.Mode.LATIHAN:
		return "LATIHAN"
	return "DUEL SKILL"


func refresh() -> void:
	if _stats_lbl == null:
		return
	_stats_lbl.text = "🏆 %d Menang  •  🛡️ %d Tangkis" % [SaveData.wins_total, SaveData.parries_total]
	_sfx_btn.text = "🔊 SFX" if SaveData.sfx_enabled else "🔇 SFX"
	UiTheme.style_button(_sfx_btn, UiTheme.COL_EMERALD if SaveData.sfx_enabled else Color(0.32, 0.22, 0.18), Color.WHITE, 10, 13)
	_bgm_btn.text = "🎵 BGM" if SaveData.bgm_enabled else "🔇 BGM"
	UiTheme.style_button(_bgm_btn, UiTheme.COL_EMERALD if SaveData.bgm_enabled else Color(0.32, 0.22, 0.18), Color.WHITE, 10, 13)

	var stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var g_info: Dictionary = GasingCatalog.get_gasing(SaveData.equipped_gasing)
	var p_info: Dictionary = GasingCatalog.get_paku(SaveData.equipped_paku)
	var t_info: Dictionary = GasingCatalog.get_tali(SaveData.equipped_tali)
	_gasing_name_lbl.text = String(g_info["name"])
	_gasing_jurus_lbl.text = "🔥 Jurus: %s" % String(stats["jurus_name"])
	_mini_atk_bar.value = float(stats["display_pangkah"])
	_mini_uri_bar.value = float(stats["display_uri"])
	_mini_def_bar.value = float(stats["display_stability"])
	_gasing_parts_lbl.text = "%s • %s" % [String(p_info["name"]), String(t_info["name"])]
	_bengkel_btn.text = "🔧 GANTI / RAKIT (%d)" % GasingCatalog.GASINGS.size()

	var modes: Array = [MatchController.Mode.PANGKAH, MatchController.Mode.ADU_URI, MatchController.Mode.LATIHAN]
	for i in range(_mode_cards.size()):
		var is_sel: bool = (modes[i] == selected_mode)
		UiTheme.style_button(
			_mode_cards[i],
			Color(0.76, 0.46, 0.12, 0.96) if is_sel else Color(0.18, 0.13, 0.10, 0.90),
			Color.WHITE if is_sel else UiTheme.COL_SUBTEXT,
			12,
			13
		)

	var st_cur: Dictionary = GasingCatalog.get_stage(selected_stage_idx)
	_play_sub_lbl.text = "3. %s  •  Mode: %s" % [String(st_cur["name"]), _mode_short_name(selected_mode)]
	LobbyMapCarousel.rebuild(_carousel_row, _dots_row, selected_stage_idx, _pick_map)
