extends Node

# Main.gd — Koordinator utama Gasing Nusantara 3D (Godot 4.5 Landscape 1280x720).
# Mengelola Dunia 3D (ArenaWorld), Lobi Nusantara, Bengkel 3D, Pertandingan (MatchController), & Modal Hasil.

var arena_world: ArenaWorld
var ui_layer: CanvasLayer
var lobby_root: Control
var bengkel_overlay: BengkelOverlay
var match_controller: MatchController
var result_modal: Control

var showcase_gasing: GasingBody
var selected_stage_idx: int = 0
var _last_mode: MatchController.Mode = MatchController.Mode.PANGKAH

# Lobby dynamic widgets
var _coin_lbl: Label
var _stats_lbl: Label
var _equipped_lbl: Label
var _sfx_btn: Button
var _bgm_btn: Button
var _stage_cards: Array[Button] = []
var _stage_detail_lbl: Label


func _ready() -> void:
	arena_world = ArenaWorld.new()
	arena_world.name = "ArenaWorld"
	add_child(arena_world)

	ui_layer = CanvasLayer.new()
	ui_layer.name = "UiLayer"
	add_child(ui_layer)

	selected_stage_idx = clampi(SaveData.unlocked_stage, 0, GasingCatalog.STAGES.size() - 1)

	_build_lobby_ui()
	_show_lobby()


