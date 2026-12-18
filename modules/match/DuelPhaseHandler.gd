class_name DuelPhaseHandler
extends RefCounted

# modules/match/DuelPhaseHandler.gd — Modul Fase Duel Bebas Multi-Clash & Skill Tempur Real-Time.
# Mengelola aksi SERANG, BERTAHAN (Perfect Parry), JURUS, AI Brain, ClashResolver, & kamera auto-zoom!

var ai_brain: AiBrain = AiBrain.new()
var round_timer: float = 0.0
var uri_elapsed: float = 0.0
var round_clashes: int = 0
var serang_cd: float = 0.0
var bertahan_cd: float = 0.0


func reset_round() -> void:
	round_timer = 0.0
	uri_elapsed = 0.0
	round_clashes = 0
	serang_cd = 0.75
	bertahan_cd = 0.60


func enter_duel(mc: MatchController) -> void:
	reset_round()
	mc.arena.vfx.set_aim_visible(false)
	mc.arena.set_cam_mode(ArenaWorld.CamMode.ACTION, Vector3.ZERO, 3.8)
	MatchHudSync.configure_duel_controls(mc.hud_ctrl, mc.hud_overlay)
	update_duel_banner(mc)


func update_duel_banner(mc: MatchController) -> void:
	if mc.mode == MatchController.Mode.ADU_URI:
		mc.hud_overlay.role_lbl.text = "💥 BENTROK: %d×  •  ⏱ %.1f dtk  •  YANG BERHENTI DULUAN KALAH!" % [round_clashes, uri_elapsed]
	else:
		mc.hud_overlay.role_lbl.text = "💥 BENTROK: %d×  •  TANGKIS: %d  •  YANG BERHENTI DULUAN KALAH!" % [round_clashes, mc.parries_match]


func try_player_serang(mc: MatchController) -> void:
	if serang_cd > 0.0 or mc.player_gasing == null:
		return
	var res: Dictionary = SkillSystem.activate_serang(mc.player_gasing, mc.ai_gasing)
	if bool(res.get("ok", false)):
		serang_cd = CombatConfig.get_f("serang_cooldown", 2.35)
		var is_crit: bool = bool(res.get("crit", false))
		SfxManager.play_serbu_dash()
		mc.arena.vfx.spawn_shockwave(mc.player_gasing.position, Color(1.0, 0.84, 0.22) if is_crit else Color(1.0, 0.56, 0.16), 1.8 if is_crit else 1.45)
		mc.arena.vfx.spawn_sparks(mc.player_gasing.position + Vector3(0, 0.48, 0), 12 if is_crit else 7, is_crit)
		mc.arena.add_shake(0.24 if is_crit else 0.16)
		mc.hud_overlay.show_callout(
			"⚡ SERANG KRITIS!" if is_crit else "⚡ SERANG PANGKAH!",
			0.75,
			Color(1.0, 0.88, 0.24) if is_crit else Color(1.0, 0.66, 0.20)
		)
		GameEvents.emit_signal("skill_activated", true, "serang", res)


func try_player_bertahan(mc: MatchController) -> void:
	if bertahan_cd > 0.0 or mc.player_gasing == null:
		return
	var res: Dictionary = SkillSystem.activate_bertahan(mc.player_gasing)
	if bool(res.get("ok", false)):
		bertahan_cd = CombatConfig.get_f("bertahan_cooldown", 2.75)
		SfxManager.play_guard_up()
		mc.arena.vfx.spawn_shockwave(mc.player_gasing.position, Color(0.24, 0.90, 1.0), 1.65)
		mc.hud_overlay.show_callout("🛡️ BERTAHAN — SIAP TANGKIS!", 0.72, Color(0.36, 0.94, 1.0))
		GameEvents.emit_signal("skill_activated", true, "bertahan", res)


func try_player_jurus(mc: MatchController) -> void:
	if mc.player_gasing == null or mc.player_gasing.jurus_gauge < 0.999:
		SfxManager.play_ui_click()
		return
	var res: Dictionary = SkillSystem.activate_jurus(mc.player_gasing, mc.ai_gasing)
	if bool(res.get("ok", false)):
		mc.jurus_match += 1
		SfxManager.play_jurus_burst()
		mc.arena.vfx.spawn_jurus_burst(mc.player_gasing.position + Vector3(0, 0.4, 0))
		mc.arena.add_shake(0.42)
		mc.hud_overlay.show_callout("🔥 JURUS: %s!" % String(res.get("jurus_name", "PANGKAH")), 1.15, Color(1.0, 0.64, 1.0))
		GameEvents.emit_signal("skill_activated", true, "jurus", res)


