class_name MatchHudSync
extends RefCounted

# modules/match/MatchHudSync.gd — Adaptor sinkronisasi state pertandingan ke GasingHudControls, MatchHudOverlay, & Audio Spin Hum.
# Memisahkan logika binding UI dari MatchController agar perubahan HUD tidak menyentuh aturan main!


static func sync_sweet_spot_bounds(hud_ctrl: GasingHudControls, p_stats: Dictionary) -> void:
	var sw: float = float(p_stats.get("sweet_spot_width", 0.16))
	var center: float = 0.84
	hud_ctrl.bar_sweet_lo = clampf(center - sw * 0.5, 0.56, 0.88)
	hud_ctrl.bar_sweet_hi = clampf(center + sw * 0.5, hud_ctrl.bar_sweet_lo + 0.08, 0.96)


static func configure_launch_controls(hud_ctrl: GasingHudControls, hud_overlay: MatchHudOverlay, curve_lbl: String) -> void:
	hud_ctrl.reset_inputs()
	hud_ctrl.bar_rival_value = -1.0
	hud_ctrl.show_fast_btn = false
	hud_ctrl.fast_active = false
	hud_ctrl.primary_crit_glow = false
	hud_ctrl.primary_cd_sec = 0.0
	hud_ctrl.sec1_active = false
	hud_ctrl.sec1_alert_glow = false
	hud_ctrl.sec1_cd_sec = 0.0
	hud_ctrl.sec2_ready = false
	hud_ctrl.sec2_gauge_ratio = 0.0
	hud_ctrl.is_charging_bar = false
	hud_ctrl.controls_enabled = true
	hud_ctrl.is_launch_phase = true
	hud_ctrl.bar_mode_rpm = false
	hud_ctrl.bar_label_top = "TENAGA"
	hud_ctrl.bar_value = 0.0
	hud_ctrl.bar_value_text = "0%"
	hud_ctrl.primary_label = "TAHAN!"
	hud_ctrl.primary_color = Color(1.0, 0.68, 0.14)
	hud_ctrl.primary_cd_ratio = 0.0
	hud_ctrl.sec1_icon = "curve"
	hud_ctrl.sec1_label = curve_lbl
	hud_ctrl.sec1_cd_ratio = 0.0
	hud_ctrl.sec2_icon = "lock"
	hud_ctrl.sec2_label = "TENGAH"

	hud_overlay.countdown_panel.visible = true
	hud_overlay.countdown_lbl.text = "SIAP... LEMPAR BARENG!"
	hud_overlay.launch_status_lbl.text = "KAMU: SIAP   |   LAWAN: SIAP"
	hud_overlay.hint_lbl.text = "1. Bidik mangkok  •  2. TAHAN tombol emas & LEPAS di ★ ZONA EMAS!  (Telat = Lawan +1)"


static func configure_duel_controls(hud_ctrl: GasingHudControls, hud_overlay: MatchHudOverlay) -> void:
	hud_overlay.countdown_panel.visible = false
	hud_ctrl.is_launch_phase = false
	hud_ctrl.is_charging_bar = false
	hud_ctrl.show_fast_btn = true
	hud_ctrl.fast_active = false
	hud_ctrl.bar_mode_rpm = true
	hud_ctrl.bar_label_top = "RPM"
	hud_ctrl.primary_label = "SERANG"
	hud_ctrl.primary_color = Color(1.0, 0.44, 0.14)
	hud_ctrl.sec1_icon = "shield"
	hud_ctrl.sec1_label = "BERTAHAN"
	hud_ctrl.sec2_icon = "jurus"
	hud_ctrl.sec2_label = "JURUS 0%"
	hud_overlay.hint_lbl.text = "🕹️ GERAK arahkan gasing • ⚡ SERANG dekat = Kritis • 🛡️ BERTAHAN saat lawan merah = TANGKIS!"


