class_name GasingBody
extends Node3D

# modules/physics/GasingBody.gd — Badan 3D & Fisika Giroskopik Gasing Nusantara.
# Bertanggung jawab atas simulasi gerak di mangkok kerucut, micro-hop 3D, bumper dinding kayu,
# fase oleng/sekarat, serta indikator visual 3D skill (Aura Serang, Perisai Bertahan/Parry, Telegraph, & Jurus).
# Resolusi tumbukan & interaksi skill berada di modul terpisah: `modules/combat/ClashResolver.gd`.

enum State {
	IDLE,
	AIRBORNE,
	SPINNING,
	FALLING,
	STOPPED
}

var is_player: bool = true
var stats: Dictionary = {}
var state: State = State.IDLE

# Role buffs per round (Attacker / Defender)
var role_attack_mult: float = 1.0
var role_defense_mult: float = 1.0

# Kinematic & gyroscopic state
var vel: Vector2 = Vector2.ZERO
var rpm: float = 0.0
var max_rpm: float = 3200.0
var spin_dir: float = 1.0  # +1.0 CW / -1.0 CCW
var tilt_angle: float = 0.0
var precession_phase: float = 0.0
var spin_time: float = 0.0
var fall_dir: Vector2 = Vector2(1.0, 0.0)
var impact_cooldown: float = 0.0
var wall_hit_cd: float = 0.0
var has_landed_impact: bool = false

# Active Combat Skill States (driven by modules/combat/SkillSystem.gd)
var attack_timer: float = 0.0
var attack_is_crit: bool = false
var guard_timer: float = 0.0
var parry_window: float = 0.0
var jurus_timer: float = 0.0
var telegraph_timer: float = 0.0
var jurus_gauge: float = 0.0

# 3D vertical micro-hop during hard clashes & wall bounces
var hop_y: float = 0.0
var hop_vy: float = 0.0

# Airborne parabolic throw parameters
var _air_start: Vector3 = Vector3.ZERO
var _air_end: Vector3 = Vector3.ZERO
var _air_height: float = 2.65
var _air_duration: float = 0.46
var _air_t: float = 0.0
var _air_landing_vel: Vector2 = Vector2.ZERO
var _air_launch_rpm: float = 2800.0
var _air_curve_offset: Vector2 = Vector2.ZERO
var _is_pangkah_throw: bool = false

# Visual nodes
var tilt_pivot: Node3D
var spin_pivot: Node3D
var model_root: Node3D
var base_ring: MeshInstance3D
var spin_aura: MeshInstance3D
var guard_dome: MeshInstance3D
var telegraph_ring: MeshInstance3D
var _scrape_sfx_cd: float = 0.0
var _chatter_cd: float = 0.0

signal landed(body: GasingBody, pos: Vector3, is_pangkah: bool)
signal wall_hit(body: GasingBody, pos: Vector3, speed: float)
signal rim_scraped(body: GasingBody, pos: Vector3, intensity: float)
signal toppled(body: GasingBody)


static func bowl_y(r: float) -> float:
	return ConeSurface.bowl_y(r)


static func bowl_slope(r: float) -> float:
	return ConeSurface.bowl_slope(r)


