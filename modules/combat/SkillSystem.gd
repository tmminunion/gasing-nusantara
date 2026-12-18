class_name SkillSystem
extends RefCounted

# modules/combat/SkillSystem.gd — Sistem Skill Tempur Gasing Nusantara (Serang, Bertahan/Parry, & Jurus Pamungkas).
# Dirancang simetris (Player & AI) + Jurus modular per `jurus_style` (`balanced`, `heavy`, `speed`, `stamina`, `defense`, `legend`)!


static func activate_serang(actor: GasingBody, rival: GasingBody) -> Dictionary:
	if actor == null or actor.state != GasingBody.State.SPINNING or actor.rpm < 360.0:
		return {"ok": false}

	var my_xz := Vector2(actor.position.x, actor.position.z)
	var target_xz := Vector2.ZERO
	var dist_to_rival: float = 99.0
	if rival != null and rival.is_alive():
		target_xz = Vector2(rival.position.x, rival.position.z)
		dist_to_rival = my_xz.distance_to(target_xz)

	var delta: Vector2 = target_xz - my_xz
	var dir: Vector2 = delta.normalized() if delta.length() > 0.05 else (-my_xz.normalized() if my_xz.length() > 0.05 else Vector2(0.0, -1.0))

	# Skill Timing Bonus: triggering SERANG at close clash distance OR diving down from upper cone slope = KRITIS!
	var crit_dist: float = CombatConfig.get_f("serang_crit_dist", 2.55)
	var crit_r: float = CombatConfig.get_f("serang_crit_slope_r", 1.85)
	var is_crit: bool = (dist_to_rival <= crit_dist) or (my_xz.length() >= crit_r)

	var p_mult: float = float(actor.stats.get("pangkah_mult", 1.0)) * actor.role_attack_mult
	var base_spd: float = CombatConfig.get_f("serang_lunge_speed", 7.6) * (1.14 if is_crit else 1.0)
	actor.vel = actor.vel * 0.36 + dir * (base_spd * clampf(p_mult, 0.92, 1.28))
	actor.rpm = maxf(220.0, actor.rpm - CombatConfig.get_f("serang_rpm_cost", 65.0))

	actor.guard_timer = 0.0
	actor.parry_window = 0.0
	actor.telegraph_timer = 0.0
	actor.attack_timer = CombatConfig.get_f("serang_duration", 0.62)
	actor.attack_is_crit = is_crit

	return {
		"ok": true,
		"crit": is_crit,
		"pos": actor.position
	}


static func activate_bertahan(actor: GasingBody) -> Dictionary:
	if actor == null or actor.state != GasingBody.State.SPINNING or actor.rpm < 240.0:
		return {"ok": false}

	var pos_xz := Vector2(actor.position.x, actor.position.z)
	actor.tilt_angle *= 0.34
	if pos_xz.length() > 2.4:
		actor.vel = actor.vel * 0.48 - pos_xz.normalized() * 1.9
	else:
		actor.vel *= 0.56
	actor.rpm = maxf(180.0, actor.rpm - CombatConfig.get_f("bertahan_rpm_cost", 40.0))

	actor.attack_timer = 0.0
	actor.attack_is_crit = false
	actor.telegraph_timer = 0.0
	actor.guard_timer = CombatConfig.get_f("bertahan_duration", 1.12)
	var parry_bonus: float = float(actor.stats.get("parry_bonus", 0.0))
	actor.parry_window = CombatConfig.get_f("bertahan_parry_window", 0.42) + parry_bonus

	return {
		"ok": true,
		"pos": actor.position
	}


static func activate_jurus(actor: GasingBody, rival: GasingBody) -> Dictionary:
	if actor == null or actor.state != GasingBody.State.SPINNING or actor.jurus_gauge < 0.999:
		return {"ok": false}

	var style: String = String(actor.stats.get("jurus_style", "balanced"))
	var jurus_name: String = String(actor.stats.get("jurus_name", "PANGKAH NUSANTARA"))

	actor.jurus_gauge = 0.0
	actor.guard_timer = 0.0
	actor.parry_window = 0.0
	actor.telegraph_timer = 0.0
	actor.tilt_angle *= 0.20

	var my_xz := Vector2(actor.position.x, actor.position.z)
	var target_xz := Vector2.ZERO
	if rival != null and rival.is_alive():
		target_xz = Vector2(rival.position.x, rival.position.z)
	var delta: Vector2 = target_xz - my_xz
	var dir: Vector2 = delta.normalized() if delta.length() > 0.05 else (-my_xz.normalized() if my_xz.length() > 0.05 else Vector2(0.0, -1.0))

	var base_heal: float = CombatConfig.get_f("jurus_rpm_heal", 120.0)
	var base_spd: float = CombatConfig.get_f("jurus_lunge_speed", 9.4)
	var base_dur: float = CombatConfig.get_f("jurus_duration", 0.88)

	# Pluggable Jurus Style effects — distinct tactical flavor per gasing family!
	match style:
		"heavy":
			# High-momentum crushing slam
			base_spd *= 1.12
			base_dur *= 1.06
			actor.hop_vy = maxf(actor.hop_vy, 1.35)
		"speed":
			# Lightning homing blitz
			base_spd *= 1.24
			actor.tilt_angle = 0.01
		"stamina":
			# Deep Uri revival + prolonged spin surge
			base_heal *= 1.85
			base_spd *= 0.96
			base_dur *= 1.24
		"defense":
			# Iron Fortress: simultaneous Guard + Parry dome while countering!
			base_heal *= 1.35
			base_spd *= 0.92
			actor.guard_timer = 1.10
			actor.parry_window = 0.45
		"legend":
			# Royal Nusantara all-around surge
			base_heal *= 1.45
			base_spd *= 1.14
			base_dur *= 1.16

	actor.rpm = minf(actor.max_rpm * 1.15, actor.rpm + base_heal)
	actor.vel = actor.vel * 0.24 + dir * base_spd
	actor.jurus_timer = base_dur
	actor.attack_timer = base_dur
	actor.attack_is_crit = true

	return {
		"ok": true,
		"jurus_name": jurus_name,
		"jurus_style": style,
		"pos": actor.position
	}
