class_name MatchController
extends Control

# modules/match/MatchController.gd — Orkestrator Pertandingan Tipis Gasing Nusantara.
# Setiap fase didelegasikan ke modul khusus agar bersih, mudah dirawat, & bebas konflik kerja tim:
# - LaunchPhaseHandler  : Adu Lempar Bareng 4.5 dtk, tarik tali Zona Emas, & penalti telat
# - DuelPhaseHandler    : Duel Multi-Clash, Skill SERANG/BERTAHAN/JURUS, AI Brain, & ClashResolver
# - PracticeModeHandler : Mode Latihan 5 Target Bambu
# - MatchHudSync        : Adaptor sinkronisasi HUD & audio spin hum

enum Mode {
	PANGKAH,
	ADU_URI,
	LATIHAN
}

enum Phase {
	PREP_READY,
	SIMUL_LAUNCH,
	LIVE_DUEL,
	PRACTICE_AIM,
	PRACTICE_SPIN,
	ROUND_END,
	MATCH_OVER
}

signal exit_requested
signal match_completed(summary: Dictionary)

var arena: ArenaWorld
var hud_ctrl: GasingHudControls
var hud_overlay: MatchHudOverlay

var launch_handler: LaunchPhaseHandler = LaunchPhaseHandler.new()
var duel_handler: DuelPhaseHandler = DuelPhaseHandler.new()
var practice_handler: PracticeModeHandler = PracticeModeHandler.new()

var mode: Mode = Mode.PANGKAH
var stage: Dictionary = {}
var phase: Phase = Phase.PREP_READY

var player_gasing: GasingBody
var ai_gasing: GasingBody

# Match counters
var round_num: int = 1
var player_score: int = 0
var ai_score: int = 0
var player_is_attacker: bool = true
var pangkah_kos_match: int = 0
var perfect_throws: int = 0
var parries_match: int = 0
var jurus_match: int = 0
var clash_count: int = 0
var fast_forward: bool = false

var _slowmo_timer: float = 0.0
var _slowmo_cd: float = 0.0
var _phase_wait: float = 0.0


func setup_match(p_arena: ArenaWorld, p_mode: Mode, p_stage: Dictionary) -> void:
	arena = p_arena
	mode = p_mode
	stage = p_stage
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	CombatConfig.ensure_loaded()
	PhysicsConfig.ensure_loaded()
	_build_hud()
	arena.apply_stage_theme(stage)
	_start_new_match()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	if arena != null and arena.vfx != null:
		arena.vfx.set_aim_visible(false)
	clear_actors()


func clear_actors() -> void:
	if arena == null or arena.actors_root == null:
		return
	for ch in arena.actors_root.get_children():
		ch.queue_free()
	player_gasing = null
	ai_gasing = null
	practice_handler.clear()


func set_phase_wait(sec: float) -> void:
	_phase_wait = sec


func trigger_slowmo(scale_val: float, dur: float) -> void:
	if fast_forward or _slowmo_cd > 0.0:
		return
	Engine.time_scale = scale_val
	_slowmo_timer = dur
	_slowmo_cd = CombatConfig.get_f("slowmo_cooldown", 1.55)


func _build_hud() -> void:
	hud_ctrl = GasingHudControls.new()
	hud_ctrl.primary_pressed.connect(_on_primary_pressed)
	hud_ctrl.primary_released.connect(_on_primary_released)
	hud_ctrl.secondary1_pressed.connect(_on_sec1_pressed)
	hud_ctrl.secondary2_pressed.connect(_on_sec2_pressed)
	hud_ctrl.fast_pressed.connect(_on_fast_pressed)
	hud_ctrl.exit_pressed.connect(func() -> void:
		SfxManager.play_ui_click()
		SfxManager.stop_spin_hum()
		Engine.time_scale = 1.0
		emit_signal("exit_requested")
	)
	hud_ctrl.arena_dragged.connect(_on_arena_dragged)
	add_child(hud_ctrl)

	hud_overlay = MatchHudOverlay.new()
	add_child(hud_overlay)