func setup(p_is_player: bool, p_stats: Dictionary) -> void:
	is_player = p_is_player
	stats = p_stats.duplicate(true)
	max_rpm = float(stats.get("max_rpm", 3200.0))
	role_attack_mult = 1.0
	role_defense_mult = 1.0
	attack_timer = 0.0
	attack_is_crit = false
	guard_timer = 0.0
	parry_window = 0.0
	jurus_timer = 0.0
	telegraph_timer = 0.0
	jurus_gauge = 0.0
	hop_y = 0.0
	hop_vy = 0.0
	spin_dir = 1.0

	for ch in get_children():
		ch.queue_free()

	tilt_pivot = Node3D.new()
	tilt_pivot.name = "TiltPivot"
	add_child(tilt_pivot)

	spin_pivot = Node3D.new()
	spin_pivot.name = "SpinPivot"
	tilt_pivot.add_child(spin_pivot)

	var glb_path: String = String(stats.get("glb", ""))
	model_root = GasingCatalog.load_glb_scene(glb_path)
	if model_root == null:
		model_root = _build_fallback_mesh()
	spin_pivot.add_child(model_root)

	var r: float = float(stats.get("radius", 0.48))

	# 1. Ground ownership halo ring around tip
	base_ring = MeshInstance3D.new()
	var torus_m := TorusMesh.new()
	torus_m.inner_radius = r * 0.90
	torus_m.outer_radius = r * 1.08
	torus_m.rings = 28
	torus_m.ring_segments = 8
	base_ring.mesh = torus_m
	base_ring.position = Vector3(0.0, 0.03, 0.0)
	var ring_mat := StandardMaterial3D.new()
	var ring_col := Color(0.20, 0.92, 0.62, 0.78) if is_player else Color(0.98, 0.30, 0.22, 0.78)
	ring_mat.albedo_color = ring_col
	ring_mat.emission_enabled = true
	ring_mat.emission = ring_col
	ring_mat.emission_energy_multiplier = 1.05
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	base_ring.material_override = ring_mat
	add_child(base_ring)

	# 2. High-RPM / Serang / Jurus energy disc around waist
	spin_aura = MeshInstance3D.new()
	var cyl_m := CylinderMesh.new()
	cyl_m.top_radius = r * 1.32
	cyl_m.bottom_radius = r * 1.20
	cyl_m.height = 0.04
	cyl_m.radial_segments = 28
	spin_aura.mesh = cyl_m
	spin_aura.position = Vector3(0.0, 0.58, 0.0)
	var aura_mat := StandardMaterial3D.new()
	var acc: Color = stats.get("accent", Color(0.95, 0.78, 0.32))
	aura_mat.albedo_color = Color(acc.r, acc.g, acc.b, 0.24)
	aura_mat.emission_enabled = true
	aura_mat.emission = acc
	aura_mat.emission_energy_multiplier = 0.9
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spin_aura.material_override = aura_mat
	spin_aura.visible = false
	tilt_pivot.add_child(spin_aura)

	# 3. 3D Translucent Glass Guard / Parry Dome (visible when BERTAHAN is active!)
	guard_dome = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r * 1.38
	sm.height = r * 2.15
	sm.radial_segments = 22
	sm.rings = 12
	guard_dome.mesh = sm
	guard_dome.position = Vector3(0.0, 0.56, 0.0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.18, 0.84, 1.0, 0.30)
	gmat.emission_enabled = true
	gmat.emission = Color(0.28, 0.92, 1.0)
	gmat.emission_energy_multiplier = 1.6
	gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	guard_dome.material_override = gmat
	guard_dome.visible = false
	tilt_pivot.add_child(guard_dome)

	# 4. Crimson Attack Telegraph Ring (warns player 0.56s before rival strikes -> trigger BERTAHAN for Parry!)
	telegraph_ring = MeshInstance3D.new()
	var trm := TorusMesh.new()
	trm.inner_radius = r * 1.32
	trm.outer_radius = r * 1.56
	trm.rings = 28
	trm.ring_segments = 8
	telegraph_ring.mesh = trm
	telegraph_ring.position = Vector3(0.0, 0.54, 0.0)
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(1.0, 0.16, 0.12, 0.90)
	tmat.emission_enabled = true
	tmat.emission = Color(1.0, 0.24, 0.12)
	tmat.emission_energy_multiplier = 2.4
	tmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	telegraph_ring.material_override = tmat
	telegraph_ring.visible = false
	add_child(telegraph_ring)


func set_role_buffs(atk_mult: float, def_mult: float) -> void:
	role_attack_mult = atk_mult
	role_defense_mult = def_mult


func get_radius() -> float:
	return float(stats.get("radius", 0.48))


func get_mass() -> float:
	return float(stats.get("mass", 1.0))


func is_alive() -> bool:
	return state == State.AIRBORNE or state == State.SPINNING


func is_attacking() -> bool:
	return attack_timer > 0.0 or jurus_timer > 0.0


