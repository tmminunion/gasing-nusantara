class_name GasingBody
extends Node3D

# GasingBody.gd — Simulasi fisika giroskopik & pangkah realistis di Arena Mangkok Kerucut Nusantara.
# Permukaan kerucut presisi (identik dengan Sculta arena_gelanggang.glb): y(r) = 0.085*r + 0.025*r^2

enum State {
	IDLE,
	AIRBORNE,
	SPINNING,
	FALLING,
	STOPPED
}

const ARENA_PASANG_RADIUS := 2.05
const ARENA_OUT_RADIUS := 4.80
const ARENA_WALL_RADIUS := 5.36

var is_player: bool = true
var stats: Dictionary = {}
var state: State = State.IDLE

# Role buffs per round (Attacker / Defender)
var role_attack_mult: float = 1.0
var role_defense_mult: float = 1.0

# Kinematic & gyroscopic state
var vel: Vector2 = Vector2.ZERO
var rpm: float = 0.0
var max_rpm: float = 3100.0
var tilt_angle: float = 0.0
var precession_phase: float = 0.0
var spin_time: float = 0.0
var is_ring_out: bool = false
var fall_dir: Vector2 = Vector2(1.0, 0.0)
var impact_cooldown: float = 0.0
var has_landed_impact: bool = false
var serbu_timer: float = 0.0

# Airborne parabolic throw parameters
var _air_start: Vector3 = Vector3.ZERO
var _air_end: Vector3 = Vector3.ZERO
var _air_height: float = 2.85
var _air_duration: float = 0.48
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
var _scrape_sfx_cd: float = 0.0

signal landed(body: GasingBody, pos: Vector3, is_pangkah: bool)
signal ring_out(body: GasingBody)
signal knocked_down(body: GasingBody)


static func bowl_y(r: float) -> float:
	var rc: float = clampf(r, 0.0, 5.55)
	return 0.085 * rc + 0.025 * rc * rc


static func bowl_slope(r: float) -> float:
	var rc: float = clampf(r, 0.0, 5.55)
	return 0.085 + 0.050 * rc


func setup(p_is_player: bool, p_stats: Dictionary) -> void:
	is_player = p_is_player
	stats = p_stats.duplicate(true)
	max_rpm = float(stats.get("max_rpm", 3100.0))
	role_attack_mult = 1.0
	role_defense_mult = 1.0
	serbu_timer = 0.0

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

	# Ground ownership halo ring around tip
	base_ring = MeshInstance3D.new()
	var torus_m := TorusMesh.new()
	var r: float = float(stats.get("radius", 0.48))
	torus_m.inner_radius = r * 0.92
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

	# High-RPM / Serbu energy disc around waist
	spin_aura = MeshInstance3D.new()
	var cyl_m := CylinderMesh.new()
	cyl_m.top_radius = r * 1.22
	cyl_m.bottom_radius = r * 1.15
	cyl_m.height = 0.03
	cyl_m.radial_segments = 28
	spin_aura.mesh = cyl_m
	spin_aura.position = Vector3(0.0, 0.62, 0.0)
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


func set_role_buffs(atk_mult: float, def_mult: float) -> void:
	role_attack_mult = atk_mult
	role_defense_mult = def_mult


func get_radius() -> float:
	return float(stats.get("radius", 0.48))


func get_mass() -> float:
	return float(stats.get("mass", 1.0))


func is_alive() -> bool:
	return state == State.AIRBORNE or state == State.SPINNING


func place_spinning(pos_xz: Vector2, start_rpm: float, initial_vel: Vector2 = Vector2.ZERO) -> void:
	position = Vector3(pos_xz.x, bowl_y(pos_xz.length()), pos_xz.y)
	vel = initial_vel
	rpm = clampf(start_rpm, 400.0, max_rpm * 1.18)
	tilt_angle = 0.03
	precession_phase = randf() * TAU
	spin_time = 0.0
	is_ring_out = pos_xz.length() > ARENA_OUT_RADIUS
	has_landed_impact = true
	state = State.SPINNING
	_update_visual_transform(0.0)


