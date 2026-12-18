class_name HelpGuideModal
extends Control

# modules/ui/HelpGuideModal.gd — Panduan Singkat 3 Langkah Visual agar pemain baru langsung paham cara main!

signal closed


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.04, 0.03, 0.02, 0.76)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(960, 520)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.12, 0.08, 0.05, 0.97), UiTheme.COL_BRASS, 22, 3))
	center.add_child(card)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 14)
	card.add_child(root_vb)

	# Header
	var header := HBoxContainer.new()
	root_vb.add_child(header)
	var title := UiTheme.make_label("CARA MAIN GASING NUSANTARA", 26, UiTheme.COL_BRASS)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	var close_x := Button.new()
	close_x.text = "✕"
	close_x.custom_minimum_size = Vector2(44, 42)
	UiTheme.style_button(close_x, UiTheme.COL_CRIMSON, Color.WHITE, 12, 18)
	close_x.pressed.connect(_close)
	header.add_child(close_x)

	var sub := UiTheme.make_label(
		"Cukup ikuti 3 langkah ini — kuasai Lempar Zona Emas, Serang Kritis, & Tangkis Sempurna!",
		14,
		UiTheme.COL_SUBTEXT
	)
	root_vb.add_child(sub)

	# 3 Step Cards
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	root_vb.add_child(cols)

	cols.add_child(_make_step_card(
		"1. LEMPAR BARENG",
		"Waktu 4.5 Detik",
		Color(1.0, 0.78, 0.22),
		[
			"• Sentuh mangkok atau geser Joystick Kiri untuk memilih titik jatuh.",
			"• TAHAN tombol emas (LECUT!) atau bar kanan, lalu LEPAS tepat di ★ ZONA EMAS.",
			"• Awas telat! Jika waktu habis belum melempar, lawan langsung dapat +1 poin."
		]
	))

	cols.add_child(_make_step_card(
		"2. SERANG & TANGKIS",
		"Adu Skill Real-Time",
		Color(0.24, 0.86, 1.0),
		[
			"• Geser Joystick Kiri (GERAK) untuk mengarahkan gasingmu menabrak lawan.",
			"• Tekan ⚡ SERANG saat dekat — jika tombol menyala emas, itu SERANG KRITIS!",
			"• Saat lawan MENYALA MERAH, segera tekan 🛡️ BERTAHAN untuk TANGKIS SEMPURNA (+RPM & +42% Jurus)!"
		]
	))

	cols.add_child(_make_step_card(
		"3. JURUS & MENANG",
		"Berhenti Duluan Kalah",
		Color(0.42, 0.94, 0.62),
		[
			"• Setiap bentrokan mengisi bar 🔥 JURUS. Saat 100%, aktifkan jurus unik gasingmu!",
			"• Dinding kayu arena memantul — TIDAK ada kalah keluar gelanggang.",
			"• Gasing yang putarannya HABIS & TUMBANG DULUAN dinyatakan KALAH!"
		]
	))

	# Bottom tip & OK Button
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	root_vb.add_child(foot)

	var tip := UiTheme.make_label("💡 Tip: Coba 11 Gasing Nusantara, 3 Paku, & 3 Tali gratis di tombol GANTI / RAKIT!", 13, Color(0.98, 0.88, 0.56))
	tip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(tip)

	var ok_btn := Button.new()
	ok_btn.text = "✓  MENGERTI, SIAP MAIN!"
	ok_btn.custom_minimum_size = Vector2(260, 52)
	UiTheme.style_button(ok_btn, UiTheme.COL_EMERALD, Color.WHITE, 14, 17)
	ok_btn.pressed.connect(_close)
	foot.add_child(ok_btn)


func _make_step_card(title: String, badge: String, accent: Color, bullets: Array[String]) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.17, 0.12, 0.08, 0.94), accent, 16, 2))

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(vb)

	var b_lbl := UiTheme.make_label(badge.to_upper(), 11, accent)
	vb.add_child(b_lbl)

	var t_lbl := UiTheme.make_label(title, 18, Color.WHITE)
	vb.add_child(t_lbl)

	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(accent.r, accent.g, accent.b, 0.55)
	vb.add_child(sep)

	for b in bullets:
		var bl := UiTheme.make_label(b, 13, UiTheme.COL_CREAM)
		bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(bl)

	return p


func _close() -> void:
	SfxManager.play_ui_click()
	emit_signal("closed")
	queue_free()