func is_guarding() -> bool:
	return guard_timer > 0.0


func is_in_parry_window() -> bool:
	return parry_window > 0.0


func is_wobbling_hard() -> bool:
	return state == State.SPINNING and (tilt_angle >= 0.42 or rpm <= 560.0)


func add_jurus_gauge(amount: float) -> void:
	var rate: float = float(stats.get("jurus_rate_mult", 1.0))
	jurus_gauge = clampf(jurus_gauge + amount * rate, 0.0, 1.0)


func get_status_text() -> String:
	if state == State.SPINNING:
		if jurus_timer > 0.0:
			return "🔥 JURUS!"
		if parry_window > 0.0:
			return "⚡ TANGKIS!"
		if guard_timer > 0.0:
			return "🛡️ BERTAHAN"
		if attack_timer > 0.0:
			return "⚡ SERANG!"
		if telegraph_timer > 0.0:
			return "⚠ ANCANG!"
	match state:
		State.IDLE:
			return "SIAP"
		State.AIRBORNE:
			return "MELESAT"
		State.SPINNING:
			if rpm <= 440.0 or tilt_angle >= 0.48:
				return "SEKARAT!"
			if rpm <= 960.0 or tilt_angle >= 0.24:
				return "OLENG"
			return "TIDUR LELAP"
		State.FALLING:
			return "TUMBANG!"
		State.STOPPED:
			return "BERHENTI"
	return ""


func launch_throw(
	start_pos: Vector3,
	target_xz: Vector2,
	launch_rpm: float,
	is_pangkah: bool,
	curve_bias: float = 0.0,
	forward_skid: float = 3.2
) -> void:
	var land_y: float = ConeSurface.bowl_y(target_xz.length())
	_air_start = start_pos
	_air_end = Vector3(target_xz.x, land_y, target_xz.y)
	_is_pangkah_throw = is_pangkah
	_air_height = 2.55 if is_pangkah else 2.25
	_air_duration = 0.42 if is_pangkah else 0.48
	_air_t = 0.0
	_air_launch_rpm = launch_rpm
	rpm = launch_rpm * 0.85
	spin_dir = -1.0 if curve_bias < -0.15 else 1.0

	var flat_dir: Vector2 = Vector2(_air_end.x - _air_start.x, _air_end.z - _air_start.z)
	var dist: float = flat_dir.length()
	var dir_norm: Vector2 = flat_dir.normalized() if dist > 0.05 else Vector2(0.0, -1.0)
	var perp: Vector2 = Vector2(-dir_norm.y, dir_norm.x)
	_air_curve_offset = perp * curve_bias * 1.35

	var natural_swirl: float = curve_bias * 2.15 + (0.95 if is_player else -0.95)
	_air_landing_vel = dir_norm * forward_skid + perp * natural_swirl
	vel = Vector2.ZERO
	tilt_angle = 0.11 if is_pangkah else 0.06
	precession_phase = randf() * TAU
	spin_time = 0.0
	hop_y = 0.0
	hop_vy = 0.0
	has_landed_impact = false
	position = start_pos
	state = State.AIRBORNE


func apply_lean_steer(steer_xz: Vector2, dt: float) -> void:
	if state != State.SPINNING or steer_xz.length_squared() < 0.01:
		return
	var steer_power: float = 2.55 * clampf(rpm / 2200.0, 0.34, 1.12)
	vel += steer_xz.limit_length(1.0) * steer_power * dt


func apply_pangkah_hit(impulse_xz: Vector2, rpm_damage: float, tilt_shock: float, vertical_hop: float = 0.0) -> void:
	var stab: float = float(stats.get("stability_mult", 1.0)) * role_defense_mult
	var mass: float = get_mass()
	vel += impulse_xz / maxf(0.72, mass)
	rpm = maxf(0.0, rpm - rpm_damage / maxf(0.75, stab * 0.85 + mass * 0.25))
	tilt_angle = minf(0.95, tilt_angle + tilt_shock / maxf(0.75, stab))
	precession_phase += randf_range(0.55, 1.65) * spin_dir
	if vertical_hop > 0.05:
		hop_vy = maxf(hop_vy, vertical_hop / maxf(0.85, mass * 0.9))