func launch_throw(
	start_pos: Vector3,
	target_xz: Vector2,
	launch_rpm: float,
	is_pangkah: bool,
	curve_bias: float = 0.0,
	forward_skid: float = 2.4
) -> void:
	var land_y: float = bowl_y(target_xz.length())
	_air_start = start_pos
	_air_end = Vector3(target_xz.x, land_y, target_xz.y)
	_is_pangkah_throw = is_pangkah
	_air_height = 2.60 if is_pangkah else 2.25
	_air_duration = 0.44 if is_pangkah else 0.50
	_air_t = 0.0
	_air_launch_rpm = launch_rpm
	rpm = launch_rpm * 0.85

	var flat_dir: Vector2 = Vector2(_air_end.x - _air_start.x, _air_end.z - _air_start.z)
	var dist: float = flat_dir.length()
	var dir_norm: Vector2 = flat_dir.normalized() if dist > 0.05 else Vector2(0.0, -1.0)
	var perp: Vector2 = Vector2(-dir_norm.y, dir_norm.x)
	_air_curve_offset = perp * curve_bias * 1.40

	# Initial velocity carries inward/tangential glide along the cone bowl!
	_air_landing_vel = dir_norm * forward_skid + perp * (curve_bias * 1.65)
	vel = Vector2.ZERO
	tilt_angle = 0.12 if is_pangkah else 0.06
	precession_phase = randf() * TAU
	spin_time = 0.0
	is_ring_out = false
	has_landed_impact = false
	position = start_pos
	state = State.AIRBORNE


func apply_lean_steer(steer_xz: Vector2, dt: float) -> void:
	if state != State.SPINNING or steer_xz.length_squared() < 0.01:
		return
	var steer_power: float = 4.6 * clampf(rpm / 2200.0, 0.35, 1.15)
	vel += steer_xz.limit_length(1.0) * steer_power * dt


func trigger_serbu(target_xz: Vector2) -> bool:
	if state != State.SPINNING or rpm < 420.0:
		return false
	var my_xz := Vector2(position.x, position.z)
	var delta: Vector2 = target_xz - my_xz
	var dir: Vector2 = delta.normalized() if delta.length() > 0.05 else (-my_xz.normalized() if my_xz.length() > 0.05 else Vector2(0.0, -1.0))
	var p_mult: float = float(stats.get("pangkah_mult", 1.0)) * role_attack_mult
	vel = vel * 0.35 + dir * (7.8 * clampf(p_mult, 0.9, 1.35))
	rpm = maxf(260.0, rpm - 105.0)
	serbu_timer = 0.48
	return true


func trigger_imbang() -> bool:
	if state != State.SPINNING or rpm < 340.0:
		return false
	tilt_angle *= 0.30
	# Pull inward slightly if near ring-out danger
	var pos_xz := Vector2(position.x, position.z)
	if pos_xz.length() > 2.2:
		vel = vel * 0.45 - pos_xz.normalized() * 2.6
	else:
		vel *= 0.55
	rpm = maxf(240.0, rpm - 65.0)
	return true


