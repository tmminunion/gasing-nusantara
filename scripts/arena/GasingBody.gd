class_name GasingBody
extends Node3D

# GasingBody.gd — Simulasi fisika giroskopik & pangkah realistis untuk Gasing Nusantara.
# Hierarki: GasingBody (pos dunia) -> TiltPivot (oleng & rebah di ujung paku y=0) -> SpinPivot (rotasi sumbu +Y) -> Model .glb

enum State {
	IDLE,
	AIRBORNE,
	SPINNING,
	FALLING,
	STOPPED
}

const ARENA_PASANG_RADIUS := 2.05
const ARENA_OUT_RADIUS := 4.80
const ARENA_WALL_RADIUS := 5.38

var is_player: bool = true
var stats: Dictionary = {}
var state: State = State.IDLE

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

# Airborne parabolic throw parameters
var _air_start: Vector3 = Vector3.ZERO
var _air_end: Vector3 = Vector3.ZERO
var _air_height: float = 3.2
var _air_duration: float = 0.56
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


func setup(p_is_player: bool, p_stats: Dictionary) -> void:
	is_player = p_is_player
	stats = p_stats.duplicate(true)
	max_rpm = float(stats.get("max_rpm", 3100.0))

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
	torus_m.outer_radius = r * 1.06
	torus_m.rings = 28
	torus_m.ring_segments = 8
	base_ring.mesh = torus_m
	base_ring.position = Vector3(0.0, 0.025, 0.0)
	var ring_mat := StandardMaterial3D.new()
	var ring_col := Color(0.20, 0.88, 0.56, 0.72) if is_player else Color(0.95, 0.30, 0.22, 0.72)
	ring_mat.albedo_color = ring_col
	ring_mat.emission_enabled = true
	ring_mat.emission = ring_col
	ring_mat.emission_energy_multiplier = 0.9
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	base_ring.material_override = ring_mat
	add_child(base_ring)

	# High-RPM hypnotic spin blur disc around waist
	spin_aura = MeshInstance3D.new()
	var cyl_m := CylinderMesh.new()
	cyl_m.top_radius = r * 1.16
	cyl_m.bottom_radius = r * 1.12
	cyl_m.height = 0.025
	cyl_m.radial_segments = 28
	spin_aura.mesh = cyl_m
	spin_aura.position = Vector3(0.0, 0.62, 0.0)
	var aura_mat := StandardMaterial3D.new()
	var acc: Color = stats.get("accent", Color(0.95, 0.78, 0.32))
	aura_mat.albedo_color = Color(acc.r, acc.g, acc.b, 0.22)
	aura_mat.emission_enabled = true
	aura_mat.emission = acc
	aura_mat.emission_energy_multiplier = 0.6
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spin_aura.material_override = aura_mat
	spin_aura.visible = false
	tilt_pivot.add_child(spin_aura)


func get_radius() -> float:
	return float(stats.get("radius", 0.48))


func get_mass() -> float:
	return float(stats.get("mass", 1.0))


func is_alive() -> bool:
	return state == State.AIRBORNE or state == State.SPINNING


func place_spinning(pos_xz: Vector2, start_rpm: float, initial_vel: Vector2 = Vector2.ZERO) -> void:
	position = Vector3(pos_xz.x, 0.0, pos_xz.y)
	vel = initial_vel
	rpm = clampf(start_rpm, 400.0, max_rpm * 1.15)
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
	forward_skid: float = 1.8
) -> void:
	_air_start = start_pos
	_air_end = Vector3(target_xz.x, 0.0, target_xz.y)
	_is_pangkah_throw = is_pangkah
	_air_height = 2.65 if is_pangkah else 2.25
	_air_duration = 0.46 if is_pangkah else 0.54
	_air_t = 0.0
	_air_launch_rpm = launch_rpm
	rpm = launch_rpm * 0.85

	var flat_dir: Vector2 = Vector2(_air_end.x - _air_start.x, _air_end.z - _air_start.z)
	var dist: float = flat_dir.length()
	var dir_norm: Vector2 = flat_dir.normalized() if dist > 0.05 else Vector2(0.0, -1.0)
	var perp: Vector2 = Vector2(-dir_norm.y, dir_norm.x)
	_air_curve_offset = perp * curve_bias * 1.45

	# Forward skid & subtle curve carry after touchdown
	_air_landing_vel = dir_norm * forward_skid + perp * (curve_bias * 0.75)
	vel = Vector2.ZERO
	tilt_angle = 0.14 if is_pangkah else 0.06
	precession_phase = randf() * TAU
	spin_time = 0.0
	is_ring_out = false
	has_landed_impact = false
	position = start_pos
	state = State.AIRBORNE