func step_duel(mc: MatchController, delta: float) -> void:
	round_timer += delta
	if mc.player_gasing != null and mc.player_gasing.state == GasingBody.State.SPINNING:
		uri_elapsed = mc.player_gasing.spin_time

	serang_cd = maxf(0.0, serang_cd - delta)
	bertahan_cd = maxf(0.0, bertahan_cd - delta)
	MatchHudSync.sync_live_duel_hud(mc.hud_ctrl, mc.player_gasing, mc.ai_gasing, serang_cd, bertahan_cd)
	update_duel_banner(mc)

	if mc.player_gasing != null:
		mc.player_gasing.apply_lean_steer(mc.get_steer_input(), delta)

	var ai_ev: Dictionary = ai_brain.step(delta, mc.ai_gasing, mc.player_gasing)
	if String(ai_ev.get("event", "none")) != "none":
		_handle_ai_event(mc, ai_ev)

	if mc.player_gasing != null and mc.ai_gasing != null:
		var col: Dictionary = ClashResolver.resolve(mc.player_gasing, mc.ai_gasing)
		if bool(col.get("hit", false)):
			_handle_clash_result(mc, col)

		var mid: Vector3 = (mc.player_gasing.position + mc.ai_gasing.position) * 0.5
		var spread: float = Vector2(
			mc.player_gasing.position.x - mc.ai_gasing.position.x,
			mc.player_gasing.position.z - mc.ai_gasing.position.z
		).length()
		mc.arena.set_cam_mode(ArenaWorld.CamMode.ACTION, mid, spread)


func handle_toppled(mc: MatchController, body: GasingBody) -> void:
	mc.arena.vfx.spawn_dust(body.position, 16, 1.2)
	mc.arena.add_shake(0.32)
	GameEvents.emit_signal("gasing_toppled", body.is_player, round_clashes)

	var rival: GasingBody = mc.ai_gasing if body.is_player else mc.player_gasing
	if rival != null and not rival.is_alive():
		var p_rpm: float = mc.player_gasing.rpm if mc.player_gasing != null else 0.0
		var a_rpm: float = mc.ai_gasing.rpm if mc.ai_gasing != null else 0.0
		if p_rpm >= a_rpm:
			mc.pangkah_kos_match += 1
			SaveData.record_pangkah_ko()
			mc.finish_round(true, "⚡ PHOTO-FINISH! ANDA BERPUTAR LEBIH LAMA! (%d× BENTROK)" % round_clashes)
		else:
			mc.finish_round(false, "💥 PHOTO-FINISH! GASING ANDA BERHENTI DULUAN! (%d× BENTROK)" % round_clashes)
		return

	if body.is_player:
		mc.finish_round(false, "💥 GASING ANDA BERHENTI DULUAN! (%d× BENTROK)" % round_clashes)
	else:
		mc.pangkah_kos_match += 1
		SaveData.record_pangkah_ko()
		mc.finish_round(true, "🏆 LAWAN BERHENTI DULUAN! (%d× BENTROK)" % round_clashes)


func _handle_ai_event(mc: MatchController, ai_ev: Dictionary) -> void:
	var ev: String = String(ai_ev.get("event", "none"))
	if ev == "telegraph":
		SfxManager.play_telegraph_warn()
		var is_j: bool = bool(ai_ev.get("is_jurus", false))
		mc.hud_overlay.show_callout(
			"⚠ AWAS JURUS LAWAN! TEKAN 🛡️ BERTAHAN!" if is_j else "⚠ LAWAN ANCANG SERANG! SIAP 🛡️ BERTAHAN!",
			0.75,
			Color(1.0, 0.34, 0.24)
		)
	elif ev == "serang":
		SfxManager.play_serbu_dash()
		if mc.ai_gasing != null:
			mc.arena.vfx.spawn_shockwave(mc.ai_gasing.position, Color(1.0, 0.34, 0.22), 1.5)
	elif ev == "bertahan":
		SfxManager.play_guard_up()
		if mc.ai_gasing != null:
			mc.arena.vfx.spawn_shockwave(mc.ai_gasing.position, Color(0.28, 0.88, 1.0), 1.45)
	elif ev == "jurus":
		SfxManager.play_jurus_burst()
		if mc.ai_gasing != null:
			mc.arena.vfx.spawn_jurus_burst(mc.ai_gasing.position + Vector3(0, 0.4, 0))
			var d: Dictionary = ai_ev.get("data", {}) as Dictionary
			mc.hud_overlay.show_callout("🔥 JURUS LAWAN: %s!" % String(d.get("jurus_name", "PANGKAH")), 1.0, Color(1.0, 0.38, 0.32))
	GameEvents.emit_signal("skill_activated", false, ev, ai_ev)