func step_physics(dt: float, decay_enabled: bool = true) -> void:
	if impact_cooldown > 0.0:
		impact_cooldown = maxf(0.0, impact_cooldown - dt)
	if _scrape_sfx_cd > 0.0:
		_scrape_sfx_cd = maxf(0.0, _scrape_sfx_cd - dt)
	if serbu_timer > 0.0:
		serbu_timer = maxf(0.0, serbu_timer - dt)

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
			var floor_y: float = bowl_y(Vector2(px, pz).length())
			position = Vector3(px, maxf(floor_y, linear_pos.y + arc_y), pz)
			rpm = lerpf(_air_launch_rpm * 0.80, _air_launch_rpm, t)
			tilt_angle = lerpf(0.22, 0.05, t)
			precession_phase += dt * 11.0
			_update_visual_transform(dt)

			if t >= 1.0:
				var end_r: float = Vector2(_air_end.x, _air_end.z).length()
				position = Vector3(_air_end.x, bowl_y(end_r), _air_end.z)
				rpm = _air_launch_rpm
				vel = _air_landing_vel
				state = State.SPINNING
				has_landed_impact = false
				emit_signal("landed", self, position, _is_pangkah_throw)
			return

		State.SPINNING:
			if not decay_enabled:
				precession_phase += dt * 4.5
				_update_visual_transform(dt)
				return
			spin_time += dt
			var inertia: float = float(stats.get("inertia", 1.0)) * role_defense_mult
			var fric_mult: float = float(stats.get("friction_mult", 1.0))
			var stab_mult: float = float(stats.get("stability_mult", 1.0)) * role_defense_mult
			var drift_damp: float = float(stats.get("drift_damp", 1.0))

			# 1. Realistic RPM decay
			var base_loss: float = (62.0 + rpm * 0.015) * fric_mult / maxf(0.65, inertia)
			var wobble_loss: float = 0.0
			if tilt_angle > 0.22:
				wobble_loss = pow(tilt_angle - 0.22, 1.8) * 900.0
			if tilt_angle > 0.44:
				wobble_loss += 500.0 * (tilt_angle - 0.44)
				if _scrape_sfx_cd <= 0.0:
					_scrape_sfx_cd = 0.22
					SfxManager.play_scrape(clampf(tilt_angle, 0.3, 1.0))
			rpm = maxf(0.0, rpm - (base_loss + wobble_loss) * dt)

			# 2. Gyroscopic self-righting vs gravity wobble
			var rpm_norm: float = clampf(rpm / 1500.0, 0.0, 1.8)
			if rpm > 920.0:
				var target_tilt: float = lerpf(0.14, 0.015, clampf((rpm - 920.0) / 1400.0, 0.0, 1.0))
				tilt_angle = lerpf(tilt_angle, target_tilt, clampf(dt * 1.75 * stab_mult, 0.0, 1.0))
			else:
				var destabilize: float = (1.0 - rpm / 920.0) * 0.65 / maxf(0.7, stab_mult)
				tilt_angle += destabilize * dt

			var prec_speed: float = lerpf(15.0, 5.5, clampf(rpm_norm, 0.0, 1.0))
			precession_phase += dt * prec_speed

			# 3. CONE BOWL GRAVITY FUNNEL — pulls both tops down into the center to guarantee thrilling clashes!
			var pos_xz := Vector2(position.x, position.z)
			var dist_center: float = pos_xz.length()
			if dist_center > 0.04:
				var inward: Vector2 = -pos_xz / dist_center
				var slope_g: float = 17.5 * bowl_slope(dist_center)
				vel += inward * slope_g * dt

			# Subtle epicyclic wobble walk
			var wobble_push := Vector2(cos(precession_phase), sin(precession_phase)) * (tilt_angle * 1.35)
			vel += wobble_push * dt

			# Smooth glide damping on clay cone (low enough so tops orbit & dive repeatedly!)
			var damp: float = exp(-0.58 * drift_damp * dt)
			vel *= damp
			if vel.length() > 13.5:
				vel = vel.normalized() * 13.5
			pos_xz += vel * dt

			# Raised wooden stadium rim collision (if knocked past Ring-Out chalk line!)
			var r_self: float = get_radius()
			var max_wall: float = ARENA_WALL_RADIUS - r_self
			if pos_xz.length() > max_wall:
				var n: Vector2 = pos_xz.normalized()
				pos_xz = n * max_wall
				var vn: float = vel.dot(n)
				if vn > 0.0:
					vel -= 1.55 * vn * n
					rpm = maxf(0.0, rpm - vn * 60.0)
					tilt_angle += clampf(vn * 0.055, 0.02, 0.24)
					SfxManager.play_wood_thud(clampf(vn / 6.0, 0.25, 0.9))

			position = Vector3(pos_xz.x, bowl_y(pos_xz.length()), pos_xz.y)

			# Ring-out check (crossing white outer chalk line r = 4.80 near top of cone!)
			if not is_ring_out and pos_xz.length() > ARENA_OUT_RADIUS:
				is_ring_out = true
				emit_signal("ring_out", self)

			# Topple / KO check
			if rpm <= 185.0 or tilt_angle >= 0.88:
				state = State.FALLING
				fall_dir = Vector2(cos(precession_phase), sin(precession_phase)).normalized()
				if vel.length() < 0.8:
					vel += fall_dir * 0.95
				SfxManager.play_wood_thud(0.65)
				emit_signal("knocked_down", self)

			_update_visual_transform(dt)
			return

		State.FALLING:
			tilt_angle = lerpf(tilt_angle, 1.36, clampf(dt * 6.5, 0.0, 1.0))
			rpm = maxf(0.0, rpm - 480.0 * dt)
			var pos_xz2 := Vector2(position.x, position.z)
			if pos_xz2.length() > 0.25:
				vel -= pos_xz2.normalized() * (4.2 * bowl_slope(pos_xz2.length()) * dt)
			vel *= exp(-3.0 * dt)
			pos_xz2 += vel * dt
			var max_w2: float = ARENA_WALL_RADIUS - get_radius()
			if pos_xz2.length() > max_w2:
				pos_xz2 = pos_xz2.normalized() * max_w2
				vel *= -0.25
			var rest_lift: float = sin(tilt_angle) * get_radius() * 0.42
			var fy: float = bowl_y(pos_xz2.length())
			position = Vector3(pos_xz2.x, fy + rest_lift * clampf((tilt_angle - 0.65) / 0.72, 0.0, 1.0), pos_xz2.y)
			_update_visual_transform(dt)
			if tilt_angle > 1.32 and vel.length() < 0.08 and rpm < 15.0:
				state = State.STOPPED
			return

		State.STOPPED:
			if base_ring != null:
				base_ring.visible = false
			if spin_aura != null:
				spin_aura.visible = false


