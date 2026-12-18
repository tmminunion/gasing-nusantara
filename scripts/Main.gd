extends Node

# scripts/Main.gd — Router Aplikasi Tipis Gasing Nusantara 3D (Godot 4.5 Landscape 1280x720).
# Seluruh UI dipisahkan ke modul khusus (`LobbyOverlay`, `BengkelOverlay`, `ResultModal`, `MatchController`)
# agar Main.gd hanya bertugas merutekan layar & showcase 3D.

var arena_world: ArenaWorld
var ui_layer: CanvasLayer
var lobby_overlay: LobbyOverlay
var bengkel_overlay: BengkelOverlay
var match_controller: MatchController
var result_modal: ResultModal
var help_modal: HelpGuideModal

var showcase_gasing: GasingBody
var selected_stage_idx: int = 0
var _last_mode: MatchController.Mode = MatchController.Mode.PANGKAH


func _ready() -> void:
	arena_world = ArenaWorld.new()
	arena_world.name = "ArenaWorld"
	add_child(arena_world)

	ui_layer = CanvasLayer.new()
	ui_layer.name = "UiLayer"
	add_child(ui_layer)

	lobby_overlay = LobbyOverlay.new()
	lobby_overlay.play_requested.connect(_on_lobby_play)
	lobby_overlay.bengkel_requested.connect(_open_bengkel)
	lobby_overlay.help_requested.connect(_open_help)
	lobby_overlay.map_changed.connect(_on_map_changed)
	lobby_overlay.gasing_cycled.connect(_cycle_gasing)
	ui_layer.add_child(lobby_overlay)

	_show_lobby()


func _process(delta: float) -> void:
	if showcase_gasing != null and is_instance_valid(showcase_gasing) and match_controller == null:
		showcase_gasing.step_physics(delta)


func _on_map_changed(stage_idx: int) -> void:
	selected_stage_idx = clampi(stage_idx, 0, maxi(0, GasingCatalog.STAGES.size() - 1))
	arena_world.apply_stage_theme(GasingCatalog.get_stage(selected_stage_idx))
	GameEvents.emit_signal("map_selected", selected_stage_idx)


func _on_lobby_play(mode: MatchController.Mode, stage_idx: int) -> void:
	selected_stage_idx = clampi(stage_idx, 0, maxi(0, GasingCatalog.STAGES.size() - 1))
	_launch_match(mode)


func _cycle_gasing(step: int) -> void:
	var n: int = GasingCatalog.GASINGS.size()
	if n <= 0:
		return
	var cur_i: int = 0
	for i in range(n):
		if String((GasingCatalog.GASINGS[i] as Dictionary)["id"]) == SaveData.equipped_gasing:
			cur_i = i
			break
	var next_i: int = (cur_i + step + n) % n
	var next_id: String = String((GasingCatalog.GASINGS[next_i] as Dictionary)["id"])
	SaveData.buy_or_equip_gasing(next_id, 0)
	_spawn_showcase_gasing()
	lobby_overlay.refresh()
	GameEvents.emit_signal("loadout_changed", SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)


func _spawn_showcase_gasing() -> void:
	for ch in arena_world.actors_root.get_children():
		ch.queue_free()
	showcase_gasing = GasingBody.new()
	arena_world.actors_root.add_child(showcase_gasing)
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	showcase_gasing.setup(true, p_stats)
	showcase_gasing.position = Vector3.ZERO
	showcase_gasing.state = GasingBody.State.IDLE


func _show_lobby() -> void:
	_close_overlays()
	lobby_overlay.visible = true
	lobby_overlay.set_selection(selected_stage_idx, _last_mode)
	arena_world.apply_stage_theme(GasingCatalog.get_stage(selected_stage_idx))
	arena_world.set_cam_mode(ArenaWorld.CamMode.LOBBY)
	_spawn_showcase_gasing()


func _open_bengkel() -> void:
	lobby_overlay.visible = false
	arena_world.set_cam_mode(ArenaWorld.CamMode.BENGKEL)
	if showcase_gasing == null or not is_instance_valid(showcase_gasing):
		_spawn_showcase_gasing()
	bengkel_overlay = BengkelOverlay.new()
	bengkel_overlay.closed.connect(_show_lobby)
	bengkel_overlay.play_now_requested.connect(func() -> void: _launch_match(_last_mode))
	bengkel_overlay.loadout_changed.connect(func() -> void:
		_spawn_showcase_gasing()
		GameEvents.emit_signal("loadout_changed", SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	)
	ui_layer.add_child(bengkel_overlay)


func _open_help() -> void:
	if help_modal != null and is_instance_valid(help_modal):
		return
	help_modal = HelpGuideModal.new()
	help_modal.closed.connect(func() -> void: help_modal = null)
	ui_layer.add_child(help_modal)


func _launch_match(mode: MatchController.Mode) -> void:
	_last_mode = mode
	_close_overlays()
	lobby_overlay.visible = false
	showcase_gasing = null

	match_controller = MatchController.new()
	match_controller.exit_requested.connect(_show_lobby)
	match_controller.match_completed.connect(_show_result_modal)
	ui_layer.add_child(match_controller)
	match_controller.setup_match(arena_world, mode, GasingCatalog.get_stage(selected_stage_idx))
	GameEvents.emit_signal("match_started", int(mode), selected_stage_idx)


func _show_result_modal(summary: Dictionary) -> void:
	if result_modal != null and is_instance_valid(result_modal):
		result_modal.queue_free()

	var won: bool = bool(summary.get("won", false))
	var can_next: bool = won and _last_mode == MatchController.Mode.PANGKAH and (selected_stage_idx + 1 < GasingCatalog.STAGES.size())

	result_modal = ResultModal.new()
	result_modal.retry_requested.connect(func() -> void: _launch_match(_last_mode))
	result_modal.bengkel_requested.connect(func() -> void:
		_show_lobby()
		_open_bengkel()
	)
	result_modal.next_map_requested.connect(func() -> void:
		selected_stage_idx = mini(selected_stage_idx + 1, GasingCatalog.STAGES.size() - 1)
		_launch_match(MatchController.Mode.PANGKAH)
	)
	result_modal.lobby_requested.connect(_show_lobby)
	ui_layer.add_child(result_modal)
	result_modal.setup(summary, can_next)


func _close_overlays() -> void:
	if help_modal != null and is_instance_valid(help_modal):
		help_modal.queue_free()
		help_modal = null
	if bengkel_overlay != null and is_instance_valid(bengkel_overlay):
		bengkel_overlay.queue_free()
		bengkel_overlay = null
	if match_controller != null and is_instance_valid(match_controller):
		match_controller.queue_free()
		match_controller = null
	if result_modal != null and is_instance_valid(result_modal):
		result_modal.queue_free()
		result_modal = null
