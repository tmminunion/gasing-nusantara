class_name LobbyOverlay
extends Control

# modules/ui/LobbyOverlay.gd — Modul UI Lobi 3D bergaya Carousel Map (3D Ludo Style).
# Sepenuhnya terpisah dari Main.gd — berkomunikasi keluar melalui sinyal bersih!

signal play_requested(mode: MatchController.Mode, stage_idx: int)
signal bengkel_requested
signal map_changed(stage_idx: int)
signal gasing_cycled(step: int)

var selected_stage_idx: int = 0
var selected_mode: MatchController.Mode = MatchController.Mode.PANGKAH

var _stats_lbl: Label
var _sfx_btn: Button
var _bgm_btn: Button
var _bengkel_btn: Button
var _gasing_quick_lbl: Label
var _carousel_row: HBoxContainer
var _dots_row: HBoxContainer
var _mode_btns: Array[Button] = []
var _play_btn: Button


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
	_build_bottom_carousel_and_dock()


func _build_top_header() -> void:
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.08, 0.06, 0.88), UiTheme.COL_BRASS, 18, 2))
	top_panel.anchor_left = 0.0
	top_panel.anchor_right = 1.0
	top_panel.offset_left = 18.0
	top_panel.offset_top = 12.0
	top_panel.offset_right = -18.0
	top_panel.offset_bottom = 86.0
	add_child(top_panel)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 12)
	top_panel.add_child(th)

	# Left: Bengkel + Quick Gasing Switcher
	var left_tools := HBoxContainer.new()
	left_tools.add_theme_constant_override("separation", 6)
	th.add_child(left_tools)

	_bengkel_btn = Button.new()
	_bengkel_btn.text = "BENGKEL (%d)" % GasingCatalog.GASINGS.size()
	_bengkel_btn.custom_minimum_size = Vector2(148, 46)
	UiTheme.style_button(_bengkel_btn, Color(0.50, 0.28, 0.10, 0.96), UiTheme.COL_BRASS, 12, 14)
	_bengkel_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("bengkel_requested")
	)
	left_tools.add_child(_bengkel_btn)

	var prev_g := Button.new()
	prev_g.text = "◀"
	prev_g.custom_minimum_size = Vector2(40, 46)
	UiTheme.style_button(prev_g, UiTheme.COL_TEAK_MID, UiTheme.COL_CREAM, 10, 16)
	prev_g.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("gasing_cycled", -1)
	)
	left_tools.add_child(prev_g)

	var g_pill := PanelContainer.new()
	g_pill.custom_minimum_size = Vector2(190, 46)
	g_pill.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.18, 0.12, 0.08, 0.94), UiTheme.COL_BRASS_DIM, 10, 1))
	left_tools.add_child(g_pill)
	_gasing_quick_lbl = UiTheme.make_label("Panggal Nangka", 13, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	_gasing_quick_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	g_pill.add_child(_gasing_quick_lbl)

	var next_g := Button.new()
	next_g.text = "▶"
	next_g.custom_minimum_size = Vector2(40, 46)
	UiTheme.style_button(next_g, UiTheme.COL_TEAK_MID, UiTheme.COL_CREAM, 10, 16)
	next_g.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("gasing_cycled", 1)
	)
	left_tools.add_child(next_g)

	# Center: Brand Title
	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vb.add_theme_constant_override("separation", 1)
	th.add_child(title_vb)

	title_vb.add_child(UiTheme.make_label("GASING NUSANTARA", 24, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER))
	title_vb.add_child(UiTheme.make_label("PILIH MAP GELANGGANG  •  SEMUA TERBUKA", 12, Color(0.55, 0.96, 0.78), HORIZONTAL_ALIGNMENT_CENTER))

	# Right: Stats + Audio Toggle
	var right_tools := HBoxContainer.new()
	right_tools.add_theme_constant_override("separation", 8)
	th.add_child(right_tools)

	_stats_lbl = UiTheme.make_label("0 Menang • 0 Tangkis", 13, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	_stats_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right_tools.add_child(_stats_lbl)

	_sfx_btn = Button.new()
	_sfx_btn.custom_minimum_size = Vector2(72, 42)
	_sfx_btn.pressed.connect(func() -> void:
		SaveData.sfx_enabled = not SaveData.sfx_enabled
		SaveData.save_now()
		SfxManager.play_ui_click()
		refresh()
	)
	right_tools.add_child(_sfx_btn)

	_bgm_btn = Button.new()
	_bgm_btn.custom_minimum_size = Vector2(74, 42)
	_bgm_btn.pressed.connect(func() -> void:
		SaveData.bgm_enabled = not SaveData.bgm_enabled
		SaveData.save_now()
		BgmManager.apply_enabled()
		SfxManager.play_ui_click()
		refresh()
	)
	right_tools.add_child(_bgm_btn)


func _build_bottom_carousel_and_dock() -> void:
	# Explicit full remaining rect below header + ALIGNMENT_END (guarantees 100% visibility on all aspect ratios!)
	var bot_holder := MarginContainer.new()
	bot_holder.anchor_left = 0.0
	bot_holder.anchor_right = 1.0
	bot_holder.anchor_top = 0.0
	bot_holder.anchor_bottom = 1.0
	bot_holder.offset_left = 0.0
	bot_holder.offset_right = 0.0
	bot_holder.offset_top = 90.0
	bot_holder.offset_bottom = 0.0
	bot_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_holder.add_theme_constant_override("margin_left", 20)
	bot_holder.add_theme_constant_override("margin_right", 20)
	bot_holder.add_theme_constant_override("margin_bottom", 12)
	add_child(bot_holder)

	var bot_vb := VBoxContainer.new()
	bot_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_vb.alignment = BoxContainer.ALIGNMENT_END
	bot_vb.add_theme_constant_override("separation", 8)
	bot_holder.add_child(bot_vb)

	# 3-Card Map Carousel + Left/Right Arrows
	var car_shell := HBoxContainer.new()
	car_shell.alignment = BoxContainer.ALIGNMENT_CENTER
	car_shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	car_shell.add_theme_constant_override("separation", 12)
	bot_vb.add_child(car_shell)

	var btn_prev_map := Button.new()
	btn_prev_map.text = "◀"
	btn_prev_map.custom_minimum_size = Vector2(56, 122)
	UiTheme.style_button(btn_prev_map, Color(0.16, 0.12, 0.09, 0.92), UiTheme.COL_BRASS, 16, 26)
	btn_prev_map.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_pick_map((selected_stage_idx - 1 + GasingCatalog.STAGES.size()) % GasingCatalog.STAGES.size())
	)
	car_shell.add_child(btn_prev_map)

	_carousel_row = HBoxContainer.new()
	_carousel_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_carousel_row.add_theme_constant_override("separation", 12)
	car_shell.add_child(_carousel_row)

	var btn_next_map := Button.new()
	btn_next_map.text = "▶"
	btn_next_map.custom_minimum_size = Vector2(56, 122)
	UiTheme.style_button(btn_next_map, Color(0.16, 0.12, 0.09, 0.92), UiTheme.COL_BRASS, 16, 26)
	btn_next_map.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_pick_map((selected_stage_idx + 1) % GasingCatalog.STAGES.size())
	)
	car_shell.add_child(btn_next_map)

	# Dot Indicator Row
	_dots_row = HBoxContainer.new()
	_dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_dots_row.add_theme_constant_override("separation", 10)
	bot_vb.add_child(_dots_row)

	# Mode Picker + Large MAIN SEKARANG Dock
	var dock_panel := PanelContainer.new()
	dock_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dock_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.08, 0.06, 0.92), UiTheme.COL_BRASS, 18, 2))
	bot_vb.add_child(dock_panel)

	var dock_row := HBoxContainer.new()
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_row.add_theme_constant_override("separation", 10)
	dock_panel.add_child(dock_row)

	_mode_btns.clear()
	var mode_defs: Array = [
		{"mode": MatchController.Mode.PANGKAH, "label": "ADU SKILL (3 POIN)"},
		{"mode": MatchController.Mode.ADU_URI, "label": "ADU URI (STAMINA)"},
		{"mode": MatchController.Mode.LATIHAN, "label": "LATIHAN BAMBU"}
	]
	for md in mode_defs:
		var m_val: MatchController.Mode = md["mode"]
		var mb := Button.new()
		mb.text = String(md["label"])
		mb.custom_minimum_size = Vector2(198, 56)
		mb.pressed.connect(func() -> void:
			SfxManager.play_ui_click()
			selected_mode = m_val
			refresh()
		)
		dock_row.add_child(mb)
		_mode_btns.append(mb)

	_play_btn = Button.new()
	_play_btn.text = "▶  MAIN SEKARANG"
	_play_btn.custom_minimum_size = Vector2(288, 62)
	UiTheme.style_button(_play_btn, Color(0.10, 0.68, 0.40, 1.0), Color.WHITE, 16, 22)
	_play_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("play_requested", selected_mode, selected_stage_idx)
	)
	dock_row.add_child(_play_btn)


