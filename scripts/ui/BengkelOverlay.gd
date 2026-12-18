class_name BengkelOverlay
extends Control

# BengkelOverlay.gd — Bengkel Rakit & Koleksi Gasing Nusantara 3D (Gasing Sculta, Paku/Paksi, & Tali Lilitan).

signal closed
signal loadout_changed

var _tab_idx: int = 0
var _coin_label: Label
var _tab_btns: Array[Button] = []
var _list_box: VBoxContainer
var _name_label: Label
var _region_label: Label
var _desc_label: Label
var _stat_pangkah: ProgressBar
var _stat_uri: ProgressBar
var _stat_stab: ProgressBar
var _rpm_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_ui()
	refresh()


func _build_ui() -> void:
	# Top Header Bar
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS_DIM, 14, 2))
	top_panel.position = Vector2(24, 18)
	top_panel.size = Vector2(560, 62)
	add_child(top_panel)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	top_panel.add_child(th)

	var back_btn := Button.new()
	back_btn.text = "← KEMBALI"
	back_btn.custom_minimum_size = Vector2(130, 42)
	UiTheme.style_button(back_btn, UiTheme.COL_CRIMSON, UiTheme.COL_CREAM, 10, 15)
	back_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		emit_signal("closed")
	)
	th.add_child(back_btn)

	var title := UiTheme.make_label("BENGKEL GASING NUSANTARA", 21, UiTheme.COL_BRASS)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(title)

	_coin_label = UiTheme.make_label("SEMUA TERBUKA", 15, Color(0.36, 0.96, 0.64), HORIZONTAL_ALIGNMENT_RIGHT)
	th.add_child(_coin_label)

	# Bottom-left Current Stats Card (under 3D live rotating Gasing on left side of screen!)
	var stats_panel := PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS_DIM, 16, 2))
	stats_panel.anchor_top = 1.0
	stats_panel.anchor_bottom = 1.0
	stats_panel.offset_left = 24.0
	stats_panel.offset_right = 584.0
	stats_panel.offset_top = -252.0
	stats_panel.offset_bottom = -22.0
	add_child(stats_panel)

	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 6)
	stats_panel.add_child(sv)

	var top_info := HBoxContainer.new()
	sv.add_child(top_info)
	_name_label = UiTheme.make_label("Gasing Panggal", 22, UiTheme.COL_BRASS)
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_info.add_child(_name_label)
	_region_label = UiTheme.make_label("Jawa & Sunda", 15, UiTheme.COL_SUBTEXT, HORIZONTAL_ALIGNMENT_RIGHT)
	top_info.add_child(_region_label)

	_desc_label = UiTheme.make_label("", 14, UiTheme.COL_CREAM)
	_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sv.add_child(_desc_label)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	sv.add_child(grid)

	grid.add_child(UiTheme.make_label("Daya Pangkah", 14, UiTheme.COL_SUBTEXT))
	_stat_pangkah = UiTheme.make_stat_bar(74, 100, Color(0.92, 0.36, 0.22))
	_stat_pangkah.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_stat_pangkah)

	grid.add_child(UiTheme.make_label("Awet Adu Uri", 14, UiTheme.COL_SUBTEXT))
	_stat_uri = UiTheme.make_stat_bar(76, 100, Color(0.24, 0.82, 0.56))
	_stat_uri.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_stat_uri)

	grid.add_child(UiTheme.make_label("Stabilitas Anti-Oleng", 14, UiTheme.COL_SUBTEXT))
	_stat_stab = UiTheme.make_stat_bar(78, 100, Color(0.32, 0.72, 0.96))
	_stat_stab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(_stat_stab)

	_rpm_label = UiTheme.make_label("Putaran Puncak: 3100 RPM", 15, UiTheme.COL_BRASS)
	sv.add_child(_rpm_label)

	# Right Side Selection Drawer (anchored right edge for wide Android screens!)
	var right_panel := PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS, 18, 2))
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.anchor_top = 0.0
	right_panel.anchor_bottom = 1.0
	right_panel.offset_left = -660.0
	right_panel.offset_right = -20.0
	right_panel.offset_top = 18.0
	right_panel.offset_bottom = -20.0
	add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	right_panel.add_child(rv)

	# 3 Category Tabs
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	rv.add_child(tab_row)

	var tab_titles: Array[String] = ["GASING (%d)" % GasingCatalog.GASINGS.size(), "PAKU / PAKSI (%d)" % GasingCatalog.PAKUS.size(), "TALI LILIT (%d)" % GasingCatalog.TALIS.size()]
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
	_list_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_list_box)