func _build_lobby_ui() -> void:
	lobby_root = Control.new()
	lobby_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby_root.mouse_filter = Control.MOUSE_FILTER_PASS
	ui_layer.add_child(lobby_root)

	# Top Bar: Title + Stats + Coins + Audio Toggles (edge-to-edge responsive!)
	var top_panel := PanelContainer.new()
	top_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS_DIM, 16, 2))
	top_panel.anchor_left = 0.0
	top_panel.anchor_right = 1.0
	top_panel.offset_left = 22.0
	top_panel.offset_top = 16.0
	top_panel.offset_right = -22.0
	top_panel.offset_bottom = 82.0
	lobby_root.add_child(top_panel)

	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 16)
	top_panel.add_child(th)

	var brand := UiTheme.make_label("🌀 GASING NUSANTARA", 25, UiTheme.COL_BRASS)
	th.add_child(brand)

	var sub_b := UiTheme.make_label("Tradisional Pangkah & Adu Uri 3D", 14, UiTheme.COL_SUBTEXT)
	sub_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	th.add_child(sub_b)

	_stats_lbl = UiTheme.make_label("🏆 0 Menang  •  💥 0 KO  •  ⏱ 0.0 dtk", 15, UiTheme.COL_CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
	th.add_child(_stats_lbl)

	_coin_lbl = UiTheme.make_label("🪙 120", 20, UiTheme.COL_BRASS, HORIZONTAL_ALIGNMENT_RIGHT)
	th.add_child(_coin_lbl)

	_sfx_btn = Button.new()
	_sfx_btn.custom_minimum_size = Vector2(88, 40)
	_sfx_btn.pressed.connect(func() -> void:
		SaveData.sfx_enabled = not SaveData.sfx_enabled
		SaveData.save_now()
		SfxManager.play_ui_click()
		_refresh_lobby_data()
	)
	th.add_child(_sfx_btn)

	_bgm_btn = Button.new()
	_bgm_btn.custom_minimum_size = Vector2(92, 40)
	_bgm_btn.pressed.connect(func() -> void:
		SaveData.bgm_enabled = not SaveData.bgm_enabled
		SaveData.save_now()
		BgmManager.apply_enabled()
		SfxManager.play_ui_click()
		_refresh_lobby_data()
	)
	th.add_child(_bgm_btn)

	# Left Column: Equipped Loadout + 3 Play Mode Buttons + Bengkel
	var left_panel := PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS_DIM, 18, 2))
	left_panel.position = Vector2(22, 294)
	left_panel.size = Vector2(406, 404)
	lobby_root.add_child(left_panel)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	left_panel.add_child(lv)

	lv.add_child(UiTheme.make_label("PILIH MODE PERMAINAN", 15, UiTheme.COL_BRASS))

	var btn_pangkah := Button.new()
	btn_pangkah.text = "⚔️  ADU LEMPAR BARENG (Skor 3)"
	btn_pangkah.custom_minimum_size = Vector2(0, 62)
	UiTheme.style_button(btn_pangkah, UiTheme.COL_AMBER, Color.WHITE, 14, 18)
	btn_pangkah.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_launch_match(MatchController.Mode.PANGKAH)
	)
	lv.add_child(btn_pangkah)

	var btn_uri := Button.new()
	btn_uri.text = "⏱️  ADU URI (ADU AWET PUTARAN)"
	btn_uri.custom_minimum_size = Vector2(0, 56)
	UiTheme.style_button(btn_uri, UiTheme.COL_EMERALD, Color.WHITE, 14, 17)
	btn_uri.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_launch_match(MatchController.Mode.ADU_URI)
	)
	lv.add_child(btn_uri)

	var btn_practice := Button.new()
	btn_practice.text = "🎯  LATIHAN PANGKAH (TARGET BAMBU)"
	btn_practice.custom_minimum_size = Vector2(0, 52)
	UiTheme.style_button(btn_practice, UiTheme.COL_TEAK_MID, UiTheme.COL_CREAM, 14, 15)
	btn_practice.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_launch_match(MatchController.Mode.LATIHAN)
	)
	lv.add_child(btn_practice)

	var btn_bengkel := Button.new()
	btn_bengkel.text = "🔧  BENGKEL GASING (5 MODEL 3D)"
	btn_bengkel.custom_minimum_size = Vector2(0, 56)
	UiTheme.style_button(btn_bengkel, Color(0.42, 0.24, 0.12, 0.96), UiTheme.COL_BRASS, 14, 16)
	btn_bengkel.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_open_bengkel()
	)
	lv.add_child(btn_bengkel)

	var sep := HSeparator.new()
	lv.add_child(sep)

	_equipped_lbl = UiTheme.make_label("", 13, UiTheme.COL_SUBTEXT)
	_equipped_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(_equipped_lbl)

	# Right Column: 5 Gelanggang Daerah Nusantara Picker (anchored right edge!)
	var right_panel := PanelContainer.new()
	right_panel.add_theme_stylebox_override("panel", UiTheme.make_panel(UiTheme.COL_TEAK_DARK, UiTheme.COL_BRASS_DIM, 18, 2))
	right_panel.anchor_left = 1.0
	right_panel.anchor_right = 1.0
	right_panel.anchor_top = 0.0
	right_panel.anchor_bottom = 1.0
	right_panel.offset_left = -450.0
	right_panel.offset_right = -22.0
	right_panel.offset_top = 102.0
	right_panel.offset_bottom = -22.0
	lobby_root.add_child(right_panel)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right_panel.add_child(rv)

	rv.add_child(UiTheme.make_label("🗺️ TURNAMEN GELANGGANG NUSANTARA", 16, UiTheme.COL_BRASS))

	_stage_cards.clear()
	for i in range(GasingCatalog.STAGES.size()):
		var st: Dictionary = GasingCatalog.STAGES[i]
		var sb := Button.new()
		sb.custom_minimum_size = Vector2(0, 76)
		sb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var idx: int = i
		sb.pressed.connect(func() -> void:
			if idx <= SaveData.unlocked_stage:
				SfxManager.play_ui_click()
				selected_stage_idx = idx
				arena_world.apply_stage_theme(GasingCatalog.get_stage(idx))
				_refresh_lobby_data()
		)
		rv.add_child(sb)
		_stage_cards.append(sb)

	_stage_detail_lbl = UiTheme.make_label("", 13, UiTheme.COL_CREAM)
	_stage_detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_stage_detail_lbl)