func _handle_clash_result(mc: MatchController, col: Dictionary) -> void:
	mc.clash_count += 1
	round_clashes += 1
	var outcome: String = String(col.get("outcome", "normal"))
	var telak: bool = bool(col.get("telak", false))
	var pos: Vector3 = col["pos"] as Vector3
	var inten: float = float(col.get("intensity", 0.7))

	update_duel_banner(mc)
	GameEvents.emit_signal("clash_occurred", outcome, round_clashes, pos)

	if outcome == "perfect_parry":
		var parrier: GasingBody = col.get("parrier") as GasingBody
		SfxManager.play_parry_clang()
		mc.arena.vfx.spawn_parry_burst(pos)
		mc.arena.add_shake(0.72)
		if parrier != null and parrier.is_player:
			mc.parries_match += 1
			SaveData.record_parry()
			mc.hud_overlay.show_callout("🛡️⚡ TANGKIS SEMPURNA! +145 RPM & +42% JURUS!", 1.25, Color(0.36, 0.96, 1.0))
		else:
			mc.hud_overlay.show_callout("🛡️ LAWAN MENANGKIS SERANGAN!", 1.05, Color(1.0, 0.48, 0.28))
		mc.trigger_slowmo(0.28, 0.18)
		return

	if outcome == "guard_block":
		SfxManager.play_pangkah_clash(false, inten * 0.8)
		mc.arena.vfx.spawn_shockwave(pos, Color(0.28, 0.86, 1.0), 1.8)
		mc.arena.vfx.spawn_sparks(pos, 10, false, Color(0.36, 0.90, 1.0))
		mc.arena.add_shake(0.28)
		var blocker: GasingBody = col.get("blocker") as GasingBody
		if blocker != null and blocker.is_player:
			mc.hud_overlay.show_callout("🛡️ TAHAN KOKOH! (+22% JURUS)", 0.85, Color(0.42, 0.92, 1.0))
		return

	if outcome == "clash_explosion":
		SfxManager.play_pangkah_clash(true, 1.25)
		mc.arena.vfx.spawn_jurus_burst(pos)
		mc.arena.add_shake(0.75)
		mc.hud_overlay.show_callout("💥 ADU SERANG DAHSYAT! #%d!" % round_clashes, 1.05, Color(1.0, 0.84, 0.24))
		mc.trigger_slowmo(0.32, 0.15)
		return

	SfxManager.play_pangkah_clash(telak, inten)
	mc.arena.vfx.spawn_sparks(pos, 14 if telak else 9, telak)
	mc.arena.vfx.spawn_dust(Vector3(pos.x, ConeSurface.bowl_y(Vector2(pos.x, pos.z).length()), pos.z), 9, 1.05 if telak else 0.72)
	mc.arena.add_shake(0.62 if telak else 0.30)

	if outcome == "jurus":
		mc.arena.vfx.spawn_jurus_burst(pos)
		mc.hud_overlay.show_callout("🔥 HANTAMAN JURUS TELAK! #%d!" % round_clashes, 1.10, Color(1.0, 0.56, 1.0))
		mc.trigger_slowmo(0.30, 0.16)
	elif outcome == "crit":
		mc.arena.vfx.spawn_shockwave(pos, Color(1.0, 0.82, 0.18), 2.7)
		mc.hud_overlay.show_callout("⚡ SERANG KRITIS! #%d!" % round_clashes, 1.00, Color(1.0, 0.88, 0.22))
		mc.trigger_slowmo(0.36, 0.13)
	elif outcome == "telak":
		mc.arena.vfx.spawn_shockwave(pos, Color(1.0, 0.72, 0.20), 2.4)
		mc.hud_overlay.show_callout("💥 BENTROK #%d TELAK!" % round_clashes, 0.95)
		mc.trigger_slowmo(0.38, 0.12)
	elif round_clashes >= 3 and (round_clashes % 3 == 0):
		mc.hud_overlay.show_callout("🔥 ADU BEBAS #%d!" % round_clashes, 0.82)