func step_physics(dt: float, decay_enabled: bool = true) -> void:
	if impact_cooldown > 0.0:
		impact_cooldown = maxf(0.0, impact_cooldown - dt)
	if _scrape_sfx_cd > 0.0:
		_scrape_sfx_cd = maxf(0.0, _scrape_sfx_cd - dt)

	match state:
		State.IDLE:
			spin_pivot.rotate_y(dt * 2.2)
			return

		State.AIRBORNE:
			_air_t += dt / maxf(0.1, _air_duration)
			var t: float = clampf(_air_t, 0.0, 1.0)
			var linear_pos: Vector3 = _air_start.lerp(_air_end, t)
			var arc_y: float = 4.0 * _air_height * t * (1.0 - t)
			var curve_w: float = sin(t * PI)
			position = Vector3(
				linear_pos.x + _air_curve_offset.x * curve_w,
				maxf(0.0, linear_pos.y + arc_y),
				linear_pos.z + _air_curve_offset.y * curve_w
			)
			# Spin accelerates as string unwinds mid-air
			rpm = lerpf(_air_launch_rpm * 0.78, _air_launch_rpm, t)
			tilt_angle = lerpf(0.24, 0.05, t)
			precession_phase += dt * 11.0
			_update_visual_transform(dt)

			if t >= 1.0:
				position = Vector3(_air_end.x, 0.0, _air_end.z)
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
			var inertia: float = float(stats.get("inertia", 1.0))
			var fric_mult: float = float(stats.get("friction_mult", 1.0))
			var stab_mult: float = float(stats.get("stability_mult", 1.0))
			var drift_damp: float = float(stats.get("drift_damp", 1.0))

			# 1. Realistic RPM decay: base bearing friction + aerodynamic drag + heavy rim-scrape loss when tilted!
			var base_loss: float = (58.0 + rpm * 0.015) * fric_mult / maxf(0.65, inertia)
			var wobble_loss: float = 0.0
			if tilt_angle > 0.22:
				wobble_loss = pow(tilt_angle - 0.22, 1.8) * 920.0
			if tilt_angle > 0.44:
				# Wood rim scrapes clay ground!
				wobble_loss += 520.0 * (tilt_angle - 0.44)
				if _scrape_sfx_cd <= 0.0:
					_scrape_sfx_cd = 0.22
					SfxManager.play_scrape(clampf(tilt_angle, 0.3, 1.0))

			rpm = maxf(0.0, rpm - (base_loss + wobble_loss) * dt)

			# 2. Gyroscopic self-righting vs gravity toppling torque
			var rpm_norm: float = clampf(rpm / 1500.0, 0.0, 1.8)
			if rpm > 950.0:
				# High RPM stabilizes upright ("tidur lelap")
				var target_tilt: float = lerpf(0.14, 0.015, clampf((rpm - 950.0) / 1400.0, 0.0, 1.0))
				tilt_angle = lerpf(tilt_angle, target_tilt, clampf(dt * 1.65 * stab_mult, 0.0, 1.0))
			else:
				# Low RPM: gravity wins, wobble grows rapidly!
				var destabilize: float = (1.0 - rpm / 950.0) * 0.62 / maxf(0.7, stab_mult)
				tilt_angle += destabilize * dt

			# 3. Precession rate increases as top slows and leans
			var prec_speed: float = lerpf(15.0, 5.5, clampf(rpm_norm, 0.0, 1.0))
			precession_phase += dt * prec_speed

			# 4. Epicyclic drift on clay: wobbling tip walks in tight spirals + mild center dish attraction
			var pos_xz := Vector2(position.x, position.z)
			var wobble_push := Vector2(cos(precession_phase), sin(precession_phase)) * (tilt_angle * 1.45)
			vel += wobble_push * dt

			# Very subtle natural clay bowl pull only inside the Pasang zone
			var dist_center: float = pos_xz.length()
			if dist_center > 0.3 and dist_center < ARENA_OUT_RADIUS:
				vel -= pos_xz.normalized() * (0.14 * dt)

			# Clay floor velocity damping (higher when paku bites clay)
			var damp: float = exp(-1.55 * drift_damp * dt)
			vel *= damp
			pos_xz += vel * dt

			# Timber arena wall collision (soft wooden thud if knocked past chalk line!)
			var r_self: float = get_radius()
			var max_wall: float = ARENA_WALL_RADIUS - r_self
			if pos_xz.length() > max_wall:
				var n: Vector2 = pos_xz.normalized()
				pos_xz = n * max_wall
				var vn: float = vel.dot(n)
				if vn > 0.0:
					vel -= 1.55 * vn * n
					rpm = maxf(0.0, rpm - vn * 65.0)
					tilt_angle += clampf(vn * 0.06, 0.02, 0.24)
					SfxManager.play_wood_thud(clampf(vn / 6.0, 0.25, 0.9))

			position = Vector3(pos_xz.x, 0.0, pos_xz.y)

			# Ring-out check (crossing white outer chalk line r = 4.80)
			if not is_ring_out and pos_xz.length() > ARENA_OUT_RADIUS:
				is_ring_out = true
				emit_signal("ring_out", self)

			# Topple / KO condition
			if rpm <= 190.0 or tilt_angle >= 0.88:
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
			vel *= exp(-3.4 * dt)
			var pos_xz2 := Vector2(position.x, position.z) + vel * dt
			var max_w2: float = ARENA_WALL_RADIUS - get_radius()
			if pos_xz2.length() > max_w2:
				pos_xz2 = pos_xz2.normalized() * max_w2
				vel *= -0.25
			position = Vector3(pos_xz2.x, 0.0, pos_xz2.y)
			# Keep fallen gasing body resting nicely on clay surface (lift slightly as it lays on side)
			var rest_lift: float = sin(tilt_angle) * get_radius() * 0.42
			position.y = rest_lift * clampf((tilt_angle - 0.65) / 0.72, 0.0, 1.0)
			_update_visual_transform(dt)
			if tilt_angle > 1.32 and vel.length() < 0.06 and rpm < 15.0:
				state = State.STOPPED
			return

		State.STOPPED:
			if base_ring != null:
				base_ring.visible = false
			if spin_aura != null:
				spin_aura.visible = false