func _pick_map(idx: int) -> void:
	selected_stage_idx = clampi(idx, 0, maxi(0, GasingCatalog.STAGES.size() - 1))
	emit_signal("map_changed", selected_stage_idx)
	refresh()


func _map_accent(idx: int) -> Color:
	var accents: Array[Color] = [
		Color(0.95, 0.66, 0.22),
		Color(0.20, 0.78, 0.94),
		Color(0.24, 0.88, 0.62),
		Color(0.96, 0.42, 0.24),
		Color(0.96, 0.78, 0.26)
	]
	return accents[idx % accents.size()]


func refresh() -> void:
	if _stats_lbl == null:
		return
	_stats_lbl.text = "%d Menang • %d Tangkis" % [SaveData.wins_total, SaveData.parries_total]
	_sfx_btn.text = "SFX ON" if SaveData.sfx_enabled else "SFX OFF"
	UiTheme.style_button(_sfx_btn, UiTheme.COL_EMERALD if SaveData.sfx_enabled else Color(0.32, 0.22, 0.18), Color.WHITE, 10, 13)
	_bgm_btn.text = "BGM ON" if SaveData.bgm_enabled else "BGM OFF"
	UiTheme.style_button(_bgm_btn, UiTheme.COL_EMERALD if SaveData.bgm_enabled else Color(0.32, 0.22, 0.18), Color.WHITE, 10, 13)

	var g_info: Dictionary = GasingCatalog.get_gasing(SaveData.equipped_gasing)
	_gasing_quick_lbl.text = String(g_info["name"])
	_bengkel_btn.text = "BENGKEL (%d)" % GasingCatalog.GASINGS.size()

	var modes: Array = [MatchController.Mode.PANGKAH, MatchController.Mode.ADU_URI, MatchController.Mode.LATIHAN]
	for i in range(_mode_btns.size()):
		var is_sel: bool = (modes[i] == selected_mode)
		UiTheme.style_button(
			_mode_btns[i],
			UiTheme.COL_AMBER if is_sel else Color(0.22, 0.16, 0.12, 0.92),
			Color.WHITE if is_sel else UiTheme.COL_SUBTEXT,
			12,
			14
		)

	_rebuild_map_carousel()