func step_physics(dt: float, decay_enabled: bool = true) -> void:
	if impact_cooldown > 0.0:
		impact_cooldown = maxf(0.0, impact_cooldown - dt)
	if wall_hit_cd > 0.0:
		wall_hit_cd = maxf(0.0, wall_hit_cd - dt)
	if _scrape_sfx_cd > 0.0:
		_scrape_sfx_cd = maxf(0.0, _scrape_sfx_cd - dt)
	if _chatter_cd > 0.0:
		_chatter_cd = maxf(0.0, _chatter_cd - dt)
	if attack_timer > 0.0:
		attack_timer = maxf(0.0, attack_timer - dt)
		if attack_timer <= 0.0:
			attack_is_crit = false
	if guard_timer > 0.0:
		guard_timer = maxf(0.0, guard_timer - dt)
	if parry_window > 0.0:
		parry_window = maxf(0.0, parry_window - dt)
	if jurus_timer > 0.0:
		jurus_timer = maxf(0.0, jurus_timer - dt)
	if telegraph_timer > 0.0:
		telegraph_timer = maxf(0.0, telegraph_timer - dt)

	match state:
		State.IDLE:
			spin_pivot.rotate_y(dt * 2.4)
			return

		State.AIRBORNE:
			_air_t += dt / maxf(0.1, _air_duration)
			var t: float = clampf(_air_t, 0.0, 1.0)
			var linear_pos: Vector3 = _air_start.lerp(_air_end, t)
			var arc_y: float = 4.0 * _air_height * t * (1.0 - t)
			var curve_w: float = sin(t * PI)
			var px: float = linear_pos.x + _air_curve_offset.x * curve_w
			var pz: float = linear_pos.z + _air_curve_offset.y * curve_w
			var floor_y: float = ConeSurface.bowl_y(Vector2(px, pz).length())
			position = Vector3(px, maxf(floor_y, linear_pos.y + arc_y), pz)
			rpm = lerpf(_air_launch_rpm * 0.80, _air_launch_rpm, t)
			tilt_angle = lerpf(0.20, 0.05, t)
			precession_phase += dt * 11.0 * spin_dir
			_update_visual_transform(dt)

			if t >= 1.0:
				var end_r: float = Vector2(_air_end.x, _air_end.z).length()
				position = Vector3(_air_end.x, ConeSurface.bowl_y(end_r), _air_end.z)
				rpm = _air_launch_rpm
				vel = _air_landing_vel
				hop_y = 0.0
				hop_vy = 0.0
				state = State.SPINNING
				has_landed_impact = false
				emit_signal("landed", self, position, _is_pangkah_throw)
			return

		State.SPINNING:
			if not decay_enabled:
				precession_phase += dt * 4.5 * spin_dir
				_update_visual_transform(dt)
				return

			spin_time += dt
			var inertia: float = float(stats.get("inertia", 1.0)) * role_defense_mult
			var fric_mult: float = float(stats.get("friction_mult", 1.0))
			var stab_mult: float = float(stats.get("stability_mult", 1.0)) * role_defense_mult
			var drift_damp: float = float(stats.get("drift_damp", 1.0)) * (1.35 if guard_timer > 0.0 else 1.0)

			# 1. Gradual realistic RPM decay
			var base_loss: float = (24.0 + rpm * 0.0082) * fric_mult / maxf(0.68, inertia)
			var wobble_loss: float = 0.0
			if tilt_angle > 0.20:
				wobble_loss = pow(tilt_angle - 0.20, 1.75) * 440.0
			if tilt_angle > 0.44:
				wobble_loss += 320.0 * (tilt_angle - 0.44)
				if _scrape_sfx_cd <= 0.0:
					_scrape_sfx_cd = 0.20
					SfxManager.play_scrape(clampf(tilt_angle, 0.35, 1.0))
					emit_signal("rim_scraped", self, position, clampf(tilt_angle, 0.35, 1.0))
				if _chatter_cd <= 0.0 and hop_y <= 0.02:
					_chatter_cd = randf_range(0.14, 0.24)
					SfxManager.play_rim_chatter(clampf((tilt_angle - 0.38) * 1.4, 0.25, 0.95))
					hop_vy = maxf(hop_vy, randf_range(0.38, 0.72))
			rpm = maxf(0.0, rpm - (base_loss + wobble_loss) * dt)

			# 2. Gyroscopic self-righting vs death-wobble
			var rpm_norm: float = clampf(rpm / 1600.0, 0.0, 1.8)
			if rpm > 950.0 or guard_timer > 0.0:
				var target_tilt: float = 0.02 if guard_timer > 0.0 else lerpf(0.13, 0.015, clampf((rpm - 950.0) / 1500.0, 0.0, 1.0))
				var righting: float = (3.4 if guard_timer > 0.0 else 1.45) * stab_mult
				tilt_angle = lerpf(tilt_angle, target_tilt, clampf(dt * righting, 0.0, 1.0))
			else:
				var destabilize: float = (1.0 - rpm / 950.0) * 0.56 / maxf(0.70, stab_mult)
				tilt_angle += destabilize * dt

			var prec_speed: float = lerpf(16.0, 5.2, clampf(rpm_norm, 0.0, 1.0))
			precession_phase += dt * prec_speed * spin_dir

			# 3. Cone Bowl Gravity Funnel + Natural Tip-Walk
			var pos_xz := Vector2(position.x, position.z)
			var dist_center: float = pos_xz.length()
			if dist_center > 0.04:
				var inward: Vector2 = -pos_xz / dist_center
				var slope_g: float = 19.2 * ConeSurface.bowl_slope(dist_center)
				vel += inward * slope_g * dt

			var walk_mag: float = 0.42 + tilt_angle * 2.15
			vel += Vector2(cos(precession_phase), sin(precession_phase)) * walk_mag * dt

			if dist_center > 0.06:
				var rad_n: Vector2 = pos_xz / dist_center
				var tan_n := Vector2(-rad_n.y, rad_n.x)
				var v_rad: float = vel.dot(rad_n) * exp(-0.34 * drift_damp * dt)
				var v_tan: float = vel.dot(tan_n) * exp(-0.56 * drift_damp * dt)
				vel = rad_n * v_rad + tan_n * v_tan
			else:
				vel *= exp(-0.42 * drift_damp * dt)

			if vel.length() > 14.5:
				vel = vel.normalized() * 14.5
			pos_xz += vel * dt

			# 4. Wooden Stadium Rim Bumper (Full Elastic Bounce — NO Ring-Out!)
			var r_self: float = get_radius()
			var max_wall: float = ConeSurface.WALL_RADIUS - r_self
			if pos_xz.length() > max_wall:
				var n: Vector2 = pos_xz.normalized()
				pos_xz = n * max_wall
				var vn: float = vel.dot(n)
				if vn > 0.0:
					var tang_w := Vector2(-n.y, n.x)
					var spin_kick_w: float = clampf(rpm / 2200.0, 0.3, 1.35) * 1.55 * spin_dir
					vel = vel - (1.74 * vn) * n + tang_w * spin_kick_w
					var wall_rpm_loss: float = clampf(vn * 22.0, 14.0, 96.0) * (0.5 if guard_timer > 0.0 else 1.0)
					rpm = maxf(0.0, rpm - wall_rpm_loss)
					tilt_angle = minf(0.92, tilt_angle + clampf(vn * 0.028, 0.014, 0.13))
					if vn > 2.2:
						hop_vy = maxf(hop_vy, clampf(vn * 0.25, 0.65, 2.0))
					if wall_hit_cd <= 0.0:
						wall_hit_cd = 0.14
						var wpos := Vector3(pos_xz.x, ConeSurface.bowl_y(pos_xz.length()) + 0.32, pos_xz.y)
						emit_signal("wall_hit", self, wpos, vn)

			# 5. Vertical 3D Micro-Hop
			if hop_y > 0.0 or hop_vy > 0.0:
				hop_vy -= 18.5 * dt
				hop_y += hop_vy * dt
				if hop_y <= 0.0:
					hop_y = 0.0
					if absf(hop_vy) > 1.9:
						SfxManager.play_wood_thud(clampf(absf(hop_vy) / 6.0, 0.18, 0.58))
						hop_vy = absf(hop_vy) * 0.20
					else:
						hop_vy = 0.0

			position = Vector3(pos_xz.x, ConeSurface.bowl_y(pos_xz.length()) + hop_y, pos_xz.y)

			# 6. Topple / Stop Check — loses ONLY when spin stops first!
			if rpm <= 65.0 or tilt_angle >= 0.98:
				state = State.FALLING
				fall_dir = Vector2(cos(precession_phase), sin(precession_phase)).normalized()
				if vel.length() < 0.9:
					vel += fall_dir * 0.95
				SfxManager.play_wood_thud(0.72)
				emit_signal("toppled", self)

			_update_visual_transform(dt)
			return

		State.FALLING:
			tilt_angle = lerpf(tilt_angle, 1.38, clampf(dt * 5.2, 0.0, 1.0))
			rpm = maxf(0.0, rpm - 240.0 * dt)
			if hop_y > 0.0 or hop_vy > 0.0:
				hop_vy -= 18.5 * dt
				hop_y = maxf(0.0, hop_y + hop_vy * dt)
			var pos_xz2 := Vector2(position.x, position.z)
			if pos_xz2.length() > 0.20:
				vel -= pos_xz2.normalized() * (5.2 * ConeSurface.bowl_slope(pos_xz2.length()) * dt)
			vel *= exp(-2.4 * dt)
			pos_xz2 += vel * dt
			var max_w2: float = ConeSurface.WALL_RADIUS - get_radius()
			if pos_xz2.length() > max_w2:
				pos_xz2 = pos_xz2.normalized() * max_w2
				vel *= -0.30
			var rest_lift: float = sin(tilt_angle) * get_radius() * 0.42
			var fy: float = ConeSurface.bowl_y(pos_xz2.length())
			position = Vector3(pos_xz2.x, fy + hop_y + rest_lift * clampf((tilt_angle - 0.65) / 0.72, 0.0, 1.0), pos_xz2.y)
			_update_visual_transform(dt)
			if tilt_angle > 1.33 and vel.length() < 0.09 and rpm < 12.0:
				state = State.STOPPED
			return

		State.STOPPED:
			if base_ring != null:
				base_ring.visible = false
			if spin_aura != null:
				spin_aura.visible = false
			if guard_dome != null:
				guard_dome.visible = false
			if telegraph_ring != null:
				telegraph_ring.visible = false