func refresh() -> void:
	_coin_label.text = "SEMUA TERBUKA · %d GASING" % GasingCatalog.GASINGS.size()

	for i in range(_tab_btns.size()):
		var active: bool = (i == _tab_idx)
		UiTheme.style_button(
			_tab_btns[i],
			UiTheme.COL_AMBER if active else UiTheme.COL_TEAK_MID,
			Color.WHITE if active else UiTheme.COL_SUBTEXT,
			12,
			15
		)

	var stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var g_info: Dictionary = GasingCatalog.get_gasing(SaveData.equipped_gasing)
	_name_label.text = String(g_info["name"])
	_region_label.text = "%s • %s" % [String(g_info["region"]), String(g_info["style"])]
	_desc_label.text = String(g_info["desc"])
	_stat_pangkah.value = float(stats["display_pangkah"])
	_stat_uri.value = float(stats["display_uri"])
	_stat_stab.value = float(stats["display_stability"])
	_rpm_label.text = "⚡ Putaran Puncak: %d RPM   |   Paku: %s   |   Tali: %s" % [
		int(stats["display_rpm"]),
		String(GasingCatalog.get_paku(SaveData.equipped_paku)["name"]),
		String(GasingCatalog.get_tali(SaveData.equipped_tali)["name"])
	]

	for ch in _list_box.get_children():
		ch.queue_free()

	if _tab_idx == 0:
		for g in GasingCatalog.GASINGS:
			_add_item_card(
				String(g["id"]),
				String(g["name"]),
				"%s — %s" % [String(g["region"]), String(g["style"])],
				String(g["desc"]),
				int(g["price"]),
				SaveData.is_gasing_unlocked(String(g["id"])),
				SaveData.equipped_gasing == String(g["id"]),
				0
			)
	elif _tab_idx == 1:
		for p in GasingCatalog.PAKUS:
			_add_item_card(
				String(p["id"]),
				String(p["name"]),
				"Ujung Paksi Logam",
				String(p["desc"]),
				int(p["price"]),
				SaveData.is_paku_unlocked(String(p["id"])),
				SaveData.equipped_paku == String(p["id"]),
				1
			)
	else:
		for t in GasingCatalog.TALIS:
			_add_item_card(
				String(t["id"]),
				String(t["name"]),
				"Tali Lecutan",
				String(t["desc"]),
				int(t["price"]),
				SaveData.is_tali_unlocked(String(t["id"])),
				SaveData.equipped_tali == String(t["id"]),
				2
			)


func _add_item_card(
	item_id: String,
	title: String,
	subtitle: String,
	desc: String,
	price: int,
	unlocked: bool,
	equipped: bool,
	kind: int
) -> void:
	var card := PanelContainer.new()
	var border_col: Color = UiTheme.COL_BRASS if equipped else UiTheme.COL_BRASS_DIM
	var bg_col: Color = Color(0.26, 0.17, 0.08, 0.96) if equipped else UiTheme.COL_TEAK_MID
	card.add_theme_stylebox_override("panel", UiTheme.make_panel(bg_col, border_col, 14, 2 if equipped else 1))
	_list_box.add_child(card)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	card.add_child(row)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 3)
	row.add_child(left)

	left.add_child(UiTheme.make_label(title, 18, UiTheme.COL_BRASS if equipped else UiTheme.COL_CREAM))
	left.add_child(UiTheme.make_label(subtitle, 13, Color(0.95, 0.78, 0.44)))
	var dl := UiTheme.make_label(desc, 13, UiTheme.COL_SUBTEXT)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(dl)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(148, 52)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if equipped:
		btn.text = "✓ DIPASANG"
		UiTheme.style_button(btn, UiTheme.COL_EMERALD, Color.WHITE, 12, 15)
		btn.disabled = true
	elif unlocked:
		btn.text = "PASANG"
		UiTheme.style_button(btn, UiTheme.COL_AMBER, Color.WHITE, 12, 15)
	else:
		btn.text = "PASANG"
		var can_buy: bool = SaveData.coins >= price
		UiTheme.style_button(btn, UiTheme.COL_EMERALD if can_buy else Color(0.32, 0.24, 0.20), Color.WHITE, 12, 15)
		btn.disabled = not can_buy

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