func _rebuild_map_carousel() -> void:
	for ch in _carousel_row.get_children():
		ch.queue_free()

	var total_maps: int = GasingCatalog.STAGES.size()
	if total_maps <= 0:
		return
	var prev_idx: int = (selected_stage_idx - 1 + total_maps) % total_maps
	var next_idx: int = (selected_stage_idx + 1) % total_maps
	var order: Array[int] = [prev_idx, selected_stage_idx, next_idx]

	for slot_pos in range(order.size()):
		var m_idx: int = order[slot_pos]
		var is_center: bool = (slot_pos == 1)
		var st: Dictionary = GasingCatalog.STAGES[m_idx] as Dictionary
		var ai_g: Dictionary = GasingCatalog.get_gasing(String(st["ai_gasing"]))
		var acc: Color = _map_accent(m_idx)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(360, 148) if is_center else Vector2(252, 124)
		card.size_flags_vertical = Control.SIZE_SHRINK_END
		var bg_c: Color = Color(0.15, 0.10, 0.08, 0.95) if is_center else Color(0.11, 0.08, 0.07, 0.78)
		var bd_c: Color = acc if is_center else Color(acc.r, acc.g, acc.b, 0.42)
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(bg_c, bd_c, 18, 3 if is_center else 1))
		_carousel_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 5 if is_center else 3)
		card.add_child(cv)

		var top_r := HBoxContainer.new()
		cv.add_child(top_r)
		var reg_lbl := UiTheme.make_label("MAP %d  •  %s" % [m_idx + 1, String(st["region"]).to_upper()], 12 if is_center else 11, acc)
		reg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(reg_lbl)
		top_r.add_child(UiTheme.make_label("TERBUKA", 11, Color(0.38, 0.96, 0.66), HORIZONTAL_ALIGNMENT_RIGHT))

		var name_lbl := UiTheme.make_label(String(st["name"]), 20 if is_center else 16, Color.WHITE if is_center else UiTheme.COL_CREAM)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(name_lbl)

		var opp_lbl := UiTheme.make_label(
			"Jawara: %s (%s)" % [String(st["opponent"]), String(ai_g["name"])],
			13 if is_center else 11,
			UiTheme.COL_SUBTEXT
		)
		opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(opp_lbl)

		if is_center:
			cv.add_child(UiTheme.make_label("★ ARENA DIPILIH — SIAP MAIN", 12, acc, HORIZONTAL_ALIGNMENT_CENTER))
		else:
			var pick_btn := Button.new()
			pick_btn.text = "PILIH MAP INI"
			pick_btn.custom_minimum_size = Vector2(0, 32)
			UiTheme.style_button(pick_btn, Color(0.24, 0.17, 0.12, 0.94), UiTheme.COL_CREAM, 10, 12)
			var target_i: int = m_idx
			pick_btn.pressed.connect(func() -> void:
				SfxManager.play_ui_click()
				_pick_map(target_i)
			)
			cv.add_child(pick_btn)

	for ch in _dots_row.get_children():
		ch.queue_free()
	for i in range(total_maps):
		var dot := Button.new()
		var active: bool = (i == selected_stage_idx)
		dot.text = "●" if active else "○"
		dot.custom_minimum_size = Vector2(28, 22)
		dot.flat = true
		dot.focus_mode = Control.FOCUS_NONE
		dot.add_theme_font_size_override("font_size", 16 if active else 13)
		dot.add_theme_color_override("font_color", _map_accent(i) if active else Color(0.65, 0.58, 0.50, 0.65))
		var di: int = i
		dot.pressed.connect(func() -> void:
			SfxManager.play_ui_click()
			_pick_map(di)
		)
		_dots_row.add_child(dot)
