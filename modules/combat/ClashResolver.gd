class_name ClashResolver
extends RefCounted

# modules/combat/ClashResolver.gd — Resolusi Tumbukan Fisika Newtonian + Skill Clash (Serang vs Bertahan vs Parry vs Jurus).
# Memastikan duel berlangsung seru berkali-kali (6-15+ bentrok) di mana timing skill pemain dapat mengalahkan stat mentah!


static func resolve(a: GasingBody, b: GasingBody) -> Dictionary:
	if a == null or b == null:
		return {"hit": false}
	if not (a.is_alive() and b.is_alive()):
		return {"hit": false}
	if a.impact_cooldown > 0.0 and b.impact_cooldown > 0.0:
		return {"hit": false}

	var pa := Vector2(a.position.x, a.position.z)
	var pb := Vector2(b.position.x, b.position.z)
	var delta: Vector2 = pb - pa
	var dist: float = delta.length()
	var min_dist: float = a.get_radius() + b.get_radius()

	var a_floor: float = ConeSurface.bowl_y(pa.length())
	var b_floor: float = ConeSurface.bowl_y(pb.length())
	var a_dive: bool = (a.state == GasingBody.State.AIRBORNE and (a.position.y - a_floor) < 0.95 and b.state == GasingBody.State.SPINNING)
	var b_dive: bool = (b.state == GasingBody.State.AIRBORNE and (b.position.y - b_floor) < 0.95 and a.state == GasingBody.State.SPINNING)
	var both_ground: bool = (a.state == GasingBody.State.SPINNING and b.state == GasingBody.State.SPINNING)

	if not (a_dive or b_dive or both_ground):
		return {"hit": false}

	var hit_radius: float = min_dist * (1.12 if (a_dive or b_dive) else 1.0)
	if dist >= hit_radius:
		return {"hit": false}

	var n: Vector2 = delta.normalized() if dist > 0.001 else Vector2(1.0, 0.0)
	var mid_xz := (pa + pb) * 0.5
	var impact_pos := Vector3(mid_xz.x, ConeSurface.bowl_y(mid_xz.length()) + 0.54, mid_xz.y)

	# CASE 1: AIRBORNE DIVE PANGKAH (opening strike, non-lethal so multi-clash duel proceeds!)
	if a_dive or b_dive:
		var atk: GasingBody = a if a_dive else b
		var def: GasingBody = b if a_dive else a
		var dir_hit: Vector2 = Vector2(def.position.x - atk.position.x, def.position.z - atk.position.z)
		if dir_hit.length() < 0.05:
			dir_hit = atk._air_landing_vel.normalized() if atk._air_landing_vel.length() > 0.05 else Vector2(0.0, -1.0)
		else:
			dir_hit = dir_hit.normalized()

		var closeness: float = clampf(1.0 - (dist / maxf(0.1, hit_radius)), 0.0, 1.0)
		var telak: bool = closeness > 0.45
		var p_mult: float = float(atk.stats.get("pangkah_mult", 1.0)) * atk.role_attack_mult
		var power: float = (4.6 + closeness * 3.6) * atk.get_mass() * p_mult * clampf(atk.rpm / 2700.0, 0.65, 1.32)
		var tang_d := Vector2(-dir_hit.y, dir_hit.x)

		def.apply_pangkah_hit(
			dir_hit * power + tang_d * (1.6 * atk.spin_dir),
			(195.0 + closeness * 200.0) * p_mult * atk.get_mass(),
			(0.11 + closeness * 0.14) * p_mult,
			1.7 + closeness * 1.2
		)
		atk.add_jurus_gauge(0.18)
		def.add_jurus_gauge(0.14)

		var ax: float = def.position.x - dir_hit.x * (min_dist + 0.14)
		var az: float = def.position.z - dir_hit.y * (min_dist + 0.14)
		atk.position = Vector3(ax, ConeSurface.bowl_y(Vector2(ax, az).length()), az)
		atk.state = GasingBody.State.SPINNING
		atk.rpm = maxf(1050.0, atk._air_launch_rpm * 0.92)
		atk.vel = -dir_hit * (3.2 + closeness * 1.4) - tang_d * (1.4 * atk.spin_dir)
		atk.hop_vy = 1.4
		atk.tilt_angle = 0.07
		atk.has_landed_impact = true
		atk.impact_cooldown = 0.22
		def.impact_cooldown = 0.22
		atk.emit_signal("landed", atk, atk.position, true)

		return {
			"hit": true,
			"outcome": "telak" if telak else "normal",
			"telak": telak,
			"parrier": null,
			"blocker": null,
			"jurus_hit": false,
			"crit_hit": false,
			"pos": impact_pos,
			"intensity": clampf(power / 8.8, 0.5, 1.35),
			"attacker": atk,
			"victim": def
		}

	# CASE 2: NEWTONIAN + SPIN-RIM + SKILL COMBAT CLASH!
	var overlap: float = min_dist - dist
	var ma: float = a.get_mass()
	var mb: float = b.get_mass()
	var inv_sum: float = 1.0 / (ma + mb)
	var reduced_m: float = (ma * mb) * inv_sum
	var sep_a: Vector2 = -n * (overlap * (mb * inv_sum) + 0.025)
	var sep_b: Vector2 = n * (overlap * (ma * inv_sum) + 0.025)
	a.position.x += sep_a.x
	a.position.z += sep_a.y
	b.position.x += sep_b.x
	b.position.z += sep_b.y

	var rel_v: Vector2 = b.vel - a.vel
	var vn: float = rel_v.dot(n)
	var closing: float = maxf(0.0, -vn)

	# Inspect active skills on both sides!
	var a_jurus: bool = a.jurus_timer > 0.0
	var b_jurus: bool = b.jurus_timer > 0.0
	var a_atk: bool = a.attack_timer > 0.0 or a_jurus
	var b_atk: bool = b.attack_timer > 0.0 or b_jurus
	var a_crit: bool = a_atk and a.attack_is_crit
	var b_crit: bool = b_atk and b.attack_is_crit
	var a_parry: bool = a.parry_window > 0.0
	var b_parry: bool = b.parry_window > 0.0
	var a_guard: bool = a.guard_timer > 0.0
	var b_guard: bool = b.guard_timer > 0.0

	var dmg_mult_serang: float = CombatConfig.get_f("serang_dmg_mult", 1.38)
	var dmg_mult_crit: float = CombatConfig.get_f("serang_crit_mult", 1.68)
	var dmg_mult_jurus: float = CombatConfig.get_f("jurus_dmg_mult", 1.82)

	var skill_a: float = dmg_mult_jurus if a_jurus else (dmg_mult_crit if a_crit else (dmg_mult_serang if a_atk else 1.0))
	var skill_b: float = dmg_mult_jurus if b_jurus else (dmg_mult_crit if b_crit else (dmg_mult_serang if b_atk else 1.0))

	var pa_mult: float = float(a.stats.get("pangkah_mult", 1.0)) * a.role_attack_mult * skill_a
	var pb_mult: float = float(b.stats.get("pangkah_mult", 1.0)) * b.role_attack_mult * skill_b

	var same_spin: bool = (a.spin_dir * b.spin_dir > 0.0)
	var rpm_sum_norm: float = clampf((a.rpm + b.rpm) / 4200.0, 0.15, 1.55)
	var j_elastic: float = (1.0 + 0.76) * closing * reduced_m
	var j_spin: float = (rpm_sum_norm * 2.55) * reduced_m
	var min_j: float = lerpf(1.10, 2.65, clampf(rpm_sum_norm, 0.0, 1.0)) * reduced_m
	var total_j: float = maxf(j_elastic + j_spin, min_j)

	var tang := Vector2(-n.y, n.x)
	var spin_diff: float = clampf((a.rpm - b.rpm) / 2600.0, -1.0, 1.0)
	var tang_kick: float = (1.75 if same_spin else 0.62) * clampf(rpm_sum_norm, 0.35, 1.35) * a.spin_dir

	var imp_to_b: Vector2 = n * (total_j * pa_mult) + tang * ((tang_kick + spin_diff * 0.65) * ma)
	var imp_to_a: Vector2 = -n * (total_j * pb_mult) - tang * ((tang_kick - spin_diff * 0.65) * mb)

	var rpm_edge_a: float = clampf(a.rpm / maxf(420.0, b.rpm), 0.78, 1.30)
	var grind_mult: float = 1.0 if same_spin else 1.15
	var dmg_to_b: float = (46.0 + closing * 29.0) * (ma / mb) * pa_mult * rpm_edge_a * grind_mult
	var dmg_to_a: float = (46.0 + closing * 29.0) * (mb / ma) * pb_mult / rpm_edge_a * grind_mult

	var tilt_to_b: float = clampf((0.038 + closing * 0.019 * skill_a) * (ma / mb), 0.025, 0.24)
	var tilt_to_a: float = clampf((0.038 + closing * 0.019 * skill_b) * (mb / ma), 0.025, 0.24)

	var hop_b: float = clampf(0.75 + closing * 0.30 * skill_a, 0.0, 3.6) if (closing > 1.8 or a_atk) else 0.28
	var hop_a: float = clampf(0.75 + closing * 0.30 * skill_b, 0.0, 3.6) if (closing > 1.8 or b_atk) else 0.28

	# Base Jurus Gauge gain for both tops from natural clashes
	var base_gauge: float = CombatConfig.get_f("gauge_per_clash", 0.14)
	a.add_jurus_gauge(base_gauge)
	b.add_jurus_gauge(base_gauge)

	var outcome: String = "normal"
	var parrier: GasingBody = null
	var blocker: GasingBody = null
	var parry_red: float = CombatConfig.get_f("parry_dmg_reduction", 0.82)
	var parry_counter: float = CombatConfig.get_f("parry_counter_mult", 1.52)
	var parry_heal: float = CombatConfig.get_f("parry_rpm_heal", 145.0)
	var parry_gauge: float = CombatConfig.get_f("parry_gauge_gain", 0.42)
	var guard_red: float = CombatConfig.get_f("bertahan_dmg_reduction", 0.55)
	var guard_tilt_red: float = CombatConfig.get_f("bertahan_tilt_reduction", 0.65)

	# SKILL INTERACTION MATRIX (Skill Control > Raw Stats!)
	if a_parry and not b_parry:
		# A executed PERFECT PARRY against B!
		outcome = "perfect_parry"
		parrier = a
		dmg_to_a *= (1.0 - parry_red)
		tilt_to_a *= 0.18
		imp_to_a *= 0.35
		hop_a = 0.0
		dmg_to_b = maxf(dmg_to_b, 170.0) * parry_counter
		tilt_to_b = minf(0.32, tilt_to_b * 1.75 + 0.10)
		imp_to_b = n * maxf(imp_to_b.length(), 6.8) * 1.25
		hop_b = maxf(hop_b, 2.8)
		a.rpm = minf(a.max_rpm * 1.12, a.rpm + parry_heal)
		a.tilt_angle *= 0.25
		a.add_jurus_gauge(parry_gauge)
		a.parry_window = 0.0
		a.guard_timer = 0.0
	elif b_parry and not a_parry:
		# B executed PERFECT PARRY against A!
		outcome = "perfect_parry"
		parrier = b
		dmg_to_b *= (1.0 - parry_red)
		tilt_to_b *= 0.18
		imp_to_b *= 0.35
		hop_b = 0.0
		dmg_to_a = maxf(dmg_to_a, 170.0) * parry_counter
		tilt_to_a = minf(0.32, tilt_to_a * 1.75 + 0.10)
		imp_to_a = -n * maxf(imp_to_a.length(), 6.8) * 1.25
		hop_a = maxf(hop_a, 2.8)
		b.rpm = minf(b.max_rpm * 1.12, b.rpm + parry_heal)
		b.tilt_angle *= 0.25
		b.add_jurus_gauge(parry_gauge)
		b.parry_window = 0.0
		b.guard_timer = 0.0
	elif a_atk and b_atk:
		# Both attacked simultaneously -> DRAMATIC CLASH EXPLOSION!
		outcome = "clash_explosion"
		imp_to_a *= 1.32
		imp_to_b *= 1.32
		hop_a = maxf(hop_a, 2.4)
		hop_b = maxf(hop_b, 2.4)
		a.add_jurus_gauge(CombatConfig.get_f("gauge_per_serang_hit", 0.16))
		b.add_jurus_gauge(CombatConfig.get_f("gauge_per_serang_hit", 0.16))
	else:
		# Standard Guard Mitigation
		if a_guard:
			dmg_to_a *= (1.0 - guard_red)
			tilt_to_a *= (1.0 - guard_tilt_red)
			imp_to_a *= 0.58
			a.add_jurus_gauge(CombatConfig.get_f("gauge_per_guard_hit", 0.22))
			blocker = a
			outcome = "guard_block"
		if b_guard:
			dmg_to_b *= (1.0 - guard_red)
			tilt_to_b *= (1.0 - guard_tilt_red)
			imp_to_b *= 0.58
			b.add_jurus_gauge(CombatConfig.get_f("gauge_per_guard_hit", 0.22))
			blocker = b
			outcome = "guard_block"

		# Reward clean offensive skill strikes (when not parried)
		if a_atk and not b_guard:
			a.add_jurus_gauge(CombatConfig.get_f("gauge_per_serang_hit", 0.16) * (1.35 if a_crit else 1.0))
			if a_jurus:
				outcome = "jurus"
			elif a_crit:
				outcome = "crit"
			else:
				outcome = "telak"
		elif b_atk and not a_guard:
			b.add_jurus_gauge(CombatConfig.get_f("gauge_per_serang_hit", 0.16) * (1.35 if b_crit else 1.0))
			if b_jurus:
				outcome = "jurus"
			elif b_crit:
				outcome = "crit"
			else:
				outcome = "telak"
		elif closing > 4.4 and outcome == "normal":
			outcome = "telak"

	b.apply_pangkah_hit(imp_to_b, dmg_to_b, tilt_to_b, hop_b)
	a.apply_pangkah_hit(imp_to_a, dmg_to_a, tilt_to_a, hop_a)

	# Consume one-shot strike charges on impact
	a.attack_timer = 0.0
	a.attack_is_crit = false
	a.jurus_timer = 0.0
	b.attack_timer = 0.0
	b.attack_is_crit = false
	b.jurus_timer = 0.0
	a.impact_cooldown = 0.14
	b.impact_cooldown = 0.14

	var heavy: bool = (outcome != "normal" and outcome != "guard_block")
	return {
		"hit": true,
		"outcome": outcome,
		"telak": heavy,
		"parrier": parrier,
		"blocker": blocker,
		"jurus_hit": (a_jurus or b_jurus) and parrier == null,
		"crit_hit": (a_crit or b_crit) and parrier == null,
		"pos": impact_pos,
		"intensity": clampf((closing + rpm_sum_norm * 2.2) / 7.8, 0.35, 1.35),
		"attacker": a if dmg_to_b >= dmg_to_a else b,
		"victim": b if dmg_to_b >= dmg_to_a else a
	}
