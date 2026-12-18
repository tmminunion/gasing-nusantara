class_name MatchHudOverlay
extends Control

# modules/ui/MatchHudOverlay.gd — Modul HUD Informasi Atas, Countdown Lempar Bareng, Callout Skill, & Strip Petunjuk.
# Memberi label jelas untuk Putaran (RPM) & Bar Jurus serta pill instruksi bawah berkontras tinggi!

var stage_lbl: Label
var score_lbl: Label
var role_lbl: Label

var p_name_lbl: Label
var p_rpm_lbl: Label
var p_rpm_bar: ProgressBar
var p_jurus_lbl: Label
var p_jurus_bar: ProgressBar

var ai_name_lbl: Label
var ai_rpm_lbl: Label
var ai_rpm_bar: ProgressBar
var ai_jurus_row: HBoxContainer
var ai_jurus_lbl: Label
var ai_jurus_bar: ProgressBar

var countdown_panel: PanelContainer
var countdown_lbl: Label
var launch_status_lbl: Label

var callout_panel: PanelContainer
var callout_lbl: Label
var hint_lbl: Label

var _callout_timer: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_widgets()


func _build_widgets() -> void:
	# 1. Top Translucent Glass Bar (leaves room on far right for large 2x & Exit glass buttons!)
	var top_bar := HBoxContainer.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 16.0
	top_bar.offset_top = 8.0
	top_bar.offset_right = -156.0
	top_bar.offset_bottom = 90.0
	top_bar.add_theme_constant_override("separation", 10)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	# Player Glass Card (RPM + labelled Jurus Gauge bar)
	var p_card := PanelContainer.new()
	p_card.custom_minimum_size = Vector2(338, 82)
	p_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.06, 0.13, 0.10, 0.72), Color(0.28, 0.94, 0.62, 0.90), 16, 2))
	p_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(p_card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	p_card.add_child(pv)
	var p_row := HBoxContainer.new()
	pv.add_child(p_row)
	p_name_lbl = UiTheme.make_label("KAMU", 13, Color(0.54, 0.98, 0.76))
	p_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row.add_child(p_name_lbl)
	p_rpm_lbl = UiTheme.make_label("SIAP", 13, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	p_row.add_child(p_rpm_lbl)
	p_rpm_bar = UiTheme.make_stat_bar(0, 3600, Color(0.24, 0.90, 0.58), 11)
	pv.add_child(p_rpm_bar)

	var pj_row := HBoxContainer.new()
	pj_row.add_theme_constant_override("separation", 6)
	pv.add_child(pj_row)
	p_jurus_lbl = UiTheme.make_label("🔥 JURUS 0%", 10, Color(0.96, 0.72, 1.0))
	p_jurus_lbl.custom_minimum_size = Vector2(88, 0)
	pj_row.add_child(p_jurus_lbl)
	p_jurus_bar = UiTheme.make_stat_bar(0, 100, Color(0.92, 0.44, 1.0), 7)
	p_jurus_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_jurus_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pj_row.add_child(p_jurus_bar)

	# Center Score & Live Clash Glass Pill
	var mid_card := PanelContainer.new()
	mid_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.10, 0.07, 0.05, 0.74), Color(0.95, 0.78, 0.30, 0.92), 18, 2))
	mid_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(mid_card)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 1)
	mid_card.add_child(mv)
	stage_lbl = UiTheme.make_label("MANGKOK KERUCUT NUSANTARA", 11, UiTheme.COL_SUBTEXT, HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(stage_lbl)
	score_lbl = UiTheme.make_label("RONDE 1  •  0 - 0  (Target 3)", 19, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(score_lbl)
	role_lbl = UiTheme.make_label("BERHENTI DULUAN KALAH!", 12, Color(1.0, 0.90, 0.52), HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(role_lbl)

	# Opponent Glass Card (RPM + labelled Jurus Gauge bar)
	var ai_card := PanelContainer.new()
	ai_card.custom_minimum_size = Vector2(338, 82)
	ai_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.16, 0.07, 0.07, 0.72), Color(0.96, 0.36, 0.24, 0.90), 16, 2))
	ai_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(ai_card)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 4)
	ai_card.add_child(av)
	var a_row := HBoxContainer.new()
	av.add_child(a_row)
	ai_name_lbl = UiTheme.make_label("LAWAN", 13, Color(1.0, 0.60, 0.52))
	ai_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_row.add_child(ai_name_lbl)
	ai_rpm_lbl = UiTheme.make_label("SIAP", 13, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	a_row.add_child(ai_rpm_lbl)
	ai_rpm_bar = UiTheme.make_stat_bar(0, 3600, Color(0.96, 0.34, 0.24), 11)
	av.add_child(ai_rpm_bar)

	ai_jurus_row = HBoxContainer.new()
	ai_jurus_row.add_theme_constant_override("separation", 6)
	av.add_child(ai_jurus_row)
	ai_jurus_lbl = UiTheme.make_label("🔥 JURUS 0%", 10, Color(1.0, 0.76, 0.44))
	ai_jurus_lbl.custom_minimum_size = Vector2(88, 0)
	ai_jurus_row.add_child(ai_jurus_lbl)
	ai_jurus_bar = UiTheme.make_stat_bar(0, 100, Color(1.0, 0.58, 0.18), 7)
	ai_jurus_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ai_jurus_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ai_jurus_row.add_child(ai_jurus_bar)

	# 2. Simultaneous Launch Countdown Pill
	countdown_panel = PanelContainer.new()
	countdown_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.06, 0.04, 0.84), UiTheme.COL_BRASS, 18, 2))
	countdown_panel.anchor_left = 0.5
	countdown_panel.anchor_right = 0.5
	countdown_panel.offset_left = -238.0
	countdown_panel.offset_right = 238.0
	countdown_panel.offset_top = 98.0
	countdown_panel.offset_bottom = 172.0
	countdown_panel.visible = false
	countdown_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(countdown_panel)

	var cdv := VBoxContainer.new()
	cdv.alignment = BoxContainer.ALIGNMENT_CENTER
	cdv.add_theme_constant_override("separation", 2)
	countdown_panel.add_child(cdv)
	countdown_lbl = UiTheme.make_label("⏱ LEMPAR BARENG: 4.5 dtk", 22, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	cdv.add_child(countdown_lbl)
	launch_status_lbl = UiTheme.make_label("KAMU: SIAP   |   LAWAN: SIAP", 13, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	cdv.add_child(launch_status_lbl)

	# 3. Dramatic Dynamic-Color Skill Callout Banner
	callout_panel = PanelContainer.new()
	callout_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.13, 0.07, 0.04, 0.90), UiTheme.COL_BRASS, 20, 3))
	callout_panel.anchor_left = 0.5
	callout_panel.anchor_right = 0.5
	callout_panel.offset_left = -335.0
	callout_panel.offset_right = 335.0
	callout_panel.offset_top = 180.0
	callout_panel.offset_bottom = 242.0
	callout_panel.visible = false
	callout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(callout_panel)
	callout_lbl = UiTheme.make_label("BENTROK TELAK!", 23, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	callout_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	callout_panel.add_child(callout_lbl)

	# 4. Bottom Instruction Pill (high-contrast dark glass strip safely between Joystick & Right Buttons!)
	var hint_panel := PanelContainer.new()
	hint_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.08, 0.06, 0.04, 0.72), Color(0.92, 0.74, 0.28, 0.52), 14, 1))
	hint_panel.anchor_left = 0.0
	hint_panel.anchor_right = 1.0
	hint_panel.anchor_top = 1.0
	hint_panel.anchor_bottom = 1.0
	hint_panel.offset_left = 246.0
	hint_panel.offset_right = -402.0
	hint_panel.offset_top = -46.0
	hint_panel.offset_bottom = -8.0
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_panel)

	hint_lbl = UiTheme.make_label("", 12, Color(1.0, 0.96, 0.86), HORIZONTAL_ALIGNMENT_CENTER)
	hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_child(hint_lbl)