func apply_pangkah_hit(impulse_xz: Vector2, rpm_damage: float, tilt_shock: float) -> void:
	var stab: float = float(stats.get("stability_mult", 1.0)) * role_defense_mult
	var mass: float = get_mass()
	vel += impulse_xz / maxf(0.7, mass)
	rpm = maxf(0.0, rpm - rpm_damage / maxf(0.75, stab * 0.85 + mass * 0.25))
	tilt_angle = minf(0.95, tilt_angle + tilt_shock / maxf(0.75, stab))
	precession_phase += randf_range(0.6, 1.8)


func _update_visual_transform(dt: float) -> void:
	if spin_pivot != null:
		var visual_rad_s: float = clampf((rpm / 60.0) * TAU * 0.34, 0.0, 84.0)
		spin_pivot.rotate_y(visual_rad_s * dt)

	if tilt_pivot != null:
		# Blend subtle slope-normal lean + gyroscopic precession wobble
		var pos_xz := Vector2(position.x, position.z)
		var slope_lean_x: float = 0.0
		var slope_lean_z: float = 0.0
		if state == State.SPINNING and pos_xz.length() > 0.15:
			var n2: Vector2 = pos_xz.normalized()
			var sl: float = bowl_slope(pos_xz.length()) * 0.35
			slope_lean_x = -n2.y * sl
			slope_lean_z = n2.x * sl
		var tx: float = sin(precession_phase) * tilt_angle + slope_lean_x
		var tz: float = cos(precession_phase) * tilt_angle + slope_lean_z
		tilt_pivot.rotation = Vector3(tx, 0.0, tz)

	if base_ring != null:
		base_ring.visible = (state == State.SPINNING or state == State.AIRBORNE)
		if state == State.AIRBORNE:
			var fy: float = bowl_y(Vector2(position.x, position.z).length())
			base_ring.position.y = (fy - position.y) + 0.03
		else:
			base_ring.position.y = 0.03

	if spin_aura != null:
		var show_aura: bool = (state == State.SPINNING and (rpm > 2000.0 or serbu_timer > 0.0))
		spin_aura.visible = show_aura
		if show_aura:
			var sm := spin_aura.material_override as StandardMaterial3D
			if sm != null:
				if serbu_timer > 0.0:
					sm.albedo_color = Color(1.0, 0.62, 0.14, 0.52)
					sm.emission = Color(1.0, 0.56, 0.10)
					sm.emission_energy_multiplier = 2.0
				else:
					var acc: Color = stats.get("accent", Color(0.95, 0.78, 0.32))
					var a: float = clampf((rpm - 2000.0) / 1400.0, 0.0, 1.0) * 0.28
					sm.albedo_color = Color(acc.r, acc.g, acc.b, a)
					sm.emission = acc
					sm.emission_energy_multiplier = 0.85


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


