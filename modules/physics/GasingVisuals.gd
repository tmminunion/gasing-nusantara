class_name GasingVisuals
extends Node3D

# modules/physics/GasingVisuals.gd — Modul Visual 3D Gasing Nusantara (Model Sculta .glb + Halo + Aura + Perisai + Telegraph).
# Terpisah dari fisika giroskopik (`GasingBody.gd`) agar Tim 3D/VFX dapat memperkaya shader/aura/tali 3D tanpa menyentuh fisika!

var tilt_pivot: Node3D
var spin_pivot: Node3D
var model_root: Node3D
var base_ring: MeshInstance3D
var spin_aura: MeshInstance3D
var guard_dome: MeshInstance3D
var telegraph_ring: MeshInstance3D

var _is_player: bool = true
var _accent: Color = Color(0.95, 0.78, 0.32)


func build(is_player: bool, stats: Dictionary) -> void:
	_is_player = is_player
	_accent = stats.get("accent", Color(0.95, 0.78, 0.32))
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
	_build_base_ring(r)
	_build_spin_aura(r)
	_build_guard_dome(r)
	_build_telegraph_ring(r)


func _build_base_ring(r: float) -> void:
	base_ring = MeshInstance3D.new()
	var torus_m := TorusMesh.new()
	torus_m.inner_radius = r * 0.90
	torus_m.outer_radius = r * 1.08
	torus_m.rings = 28
	torus_m.ring_segments = 8
	base_ring.mesh = torus_m
	base_ring.position = Vector3(0.0, 0.03, 0.0)
	var ring_mat := StandardMaterial3D.new()
	var ring_col := Color(0.20, 0.92, 0.62, 0.78) if _is_player else Color(0.98, 0.30, 0.22, 0.78)
	ring_mat.albedo_color = ring_col
	ring_mat.emission_enabled = true
	ring_mat.emission = ring_col
	ring_mat.emission_energy_multiplier = 1.05
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	base_ring.material_override = ring_mat
	add_child(base_ring)


func _build_spin_aura(r: float) -> void:
	spin_aura = MeshInstance3D.new()
	var cyl_m := CylinderMesh.new()
	cyl_m.top_radius = r * 1.32
	cyl_m.bottom_radius = r * 1.20
	cyl_m.height = 0.04
	cyl_m.radial_segments = 28
	spin_aura.mesh = cyl_m
	spin_aura.position = Vector3(0.0, 0.58, 0.0)
	var aura_mat := StandardMaterial3D.new()
	aura_mat.albedo_color = Color(_accent.r, _accent.g, _accent.b, 0.24)
	aura_mat.emission_enabled = true
	aura_mat.emission = _accent
	aura_mat.emission_energy_multiplier = 0.9
	aura_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	spin_aura.material_override = aura_mat
	spin_aura.visible = false
	tilt_pivot.add_child(spin_aura)


func _build_guard_dome(r: float) -> void:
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


func _build_telegraph_ring(r: float) -> void:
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


func rotate_idle(dt: float) -> void:
	if spin_pivot != null:
		spin_pivot.rotate_y(dt * 2.4)


func hide_all_overlays() -> void:
	if base_ring != null:
		base_ring.visible = false
	if spin_aura != null:
		spin_aura.visible = false
	if guard_dome != null:
		guard_dome.visible = false
	if telegraph_ring != null:
		telegraph_ring.visible = false


