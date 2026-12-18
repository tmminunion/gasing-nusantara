class_name BengkelOverlay
extends Control

# modules/ui/BengkelOverlay.gd — Bengkel Rakit & Koleksi Gasing Nusantara 3D yang Informatif & Mudah Dipahami.

signal closed
signal play_now_requested
signal loadout_changed

var _tab_idx: int = 0
var _tab_btns: Array[Button] = []
var _list_box: VBoxContainer
var _name_label: Label
var _region_label: Label
var _desc_label: Label
var _stat_pangkah: ProgressBar
var _stat_uri: ProgressBar
var _stat_stab: ProgressBar
var _val_pangkah: Label
var _val_uri: Label
var _val_stab: Label
var _jurus_label: Label
var _parts_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_ui()
	refresh()


func _build_ui() -> void:
	# Header Kiri Atas
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.08, 0.05, 0.90), UiTheme.COL_BRASS, 14, 2))
	top_panel.position = Vector2(20, 14)
	top_panel.size = Vector2(566, 62)
	add_child(top_panel)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 10)
	top_panel.add_child(th)

	var back_btn := Button.new()
	back_btn.text = "← LOBI"
	back_btn.custom_minimum_size = Vector2(106, 42)
	UiTheme.style_button(back_btn, UiTheme.COL_CRIMSON, UiTheme.COL_CREAM, 10, 14)
	back_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("closed")
	)
	th.add_child(back_btn)

	var title := UiTheme.make_label("BENGKEL RAKIT GASING", 19, UiTheme.COL_BRASS)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(title)

	var play_btn := Button.new()
	play_btn.text = "▶ MAIN"
	play_btn.custom_minimum_size = Vector2(114, 42)
	UiTheme.style_button(play_btn, UiTheme.COL_EMERALD, Color.WHITE, 10, 15)
	play_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("play_now_requested")
	)
	th.add_child(play_btn)

	# Panel Info & Stat Gasing Aktif (Kiri Bawah — memberi ruang luas untuk preview 3D di atasnya!)
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.08, 0.05, 0.90), UiTheme.COL_BRASS_DIM, 16, 2))
	stats_panel.anchor_top = 1.0
	stats_panel.anchor_bottom = 1.0
	stats_panel.offset_left = 20.0
	stats_panel.offset_right = 586.0
	stats_panel.offset_top = -278.0
	stats_panel.offset_bottom = -16.0
	add_child(stats_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stats_panel.add_child(sv)

	var top_info := HBoxContainer.new()
	sv.add_child(top_info)
	_name_label = UiTheme.make_label("Gasing Panggal", 20, UiTheme.COL_BRASS)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_info.add_child(_name_label)
	_region_label = UiTheme.make_label("Jawa & Sunda", 13, Color(0.62, 0.96, 0.78), HORIZONTAL_ALIGNMENT_RIGHT)
	top_info.add_child(_region_label)

	_desc_label = UiTheme.make_label("", 13, UiTheme.COL_CREAM)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_desc_label)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	sv.add_child(grid)

	grid.add_child(UiTheme.make_label("⚔️ Daya Serang", 13, UiTheme.COL_SUBTEXT))
	_stat_pangkah = UiTheme.make_stat_bar(82, 100, Color(0.94, 0.36, 0.22), 11)
	_stat_pangkah.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_stat_pangkah)
	_val_pangkah = UiTheme.make_label("82", 13, Color(1.0, 0.72, 0.56), HORIZONTAL_ALIGNMENT_RIGHT)
	_val_pangkah.custom_minimum_size = Vector2(34, 0)
	grid.add_child(_val_pangkah)

	grid.add_child(UiTheme.make_label("🌀 Awet Putaran", 13, UiTheme.COL_SUBTEXT))
	_stat_uri = UiTheme.make_stat_bar(84, 100, Color(0.24, 0.84, 0.56), 11)
	_stat_uri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_stat_uri)
	_val_uri = UiTheme.make_label("84", 13, Color(0.56, 0.98, 0.76), HORIZONTAL_ALIGNMENT_RIGHT)
	_val_uri.custom_minimum_size = Vector2(34, 0)
	grid.add_child(_val_uri)

	grid.add_child(UiTheme.make_label("🛡️ Stabil & Tangkis", 13, UiTheme.COL_SUBTEXT))
	_stat_stab = UiTheme.make_stat_bar(84, 100, Color(0.32, 0.74, 0.98), 11)
	_stat_stab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_stat_stab)
	_val_stab = UiTheme.make_label("84", 13, Color(0.60, 0.90, 1.0), HORIZONTAL_ALIGNMENT_RIGHT)
	_val_stab.custom_minimum_size = Vector2(34, 0)
	grid.add_child(_val_stab)

	_jurus_label = UiTheme.make_label("🔥 Jurus: PANGKAH KILAT  •  ⚡ 3220 RPM", 13, Color(1.0, 0.80, 0.44))
	sv.add_child(_jurus_label)
	_parts_label = UiTheme.make_label("🔩 Paku: Besi Tumpul   •   🧵 Tali: Rami Klasik", 12, UiTheme.COL_SUBTEXT)
	sv.add_child(_parts_label)

	# Panel Daftar Kanan (3 Tab Jelas: 1. Gasing, 2. Paku, 3. Tali)
	var right_panel := PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(Color(0.11, 0.08, 0.05, 0.92), UiTheme.COL_BRASS, 18, 2))
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.anchor_top = 0.0
	right_panel.anchor_bottom = 1.0
	right_panel.offset_left = -658.0
	right_panel.offset_right = -18.0
	right_panel.offset_top = 14.0
	right_panel.offset_bottom = -16.0
	add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right_panel.add_child(rv)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	rv.add_child(tab_row)

	var tab_titles: Array[String] = [
		"1. GASING (%d)" % GasingCatalog.GASINGS.size(),
		"2. PAKU (%d)" % GasingCatalog.PAKUS.size(),
		"3. TALI (%d)" % GasingCatalog.TALIS.size()
	]
	for i in range(tab_titles.size()):
		var tb := Button.new()
		tb.text = tab_titles[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 46)
		var idx: int = i
		tb.pressed.connect(func() -> void:
			SfxManager.play_ui_click()
			_tab_idx = idx
			refresh()
		)
		tab_row.add_child(tb)
		_tab_btns.append(tb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.add_theme_constant_override("separation", 9)
	scroll.add_child(_list_box)


func _paku_effect_line(pd: Dictionary) -> String:
	var tags: Array[String] = []
	var atk_pct: int = int(round((float(pd.get("pangkah_mult", 1.0)) - 1.0) * 100.0))
	var stab_pct: int = int(round((float(pd.get("stability_mult", 1.0)) - 1.0) * 100.0))
	var fric_pct: int = int(round((1.0 - float(pd.get("friction_mult", 1.0))) * 100.0))
	var parry_b: float = float(pd.get("parry_bonus", 0.0))
	if atk_pct != 0:
		tags.append("⚔️ %+d%% Serang" % atk_pct)
	if fric_pct > 0:
		tags.append("🌀 +%d%% Awet" % fric_pct)
	if stab_pct != 0:
		tags.append("🛡️ %+d%% Stabil" % stab_pct)
	if parry_b > 0.005:
		tags.append("⚡ +%.2fd Tangkis" % parry_b)
	return "  •  ".join(tags)


func _tali_effect_line(td: Dictionary) -> String:
	var tags: Array[String] = []
	var rpm_pct: int = int(round((float(td.get("rpm_mult", 1.0)) - 1.0) * 100.0))
	var acc_pct: int = int(round((float(td.get("accuracy_mult", 1.0)) - 1.0) * 100.0))
	var jur_pct: int = int(round((float(td.get("jurus_rate_mult", 1.0)) - 1.0) * 100.0))
	var sw: float = float(td.get("sweet_spot_width", 0.16))
	tags.append("⚡ %+d%% RPM" % rpm_pct if rpm_pct != 0 else "⚡ RPM Standar")
	if jur_pct > 0:
		tags.append("🔥 +%d%% Isi Jurus" % jur_pct)
	if acc_pct > 0:
		tags.append("🎯 +%d%% Akurat" % acc_pct)
	if sw >= 0.155:
		tags.append("★ Zona Emas Lebar")
	return "  •  ".join(tags)


func refresh() -> void:
	for i in range(_tab_btns.size()):
		var active: bool = (i == _tab_idx)
		UiTheme.style_button(
			_tab_btns[i],
			UiTheme.COL_AMBER if active else UiTheme.COL_TEAK_MID,
			Color.WHITE if active else UiTheme.COL_SUBTEXT,
			12,
			14
		)

	var stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var g_info: Dictionary = GasingCatalog.get_gasing(SaveData.equipped_gasing)
	var p_info: Dictionary = GasingCatalog.get_paku(SaveData.equipped_paku)
	var t_info: Dictionary = GasingCatalog.get_tali(SaveData.equipped_tali)

	_name_label.text = String(g_info["name"])
	_region_label.text = "%s • %s" % [String(g_info["region"]), String(g_info["style"])]
	_desc_label.text = String(g_info["desc"])
	_stat_pangkah.value = float(stats["display_pangkah"])
	_stat_uri.value = float(stats["display_uri"])
	_stat_stab.value = float(stats["display_stability"])
	_val_pangkah.text = "%d" % int(stats["display_pangkah"])
	_val_uri.text = "%d" % int(stats["display_uri"])
	_val_stab.text = "%d" % int(stats["display_stability"])
	_jurus_label.text = "🔥 Jurus: %s   •   ⚡ Putaran Puncak: %d RPM" % [String(stats["jurus_name"]), int(stats["display_rpm"])]
	_parts_label.text = "🔩 %s   •   🧵 %s" % [String(p_info["name"]), String(t_info["name"])]

	for ch in _list_box.get_children():
		ch.queue_free()

	if _tab_idx == 0:
		for g in GasingCatalog.GASINGS:
			var gd: Dictionary = g as Dictionary
			var chips := "⚔️ %d   🌀 %d   🛡️ %d   |   🔥 %s" % [
				int(gd["pangkah"]), int(gd["uri"]), int(gd["stability"]), String(gd.get("jurus_name", "PANGKAH"))
			]
			_add_item_card(
				String(gd["id"]),
				"%s  (%s)" % [String(gd["name"]), String(gd["region"])],
				chips,
				String(gd["desc"]),
				int(gd["price"]),
				SaveData.equipped_gasing == String(gd["id"]),
				0
			)
	elif _tab_idx == 1:
		for p in GasingCatalog.PAKUS:
			var pd: Dictionary = p as Dictionary
			_add_item_card(
				String(pd["id"]),
				String(pd["name"]),
				_paku_effect_line(pd),
				String(pd["desc"]),
				int(pd["price"]),
				SaveData.equipped_paku == String(pd["id"]),
				1
			)
	else:
		for t in GasingCatalog.TALIS:
			var td: Dictionary = t as Dictionary
			_add_item_card(
				String(td["id"]),
				String(td["name"]),
				_tali_effect_line(td),
				String(td["desc"]),
				int(td["price"]),
				SaveData.equipped_tali == String(td["id"]),
				2
			)


func _add_item_card(item_id: String, title: String, effect_line: String, desc: String, price: int, equipped: bool, kind: int) -> void:
	var card := PanelContainer.new()
	var border_col: Color = UiTheme.COL_BRASS if equipped else UiTheme.COL_BRASS_DIM
	var bg_col: Color = Color(0.24, 0.16, 0.08, 0.96) if equipped else Color(0.16, 0.11, 0.07, 0.92)
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(bg_col, border_col, 14, 2 if equipped else 1))
	_list_box.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 3)
	row.add_child(left)

	left.add_child(UiTheme.make_label(title, 16, UiTheme.COL_BRASS if equipped else Color.WHITE))
	left.add_child(UiTheme.make_label(effect_line, 12, Color(0.58, 0.96, 0.78)))
	var dl := UiTheme.make_label(desc, 12, UiTheme.COL_SUBTEXT)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(dl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(138, 50)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if equipped:
		btn.text = "✓ DIPAKAI"
		UiTheme.style_button(btn, UiTheme.COL_EMERALD, Color.WHITE, 12, 14)
		btn.disabled = true
	else:
		btn.text = "PAKAI"
		UiTheme.style_button(btn, UiTheme.COL_AMBER, Color.WHITE, 12, 14)

	btn.pressed.connect(func() -> void:
		var ok: bool = false
		if kind == 0:
			ok = SaveData.buy_or_equip_gasing(item_id, price)
		elif kind == 1:
			ok = SaveData.buy_or_equip_paku(item_id, price)
		else:
			ok = SaveData.buy_or_equip_tali(item_id, price)
		if ok:
			SfxManager.play_perfect_chime()
			refresh()
			emit_signal("loadout_changed")
	)
	row.add_child(btn)
