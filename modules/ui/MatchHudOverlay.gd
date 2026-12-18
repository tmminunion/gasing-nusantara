class_name MatchHudOverlay
extends Control

# modules/ui/MatchHudOverlay.gd — Modul HUD Informasi Atas, Countdown Lempar Bareng, Callout Skill, & Strip Petunjuk.
# Dipisahkan dari MatchController agar tim UI dapat memodifikasi tampilan HUD tanpa menyentuh logika duel!

var stage_lbl: Label
var score_lbl: Label
var role_lbl: Label

var p_name_lbl: Label
var p_rpm_lbl: Label
var p_rpm_bar: ProgressBar
var p_jurus_bar: ProgressBar

var ai_name_lbl: Label
var ai_rpm_lbl: Label
var ai_rpm_bar: ProgressBar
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
	top_bar.offset_left = 18.0
	top_bar.offset_top = 10.0
	top_bar.offset_right = -156.0
	top_bar.offset_bottom = 88.0
	top_bar.add_theme_constant_override("separation", 10)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	# Player Glass Card (RPM + Jurus Gauge bar)
	var p_card := PanelContainer.new()
	p_card.custom_minimum_size = Vector2(330, 78)
	p_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.08, 0.14, 0.12, 0.58), Color(0.26, 0.92, 0.62, 0.88), 16, 2))
	p_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(p_card)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 4)
	p_card.add_child(pv)
	var p_row := HBoxContainer.new()
	pv.add_child(p_row)
	p_name_lbl = UiTheme.make_label("ANDA", 14, Color(0.52, 0.98, 0.74))
	p_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_row.add_child(p_name_lbl)
	p_rpm_lbl = UiTheme.make_label("SIAP", 14, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	p_row.add_child(p_rpm_lbl)
	p_rpm_bar = UiTheme.make_stat_bar(0, 3600, Color(0.24, 0.90, 0.58), 11)
	pv.add_child(p_rpm_bar)
	p_jurus_bar = UiTheme.make_stat_bar(0, 100, Color(0.92, 0.44, 1.0), 6)
	pv.add_child(p_jurus_bar)

	# Center Score & Live Clash Glass Pill
	var mid_card := PanelContainer.new()
	mid_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.10, 0.07, 0.05, 0.60), Color(0.95, 0.78, 0.30, 0.90), 18, 2))
	mid_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(mid_card)

	var mv := VBoxContainer.new()
	mv.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_theme_constant_override("separation", 1)
	mid_card.add_child(mv)
	stage_lbl = UiTheme.make_label("MANGKOK KERUCUT NUSANTARA", 12, UiTheme.COL_SUBTEXT, HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(stage_lbl)
	score_lbl = UiTheme.make_label("RONDE 1  •  0 - 0  (Target 3)", 19, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(score_lbl)
	role_lbl = UiTheme.make_label("SKILL SERANG & BERTAHAN • BERHENTI DULUAN KALAH!", 12, Color(1.0, 0.88, 0.45), HORIZONTAL_ALIGNMENT_CENTER)
	mv.add_child(role_lbl)

	# Opponent Glass Card (RPM + Jurus Gauge bar)
	var ai_card := PanelContainer.new()
	ai_card.custom_minimum_size = Vector2(330, 78)
	ai_card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.16, 0.08, 0.08, 0.58), Color(0.96, 0.34, 0.24, 0.88), 16, 2))
	ai_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(ai_card)

	var av := VBoxContainer.new()
	av.add_theme_constant_override("separation", 4)
	ai_card.add_child(av)
	var a_row := HBoxContainer.new()
	av.add_child(a_row)
	ai_name_lbl = UiTheme.make_label("LAWAN", 14, Color(1.0, 0.56, 0.48))
	ai_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a_row.add_child(ai_name_lbl)
	ai_rpm_lbl = UiTheme.make_label("SIAP", 14, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	a_row.add_child(ai_rpm_lbl)
	ai_rpm_bar = UiTheme.make_stat_bar(0, 3600, Color(0.96, 0.34, 0.24), 11)
	av.add_child(ai_rpm_bar)
	ai_jurus_bar = UiTheme.make_stat_bar(0, 100, Color(1.0, 0.58, 0.18), 6)
	av.add_child(ai_jurus_bar)

	# 2. Simultaneous Launch Countdown Pill
	countdown_panel = PanelContainer.new()
	countdown_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.12, 0.06, 0.04, 0.74), UiTheme.COL_BRASS, 18, 2))
	countdown_panel.anchor_left = 0.5
	countdown_panel.anchor_right = 0.5
	countdown_panel.offset_left = -225.0
	countdown_panel.offset_right = 225.0
	countdown_panel.offset_top = 96.0
	countdown_panel.offset_bottom = 170.0
	countdown_panel.visible = false
	countdown_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(countdown_panel)

	var cdv := VBoxContainer.new()
	cdv.alignment = BoxContainer.ALIGNMENT_CENTER
	cdv.add_theme_constant_override("separation", 2)
	countdown_panel.add_child(cdv)
	countdown_lbl = UiTheme.make_label("⏱ LEMPAR BARENG: 4.5 dtk", 23, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	cdv.add_child(countdown_lbl)
	launch_status_lbl = UiTheme.make_label("ANDA: SIAP   |   LAWAN: SIAP", 13, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	cdv.add_child(launch_status_lbl)

	# 3. Dramatic Dynamic-Color Skill Callout Banner
	callout_panel = PanelContainer.new()
	callout_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.14, 0.07, 0.04, 0.86), UiTheme.COL_BRASS, 20, 3))
	callout_panel.anchor_left = 0.5
	callout_panel.anchor_right = 0.5
	callout_panel.offset_left = -330.0
	callout_panel.offset_right = 330.0
	callout_panel.offset_top = 178.0
	callout_panel.offset_bottom = 242.0
	callout_panel.visible = false
	callout_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(callout_panel)
	callout_lbl = UiTheme.make_label("BENTROK TELAK!", 24, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_CENTER)
	callout_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	callout_panel.add_child(callout_lbl)

	# 4. Bottom Instruction Strip (positioned safely between large left joystick & large right button cluster!)
	hint_lbl = UiTheme.make_label("", 13, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_CENTER)
	hint_lbl.anchor_left = 0.0
	hint_lbl.anchor_right = 1.0
	hint_lbl.anchor_top = 1.0
	hint_lbl.anchor_bottom = 1.0
	hint_lbl.offset_left = 246.0
	hint_lbl.offset_right = -402.0
	hint_lbl.offset_top = -34.0
	hint_lbl.offset_bottom = -8.0
	hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_lbl)


func show_callout(text: String, duration: float = 1.25, accent: Color = UiTheme.COL_BRASS) -> void:
	callout_lbl.text = text
	callout_lbl.add_theme_color_override("font_color", accent)
	callout_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.12, 0.06, 0.04, 0.86), accent, 20, 3))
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
		p_jurus_bar.value = player_gasing.jurus_gauge * 100.0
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
		p_rpm_lbl.text = "TERLECUT" if player_launched else "SIAP"
		p_rpm_lbl.add_theme_color_override("font_color", UiTheme.COL_BRASS)

	if not is_practice:
		if ai_gasing != null:
			ai_rpm_bar.value = ai_gasing.rpm
			ai_jurus_bar.value = ai_gasing.jurus_gauge * 100.0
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
			ai_rpm_lbl.text = "TERLECUT" if ai_launched else "SIAP"
			ai_rpm_lbl.add_theme_color_override("font_color", UiTheme.COL_BRASS)
