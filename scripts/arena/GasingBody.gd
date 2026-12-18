class_name GasingBody
extends Node3D

# GasingBody.gd — Simulasi fisika giroskopik NYATA & adu bebas berulang di Arena Mangkok Kerucut Nusantara.
# Permukaan kerucut presisi (identik dengan Sculta arena_gelanggang.glb): y(r) = 0.085*r + 0.025*r^2
# v1.2.0: Dinding mangkok = bumper pantul penuh (TIDAK ada kalah mental/Ring-Out!),
# micro-hop 3D saat bentrok keras, spin-gear tangential ricochet, & fase sekarat klotok-klotok!

enum State {
	IDLE,
	AIRBORNE,
	SPINNING,
	FALLING,
	STOPPED
}

const ARENA_PASANG_RADIUS := 2.05
const ARENA_WALL_RADIUS := 5.34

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
var spin_dir: float = 1.0  # +1.0 CW / -1.0 CCW (dipengaruhi kurva lemparan)
var tilt_angle: float = 0.0
var precession_phase: float = 0.0
var spin_time: float = 0.0
var fall_dir: Vector2 = Vector2(1.0, 0.0)
var impact_cooldown: float = 0.0
var wall_hit_cd: float = 0.0
var has_landed_impact: bool = false
var serbu_timer: float = 0.0

# 3D vertical micro-hop during hard clashes & wall bounces!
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
var _scrape_sfx_cd: float = 0.0
var _chatter_cd: float = 0.0

signal landed(body: GasingBody, pos: Vector3, is_pangkah: bool)
signal wall_hit(body: GasingBody, pos: Vector3, speed: float)
signal rim_scraped(body: GasingBody, pos: Vector3, intensity: float)
signal toppled(body: GasingBody)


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

	# Ground ownership halo ring around tip
	base_ring = MeshInstance3D.new()
	var torus_m := TorusMesh.new()
	var r: float = float(stats.get("radius", 0.48))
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


func is_wobbling_hard() -> bool:
	return state == State.SPINNING and (tilt_angle >= 0.42 or rpm <= 560.0)


func get_status_text() -> String:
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


func place_spinning(pos_xz: Vector2, start_rpm: float, initial_vel: Vector2 = Vector2.ZERO) -> void:
	position = Vector3(pos_xz.x, bowl_y(pos_xz.length()), pos_xz.y)
	vel = initial_vel
	rpm = clampf(start_rpm, 400.0, max_rpm * 1.18)
	tilt_angle = 0.03
	precession_phase = randf() * TAU
	spin_time = 0.0
	hop_y = 0.0
	hop_vy = 0.0
	has_landed_impact = true
	state = State.SPINNING
	_update_visual_transform(0.0)


func launch_throw(
	start_pos: Vector3,
	target_xz: Vector2,
	launch_rpm: float,
	is_pangkah: bool,
	curve_bias: float = 0.0,
	forward_skid: float = 3.2
) -> void:
	var land_y: float = bowl_y(target_xz.length())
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

	# Initial velocity carries energetic tangential & inward sweep along the cone bowl!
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
	# Subtle realistic tilt-bias steering (keeps free-spinning physics authentic, not arcade RC!)
	if state != State.SPINNING or steer_xz.length_squared() < 0.01:
		return
	var steer_power: float = 2.15 * clampf(rpm / 2200.0, 0.30, 1.08)
	vel += steer_xz.limit_length(1.0) * steer_power * dt


func trigger_serbu(target_xz: Vector2) -> bool:
	if state != State.SPINNING or rpm < 460.0:
		return false
	var my_xz := Vector2(position.x, position.z)
	var delta: Vector2 = target_xz - my_xz
	var dir: Vector2 = delta.normalized() if delta.length() > 0.05 else (-my_xz.normalized() if my_xz.length() > 0.05 else Vector2(0.0, -1.0))
	var p_mult: float = float(stats.get("pangkah_mult", 1.0)) * role_attack_mult
	# Energetic slope-surge lunge toward rival!
	vel = vel * 0.42 + dir * (7.2 * clampf(p_mult, 0.9, 1.32))
	rpm = maxf(240.0, rpm - 85.0)
	serbu_timer = 0.52
	return true


func trigger_imbang() -> bool:
	if state != State.SPINNING or rpm < 320.0:
		return false
	# Gyroscopic stabilization: dampens wobble & re-centers tip smoothly
	tilt_angle *= 0.34
	var pos_xz := Vector2(position.x, position.z)
	if pos_xz.length() > 2.6:
		vel = vel * 0.58 - pos_xz.normalized() * 1.8
	else:
		vel *= 0.68
	rpm = maxf(200.0, rpm - 55.0)
	return true


