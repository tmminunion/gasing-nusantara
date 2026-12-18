class_name LaunchPhaseHandler
extends RefCounted

# modules/match/LaunchPhaseHandler.gd — Modul Fase Adu Lempar Bareng (4.5 dtk) & Tarik Tali Zona Emas.
# Memisahkan logika bidikan, bar kekuatan, penalti telat, & pelepasan lemparan dari MatchController!

var launch_time_left: float = 4.5
var player_launched: bool = false
var ai_launched: bool = false
var ai_launch_delay: float = 1.6
var ai_will_timeout: bool = false
var _last_tick_sec: int = 5

var aim_xz: Vector2 = Vector2(0.0, -0.35)
var curve_mode: int = 0  # -1 Kiri, 0 Lurus, +1 Kanan
var pulling_string: bool = false
var pull_power: float = 0.0
var pull_dir: float = 1.0


func reset_round(ai_brain: AiBrain, stage: Dictionary) -> void:
	pulling_string = false
	pull_power = 0.0
	pull_dir = 1.0
	curve_mode = 0
	player_launched = false
	ai_launched = false
	ai_brain.reset(float(stage.get("ai_skill", 0.55)))
	ai_launch_delay = ai_brain.pick_launch_delay()
	ai_will_timeout = ai_brain.should_timeout_launch()
	launch_time_left = CombatConfig.get_f("launch_window_sec", 4.5)
	_last_tick_sec = int(ceil(launch_time_left))
	aim_xz = Vector2(randf_range(-0.65, 0.65), randf_range(-0.45, 0.75))


func reset_for_practice() -> void:
	pulling_string = false
	pull_power = 0.0
	pull_dir = 1.0


func curve_value() -> float:
	return float(curve_mode) * 0.72


func curve_label() -> String:
	if curve_mode < 0:
		return "↶ KIRI"
	if curve_mode > 0:
		return "KANAN ↷"
	return "LURUS"


func cycle_curve(hud_ctrl: GasingHudControls) -> void:
	SfxManager.play_ui_click()
	curve_mode = -1 if curve_mode == 0 else (1 if curve_mode == -1 else 0)
	hud_ctrl.sec1_label = curve_label()


func start_pull(hud_ctrl: GasingHudControls) -> void:
	pulling_string = true
	pull_power = 0.14
	pull_dir = 1.0
	hud_ctrl.is_charging_bar = true
	hud_ctrl.primary_label = "LEPAS!"


func stop_pull() -> bool:
	if not pulling_string:
		return false
	pulling_string = false
	return true


func center_lock(ai_gasing: GasingBody) -> void:
	SfxManager.play_ui_click()
	if ai_gasing != null and ai_gasing.is_alive():
		aim_xz = Vector2(ai_gasing.position.x, ai_gasing.position.z) * 0.65
	else:
		aim_xz = Vector2.ZERO


func move_aim_from_screen(arena: ArenaWorld, screen_pos: Vector2) -> void:
	var res: Dictionary = arena.screen_to_arena_xz(screen_pos)
	if not bool(res["hit"]):
		return
	var xz: Vector2 = res["xz"] as Vector2
	if xz.length() > ConeSurface.AIM_MAX_RADIUS:
		xz = xz.normalized() * ConeSurface.AIM_MAX_RADIUS
	aim_xz = xz


func update_aim_visuals(arena: ArenaWorld, steer: Vector2, unscaled_dt: float, is_practice: bool, targets: Array[TargetBambu]) -> void:
	if steer.length() > 0.05:
		aim_xz += steer * unscaled_dt * 4.4
		if aim_xz.length() > ConeSurface.AIM_MAX_RADIUS:
			aim_xz = aim_xz.normalized() * ConeSurface.AIM_MAX_RADIUS

	var locked: bool = (aim_xz.length() < 0.85)
	if is_practice:
		locked = false
		for tb in targets:
			if tb.standing and aim_xz.distance_to(Vector2(tb.position.x, tb.position.z)) < 0.65:
				locked = true
				break

	var start_p := Vector3(clampf(aim_xz.x * 0.35, -2.0, 2.0), 3.10, 5.65)
	arena.vfx.update_aim(start_p, aim_xz, true, curve_value(), locked)


func step_power_bar(hud_ctrl: GasingHudControls, unscaled_dt: float) -> void:
	if pulling_string:
		pull_power += pull_dir * unscaled_dt * 1.25
		if pull_power >= 1.0:
			pull_power = 1.0
			pull_dir = -1.0
		elif pull_power <= 0.14:
			pull_power = 0.14
			pull_dir = 1.0
	else:
		pull_power = lerpf(pull_power, 0.0, unscaled_dt * 8.0)
	hud_ctrl.is_charging_bar = pulling_string
	hud_ctrl.bar_value = clampf(pull_power, 0.0, 1.0)
	hud_ctrl.bar_value_text = "%d%%" % int(round(pull_power * 100.0))


