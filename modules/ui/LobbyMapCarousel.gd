class_name LobbyMapCarousel
extends RefCounted

# modules/ui/LobbyMapCarousel.gd — Pembangun 3 Kartu Map Carousel & Indikator Titik di Lobi 3D.
# Dipisahkan dari LobbyOverlay agar perubahan tampilan kartu gelanggang tetap ringkas & bebas konflik!


static func map_accent(idx: int) -> Color:
	var accents: Array[Color] = [
		Color(0.95, 0.68, 0.24),
		Color(0.20, 0.80, 0.94),
		Color(0.96, 0.72, 0.28),
		Color(0.96, 0.42, 0.24),
		Color(0.96, 0.62, 0.32)
	]
	return accents[idx % accents.size()]


static func rebuild(carousel_row: HBoxContainer, dots_row: HBoxContainer, selected_idx: int, on_pick: Callable) -> void:
	for ch in carousel_row.get_children():
		ch.queue_free()

	var total_maps: int = GasingCatalog.STAGES.size()
	if total_maps <= 0:
		return
	var prev_idx: int = (selected_idx - 1 + total_maps) % total_maps
	var next_idx: int = (selected_idx + 1) % total_maps
	var order: Array[int] = [prev_idx, selected_idx, next_idx]

	for slot_pos in range(order.size()):
		var m_idx: int = order[slot_pos]
		var is_center: bool = (slot_pos == 1)
		var st: Dictionary = GasingCatalog.STAGES[m_idx] as Dictionary
		var ai_g: Dictionary = GasingCatalog.get_gasing(String(st["ai_gasing"]))
		var acc: Color = map_accent(m_idx)
		var stars: int = int(st.get("stars", m_idx + 1))
		var diff_txt: String = "%s %s" % ["★".repeat(clampi(stars, 1, 5)), String(st.get("difficulty_label", ""))]

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(368, 122) if is_center else Vector2(246, 102)
		card.size_flags_vertical = Control.SIZE_SHRINK_END
		var bg_c: Color = Color(0.14, 0.10, 0.07, 0.94) if is_center else Color(0.10, 0.07, 0.06, 0.78)
		var bd_c: Color = acc if is_center else Color(acc.r, acc.g, acc.b, 0.42)
		card.add_theme_stylebox_override("panel", UiTheme.make_panel(bg_c, bd_c, 16, 3 if is_center else 1))
		carousel_row.add_child(card)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 3 if is_center else 2)
		card.add_child(cv)

		var top_r := HBoxContainer.new()
		cv.add_child(top_r)
		var reg_lbl := UiTheme.make_label("MAP %d • %s" % [m_idx + 1, String(st["region"]).to_upper()], 11, acc)
		reg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(reg_lbl)
		top_r.add_child(UiTheme.make_label(diff_txt, 11, Color(1.0, 0.88, 0.40), HORIZONTAL_ALIGNMENT_RIGHT))

		var name_lbl := UiTheme.make_label(String(st["name"]), 18 if is_center else 14, Color.WHITE if is_center else UiTheme.COL_CREAM)
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(name_lbl)

		var opp_lbl := UiTheme.make_label(
			"Lawan: %s (%s)" % [String(st["opponent"]), String(ai_g["name"])],
			12 if is_center else 11,
			UiTheme.COL_SUBTEXT
		)
		opp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cv.add_child(opp_lbl)

		if is_center:
			var tag := UiTheme.make_label(String(st.get("tagline", "Arena siap dimainkan")), 11, acc)
			tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cv.add_child(tag)
		else:
			var pick_btn := Button.new()
			pick_btn.text = "PILIH MAP INI"
			pick_btn.custom_minimum_size = Vector2(0, 28)
			UiTheme.style_button(pick_btn, Color(0.24, 0.17, 0.12, 0.94), UiTheme.COL_CREAM, 8, 11)
			var target_i: int = m_idx
			pick_btn.pressed.connect(func() -> void:
				SfxManager.play_ui_click()
				on_pick.call(target_i)
			)
			cv.add_child(pick_btn)

	for ch in dots_row.get_children():
		ch.queue_free()
	for i in range(total_maps):
		var dot := Button.new()
		var active: bool = (i == selected_idx)
		dot.text = "●" if active else "○"
		dot.custom_minimum_size = Vector2(26, 20)
		dot.flat = true
		dot.focus_mode = Control.FOCUS_NONE
		dot.add_theme_font_size_override("font_size", 15 if active else 12)
		dot.add_theme_color_override("font_color", map_accent(i) if active else Color(0.65, 0.58, 0.50, 0.65))
		var di: int = i
		dot.pressed.connect(func() -> void:
			SfxManager.play_ui_click()
			on_pick.call(di)
		)
		dots_row.add_child(dot)
