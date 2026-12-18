class_name PracticeModeHandler
extends RefCounted

# modules/match/PracticeModeHandler.gd — Modul Mode Latihan Pangkah (5 Target Bambu).
# Terpisah sepenuhnya dari Duel AI agar Tim Mode dapat menambah mode tantangan baru dengan pola yang sama!

var targets: Array[TargetBambu] = []
var throws_left: int = 5
var hits: int = 0
var score: int = 0
var spin_t: float = 0.0


func clear() -> void:
	targets.clear()


func start_session(mc: MatchController) -> void:
	mc.clear_actors()
	mc.fast_forward = false
	Engine.time_scale = 1.0
	SfxManager.stop_spin_hum()
	throws_left = 5
	hits = 0
	score = 0
	mc.launch_handler.curve_mode = 0
	mc.hud_overlay.countdown_panel.visible = false
	mc.hud_ctrl.bar_rival_value = -1.0
	mc.hud_ctrl.show_fast_btn = false

	var layout: Array[Vector2] = [
		Vector2(-1.90, -1.25),
		Vector2(-0.95, -1.95),
		Vector2(0.00, 0.00),
		Vector2(0.95, -1.95),
		Vector2(1.90, -1.25)
	]
	for p in layout:
		var tb := TargetBambu.new()
		mc.arena.actors_root.add_child(tb)
		tb.setup(p)
		targets.append(tb)

	mc.launch_handler.aim_xz = Vector2.ZERO
	enter_aim(mc)
	mc.hud_overlay.show_callout("LATIHAN MANGKOK KERUCUT — 5 BAMBU!", 1.8)


func enter_aim(mc: MatchController) -> void:
	mc.phase = MatchController.Phase.PRACTICE_AIM
	mc.launch_handler.reset_for_practice()
	MatchHudSync.configure_practice_aim(mc.hud_ctrl, mc.hud_overlay, mc.launch_handler.curve_label())
	mc.arena.set_cam_mode(ArenaWorld.CamMode.AIM)
	mc.arena.vfx.set_aim_visible(true)
	update_hud(mc)


func update_hud(mc: MatchController) -> void:
	mc.hud_overlay.score_lbl.text = "SKOR: %d  •  SISA LEMPAR: %d" % [score, throws_left]
	mc.hud_overlay.role_lbl.text = "TARGET BAMBU JATUH: %d / %d" % [hits, targets.size()]
	mc.hud_overlay.ai_rpm_lbl.text = "%d / %d" % [hits, targets.size()]
	mc.hud_overlay.ai_rpm_bar.value = float(hits)


func lock_next_target(mc: MatchController) -> void:
	SfxManager.play_ui_click()
	for tb in targets:
		if tb.standing:
			mc.launch_handler.aim_xz = Vector2(tb.position.x, tb.position.z)
			return


func launch_throw(mc: MatchController) -> void:
	var p_stats: Dictionary = GasingCatalog.compute_stats(SaveData.equipped_gasing, SaveData.equipped_paku, SaveData.equipped_tali)
	var lo: float = mc.hud_ctrl.bar_sweet_lo
	var hi: float = mc.hud_ctrl.bar_sweet_hi
	var power: float = mc.launch_handler.pull_power
	var is_perfect: bool = (power >= lo and power <= hi)
	var rpm_ratio: float = 1.08 if is_perfect else lerpf(0.72, 0.96, clampf(power, 0.0, 1.0))
	if is_perfect:
		mc.perfect_throws += 1
		score += 50
		SfxManager.play_perfect_chime()
		mc.hud_overlay.show_callout("⚡ LECUTAN SEMPURNA! +50", 1.0)

	var land_xz: Vector2 = mc.launch_handler.aim_xz
	if land_xz.length() > ConeSurface.AIM_MAX_RADIUS:
		land_xz = land_xz.normalized() * ConeSurface.AIM_MAX_RADIUS
	var start_pos := Vector3(clampf(land_xz.x * 0.35, -2.0, 2.0), 3.10, 5.65)
	mc.spawn_player_gasing()
	mc.player_gasing.launch_throw(start_pos, land_xz, float(p_stats["max_rpm"]) * rpm_ratio, true, mc.launch_handler.curve_value(), 3.6)
	SfxManager.play_whip_snap(is_perfect)
	mc.arena.vfx.play_whip_snap(start_pos, land_xz)
	mc.arena.vfx.set_aim_visible(false)

	throws_left -= 1
	spin_t = 0.0
	mc.hud_ctrl.is_launch_phase = false
	mc.hud_ctrl.bar_mode_rpm = true
	mc.hud_ctrl.bar_label_top = "RPM"
	mc.hud_ctrl.primary_label = "SERANG"
	mc.arena.set_cam_mode(ArenaWorld.CamMode.ACTION, Vector3(land_xz.x, 0.0, land_xz.y), 3.4)
	mc.phase = MatchController.Phase.PRACTICE_SPIN
	update_hud(mc)


func step_targets(delta: float) -> void:
	for tb in targets:
		tb.step_physics(delta)


func step_spin(mc: MatchController, delta: float) -> void:
	spin_t += delta
	if mc.player_gasing != null:
		mc.player_gasing.apply_lean_steer(mc.get_steer_input(), delta)
		mc.hud_ctrl.bar_value = clampf(mc.player_gasing.rpm / maxf(1.0, mc.player_gasing.max_rpm), 0.0, 1.0)
		mc.hud_ctrl.bar_value_text = "%d" % int(round(mc.player_gasing.rpm))
		for tb in targets:
			if tb.check_hit(mc.player_gasing):
				hits += 1
				score += 120
				SfxManager.play_bambu_knock()
				mc.arena.vfx.spawn_dust(tb.position, 12, 1.0)
				mc.arena.vfx.spawn_sparks(tb.position + Vector3(0, 0.5, 0), 10, false)
				mc.arena.add_shake(0.35)
				mc.hud_overlay.show_callout("🎯 KENA TARGET! +120", 0.95)
				update_hud(mc)

	var all_down: bool = (hits >= targets.size())
	if all_down or spin_t > 2.8 or (mc.player_gasing != null and not mc.player_gasing.is_alive()):
		if all_down:
			score += throws_left * 80
			SfxManager.play_victory()
			mc.hud_overlay.show_callout("🔥 SEMUA TARGET BAMBU JATUH!", 1.8)
			mc.phase = MatchController.Phase.ROUND_END
			mc.set_phase_wait(1.9)
		elif throws_left <= 0:
			mc.phase = MatchController.Phase.ROUND_END
			mc.set_phase_wait(1.4)
		else:
			enter_aim(mc)