func _start_new_match() -> void:
	round_num = 1
	player_score = 0
	ai_score = 0
	pangkah_kos_match = 0
	perfect_throws = 0
	parries_match = 0
	jurus_match = 0
	clash_count = 0
	fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()

	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	hud_overlay.p_name_lbl.text = "KAMU • %s" % String(p_stats["name"])
	hud_overlay.p_rpm_bar.max_value = float(p_stats["max_rpm"]) * 1.12
	MatchHudSync.sync_sweet_spot_bounds(hud_ctrl, p_stats)

	if mode == Mode.LATIHAN:
		hud_overlay.stage_lbl.text = "LATIHAN MANGKOK KERUCUT • %s" % String(stage["name"])
		hud_overlay.ai_name_lbl.text = "TARGET BAMBU"
		hud_overlay.ai_rpm_bar.max_value = 5.0
		hud_overlay.ai_jurus_bar.visible = false
		practice_handler.start_session(self)
	else:
		var ai_g: Dictionary = GasingCatalog.get_gasing(String(stage["ai_gasing"]))
		hud_overlay.stage_lbl.text = (
			"ADU URI MANGKOK KERUCUT • %s" % String(stage["name"])
			if mode == Mode.ADU_URI else
			"ADU SKILL MANGKOK • %s (%s)" % [String(stage["name"]), String(stage["region"])]
		)
		hud_overlay.ai_name_lbl.text = "%s • %s" % [String(stage["opponent"]), String(ai_g["name"])]
		hud_overlay.ai_rpm_bar.max_value = 3900.0
		hud_overlay.ai_jurus_bar.visible = true
		_begin_simul_round()


func _begin_simul_round() -> void:
	clear_actors()
	fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	duel_handler.reset_round()
	launch_handler.reset_round(duel_handler.ai_brain, stage)

	var win_target: int = CombatConfig.get_i("win_score", 3)
	player_is_attacker = (round_num % 2 == 1)
	if mode == Mode.ADU_URI:
		hud_overlay.score_lbl.text = "ADU URI  •  REKOR %.1f dtk" % SaveData.best_uri_sec
		hud_overlay.role_lbl.text = "LEMPAR BARENG! YANG BERHENTI DULUAN KALAH!"
	else:
		hud_overlay.score_lbl.text = "RONDE %d  •  %d - %d  (Target %d)" % [round_num, player_score, ai_score, win_target]
		hud_overlay.role_lbl.text = (
			"PERAN ANDA: ⚔️ PENYERANG (+10% Serang)  vs  🛡️ PENAHAN"
			if player_is_attacker else
			"PERAN ANDA: 🛡️ PENAHAN (+10% Tangkis)  vs  ⚔️ PENYERANG"
		)

	arena.set_cam_mode(ArenaWorld.CamMode.AIM)
	arena.vfx.set_aim_visible(true)
	MatchHudSync.configure_launch_controls(hud_ctrl, hud_overlay, launch_handler.curve_label())

	phase = Phase.PREP_READY
	_phase_wait = 0.65
	hud_overlay.show_callout("RONDE %d — %s!" % [round_num, "PERAN PENYERANG" if player_is_attacker else "PERAN PENAHAN"], 1.25)
	GameEvents.emit_signal("round_started", round_num, player_is_attacker)


func spawn_player_gasing() -> void:
	if player_gasing != null:
		player_gasing.queue_free()
	player_gasing = GasingBody.new()
	arena.actors_root.add_child(player_gasing)
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	player_gasing.setup(true, p_stats)
	if mode == Mode.PANGKAH:
		player_gasing.set_role_buffs(1.10 if player_is_attacker else 0.98, 0.98 if player_is_attacker else 1.10)
	_connect_gasing_signals(player_gasing)


func spawn_ai_gasing() -> void:
	if ai_gasing != null:
		ai_gasing.queue_free()
	ai_gasing = GasingBody.new()
	arena.actors_root.add_child(ai_gasing)
	var a_stats: Dictionary = GasingCatalog.compute_stats(String(stage["ai_gasing"]), String(stage["ai_paku"]), String(stage["ai_tali"]))
	ai_gasing.setup(false, a_stats)
	if mode == Mode.PANGKAH:
		ai_gasing.set_role_buffs(0.98 if player_is_attacker else 1.10, 1.10 if player_is_attacker else 0.98)
	_connect_gasing_signals(ai_gasing)


