class_name ResultModal
extends Control

# modules/ui/ResultModal.gd — Modul Modal Hasil Pertandingan dengan 3 Kartu Statistik Jelas & Tombol Aksi Lengkap.

signal retry_requested
signal bengkel_requested
signal next_map_requested
signal lobby_requested


func setup(summary: Dictionary, can_advance_map: bool) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.02, 0.72)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var won: bool = bool(summary.get("won", false))
	var accent: Color = UiTheme.COL_BRASS if won else Color(0.96, 0.36, 0.28)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(720, 390)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(
		Color(0.12, 0.08, 0.05, 0.96),
		accent,
		22,
		3
	))
	center.add_child(card)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 14)
	card.add_child(cv)

	cv.add_child(UiTheme.make_label(
		"🏆 JAWARA GELANGGANG!" if won else "💥 KALAH — AYO BALAS!",
		30,
		accent,
		HORIZONTAL_ALIGNMENT_CENTER
	))
	cv.add_child(UiTheme.make_label(
		"%s  •  vs %s" % [String(summary.get("stage_name", "")), String(summary.get("opponent", ""))],
		16,
		UiTheme.COL_CREAM,
		HORIZONTAL_ALIGNMENT_CENTER
	))

	# 3 Stat Pill Cards
	var stat_cards: Array = summary.get("stat_cards", []) as Array
	if stat_cards.size() > 0:
		var srow := HBoxContainer.new()
		srow.alignment = BoxContainer.ALIGNMENT_CENTER
		srow.add_theme_constant_override("separation", 12)
		cv.add_child(srow)
		for sc in stat_cards:
			var sd: Dictionary = sc as Dictionary
			var sp := PanelContainer.new()
			sp.custom_minimum_size = Vector2(196, 78)
			sp.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.18, 0.12, 0.08, 0.94), UiTheme.COL_BRASS_DIM, 14, 1))
			srow.add_child(sp)
			var sv := VBoxContainer.new()
			sv.alignment = BoxContainer.ALIGNMENT_CENTER
			sv.add_theme_constant_override("separation", 2)
			sp.add_child(sv)
			sv.add_child(UiTheme.make_label(String(sd.get("label", "")), 11, UiTheme.COL_SUBTEXT, HORIZONTAL_ALIGNMENT_CENTER))
			sv.add_child(UiTheme.make_label(String(sd.get("val", "-")), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	else:
		cv.add_child(UiTheme.make_label(
			String(summary.get("subtitle", "")),
			15,
			UiTheme.COL_SUBTEXT,
			HORIZONTAL_ALIGNMENT_CENTER
		))

	var tip_txt: String = (
		"Mantap! Coba tantang gelanggang berikutnya atau uji gasing lain di Bengkel."
		if won else
		"Tip: Tahan sampai ★ Zona Emas & tekan 🛡️ BERTAHAN saat lawan menyala merah!"
	)
	cv.add_child(UiTheme.make_label(tip_txt, 13, Color(0.95, 0.86, 0.56), HORIZONTAL_ALIGNMENT_CENTER))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 10)
	cv.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.text = "🔄 MAIN LAGI"
	retry_btn.custom_minimum_size = Vector2(158, 54)
	UiTheme.style_button(retry_btn, UiTheme.COL_AMBER, Color.WHITE, 14, 15)
	retry_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("retry_requested")
	)
	btn_row.add_child(retry_btn)

	if can_advance_map:
		var next_btn := Button.new()
		next_btn.text = "▶ MAP BERIKUTNYA"
		next_btn.custom_minimum_size = Vector2(198, 54)
		UiTheme.style_button(next_btn, UiTheme.COL_EMERALD, Color.WHITE, 14, 15)
		next_btn.pressed.connect(func() -> void:
			SfxManager.play_ui_click()
			emit_signal("next_map_requested")
		)
		btn_row.add_child(next_btn)

	var bengkel_btn := Button.new()
	bengkel_btn.text = "🔧 GANTI GASING"
	bengkel_btn.custom_minimum_size = Vector2(166, 54)
	UiTheme.style_button(bengkel_btn, Color(0.20, 0.44, 0.66, 0.96), Color.WHITE, 14, 14)
	bengkel_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("bengkel_requested")
	)
	btn_row.add_child(bengkel_btn)

	var lobby_btn := Button.new()
	lobby_btn.text = "🏠 LOBI"
	lobby_btn.custom_minimum_size = Vector2(114, 54)
	UiTheme.style_button(lobby_btn, UiTheme.COL_TEAK_MID, UiTheme.COL_CREAM, 14, 15)
	lobby_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("lobby_requested")
	)
	btn_row.add_child(lobby_btn)