static func resolve_pair_collision(a: GasingBody, b: GasingBody) -> Dictionary:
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

	var a_floor: float = bowl_y(pa.length())
	var b_floor: float = bowl_y(pb.length())
	var a_dive: bool = (a.state == State.AIRBORNE and (a.position.y - a_floor) < 0.95 and b.state == State.SPINNING)
	var b_dive: bool = (b.state == State.AIRBORNE and (b.position.y - b_floor) < 0.95 and a.state == State.SPINNING)
	var both_ground: bool = (a.state == State.SPINNING and b.state == State.SPINNING)

	if not (a_dive or b_dive or both_ground):
		return {"hit": false}

	var hit_radius: float = min_dist * (1.14 if (a_dive or b_dive) else 1.0)
	if dist >= hit_radius:
		return {"hit": false}

	var n: Vector2 = delta.normalized() if dist > 0.001 else Vector2(1.0, 0.0)
	var mid_xz := (pa + pb) * 0.5
	var impact_pos := Vector3(mid_xz.x, bowl_y(mid_xz.length()) + 0.54, mid_xz.y)

	# CASE 1: AIRBORNE DIVE PANGKAH CLASH
	if a_dive or b_dive:
		var atk: GasingBody = a if a_dive else b
		var def: GasingBody = b if a_dive else a
		var dir_hit: Vector2 = (Vector2(def.position.x, def.position.z) - Vector2(atk.position.x, atk.position.z))
		if dir_hit.length() < 0.05:
			dir_hit = atk._air_landing_vel.normalized() if atk._air_landing_vel.length() > 0.05 else Vector2(0.0, -1.0)
		else:
			dir_hit = dir_hit.normalized()

		var closeness: float = clampf(1.0 - (dist / maxf(0.1, hit_radius)), 0.0, 1.0)
		var telak: bool = closeness > 0.45
		var p_mult: float = float(atk.stats.get("pangkah_mult", 1.0)) * atk.role_attack_mult
		var power: float = (5.4 + closeness * 4.4) * atk.get_mass() * p_mult * clampf(atk.rpm / 2700.0, 0.65, 1.38)

		def.apply_pangkah_hit(
			dir_hit * power,
			(420.0 + closeness * 520.0) * p_mult * atk.get_mass(),
			(0.18 + closeness * 0.28) * p_mult
		)

		var ax: float = def.position.x - dir_hit.x * (min_dist + 0.12)
		var az: float = def.position.z - dir_hit.y * (min_dist + 0.12)
		atk.position = Vector3(ax, bowl_y(Vector2(ax, az).length()), az)
		atk.state = State.SPINNING
		atk.rpm = maxf(950.0, atk._air_launch_rpm * 0.90)
		atk.vel = -dir_hit * (2.6 + closeness * 1.6)
		atk.tilt_angle = 0.08
		atk.has_landed_impact = true
		atk.impact_cooldown = 0.24
		def.impact_cooldown = 0.24
		atk.emit_signal("landed", atk, atk.position, true)

		return {
			"hit": true,
			"telak": telak,
			"airborne_pangkah": true,
			"pos": impact_pos,
			"intensity": clampf(power / 9.5, 0.5, 1.35),
			"attacker": atk,
			"victim": def
		}

	# CASE 2: HIGH-ENERGY CONE-BOWL SPIN CLASH!
	var overlap: float = min_dist - dist
	var ma: float = a.get_mass()
	var mb: float = b.get_mass()
	var inv_sum: float = 1.0 / (ma + mb)
	var sep_a: Vector2 = -n * (overlap * (mb * inv_sum) + 0.025)
	var sep_b: Vector2 = n * (overlap * (ma * inv_sum) + 0.025)
	a.position.x += sep_a.x
	a.position.z += sep_a.y
	b.position.x += sep_b.x
	b.position.z += sep_b.y

	var rel_v: Vector2 = b.vel - a.vel
	var vn: float = rel_v.dot(n)
	var closing: float = maxf(0.0, -vn)

	# Energetic rim rebound so both tops bounce up the cone slope & dive back down to clash again!
	var rim_kick: float = clampf((a.rpm + b.rpm) / 3400.0, 0.55, 2.2) * 2.55
	var serbu_a: float = 1.48 if a.serbu_timer > 0.0 else 1.0
	var serbu_b: float = 1.48 if b.serbu_timer > 0.0 else 1.0

	var pa_mult: float = float(a.stats.get("pangkah_mult", 1.0)) * a.role_attack_mult * serbu_a
	var pb_mult: float = float(b.stats.get("pangkah_mult", 1.0)) * b.role_attack_mult * serbu_b

	var base_imp: float = closing * 1.28 + rim_kick
	var tang := Vector2(-n.y, n.x)
	var spin_diff: float = clampf((a.rpm - b.rpm) / 2600.0, -1.0, 1.0)

	var imp_to_b: Vector2 = n * (base_imp * ma * pa_mult) + tang * (1.25 + spin_diff * 0.75)
	var imp_to_a: Vector2 = -n * (base_imp * mb * pb_mult) - tang * (1.25 - spin_diff * 0.75)

	var dmg_to_b: float = (135.0 + closing * 130.0) * (ma / mb) * pa_mult
	var dmg_to_a: float = (135.0 + closing * 130.0) * (mb / ma) * pb_mult

	b.apply_pangkah_hit(imp_to_b, dmg_to_b, 0.055 + closing * 0.038 * serbu_a)
	a.apply_pangkah_hit(imp_to_a, dmg_to_a, 0.055 + closing * 0.038 * serbu_b)

	a.serbu_timer = 0.0
	b.serbu_timer = 0.0
	a.impact_cooldown = 0.16
	b.impact_cooldown = 0.16

	var heavy: bool = (closing > 4.4) or (serbu_a > 1.1) or (serbu_b > 1.1)
	return {
		"hit": true,
		"telak": heavy,
		"airborne_pangkah": false,
		"pos": impact_pos,
		"intensity": clampf((closing + rim_kick) / 8.0, 0.35, 1.25),
		"attacker": a if dmg_to_b >= dmg_to_a else b,
		"victim": b if dmg_to_b >= dmg_to_a else a
	}