func _connect_gasing_signals(body: GasingBody) -> void:
	body.landed.connect(_on_gasing_landed)
	body.wall_hit.connect(_on_gasing_wall_hit)
	body.rim_scraped.connect(_on_gasing_rim_scraped)
	body.toppled.connect(_on_gasing_toppled)


func enter_live_duel() -> void:
	phase = Phase.LIVE_DUEL
	duel_handler.enter_duel(self)


func finish_round(player_won: bool, banner: String) -> void:
	if phase == Phase.ROUND_END or phase == Phase.MATCH_OVER:
		return
	phase = Phase.ROUND_END
	fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	hud_ctrl.controls_enabled = false
	hud_ctrl.show_fast_btn = false
	hud_overlay.countdown_panel.visible = false

	if player_gasing != null:
		SaveData.record_uri_time(player_gasing.spin_time)

	if mode == Mode.ADU_URI:
		player_score = 1 if player_won else 0
		ai_score = 0 if player_won else 1
	elif player_won:
		player_score += 1
	else:
		ai_score += 1

	if player_won:
		SfxManager.play_victory()
	else:
		SfxManager.play_defeat()

	if mode != Mode.ADU_URI:
		var win_target: int = CombatConfig.get_i("win_score", 3)
		hud_overlay.score_lbl.text = "RONDE %d  •  %d - %d  (Target %d)" % [round_num, player_score, ai_score, win_target]
	hud_overlay.show_callout(banner, 2.25, UiTheme.COL_BRASS if player_won else Color(1.0, 0.42, 0.32))
	_phase_wait = 2.3
	GameEvents.emit_signal("round_finished", player_won, player_score, ai_score)


func _complete_match_now() -> void:
	phase = Phase.MATCH_OVER
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	hud_ctrl.controls_enabled = false
	hud_ctrl.show_fast_btn = false
	arena.vfx.set_aim_visible(false)

	var summary: Dictionary = MatchSummaryBuilder.finalize_and_build(self)
	GameEvents.emit_signal("match_finished", summary)
	emit_signal("match_completed", summary)


# --- Input & Event Dispatch ---

func _on_primary_pressed() -> void:
	if (phase == Phase.SIMUL_LAUNCH and not launch_handler.player_launched) or phase == Phase.PRACTICE_AIM:
		launch_handler.start_pull(hud_ctrl)
	elif phase == Phase.LIVE_DUEL:
		duel_handler.try_player_serang(self)


func _on_primary_released() -> void:
	if not launch_handler.stop_pull():
		return
	if phase == Phase.SIMUL_LAUNCH and not launch_handler.player_launched:
		launch_handler.launch_player(self)
	elif phase == Phase.PRACTICE_AIM:
		practice_handler.launch_throw(self)


func _on_sec1_pressed() -> void:
	if phase == Phase.SIMUL_LAUNCH or phase == Phase.PRACTICE_AIM:
		launch_handler.cycle_curve(hud_ctrl)
	elif phase == Phase.LIVE_DUEL:
		duel_handler.try_player_bertahan(self)


func _on_sec2_pressed() -> void:
	if phase == Phase.SIMUL_LAUNCH:
		launch_handler.center_lock(ai_gasing)
	elif phase == Phase.PRACTICE_AIM:
		practice_handler.lock_next_target(self)
	elif phase == Phase.LIVE_DUEL:
		duel_handler.try_player_jurus(self)


func _on_fast_pressed() -> void:
	if phase != Phase.LIVE_DUEL:
		return
	SfxManager.play_ui_click()
	fast_forward = not fast_forward
	hud_ctrl.fast_active = fast_forward
	Engine.time_scale = 2.0 if fast_forward else 1.0


func _on_arena_dragged(screen_pos: Vector2) -> void:
	if phase != Phase.SIMUL_LAUNCH and phase != Phase.PRACTICE_AIM:
		return
	if phase == Phase.SIMUL_LAUNCH and launch_handler.player_launched:
		return
	launch_handler.move_aim_from_screen(arena, screen_pos)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.keycode == KEY_SPACE:
			if ke.pressed and not ke.echo:
				_on_primary_pressed()
			elif not ke.pressed:
				_on_primary_released()
		elif ke.keycode == KEY_E and ke.pressed and not ke.echo:
			_on_sec1_pressed()
		elif ke.keycode == KEY_Q and ke.pressed and not ke.echo:
			_on_sec2_pressed()
		elif ke.keycode == KEY_F and ke.pressed and not ke.echo:
			_on_fast_pressed()