func _spawn_showcase_gasing() -> void:
	for ch in arena_world.actors_root.get_children():
		ch.queue_free()
	showcase_gasing = GasingBody.new()
	arena_world.actors_root.add_child(showcase_gasing)
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	showcase_gasing.setup(true, p_stats)
	showcase_gasing.position = Vector3(0.0, 0.0, 0.0)
	showcase_gasing.state = GasingBody.State.IDLE


func _process(delta: float) -> void:
	if showcase_gasing != null and is_instance_valid(showcase_gasing) and match_controller == null:
		showcase_gasing.step_physics(delta)


func _show_lobby() -> void:
	_close_overlays()
	lobby_root.visible = true
	arena_world.apply_stage_theme(GasingCatalog.get_stage(selected_stage_idx))
	arena_world.set_cam_mode(ArenaWorld.CamMode.LOBBY)
	_spawn_showcase_gasing()
	_refresh_lobby_data()


func _refresh_lobby_data() -> void:
	_coin_lbl.text = "🪙 %d" % SaveData.coins
	_stats_lbl.text = "🏆 %d Menang  •  💥 %d KO  •  ⏱ %.1f dtk" % [
		SaveData.wins_total, SaveData.pangkah_kos, SaveData.best_uri_sec
	]

	_sfx_btn.text = "🔊 SFX" if SaveData.sfx_enabled else "🔇 SFX"
	UiTheme.style_button(_sfx_btn, UiTheme.COL_EMERALD if SaveData.sfx_enabled else Color(0.32, 0.22, 0.18), Color.WHITE, 10, 14)

	_bgm_btn.text = "🎵 BGM" if SaveData.bgm_enabled else "🔇 BGM"
	UiTheme.style_button(_bgm_btn, UiTheme.COL_EMERALD if SaveData.bgm_enabled else Color(0.32, 0.22, 0.18), Color.WHITE, 10, 14)

	var st_info: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	_equipped_lbl.text = "Terpasang: %s • %s • %s\nPangkah %d | Uri %d | Stabil %d | %d RPM" % [
		String(st_info["name"]),
		String(GasingCatalog.get_paku(SaveData.equipped_paku)["name"]),
		String(GasingCatalog.get_tali(SaveData.equipped_tali)["name"]),
		int(st_info["display_pangkah"]),
		int(st_info["display_uri"]),
		int(st_info["display_stability"]),
		int(st_info["display_rpm"])
	]

	for i in range(_stage_cards.size()):
		var st: Dictionary = GasingCatalog.STAGES[i]
		var unlocked: bool = (i <= SaveData.unlocked_stage)
		var sel: bool = (i == selected_stage_idx)
		var btn: Button = _stage_cards[i]
		var icon: String = "⭐" if sel else ("✓" if i < SaveData.unlocked_stage else ("🔓" if unlocked else "🔒"))
		btn.text = " %s  %d. %s (%s)\n      Lawan: %s • Hadiah 🪙 %d" % [
			icon,
			i + 1,
			String(st["name"]),
			String(st["region"]),
			String(st["opponent"]),
			int(st["reward"])
		]
		btn.disabled = not unlocked
		var col: Color = UiTheme.COL_AMBER if sel else (UiTheme.COL_TEAK_MID if unlocked else Color(0.18, 0.14, 0.12, 0.72))
		UiTheme.style_button(btn, col, Color.WHITE if sel else (UiTheme.COL_CREAM if unlocked else Color(0.55, 0.50, 0.46)), 12, 14)

	var cur: Dictionary = GasingCatalog.get_stage(selected_stage_idx)
	var ai_g: Dictionary = GasingCatalog.get_gasing(String(cur["ai_gasing"]))
	_stage_detail_lbl.text = "Gelanggang Aktif: %s\nJawara: %s (%s) memakai %s." % [
		String(cur["name"]),
		String(cur["opponent"]),
		String(cur["opponent_title"]),
		String(ai_g["name"])
	]