func apply_pangkah_hit(impulse_xz: Vector2, rpm_damage: float, tilt_shock: float) -> void:
	var stab: float = float(stats.get("stability_mult", 1.0))
	var mass: float = get_mass()
	vel += impulse_xz / maxf(0.7, mass)
	rpm = maxf(0.0, rpm - rpm_damage / maxf(0.75, stab * 0.85 + mass * 0.25))
	tilt_angle = minf(0.95, tilt_angle + tilt_shock / maxf(0.75, stab))
	precession_phase += randf_range(0.6, 1.8)


func _update_visual_transform(dt: float) -> void:
	if spin_pivot != null:
		# Visual angular velocity (scaled slightly so radial inlays strobe nicely without aliasing)
		var visual_rad_s: float = clampf((rpm / 60.0) * TAU * 0.34, 0.0, 82.0)
		spin_pivot.rotate_y(visual_rad_s * dt)

	if tilt_pivot != null:
		var tx: float = sin(precession_phase) * tilt_angle
		var tz: float = cos(precession_phase) * tilt_angle
		tilt_pivot.rotation = Vector3(tx, 0.0, tz)

	if base_ring != null:
		base_ring.visible = (state == State.SPINNING or state == State.AIRBORNE)
		if state == State.AIRBORNE:
			base_ring.position.y = -position.y + 0.025
		else:
			base_ring.position.y = 0.025

	if spin_aura != null:
		var high_spin: bool = (state == State.SPINNING and rpm > 2100.0)
		spin_aura.visible = high_spin
		if high_spin:
			var a: float = clampf((rpm - 2100.0) / 1400.0, 0.0, 1.0) * 0.28
			var sm := spin_aura.material_override as StandardMaterial3D
			if sm != null:
				sm.albedo_color.a = a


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

	# Check airborne dive-pangkah (attacker landing onto target!)
	var a_dive: bool = (a.state == State.AIRBORNE and a.position.y < 0.95 and b.state == State.SPINNING)
	var b_dive: bool = (b.state == State.AIRBORNE and b.position.y < 0.95 and a.state == State.SPINNING)
	var both_ground: bool = (a.state == State.SPINNING and b.state == State.SPINNING)

	if not (a_dive or b_dive or both_ground):
		return {"hit": false}

	var hit_radius: float = min_dist * (1.16 if (a_dive or b_dive) else 1.0)
	if dist >= hit_radius:
		return {"hit": false}

	var n: Vector2 = delta.normalized() if dist > 0.001 else Vector2(1.0, 0.0)
	var impact_pos := Vector3((pa.x + pb.x) * 0.5, 0.52, (pa.y + pb.y) * 0.5)

	# CASE 1: DIRECT AIRBORNE PANGKAH STRIKE (The signature Nusantara moment!)
	if a_dive or b_dive:
		var atk: GasingBody = a if a_dive else b
		var def: GasingBody = b if a_dive else a
		var dir_hit: Vector2 = (Vector2(def.position.x, def.position.z) - Vector2(atk.position.x, atk.position.z))
		if dir_hit.length() < 0.05:
			dir_hit = Vector2(atk._air_landing_vel.x, atk._air_landing_vel.y).normalized()
			if dir_hit.length() < 0.05:
				dir_hit = Vector2(0.0, -1.0)
		else:
			dir_hit = dir_hit.normalized()

		# Accuracy: how close to center of defender was the pangkah strike?
		var closeness: float = clampf(1.0 - (dist / maxf(0.1, hit_radius)), 0.0, 1.0)
		var telak: bool = closeness > 0.42
		var p_mult: float = float(atk.stats.get("pangkah_mult", 1.0))
		var power: float = (5.8 + closeness * 5.2) * atk.get_mass() * p_mult * clampf(atk.rpm / 2600.0, 0.65, 1.45)

		# Knock defender hard & drain RPM/stability!
		def.apply_pangkah_hit(
			dir_hit * power,
			(780.0 + closeness * 1150.0) * p_mult * atk.get_mass(),
			(0.24 + closeness * 0.42) * p_mult
		)

		# Attacker rebounds slightly & lands spinning cleanly
		atk.position = Vector3(def.position.x - dir_hit.x * (min_dist + 0.08), 0.0, def.position.z - dir_hit.y * (min_dist + 0.08))
		atk.state = State.SPINNING
		atk.rpm = maxf(900.0, atk._air_launch_rpm * (0.90 if telak else 0.84))
		atk.vel = -dir_hit * (1.8 + closeness * 1.4)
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
			"intensity": clampf(power / 10.0, 0.45, 1.35),
			"attacker": atk,
			"victim": def
		}

	# CASE 2: GROUND SPIN-TO-SPIN CLASH
	# Separate overlapping tops cleanly
	var overlap: float = min_dist - dist
	var ma: float = a.get_mass()
	var mb: float = b.get_mass()
	var inv_sum: float = 1.0 / (ma + mb)
	var sep_a: Vector2 = -n * (overlap * (mb * inv_sum) + 0.015)
	var sep_b: Vector2 = n * (overlap * (ma * inv_sum) + 0.015)
	a.position.x += sep_a.x
	a.position.z += sep_a.y
	b.position.x += sep_b.x
	b.position.z += sep_b.y

	var rel_v: Vector2 = b.vel - a.vel
	var vn: float = rel_v.dot(n)
	var closing: float = maxf(0.0, -vn)
	# Even slow touches have spin-rim kick from counter-rotating bodies!
	var rim_kick: float = clampf((a.rpm + b.rpm) / 3600.0, 0.4, 2.0) * 1.55
	var impulse_mag: float = (closing * 1.35 + rim_kick)
	var pa_mult: float = float(a.stats.get("pangkah_mult", 1.0))
	var pb_mult: float = float(b.stats.get("pangkah_mult", 1.0))

	# Tangent spin-kick deflection
	var tang := Vector2(-n.y, n.x)
	var spin_diff: float = clampf((a.rpm - b.rpm) / 2800.0, -1.0, 1.0)

	var imp_to_b: Vector2 = (n * impulse_mag * ma * pa_mult + tang * (0.85 + spin_diff * 0.5))
	var imp_to_a: Vector2 = (-n * impulse_mag * mb * pb_mult - tang * (0.85 - spin_diff * 0.5))

	var dmg_to_b: float = (130.0 + closing * 165.0) * (ma / mb) * pa_mult
	var dmg_to_a: float = (130.0 + closing * 165.0) * (mb / ma) * pb_mult

	b.apply_pangkah_hit(imp_to_b, dmg_to_b, 0.05 + closing * 0.045)
	a.apply_pangkah_hit(imp_to_a, dmg_to_a, 0.05 + closing * 0.045)

	a.impact_cooldown = 0.14
	b.impact_cooldown = 0.14

	var heavy: bool = closing > 3.6
	return {
		"hit": true,
		"telak": heavy,
		"airborne_pangkah": false,
		"pos": impact_pos,
		"intensity": clampf((closing + rim_kick) / 7.0, 0.25, 1.15),
		"attacker": a if dmg_to_b >= dmg_to_a else b,
		"victim": b if dmg_to_b >= dmg_to_a else a
	}