func step_physics(dt: float, decay_enabled: bool = true) -> void:
	if impact_cooldown > 0.0:
		impact_cooldown = maxf(0.0, impact_cooldown - dt)
	if wall_hit_cd > 0.0:
		wall_hit_cd = maxf(0.0, wall_hit_cd - dt)
	if _scrape_sfx_cd > 0.0:
		_scrape_sfx_cd = maxf(0.0, _scrape_sfx_cd - dt)
	if _chatter_cd > 0.0:
		_chatter_cd = maxf(0.0, _chatter_cd - dt)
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
			tilt_angle = lerpf(0.20, 0.05, t)
			precession_phase += dt * 11.0 * spin_dir
			_update_visual_transform(dt)

			if t >= 1.0:
				var end_r: float = Vector2(_air_end.x, _air_end.z).length()
				position = Vector3(_air_end.x, bowl_y(end_r), _air_end.z)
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
			var drift_damp: float = float(stats.get("drift_damp", 1.0))

			# 1. Realistic gradual RPM decay (allows long, dramatic multi-clash battles!)
			var base_loss: float = (25.0 + rpm * 0.0085) * fric_mult / maxf(0.68, inertia)
			var wobble_loss: float = 0.0
			if tilt_angle > 0.20:
				wobble_loss = pow(tilt_angle - 0.20, 1.75) * 460.0
			if tilt_angle > 0.44:
				# Wooden rim scraping & chattering against clay cone floor!
				wobble_loss += 330.0 * (tilt_angle - 0.44)
				if _scrape_sfx_cd <= 0.0:
					_scrape_sfx_cd = 0.20
					SfxManager.play_scrape(clampf(tilt_angle, 0.35, 1.0))
					emit_signal("rim_scraped", self, position, clampf(tilt_angle, 0.35, 1.0))
				if _chatter_cd <= 0.0 and hop_y <= 0.02:
					_chatter_cd = randf_range(0.14, 0.24)
					SfxManager.play_rim_chatter(clampf((tilt_angle - 0.38) * 1.4, 0.25, 0.95))
					hop_vy = maxf(hop_vy, randf_range(0.38, 0.72))
			rpm = maxf(0.0, rpm - (base_loss + wobble_loss) * dt)

			# 2. Gyroscopic self-righting ("tidur lelap") vs gravity death-wobble!
			var rpm_norm: float = clampf(rpm / 1600.0, 0.0, 1.8)
			if rpm > 960.0:
				var target_tilt: float = lerpf(0.13, 0.015, clampf((rpm - 960.0) / 1500.0, 0.0, 1.0))
				tilt_angle = lerpf(tilt_angle, target_tilt, clampf(dt * 1.45 * stab_mult, 0.0, 1.0))
			else:
				var destabilize: float = (1.0 - rpm / 960.0) * 0.56 / maxf(0.70, stab_mult)
				tilt_angle += destabilize * dt

			var prec_speed: float = lerpf(16.0, 5.2, clampf(rpm_norm, 0.0, 1.0))
			precession_phase += dt * prec_speed * spin_dir

			# 3. CONE BOWL GRAVITY FUNNEL + Natural Tip-Walk!
			var pos_xz := Vector2(position.x, position.z)
			var dist_center: float = pos_xz.length()
			if dist_center > 0.04:
				var inward: Vector2 = -pos_xz / dist_center
				var slope_g: float = 19.2 * bowl_slope(dist_center)
				vel += inward * slope_g * dt

			# Organic epicyclic tip-walk (increases noticeably when wobbling near death!)
			var walk_mag: float = 0.42 + tilt_angle * 2.15
			var wobble_push := Vector2(cos(precession_phase), sin(precession_phase)) * walk_mag
			vel += wobble_push * dt

			# Separate radial vs tangential damping so tops climb/dive freely yet always spiral into clashes!
			if dist_center > 0.06:
				var rad_n: Vector2 = pos_xz / dist_center
				var tan_n := Vector2(-rad_n.y, rad_n.x)
				var v_rad: float = vel.dot(rad_n) * exp(-0.34 * drift_damp * dt)
				var v_tan: float = vel.dot(tan_n) * exp(-0.56 * drift_damp * dt)
				vel = rad_n * v_rad + tan_n * v_tan
			else:
				vel *= exp(-0.42 * drift_damp * dt)

			if vel.length() > 14.0:
				vel = vel.normalized() * 14.0
			pos_xz += vel * dt

			# 4. WOODEN STADIUM RIM BUMPER — FULL ELASTIC BOUNCE BACK INTO THE BOWL (NO RING-OUT LOSS!)
			var r_self: float = get_radius()
			var max_wall: float = ARENA_WALL_RADIUS - r_self
			if pos_xz.length() > max_wall:
				var n: Vector2 = pos_xz.normalized()
				pos_xz = n * max_wall
				var vn: float = vel.dot(n)
				if vn > 0.0:
					var tang_w := Vector2(-n.y, n.x)
					# Bounce cleanly inward + spin-gear tangential deflection off the wooden wall!
					var spin_kick_w: float = clampf(rpm / 2200.0, 0.3, 1.35) * 1.55 * spin_dir
					vel = vel - (1.74 * vn) * n + tang_w * spin_kick_w
					# Realistic minor RPM friction loss on wooden wall hit (NOT instant defeat!)
					var wall_rpm_loss: float = clampf(vn * 24.0, 16.0, 110.0)
					rpm = maxf(0.0, rpm - wall_rpm_loss)
					tilt_angle = minf(0.92, tilt_angle + clampf(vn * 0.030, 0.015, 0.14))
					if vn > 2.2:
						hop_vy = maxf(hop_vy, clampf(vn * 0.26, 0.65, 2.0))
					if wall_hit_cd <= 0.0:
						wall_hit_cd = 0.14
						var wpos := Vector3(pos_xz.x, bowl_y(pos_xz.length()) + 0.32, pos_xz.y)
						emit_signal("wall_hit", self, wpos, vn)

			# 5. Vertical 3D micro-hop physics (bounce back onto the clay cone!)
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

			position = Vector3(pos_xz.x, bowl_y(pos_xz.length()) + hop_y, pos_xz.y)

			# 6. Realistic Stop / Topple Check — ONLY loses when spin runs out & top actually falls!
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
				vel -= pos_xz2.normalized() * (5.2 * bowl_slope(pos_xz2.length()) * dt)
			vel *= exp(-2.4 * dt)
			pos_xz2 += vel * dt
			var max_w2: float = ARENA_WALL_RADIUS - get_radius()
			if pos_xz2.length() > max_w2:
				pos_xz2 = pos_xz2.normalized() * max_w2
				vel *= -0.30
			var rest_lift: float = sin(tilt_angle) * get_radius() * 0.42
			var fy: float = bowl_y(pos_xz2.length())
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