func get_steer_input() -> Vector2:
	var v: Vector2 = hud_ctrl.get_joy_vector()
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		v.y += 1.0
	return v.limit_length(1.0)


func _on_gasing_landed(_body: GasingBody, pos: Vector3, is_pangkah: bool) -> void:
	SfxManager.play_wood_thud(0.85 if is_pangkah else 0.55)
	arena.vfx.spawn_dust(pos, 12, 1.0)
	if is_pangkah:
		arena.vfx.spawn_shockwave(pos, Color(1.0, 0.82, 0.34), 1.5)
		arena.add_shake(0.24)


func _on_gasing_wall_hit(_body: GasingBody, pos: Vector3, speed: float) -> void:
	var inten: float = clampf(speed / 7.5, 0.22, 1.05)
	SfxManager.play_wall_bounce(inten)
	arena.vfx.spawn_wood_chips(pos, 8 if speed > 3.5 else 4)
	arena.vfx.spawn_dust(pos, 6, 0.8)
	arena.add_shake(inten * 0.28)


func _on_gasing_rim_scraped(_body: GasingBody, pos: Vector3, intensity: float) -> void:
	arena.vfx.spawn_dust(pos, 4, clampf(intensity, 0.45, 0.95))


func _on_gasing_toppled(body: GasingBody) -> void:
	if phase == Phase.LIVE_DUEL:
		duel_handler.handle_toppled(self, body)


func _process(delta: float) -> void:
	var unscaled_dt: float = delta / maxf(0.05, Engine.time_scale)
	if _slowmo_timer > 0.0:
		_slowmo_timer -= unscaled_dt
		if _slowmo_timer <= 0.0:
			Engine.time_scale = 2.0 if fast_forward else 1.0
	if _slowmo_cd > 0.0:
		_slowmo_cd = maxf(0.0, _slowmo_cd - unscaled_dt)
	hud_overlay.step_callout(unscaled_dt)

	var live_decay: bool = (phase == Phase.LIVE_DUEL or phase == Phase.PRACTICE_SPIN or phase == Phase.ROUND_END)
	if player_gasing != null:
		player_gasing.step_physics(delta, live_decay)
	if ai_gasing != null:
		ai_gasing.step_physics(delta, live_decay)
	practice_handler.step_targets(delta)

	hud_overlay.update_rpm_cards(player_gasing, ai_gasing, launch_handler.player_launched, launch_handler.ai_launched, mode == Mode.LATIHAN)
	MatchHudSync.sync_spin_hum(player_gasing, ai_gasing, phase == Phase.LIVE_DUEL or phase == Phase.PRACTICE_SPIN)

	match phase:
		Phase.PREP_READY:
			_phase_wait -= unscaled_dt
			launch_handler.update_aim_visuals(arena, get_steer_input(), unscaled_dt, false, practice_handler.targets)
			if _phase_wait <= 0.0:
				phase = Phase.SIMUL_LAUNCH
				SfxManager.play_tick(false)
		Phase.SIMUL_LAUNCH:
			launch_handler.step_simultaneous_launch(self, get_steer_input(), unscaled_dt)
		Phase.PRACTICE_AIM:
			launch_handler.update_aim_visuals(arena, get_steer_input(), unscaled_dt, true, practice_handler.targets)
			launch_handler.step_power_bar(hud_ctrl, unscaled_dt)
		Phase.LIVE_DUEL:
			duel_handler.step_duel(self, delta)
		Phase.PRACTICE_SPIN:
			practice_handler.step_spin(self, delta)
		Phase.ROUND_END:
			_phase_wait -= unscaled_dt
			if _phase_wait <= 0.0:
				var win_target: int = CombatConfig.get_i("win_score", 3)
				if mode == Mode.LATIHAN or mode == Mode.ADU_URI or player_score >= win_target or ai_score >= win_target:
					_complete_match_now()
				else:
					round_num += 1
					_begin_simul_round()
