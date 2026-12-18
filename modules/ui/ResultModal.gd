class_name ResultModal
extends Control

# modules/ui/ResultModal.gd — Modul Modal Hasil Pertandingan (Menang / Kalah + Aksi Lanjut).
# Terpisah sepenuhnya dari Main.gd agar Tim UI dapat memodifikasi tampilan hasil tanpa konflik!

signal retry_requested
signal next_map_requested
signal lobby_requested


func setup(summary: Dictionary, can_advance_map: bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.02, 0.68)
	add_child(dim)

	var won: bool = bool(summary.get("won", false))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		UiTheme.COL_TEAK_DARK,
		UiTheme.COL_BRASS if won else UiTheme.COL_CRIMSON,
		22,
		3
	))
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -310.0
	card.offset_right = 310.0
	card.offset_top = -180.0
	card.offset_bottom = 180.0
	add_child(card)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 14)
	card.add_child(cv)

	cv.add_child(UiTheme.make_label(
		"JAWARA GELANGGANG!" if won else "COBA PANGKAH LAGI!",
		32,
		UiTheme.COL_BRASS if won else Color(1.0, 0.56, 0.48),
		HORIZONTAL_ALIGNMENT_CENTER
	))
	cv.add_child(UiTheme.make_label(
		String(summary.get("stage_name", "")),
		18,
		UiTheme.COL_CREAM,
		HORIZONTAL_ALIGNMENT_CENTER
	))
	cv.add_child(UiTheme.make_label(
		String(summary.get("subtitle", "")),
		16,
		UiTheme.COL_SUBTEXT,
		HORIZONTAL_ALIGNMENT_CENTER
	))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	cv.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.text = "MAIN LAGI"
	retry_btn.custom_minimum_size = Vector2(170, 58)
	UiTheme.style_button(retry_btn, UiTheme.COL_AMBER, Color.WHITE, 14, 17)
	retry_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("retry_requested")
	)
	btn_row.add_child(retry_btn)

	if can_advance_map:
		var next_btn := Button.new()
		next_btn.text = "MAP BERIKUTNYA ▶"
		next_btn.custom_minimum_size = Vector2(215, 58)
		UiTheme.style_button(next_btn, UiTheme.COL_EMERALD, Color.WHITE, 14, 16)
		next_btn.pressed.connect(func() -> void:
			SfxManager.play_ui_click()
			emit_signal("next_map_requested")
		)
		btn_row.add_child(next_btn)

	var lobby_btn := Button.new()
	lobby_btn.text = "LOBI"
	lobby_btn.custom_minimum_size = Vector2(140, 58)
	UiTheme.style_button(lobby_btn, UiTheme.COL_TEAK_MID, UiTheme.COL_CREAM, 14, 17)
	lobby_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("lobby_requested")
	)
	btn_row.add_child(lobby_btn)
