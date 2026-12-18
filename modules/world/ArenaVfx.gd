class_name ArenaVfx
extends Node3D

# modules/world/ArenaVfx.gd — Efek visual 3D ringan GL Compatibility:
# Percikan api, serpihan kayu dinding, debu tanah liat, shockwave skill Serang/Bertahan/Parry/Jurus, tali lecut & parabola bidikan.

var _particles: Array[Dictionary] = []
var _rings: Array[Dictionary] = []
var _whip_timer: float = 0.0

var _aim_root: Node3D
var _aim_ring: MeshInstance3D
var _aim_dot: MeshInstance3D
var _arc_dots: Array[MeshInstance3D] = []
var _whip_mesh: MeshInstance3D

var _sphere_mesh: SphereMesh
var _spark_mesh: BoxMesh
var _ring_mesh: TorusMesh


func _ready() -> void:
	_sphere_mesh = SphereMesh.new()
	_sphere_mesh.radius = 0.11
	_sphere_mesh.height = 0.22
	_sphere_mesh.radial_segments = 8
	_sphere_mesh.rings = 6

	_spark_mesh = BoxMesh.new()
	_spark_mesh.size = Vector3(0.045, 0.045, 0.22)

	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.86
	_ring_mesh.outer_radius = 1.00
	_ring_mesh.rings = 32
	_ring_mesh.ring_segments = 8

	_build_aim_visuals()
	_build_whip_visual()


func _build_aim_visuals() -> void:
	_aim_root = Node3D.new()
	_aim_root.visible = false
	add_child(_aim_root)

	_aim_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.46
	tm.outer_radius = 0.56
	tm.rings = 32
	tm.ring_segments = 8
	_aim_ring.mesh = tm
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(1.0, 0.86, 0.28, 0.92)
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.80, 0.22)
	rm.emission_energy_multiplier = 1.4
	rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aim_ring.material_override = rm
	_aim_root.add_child(_aim_ring)

	_aim_dot = MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.14
	dm.bottom_radius = 0.14
	dm.height = 0.025
	dm.radial_segments = 16
	_aim_dot.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(1.0, 0.96, 0.72, 0.95)
	dmat.emission_enabled = true
	dmat.emission = Color(1.0, 0.92, 0.55)
	dmat.emission_energy_multiplier = 1.6
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_aim_dot.material_override = dmat
	_aim_root.add_child(_aim_dot)

	var bead_m := SphereMesh.new()
	bead_m.radius = 0.075
	bead_m.height = 0.15
	bead_m.radial_segments = 8
	bead_m.rings = 6
	var bead_mat := StandardMaterial3D.new()
	bead_mat.albedo_color = Color(1.0, 0.90, 0.46, 0.85)
	bead_mat.emission_enabled = true
	bead_mat.emission = Color(1.0, 0.82, 0.30)
	bead_mat.emission_energy_multiplier = 1.2
	bead_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bead_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(14):
		var b := MeshInstance3D.new()
		b.mesh = bead_m
		b.material_override = bead_mat
		_aim_root.add_child(b)
		_arc_dots.append(b)


func _build_whip_visual() -> void:
	_whip_mesh = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.055, 0.055, 1.0)
	_whip_mesh.mesh = bm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.98, 0.88, 0.55, 0.92)
	wm.emission_enabled = true
	wm.emission = Color(1.0, 0.84, 0.42)
	wm.emission_energy_multiplier = 1.6
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_whip_mesh.material_override = wm
	_whip_mesh.visible = false
	add_child(_whip_mesh)


func set_aim_visible(vis: bool) -> void:
	if _aim_root != null:
		_aim_root.visible = vis