func apply_pangkah_hit(impulse_xz: Vector2, rpm_damage: float, tilt_shock: float, vertical_hop: float = 0.0) -> void:
	var stab: float = float(stats.get("stability_mult", 1.0)) * role_defense_mult
	var mass: float = get_mass()
	vel += impulse_xz / maxf(0.72, mass)
	rpm = maxf(0.0, rpm - rpm_damage / maxf(0.75, stab * 0.85 + mass * 0.25))
	tilt_angle = minf(0.95, tilt_angle + tilt_shock / maxf(0.75, stab))
	precession_phase += randf_range(0.55, 1.65) * spin_dir
	if vertical_hop > 0.05:
		hop_vy = maxf(hop_vy, vertical_hop / maxf(0.85, mass * 0.9))


func _update_visual_transform(dt: float) -> void:
	if spin_pivot != null:
		var visual_rad_s: float = clampf((rpm / 60.0) * TAU * 0.34, 0.0, 84.0)
		spin_pivot.rotate_y(visual_rad_s * dt * spin_dir)

	if tilt_pivot != null:
		var pos_xz := Vector2(position.x, position.z)
		var slope_lean_x: float = 0.0
		var slope_lean_z: float = 0.0
		if state == State.SPINNING and pos_xz.length() > 0.15:
			var n2: Vector2 = pos_xz.normalized()
			var sl: float = bowl_slope(pos_xz.length()) * 0.38
			slope_lean_x = -n2.y * sl
			slope_lean_z = n2.x * sl
		var tx: float = sin(precession_phase) * tilt_angle + slope_lean_x
		var tz: float = cos(precession_phase) * tilt_angle + slope_lean_z
		tilt_pivot.rotation = Vector3(tx, 0.0, tz)

	if base_ring != null:
		base_ring.visible = (state == State.SPINNING or state == State.AIRBORNE)
		var fy: float = bowl_y(Vector2(position.x, position.z).length())
		base_ring.position.y = (fy - position.y) + 0.03
		if state == State.SPINNING:
			var rm := base_ring.material_override as StandardMaterial3D
			if rm != null:
				# Pulse warning amber/red on base halo when wobbling critically!
				if is_wobbling_hard():
					var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.022)
					var base_col := Color(0.20, 0.92, 0.62, 0.78) if is_player else Color(0.98, 0.30, 0.22, 0.78)
					var warn_col := Color(1.0, 0.82, 0.18, 0.92)
					rm.albedo_color = base_col.lerp(warn_col, pulse * 0.75)
					rm.emission = rm.albedo_color
				else:
					var normal_col := Color(0.20, 0.92, 0.62, 0.78) if is_player else Color(0.98, 0.30, 0.22, 0.78)
					rm.albedo_color = normal_col
					rm.emission = normal_col

	if spin_aura != null:
		var show_aura: bool = (state == State.SPINNING and (rpm > 2050.0 or serbu_timer > 0.0))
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
					var a: float = clampf((rpm - 2050.0) / 1400.0, 0.0, 1.0) * 0.26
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

	var hit_radius: float = min_dist * (1.12 if (a_dive or b_dive) else 1.0)
	if dist >= hit_radius:
		return {"hit": false}

	var n: Vector2 = delta.normalized() if dist > 0.001 else Vector2(1.0, 0.0)
	var mid_xz := (pa + pb) * 0.5
	var impact_pos := Vector3(mid_xz.x, bowl_y(mid_xz.length()) + 0.54, mid_xz.y)

	# CASE 1: AIRBORNE DIVE PANGKAH CLASH (strong opening hit, yet NOT instant KO so battle continues!)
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
		var power: float = (4.8 + closeness * 3.8) * atk.get_mass() * p_mult * clampf(atk.rpm / 2700.0, 0.65, 1.32)
		var tang_d := Vector2(-dir_hit.y, dir_hit.x)

		def.apply_pangkah_hit(
			dir_hit * power + tang_d * (1.6 * atk.spin_dir),
			(210.0 + closeness * 220.0) * p_mult * atk.get_mass(),
			(0.12 + closeness * 0.16) * p_mult,
			1.8 + closeness * 1.3
		)

		var ax: float = def.position.x - dir_hit.x * (min_dist + 0.14)
		var az: float = def.position.z - dir_hit.y * (min_dist + 0.14)
		atk.position = Vector3(ax, bowl_y(Vector2(ax, az).length()), az)
		atk.state = State.SPINNING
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
			"telak": telak,
			"airborne_pangkah": true,
			"pos": impact_pos,
			"intensity": clampf(power / 8.8, 0.5, 1.35),
			"attacker": atk,
			"victim": def
		}

	# CASE 2: REALISTIC NEWTONIAN + SPIN-RIM MULTI-CLASH RICOCHET!
	# Uses exact reduced-mass elastic restitution + spinning rim kick:
	# - High RPM: energetic climb up the cone slope & occasional wooden-wall rebounds, diving back for 6-15+ clashes!
	# - Low RPM (dying wobble): close gritty rattle clashes right inside the bottom pit until one stops first!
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

	var serbu_a: float = 1.40 if a.serbu_timer > 0.0 else 1.0
	var serbu_b: float = 1.40 if b.serbu_timer > 0.0 else 1.0
	var pa_mult: float = float(a.stats.get("pangkah_mult", 1.0)) * a.role_attack_mult * serbu_a
	var pb_mult: float = float(b.stats.get("pangkah_mult", 1.0)) * b.role_attack_mult * serbu_b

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

	# Gradual, realistic RPM drain per clash so both tops duel across many exhilarating hits!
	var rpm_edge_a: float = clampf(a.rpm / maxf(420.0, b.rpm), 0.74, 1.36)
	var grind_mult: float = 1.0 if same_spin else 1.16
	var dmg_to_b: float = (48.0 + closing * 30.0) * (ma / mb) * pa_mult * rpm_edge_a * grind_mult
	var dmg_to_a: float = (48.0 + closing * 30.0) * (mb / ma) * pb_mult / rpm_edge_a * grind_mult

	var tilt_to_b: float = clampf((0.038 + closing * 0.019 * serbu_a) * (ma / mb), 0.025, 0.21)
	var tilt_to_a: float = clampf((0.038 + closing * 0.019 * serbu_b) * (mb / ma), 0.025, 0.21)

	var hop_b: float = clampf(0.75 + closing * 0.30 * serbu_a, 0.0, 3.2) if (closing > 1.8 or serbu_a > 1.1) else 0.28
	var hop_a: float = clampf(0.75 + closing * 0.30 * serbu_b, 0.0, 3.2) if (closing > 1.8 or serbu_b > 1.1) else 0.28

	b.apply_pangkah_hit(imp_to_b, dmg_to_b, tilt_to_b, hop_b)
	a.apply_pangkah_hit(imp_to_a, dmg_to_a, tilt_to_a, hop_a)

	a.serbu_timer = 0.0
	b.serbu_timer = 0.0
	a.impact_cooldown = 0.14
	b.impact_cooldown = 0.14

	var heavy: bool = (closing > 4.4) or (serbu_a > 1.1) or (serbu_b > 1.1)
	return {
		"hit": true,
		"telak": heavy,
		"airborne_pangkah": false,
		"pos": impact_pos,
		"intensity": clampf((closing + rpm_sum_norm * 2.2) / 8.0, 0.32, 1.25),
		"attacker": a if dmg_to_b >= dmg_to_a else b,
		"victim": b if dmg_to_b >= dmg_to_a else a
	}