func launch_player(mc: MatchController) -> void:
	player_launched = true
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var lo: float = mc.hud_ctrl.bar_sweet_lo
	var hi: float = mc.hud_ctrl.bar_sweet_hi

	var is_perfect: bool = (pull_power >= lo and pull_power <= hi)
	var rpm_ratio: float = 0.78
	var jitter_r: float = 0.34
	if is_perfect:
		rpm_ratio = 1.08
		jitter_r = 0.05
		mc.perfect_throws += 1
		SfxManager.play_perfect_chime()
		mc.hud_overlay.show_callout("⚡ LECUTAN SEMPURNA! (+25% JURUS)", 1.05, Color(1.0, 0.88, 0.26))
	elif pull_power > hi:
		rpm_ratio = 0.90
		jitter_r = 0.26
		mc.hud_overlay.show_callout("TERLALU TEGANG!", 0.85, Color(1.0, 0.44, 0.28))
	else:
		rpm_ratio = lerpf(0.68, 0.97, clampf(pull_power / maxf(0.1, lo), 0.0, 1.0))
		jitter_r = lerpf(0.28, 0.12, clampf(pull_power / maxf(0.1, lo), 0.0, 1.0))

	jitter_r /= float(p_stats.get("accuracy_mult", 1.0))
	var land_xz: Vector2 = aim_xz + Vector2(randf_range(-jitter_r, jitter_r), randf_range(-jitter_r, jitter_r))
	if land_xz.length() > ConeSurface.AIM_MAX_RADIUS:
		land_xz = land_xz.normalized() * ConeSurface.AIM_MAX_RADIUS

	var start_pos := Vector3(clampf(land_xz.x * 0.35, -2.0, 2.0), 3.10, 5.65)
	var launch_rpm: float = float(p_stats["max_rpm"]) * rpm_ratio

	mc.spawn_player_gasing()
	if is_perfect:
		mc.player_gasing.add_jurus_gauge(CombatConfig.get_f("gauge_perfect_launch", 0.25))
	var skid: float = 3.6 if mc.player_is_attacker else 2.7
	mc.player_gasing.launch_throw(start_pos, land_xz, launch_rpm, mc.player_is_attacker, curve_value(), skid)

	SfxManager.play_whip_snap(is_perfect)
	mc.arena.vfx.play_whip_snap(start_pos, land_xz)
	mc.arena.vfx.set_aim_visible(false)

	if not ai_launched and not ai_will_timeout:
		var elapsed: float = CombatConfig.get_f("launch_window_sec", 4.5) - launch_time_left
		ai_launch_delay = minf(ai_launch_delay, elapsed + 0.30)

	if player_launched and ai_launched:
		mc.enter_live_duel()


func launch_ai(mc: MatchController) -> void:
	if ai_launched:
		return
	ai_launched = true
	mc.spawn_ai_gasing()
	var skill: float = float(mc.stage.get("ai_skill", 0.55))
	var spread: float = lerpf(1.7, 0.65, skill)
	var land_xz := Vector2(randf_range(-spread, spread), randf_range(-1.6, 0.55))
	var start_pos := Vector3(clampf(land_xz.x * 0.35, -2.0, 2.0), 3.10, -5.65)
	var launch_rpm: float = float(mc.ai_gasing.stats["max_rpm"]) * lerpf(0.84, 1.04, skill)
	var skid: float = 3.5 if not mc.player_is_attacker else 2.7

	mc.ai_gasing.launch_throw(start_pos, land_xz, launch_rpm, not mc.player_is_attacker, randf_range(-0.72, 0.72), skid)
	SfxManager.play_whip_snap(skill > 0.78)
	mc.arena.vfx.play_whip_snap(start_pos, land_xz)

	if player_launched and ai_launched:
		mc.enter_live_duel()


func step_simultaneous_launch(mc: MatchController, steer: Vector2, unscaled_dt: float) -> void:
	launch_time_left -= unscaled_dt
	var elapsed: float = CombatConfig.get_f("launch_window_sec", 4.5) - launch_time_left

	var ceil_s: int = int(ceil(maxf(0.0, launch_time_left)))
	if ceil_s < _last_tick_sec and ceil_s > 0:
		_last_tick_sec = ceil_s
		SfxManager.play_tick(ceil_s <= 2)

	if not ai_launched and not ai_will_timeout and elapsed >= ai_launch_delay:
		launch_ai(mc)

	var urgent: bool = launch_time_left <= 1.8
	mc.hud_overlay.countdown_lbl.text = "⏱ LEMPAR BARENG: %.1f dtk" % maxf(0.0, launch_time_left)
	mc.hud_overlay.countdown_lbl.add_theme_color_override("font_color", Color(1.0, 0.30, 0.22) if urgent else UiTheme.COL_BRASS)
	mc.hud_overlay.launch_status_lbl.text = "KAMU: %s   |   LAWAN: %s" % [
		"✓ TERLECUT" if player_launched else "SIAP...",
		"✓ TERLECUT" if ai_launched else "SIAP..."
	]

	if not player_launched:
		update_aim_visuals(mc.arena, steer, unscaled_dt, false, mc.practice_handler.targets)
		step_power_bar(mc.hud_ctrl, unscaled_dt)
	else:
		mc.hud_ctrl.bar_value = clampf(pull_power, 0.0, 1.0)

	if launch_time_left <= 0.0 and not (player_launched and ai_launched):
		_handle_timeout(mc)


func _handle_timeout(mc: MatchController) -> void:
	pulling_string = false
	mc.arena.vfx.set_aim_visible(false)
	mc.hud_overlay.countdown_panel.visible = false
	SfxManager.play_timeout_penalty()
	mc.arena.add_shake(0.55)

	if not player_launched and ai_launched:
		mc.finish_round(false, "⏰ TELAT LEMPAR! PENALTI SKOR +1 LAWAN!")
	elif player_launched and not ai_launched:
		mc.finish_round(true, "⚡ LAWAN TELAT LEMPAR! ANDA +1 SKOR!")
	else:
		mc.finish_round(false, "⏰ WAKTU HABIS! TELAT MELEMPAR!")