func update_aim(start_pos: Vector3, target_xz: Vector2, is_pangkah: bool, curve_bias: float, locked_on_target: bool) -> void:
	if _aim_root == null or not _aim_root.visible:
		return
	var land_y: float = ConeSurface.bowl_y(target_xz.length())
	var end_pos := Vector3(target_xz.x, land_y + 0.04, target_xz.y)
	_aim_ring.position = end_pos
	_aim_dot.position = end_pos
	var pulse: float = 1.0 + sin(Time.get_ticks_msec() * 0.011) * (0.12 if locked_on_target else 0.06)
	_aim_ring.scale = Vector3(pulse, 1.0, pulse)

	var col: Color = Color(1.0, 0.30, 0.18, 0.95) if locked_on_target else (Color(1.0, 0.82, 0.24, 0.92) if is_pangkah else Color(0.28, 0.92, 0.62, 0.92))
	var rm := _aim_ring.material_override as StandardMaterial3D
	if rm != null:
		rm.albedo_color = col
		rm.emission = col

	var arc_h: float = 2.60 if is_pangkah else 2.25
	var flat := Vector2(end_pos.x - start_pos.x, end_pos.z - start_pos.z)
	var dir_n: Vector2 = flat.normalized() if flat.length() > 0.05 else Vector2(0.0, -1.0)
	var perp := Vector2(-dir_n.y, dir_n.x) * (curve_bias * 1.40)

	var count: int = _arc_dots.size()
	for i in range(count):
		var t: float = float(i + 1) / float(count + 1)
		var lp: Vector3 = start_pos.lerp(end_pos, t)
		var ay: float = 4.0 * arc_h * t * (1.0 - t)
		var cw: float = sin(t * PI)
		var bx: float = lp.x + perp.x * cw
		var bz: float = lp.z + perp.y * cw
		var fy: float = ConeSurface.bowl_y(Vector2(bx, bz).length())
		_arc_dots[i].position = Vector3(bx, maxf(fy + 0.08, lp.y + ay), bz)
		var sc: float = lerpf(0.65, 1.15, sin(t * PI))
		_arc_dots[i].scale = Vector3(sc, sc, sc)


func play_whip_snap(start_pos: Vector3, target_xz: Vector2) -> void:
	if _whip_mesh == null:
		return
	var end_p := Vector3(target_xz.x, 0.65, target_xz.y)
	var mid: Vector3 = start_pos.lerp(end_p, 0.45)
	var dist: float = start_pos.distance_to(end_p) * 0.85
	_whip_mesh.position = mid
	_whip_mesh.scale = Vector3(1.0, 1.0, maxf(0.5, dist))
	if start_pos.distance_squared_to(end_p) > 0.01:
		_whip_mesh.look_at(end_p, Vector3.UP)
	_whip_mesh.visible = true
	_whip_timer = 0.16


func spawn_dust(pos: Vector3, count: int = 10, scale_mult: float = 1.0) -> void:
	for i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = _sphere_mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.76, 0.58, 0.40, 0.72)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.95
		mi.material_override = m
		mi.position = pos + Vector3(randf_range(-0.22, 0.22), 0.08, randf_range(-0.22, 0.22))
		var sc: float = randf_range(0.6, 1.25) * scale_mult
		mi.scale = Vector3(sc, sc, sc)
		add_child(mi)
		var ang: float = randf() * TAU
		var spd: float = randf_range(1.1, 3.2) * scale_mult
		_particles.append({
			"node": mi,
			"mat": m,
			"vel": Vector3(cos(ang) * spd, randf_range(0.8, 2.2) * scale_mult, sin(ang) * spd),
			"gravity": -3.2,
			"grow": 1.6,
			"life": 0.0,
			"max_life": randf_range(0.32, 0.58),
			"orient_vel": false
		})


func spawn_sparks(pos: Vector3, count: int = 16, is_telak: bool = false, custom_col: Color = Color(-1, -1, -1)) -> void:
	var n: int = count * (2 if is_telak else 1)
	for i in range(n):
		var mi := MeshInstance3D.new()
		mi.mesh = _spark_mesh
		var m := StandardMaterial3D.new()
		var col: Color
		if custom_col.r >= 0.0:
			col = custom_col if (i % 2 == 0) else custom_col.lightened(0.35)
		else:
			col = Color(1.0, 0.92, 0.46) if (i % 2 == 0) else Color(1.0, 0.58, 0.18)
		m.albedo_color = col
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 2.4 if is_telak else 1.7
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = m
		mi.position = pos
		var sc: float = randf_range(0.8, 1.45) if is_telak else randf_range(0.55, 1.0)
		mi.scale = Vector3(sc, sc, sc)
		add_child(mi)
		var ang: float = randf() * TAU
		var spd: float = randf_range(3.5, 9.2) if is_telak else randf_range(2.2, 5.5)
		_particles.append({
			"node": mi,
			"mat": m,
			"vel": Vector3(cos(ang) * spd, randf_range(2.2, 6.2), sin(ang) * spd),
			"gravity": -14.0,
			"grow": -0.4,
			"life": 0.0,
			"max_life": randf_range(0.24, 0.46),
			"orient_vel": true
		})


func spawn_parry_burst(pos: Vector3) -> void:
	spawn_shockwave(pos, Color(0.28, 0.94, 1.0), 3.1)
	spawn_shockwave(pos, Color(1.0, 0.88, 0.30), 2.1)
	spawn_sparks(pos, 18, true, Color(0.32, 0.94, 1.0))