static func configure_practice_aim(hud_ctrl: GasingHudControls, hud_overlay: MatchHudOverlay, curve_lbl: String) -> void:
	hud_ctrl.controls_enabled = true
	hud_ctrl.is_launch_phase = true
	hud_ctrl.is_charging_bar = false
	hud_ctrl.bar_mode_rpm = false
	hud_ctrl.bar_rival_value = -1.0
	hud_ctrl.bar_label_top = "TENAGA"
	hud_ctrl.primary_label = "TAHAN!"
	hud_ctrl.primary_color = Color(1.0, 0.68, 0.14)
	hud_ctrl.sec1_icon = "curve"
	hud_ctrl.sec1_label = curve_lbl
	hud_ctrl.sec2_icon = "lock"
	hud_ctrl.sec2_label = "TARGET"
	hud_overlay.hint_lbl.text = "Bidik target bambu (sentuh mangkok / Joystick) • TAHAN tombol emas & LEPAS di ★ ZONA EMAS!"


static func sync_live_duel_hud(
	hud_ctrl: GasingHudControls,
	player_g: GasingBody,
	ai_g: GasingBody,
	serang_cd: float,
	bertahan_cd: float
) -> void:
	var s_cd_max: float = CombatConfig.get_f("serang_cooldown", 2.35)
	var b_cd_max: float = CombatConfig.get_f("bertahan_cooldown", 2.75)
	hud_ctrl.primary_cd_ratio = serang_cd / maxf(0.1, s_cd_max)
	hud_ctrl.primary_cd_sec = serang_cd
	hud_ctrl.sec1_cd_ratio = bertahan_cd / maxf(0.1, b_cd_max)
	hud_ctrl.sec1_cd_sec = bertahan_cd

	if player_g == null:
		return
	var ref_rpm: float = maxf(player_g.max_rpm, ai_g.max_rpm if ai_g != null else 3200.0)
	hud_ctrl.bar_value = clampf(player_g.rpm / maxf(1.0, ref_rpm), 0.0, 1.0)
	hud_ctrl.bar_value_text = "%d" % int(round(player_g.rpm))
	var ai_telegraphing: bool = false
	if ai_g != null:
		hud_ctrl.bar_rival_value = clampf(ai_g.rpm / maxf(1.0, ref_rpm), 0.0, 1.0)
		ai_telegraphing = (ai_g.telegraph_timer > 0.0 and ai_g.is_alive())
		var my_xz := Vector2(player_g.position.x, player_g.position.z)
		var dist_r: float = my_xz.distance_to(Vector2(ai_g.position.x, ai_g.position.z))
		var in_crit: bool = (serang_cd <= 0.0) and (
			dist_r <= CombatConfig.get_f("serang_crit_dist", 2.55)
			or my_xz.length() >= CombatConfig.get_f("serang_crit_slope_r", 1.85)
		)
		hud_ctrl.primary_crit_glow = in_crit
		hud_ctrl.primary_label = "KRITIS!" if in_crit else "SERANG"

	hud_ctrl.sec1_active = player_g.is_guarding()
	hud_ctrl.sec1_alert_glow = ai_telegraphing and bertahan_cd <= 0.0 and not player_g.is_guarding()
	if player_g.is_in_parry_window() or hud_ctrl.sec1_alert_glow:
		hud_ctrl.sec1_label = "TANGKIS!"
	elif player_g.is_guarding():
		hud_ctrl.sec1_label = "PERISAI"
	else:
		hud_ctrl.sec1_label = "BERTAHAN"

	hud_ctrl.sec2_gauge_ratio = player_g.jurus_gauge
	hud_ctrl.sec2_ready = (player_g.jurus_gauge >= 0.999)
	hud_ctrl.sec2_label = "🔥 JURUS!" if hud_ctrl.sec2_ready else "JURUS %d%%" % int(round(player_g.jurus_gauge * 100.0))


static func sync_spin_hum(player_g: GasingBody, ai_g: GasingBody, active_phase: bool) -> void:
	var best_ratio: float = 0.0
	var max_wob: float = 0.0
	var spinning_any: bool = false
	if player_g != null and player_g.state == GasingBody.State.SPINNING:
		spinning_any = true
		best_ratio = maxf(best_ratio, player_g.rpm / 3200.0)
		max_wob = maxf(max_wob, clampf(player_g.tilt_angle / 0.85, 0.0, 1.0))
	if ai_g != null and ai_g.state == GasingBody.State.SPINNING:
		spinning_any = true
		best_ratio = maxf(best_ratio, ai_g.rpm / 3200.0)
		max_wob = maxf(max_wob, clampf(ai_g.tilt_angle / 0.85, 0.0, 1.0))
	SfxManager.update_spin_hum(best_ratio, max_wob, spinning_any and active_phase)