func _update_visual_transform(dt: float) -> void:
	if spin_pivot != null:
		var boost: float = 1.35 if (attack_timer > 0.0 or jurus_timer > 0.0) else 1.0
		var visual_rad_s: float = clampf((rpm / 60.0) * TAU * 0.34 * boost, 0.0, 96.0)
		spin_pivot.rotate_y(visual_rad_s * dt * spin_dir)

	if tilt_pivot != null:
		var pos_xz := Vector2(position.x, position.z)
		var slope_lean_x: float = 0.0
		var slope_lean_z: float = 0.0
		if state == State.SPINNING and pos_xz.length() > 0.15:
			var n2: Vector2 = pos_xz.normalized()
			var sl: float = ConeSurface.bowl_slope(pos_xz.length()) * 0.38
			slope_lean_x = -n2.y * sl
			slope_lean_z = n2.x * sl
		var tx: float = sin(precession_phase) * tilt_angle + slope_lean_x
		var tz: float = cos(precession_phase) * tilt_angle + slope_lean_z
		tilt_pivot.rotation = Vector3(tx, 0.0, tz)

	if base_ring != null:
		base_ring.visible = (state == State.SPINNING or state == State.AIRBORNE)
		var fy: float = ConeSurface.bowl_y(Vector2(position.x, position.z).length())
		base_ring.position.y = (fy - position.y) + 0.03
		if state == State.SPINNING:
			var rm := base_ring.material_override as StandardMaterial3D
			if rm != null:
				var normal_col := Color(0.20, 0.92, 0.62, 0.78) if is_player else Color(0.98, 0.30, 0.22, 0.78)
				if is_wobbling_hard():
					var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.022)
					rm.albedo_color = normal_col.lerp(Color(1.0, 0.82, 0.18, 0.92), pulse * 0.75)
					rm.emission = rm.albedo_color
				else:
					rm.albedo_color = normal_col
					rm.emission = normal_col

	# Skill Aura Ring (Jurus > Crit Serang > Normal Serang > High RPM)
	if spin_aura != null:
		var show_aura: bool = (state == State.SPINNING and (rpm > 2050.0 or attack_timer > 0.0 or jurus_timer > 0.0))
		spin_aura.visible = show_aura
		if show_aura:
			var sm := spin_aura.material_override as StandardMaterial3D
			if sm != null:
				if jurus_timer > 0.0:
					sm.albedo_color = Color(0.96, 0.42, 1.0, 0.64)
					sm.emission = Color(1.0, 0.68, 0.18)
					sm.emission_energy_multiplier = 2.6
					var sc: float = 1.24 + 0.12 * sin(Time.get_ticks_msec() * 0.03)
					spin_aura.scale = Vector3(sc, 1.4, sc)
				elif attack_timer > 0.0:
					sm.albedo_color = Color(1.0, 0.82, 0.18, 0.58) if attack_is_crit else Color(1.0, 0.54, 0.14, 0.50)
					sm.emission = Color(1.0, 0.86, 0.24) if attack_is_crit else Color(1.0, 0.52, 0.12)
					sm.emission_energy_multiplier = 2.4 if attack_is_crit else 1.8
					spin_aura.scale = Vector3(1.16 if attack_is_crit else 1.08, 1.1, 1.16 if attack_is_crit else 1.08)
				else:
					var acc: Color = stats.get("accent", Color(0.95, 0.78, 0.32))
					var a: float = clampf((rpm - 2050.0) / 1400.0, 0.0, 1.0) * 0.24
					sm.albedo_color = Color(acc.r, acc.g, acc.b, a)
					sm.emission = acc
					sm.emission_energy_multiplier = 0.85
					spin_aura.scale = Vector3.ONE

	# 3D Translucent Guard / Perfect Parry Dome
	if guard_dome != null:
		guard_dome.visible = (state == State.SPINNING and guard_timer > 0.0)
		if guard_dome.visible:
			var gm := guard_dome.material_override as StandardMaterial3D
			if gm != null:
				if parry_window > 0.0:
					# Bright flashing cyan-gold during Perfect Parry timing window!
					var p: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.045)
					gm.albedo_color = Color(0.45, 0.96, 1.0, 0.42 + p * 0.16)
					gm.emission = Color(0.65, 0.98, 1.0).lerp(Color(1.0, 0.92, 0.42), p * 0.55)
					gm.emission_energy_multiplier = 2.4
					guard_dome.scale = Vector3(1.08, 1.08, 1.08)
				else:
					gm.albedo_color = Color(0.16, 0.78, 0.98, 0.26)
					gm.emission = Color(0.22, 0.84, 1.0)
					gm.emission_energy_multiplier = 1.4
					guard_dome.scale = Vector3.ONE

	# Rival Attack Telegraph Ring (clear visual cue to hit BERTAHAN for Perfect Parry!)
	if telegraph_ring != null:
		telegraph_ring.visible = (state == State.SPINNING and telegraph_timer > 0.0)
		if telegraph_ring.visible:
			var pulse_t: float = 0.92 + 0.24 * sin(Time.get_ticks_msec() * 0.04)
			telegraph_ring.scale = Vector3(pulse_t, 1.0, pulse_t)


func _build_fallback_mesh() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.05
	cm.height = 0.9
	mi.mesh = cm
	mi.position.y = 0.45
	n.add_child(mi)
	return n