func show_callout(text: String, duration: float = 1.25, accent: Color = UiTheme.COL_BRASS) -> void:
	callout_lbl.text = text
	callout_lbl.add_theme_color_override("font_color", accent)
	callout_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.06, 0.04, 0.90), accent, 20, 3))
	callout_panel.visible = true
	_callout_timer = duration


func step_callout(unscaled_dt: float) -> void:
	if _callout_timer > 0.0:
		_callout_timer -= unscaled_dt
		if _callout_timer <= 0.0:
			callout_panel.visible = false


func update_rpm_cards(player_gasing: GasingBody, ai_gasing: GasingBody, player_launched: bool, ai_launched: bool, is_practice: bool) -> void:
	if player_gasing != null:
		p_rpm_bar.value = player_gasing.rpm
		var pj: int = int(round(player_gasing.jurus_gauge * 100.0))
		p_jurus_bar.value = float(pj)
		p_jurus_lbl.text = "🔥 SIAP!" if pj >= 100 else "🔥 JURUS %d%%" % pj
		p_jurus_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28) if pj >= 100 else Color(0.96, 0.72, 1.0))
		p_rpm_lbl.text = "%d RPM • %s" % [int(round(player_gasing.rpm)), player_gasing.get_status_text()]
		var pcol: Color = UiTheme.COL_BRASS
		if player_gasing.is_in_parry_window() or player_gasing.is_guarding():
			pcol = Color(0.40, 0.96, 1.0)
		elif player_gasing.is_wobbling_hard():
			pcol = Color(1.0, 0.34, 0.24)
		p_rpm_lbl.add_theme_color_override("font_color", pcol)
	else:
		p_rpm_bar.value = 0.0
		p_jurus_bar.value = 0.0
		p_jurus_lbl.text = "🔥 JURUS 0%"
		p_rpm_lbl.text = "✓ TERLECUT" if player_launched else "SIAP"
		p_rpm_lbl.add_theme_color_override("font_color", UiTheme.COL_BRASS)

	ai_jurus_row.visible = not is_practice
	if not is_practice:
		if ai_gasing != null:
			ai_rpm_bar.value = ai_gasing.rpm
			var aj: int = int(round(ai_gasing.jurus_gauge * 100.0))
			ai_jurus_bar.value = float(aj)
			ai_jurus_lbl.text = "🔥 SIAP!" if aj >= 100 else "🔥 JURUS %d%%" % aj
			ai_rpm_lbl.text = "%d RPM • %s" % [int(round(ai_gasing.rpm)), ai_gasing.get_status_text()]
			var acol: Color = UiTheme.COL_BRASS
			if ai_gasing.telegraph_timer > 0.0:
				acol = Color(1.0, 0.24, 0.18)
			elif ai_gasing.is_wobbling_hard():
				acol = Color(1.0, 0.72, 0.22)
			ai_rpm_lbl.add_theme_color_override("font_color", acol)
		else:
			ai_rpm_bar.value = 0.0
			ai_jurus_bar.value = 0.0
			ai_jurus_lbl.text = "🔥 JURUS 0%"
			ai_rpm_lbl.text = "✓ TERLECUT" if ai_launched else "SIAP"
			ai_rpm_lbl.add_theme_color_override("font_color", UiTheme.COL_BRASS)