func sync_from_body(body: GasingBody, dt: float) -> void:
	if spin_pivot != null:
		var boost: float = 1.35 if (body.attack_timer > 0.0 or body.jurus_timer > 0.0) else 1.0
		var visual_rad_s: float = clampf((body.rpm / 60.0) * TAU * 0.34 * boost, 0.0, 96.0)
		spin_pivot.rotate_y(visual_rad_s * dt * body.spin_dir)

	if tilt_pivot != null:
		var pos_xz := Vector2(body.position.x, body.position.z)
		var slope_lean_x: float = 0.0
		var slope_lean_z: float = 0.0
		if body.state == GasingBody.State.SPINNING and pos_xz.length() > 0.15:
			var n2: Vector2 = pos_xz.normalized()
			var sl: float = ConeSurface.bowl_slope(pos_xz.length()) * 0.38
			slope_lean_x = -n2.y * sl
			slope_lean_z = n2.x * sl
		var tx: float = sin(body.precession_phase) * body.tilt_angle + slope_lean_x
		var tz: float = cos(body.precession_phase) * body.tilt_angle + slope_lean_z
		tilt_pivot.rotation = Vector3(tx, 0.0, tz)

	_sync_base_ring(body)
	_sync_spin_aura(body)
	_sync_guard_dome(body)
	_sync_telegraph(body)


func _sync_base_ring(body: GasingBody) -> void:
	if base_ring == null:
		return
	base_ring.visible = (body.state == GasingBody.State.SPINNING or body.state == GasingBody.State.AIRBORNE)
	var fy: float = ConeSurface.bowl_y(Vector2(body.position.x, body.position.z).length())
	base_ring.position.y = (fy - body.position.y) + 0.03
	if body.state == GasingBody.State.SPINNING:
		var rm := base_ring.material_override as StandardMaterial3D
		if rm != null:
			var normal_col := Color(0.20, 0.92, 0.62, 0.78) if _is_player else Color(0.98, 0.30, 0.22, 0.78)
			if body.is_wobbling_hard():
				var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.022)
				rm.albedo_color = normal_col.lerp(Color(1.0, 0.82, 0.18, 0.92), pulse * 0.75)
				rm.emission = rm.albedo_color
			else:
				rm.albedo_color = normal_col
				rm.emission = normal_col


func _sync_spin_aura(body: GasingBody) -> void:
	if spin_aura == null:
		return
	var show_aura: bool = (body.state == GasingBody.State.SPINNING and (body.rpm > 2050.0 or body.attack_timer > 0.0 or body.jurus_timer > 0.0))
	spin_aura.visible = show_aura
	if not show_aura:
		return
	var sm := spin_aura.material_override as StandardMaterial3D
	if sm == null:
		return
	if body.jurus_timer > 0.0:
		sm.albedo_color = Color(0.96, 0.42, 1.0, 0.64)
		sm.emission = Color(1.0, 0.68, 0.18)
		sm.emission_energy_multiplier = 2.6
		var sc: float = 1.24 + 0.12 * sin(Time.get_ticks_msec() * 0.03)
		spin_aura.scale = Vector3(sc, 1.4, sc)
	elif body.attack_timer > 0.0:
		sm.albedo_color = Color(1.0, 0.82, 0.18, 0.58) if body.attack_is_crit else Color(1.0, 0.54, 0.14, 0.50)
		sm.emission = Color(1.0, 0.86, 0.24) if body.attack_is_crit else Color(1.0, 0.52, 0.12)
		sm.emission_energy_multiplier = 2.4 if body.attack_is_crit else 1.8
		spin_aura.scale = Vector3(1.16 if body.attack_is_crit else 1.08, 1.1, 1.16 if body.attack_is_crit else 1.08)
	else:
		var a: float = clampf((body.rpm - 2050.0) / 1400.0, 0.0, 1.0) * 0.24
		sm.albedo_color = Color(_accent.r, _accent.g, _accent.b, a)
		sm.emission = _accent
		sm.emission_energy_multiplier = 0.85
		spin_aura.scale = Vector3.ONE


func _sync_guard_dome(body: GasingBody) -> void:
	if guard_dome == null:
		return
	guard_dome.visible = (body.state == GasingBody.State.SPINNING and body.guard_timer > 0.0)
	if not guard_dome.visible:
		return
	var gm := guard_dome.material_override as StandardMaterial3D
	if gm == null:
		return
	if body.parry_window > 0.0:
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


func _sync_telegraph(body: GasingBody) -> void:
	if telegraph_ring == null:
		return
	telegraph_ring.visible = (body.state == GasingBody.State.SPINNING and body.telegraph_timer > 0.0)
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