func _open_bengkel() -> void:
	lobby_root.visible = false
	arena_world.set_cam_mode(ArenaWorld.CamMode.BENGKEL)
	if showcase_gasing == null or not is_instance_valid(showcase_gasing):
		_spawn_showcase_gasing()
	bengkel_overlay = BengkelOverlay.new()
	bengkel_overlay.closed.connect(_show_lobby)
	bengkel_overlay.loadout_changed.connect(_spawn_showcase_gasing)
	ui_layer.add_child(bengkel_overlay)


func _launch_match(mode: MatchController.Mode) -> void:
	_last_mode = mode
	_close_overlays()
	lobby_root.visible = false
	showcase_gasing = null

	match_controller = MatchController.new()
	match_controller.exit_requested.connect(_show_lobby)
	match_controller.match_completed.connect(_show_result_modal)
	ui_layer.add_child(match_controller)
	match_controller.setup_match(arena_world, mode, GasingCatalog.get_stage(selected_stage_idx))


func _show_result_modal(summary: Dictionary) -> void:
	if result_modal != null and is_instance_valid(result_modal):
		result_modal.queue_free()

	result_modal = Control.new()
	result_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_layer.add_child(result_modal)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.05, 0.03, 0.02, 0.68)
	result_modal.add_child(dim)

	var card := PanelContainer.new()
	var won: bool = bool(summary.get("won", false))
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
	card.offset_left = -300.0
	card.offset_right = 300.0
	card.offset_top = -190.0
	card.offset_bottom = 190.0
	result_modal.add_child(card)

	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 14)
	card.add_child(cv)

	cv.add_child(UiTheme.make_label(
		"🏆 JAWARA GELANGGANG!" if won else "💪 COBA PANGKAH LAGI!",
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
	cv.add_child(UiTheme.make_label(
		"+ 🪙 %d KOIN HADIAH" % int(summary.get("reward", 0)),
		24,
		Color(0.45, 0.96, 0.68),
		HORIZONTAL_ALIGNMENT_CENTER
	))

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 14)
	cv.add_child(btn_row)

	var retry_btn := Button.new()
	retry_btn.text = "🔄 MAIN LAGI"
	retry_btn.custom_minimum_size = Vector2(170, 56)
	UiTheme.style_button(retry_btn, UiTheme.COL_AMBER, Color.WHITE, 14, 17)
	retry_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_launch_match(_last_mode)
	)
	btn_row.add_child(retry_btn)

	if won and _last_mode == MatchController.Mode.PANGKAH and selected_stage_idx + 1 < GasingCatalog.STAGES.size():
		var next_btn := Button.new()
		next_btn.text = "▶ DAERAH BERIKUTNYA"
		next_btn.custom_minimum_size = Vector2(210, 56)
		UiTheme.style_button(next_btn, UiTheme.COL_EMERALD, Color.WHITE, 14, 16)
		next_btn.pressed.connect(func() -> void:
			SfxManager.play_ui_click()
			selected_stage_idx = mini(selected_stage_idx + 1, GasingCatalog.STAGES.size() - 1)
			_launch_match(MatchController.Mode.PANGKAH)
		)
		btn_row.add_child(next_btn)

	var lobby_btn := Button.new()
	lobby_btn.text = "🏠 LOBI"
	lobby_btn.custom_minimum_size = Vector2(140, 56)
	UiTheme.style_button(lobby_btn, UiTheme.COL_TEAK_MID, UiTheme.COL_CREAM, 14, 17)
	lobby_btn.pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		_show_lobby()
	)
	btn_row.add_child(lobby_btn)


func _close_overlays() -> void:
	if bengkel_overlay != null and is_instance_valid(bengkel_overlay):
		bengkel_overlay.queue_free()
		bengkel_overlay = null
	if match_controller != null and is_instance_valid(match_controller):
		match_controller.queue_free()
		match_controller = null
	if result_modal != null and is_instance_valid(result_modal):
		result_modal.queue_free()
		result_modal = null