func spawn_jurus_burst(pos: Vector3) -> void:
	spawn_shockwave(pos, Color(0.92, 0.36, 1.0), 3.2)
	spawn_shockwave(pos, Color(1.0, 0.78, 0.20), 2.2)
	spawn_sparks(pos, 16, true, Color(1.0, 0.68, 0.24))


func spawn_wood_chips(pos: Vector3, count: int = 8) -> void:
	for i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = _spark_mesh
		var m := StandardMaterial3D.new()
		var col := Color(0.68, 0.44, 0.22) if (i % 2 == 0) else Color(0.86, 0.66, 0.38)
		m.albedo_color = col
		m.roughness = 0.85
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mi.material_override = m
		mi.position = pos
		var sc: float = randf_range(0.55, 1.05)
		mi.scale = Vector3(sc, sc, sc * 0.8)
		add_child(mi)
		var ang: float = randf() * TAU
		var spd: float = randf_range(1.8, 4.8)
		_particles.append({
			"node": mi,
			"mat": m,
			"vel": Vector3(cos(ang) * spd, randf_range(1.6, 4.2), sin(ang) * spd),
			"gravity": -13.5,
			"grow": -0.2,
			"life": 0.0,
			"max_life": randf_range(0.24, 0.42),
			"orient_vel": true
		})


func spawn_shockwave(pos: Vector3, col: Color, max_radius: float = 2.2) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _ring_mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(col.r, col.g, col.b, 0.88)
	m.emission_enabled = true
	m.emission = col
	m.emission_energy_multiplier = 1.8
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = m
	mi.position = Vector3(pos.x, ConeSurface.bowl_y(Vector2(pos.x, pos.z).length()) + 0.07, pos.z)
	mi.scale = Vector3(0.25, 0.25, 0.25)
	add_child(mi)
	_rings.append({
		"node": mi,
		"mat": m,
		"life": 0.0,
		"max_life": 0.36,
		"max_radius": max_radius
	})


func _process(delta: float) -> void:
	if _whip_timer > 0.0:
		_whip_timer -= delta
		if _whip_timer <= 0.0 and _whip_mesh != null:
			_whip_mesh.visible = false

	var i: int = _particles.size() - 1
	while i >= 0:
		var p: Dictionary = _particles[i]
		p["life"] = float(p["life"]) + delta
		var t: float = float(p["life"]) / float(p["max_life"])
		var node: MeshInstance3D = p["node"] as MeshInstance3D
		if t >= 1.0 or node == null:
			if node != null:
				node.queue_free()
			_particles.remove_at(i)
		else:
			var v: Vector3 = p["vel"] as Vector3
			v.y += float(p["gravity"]) * delta
			p["vel"] = v
			node.position += v * delta
			var floor_y: float = ConeSurface.bowl_y(Vector2(node.position.x, node.position.z).length()) + 0.04
			if node.position.y < floor_y:
				node.position.y = floor_y
				v.y = absf(v.y) * 0.28
				p["vel"] = v
			if bool(p["orient_vel"]) and v.length_squared() > 0.04:
				node.look_at(node.position + v, Vector3.UP)
			var g: float = float(p["grow"])
			if absf(g) > 0.01:
				var ns: float = maxf(0.05, node.scale.x + g * delta)
				node.scale = Vector3(ns, ns, ns)
			var m: StandardMaterial3D = p["mat"] as StandardMaterial3D
			if m != null:
				m.albedo_color.a = (1.0 - t) * 0.85
		i -= 1

	var r_i: int = _rings.size() - 1
	while r_i >= 0:
		var r: Dictionary = _rings[r_i]
		r["life"] = float(r["life"]) + delta
		var rt: float = float(r["life"]) / float(r["max_life"])
		var rnode: MeshInstance3D = r["node"] as MeshInstance3D
		if rt >= 1.0 or rnode == null:
			if rnode != null:
				rnode.queue_free()
			_rings.remove_at(r_i)
		else:
			var ease_out: float = 1.0 - pow(1.0 - rt, 3.0)
			var rad: float = lerpf(0.28, float(r["max_radius"]), ease_out)
			rnode.scale = Vector3(rad, 0.25, rad)
			var rm: StandardMaterial3D = r["mat"] as StandardMaterial3D
			if rm != null:
				rm.albedo_color.a = (1.0 - rt) * 0.85
		r_i -= 1
