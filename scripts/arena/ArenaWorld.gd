class_name ArenaWorld
extends Node3D

# ArenaWorld.gd — Dunia 3D Gelanggang Nusantara (Sculta .glb) + Pencahayaan Daerah + Kamera Sinematik & Raycast.

enum CamMode {
	LOBBY,
	BENGKEL,
	AIM,
	ACTION,
	URI_ORBIT
}

var world_env: WorldEnvironment
var sky_mat: ProceduralSkyMaterial
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var camera: Camera3D

var arena_node: Node3D
var props_root: Node3D
var actors_root: Node3D
var vfx: ArenaVfx

var cam_mode: CamMode = CamMode.LOBBY
var _cam_pos: Vector3 = Vector3(0.0, 2.2, 4.4)
var _cam_target: Vector3 = Vector3(0.0, 0.55, 0.0)
var _desired_pos: Vector3 = Vector3(0.0, 2.2, 4.4)
var _desired_target: Vector3 = Vector3(0.0, 0.55, 0.0)
var _shake_trauma: float = 0.0
var _orbit_angle: float = 0.0
var _action_focus: Vector3 = Vector3.ZERO
var _action_spread: float = 3.2


func _ready() -> void:
	_setup_lighting_and_sky()
	_setup_camera()
	_build_environment_props()

	actors_root = Node3D.new()
	actors_root.name = "Actors"
	add_child(actors_root)

	vfx = ArenaVfx.new()
	vfx.name = "ArenaVfx"
	add_child(vfx)

	apply_stage_theme(GasingCatalog.get_stage(0))


func _setup_lighting_and_sky() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.28, 0.52, 0.76)
	sky_mat.sky_horizon_color = Color(0.92, 0.78, 0.54)
	sky_mat.ground_bottom_color = Color(0.18, 0.14, 0.10)
	sky_mat.ground_horizon_color = Color(0.46, 0.36, 0.24)
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.15
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	sun_light.light_color = Color(1.0, 0.92, 0.78)
	sun_light.light_energy = 1.38
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.04
	add_child(sun_light)

	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-28.0, -142.0, 0.0)
	fill_light.light_color = Color(0.66, 0.78, 0.96)
	fill_light.light_energy = 0.42
	fill_light.shadow_enabled = false
	add_child(fill_light)


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 44.0
	camera.near = 0.1
	camera.far = 120.0
	camera.position = _cam_pos
	add_child(camera)
	camera.current = true
	camera.look_at(_cam_target, Vector3.UP)


func _build_environment_props() -> void:
	props_root = Node3D.new()
	props_root.name = "Props"
	add_child(props_root)

	# Outer broad earth ground skirt so horizon looks seamless
	var ground_skirt := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(90.0, 90.0)
	ground_skirt.mesh = pm
	ground_skirt.position = Vector3(0.0, -0.44, 0.0)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.24, 0.32, 0.18)
	gm.roughness = 0.96
	ground_skirt.material_override = gm
	props_root.add_child(ground_skirt)

	# Main Sculta Clay Gelanggang Arena
	arena_node = GasingCatalog.load_glb_scene(GasingCatalog.ARENA_GLB)
	if arena_node != null:
		props_root.add_child(arena_node)
	else:
		var fb := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 5.6
		cm.bottom_radius = 5.6
		cm.height = 0.3
		fb.mesh = cm
		fb.position = Vector3(0.0, -0.15, 0.0)
		props_root.add_child(fb)

	# Iconic Majapahit / Nusantara Candi Bentar split gate behind arena
	var gate: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.CANDI_GLB)
	if gate != null:
		gate.position = Vector3(0.0, -0.25, -10.8)
		gate.scale = Vector3(1.45, 1.45, 1.45)
		props_root.add_child(gate)

	# 4 Javanese Pendopo Soko Guru teak pillars framing the courtyard
	var pillar_coords: Array[Vector3] = [
		Vector3(-9.2, -0.35, -7.8),
		Vector3(9.2, -0.35, -7.8),
		Vector3(-10.6, -0.35, 1.8),
		Vector3(10.6, -0.35, 1.8)
	]
	for p in pillar_coords:
		var pil: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.PILLAR_GLB)
		if pil != null:
			pil.position = p
			pil.scale = Vector3(1.15, 1.15, 1.15)
			props_root.add_child(pil)


func apply_stage_theme(stage: Dictionary) -> void:
	if sky_mat != null:
		sky_mat.sky_top_color = stage.get("sky_top", Color(0.28, 0.52, 0.76))
		sky_mat.sky_horizon_color = stage.get("sky_horizon", Color(0.92, 0.78, 0.54))
	if sun_light != null:
		sun_light.light_color = stage.get("sun_color", Color(1.0, 0.92, 0.78))
		sun_light.light_energy = float(stage.get("sun_energy", 1.35))

	# Subtle tint on the clay arena floor matching regional soil
	if arena_node != null:
		var clay_col: Color = stage.get("clay_tint", Color(0.68, 0.50, 0.33))
		for ch in arena_node.get_children():
			if ch is MeshInstance3D and String(ch.name).to_lower().contains("tanah"):
				var mi := ch as MeshInstance3D
				if mi.mesh != null and mi.mesh.get_surface_count() > 0:
					var mat: Material = mi.get_active_material(0)
					if mat is StandardMaterial3D:
						var dup := mat.duplicate() as StandardMaterial3D
						dup.albedo_color = clay_col
						mi.set_surface_override_material(0, dup)


func set_cam_mode(mode: CamMode, focus: Vector3 = Vector3.ZERO, spread: float = 3.2) -> void:
	cam_mode = mode
	_action_focus = focus
	_action_spread = clampf(spread, 0.8, 8.5)
	if mode == CamMode.URI_ORBIT:
		_orbit_angle = 0.0


func add_shake(amount: float) -> void:
	_shake_trauma = minf(1.0, _shake_trauma + amount)


func screen_to_arena_xz(screen_pos: Vector2) -> Dictionary:
	if camera == null:
		return {"hit": false, "xz": Vector2.ZERO}
	var origin: Vector3 = camera.project_ray_origin(screen_pos)
	var dir: Vector3 = camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.001:
		return {"hit": false, "xz": Vector2.ZERO}
	# Iterative ray intersection against concave cone surface y = bowl_y(r)
	var target_y: float = 0.25
	var p: Vector3 = Vector3.ZERO
	for _it in range(4):
		var t: float = (target_y - origin.y) / dir.y
		if t <= 0.0:
			return {"hit": false, "xz": Vector2.ZERO}
		p = origin + dir * t
		target_y = GasingBody.bowl_y(Vector2(p.x, p.z).length())
	return {"hit": true, "xz": Vector2(p.x, p.z)}


func _process(delta: float) -> void:
	var unscaled_dt: float = delta / maxf(0.05, Engine.time_scale)
	match cam_mode:
		CamMode.LOBBY:
			_orbit_angle += unscaled_dt * 0.24
			_desired_pos = Vector3(sin(_orbit_angle) * 3.05, 1.82, cos(_orbit_angle) * 3.05)
			_desired_target = Vector3(0.0, 0.56, 0.0)
		CamMode.BENGKEL:
			_desired_pos = Vector3(0.76, 1.50, 2.85)
			_desired_target = Vector3(0.76, 0.52, 0.0)
		CamMode.AIM:
			_desired_pos = Vector3(0.0, 8.2, 9.6)
			_desired_target = Vector3(0.0, 0.35, -0.35)
		CamMode.ACTION:
			# Dynamic zoom: closes in tightly when both tops clash / wobble near center, pulls back when bouncing to rim!
			var fx: float = clampf(_action_focus.x * 0.36, -1.7, 1.7)
			var fz: float = clampf(_action_focus.z * 0.36, -1.7, 1.7)
			var zoom_t: float = clampf((_action_spread - 1.2) / 5.4, 0.0, 1.0)
			var cam_y: float = lerpf(5.15, 7.25, zoom_t)
			var cam_z: float = lerpf(6.10, 8.40, zoom_t)
			_desired_pos = Vector3(fx, cam_y, cam_z + fz * 0.42)
			_desired_target = Vector3(fx * 0.62, 0.42, fz * 0.62)
		CamMode.URI_ORBIT:
			_orbit_angle += unscaled_dt * 0.36
			var r: float = 6.4
			_desired_pos = Vector3(_action_focus.x + sin(_orbit_angle) * r, 4.9, _action_focus.z + cos(_orbit_angle) * r)
			_desired_target = Vector3(_action_focus.x, 0.50, _action_focus.z)

	var k: float = clampf(unscaled_dt * 5.2, 0.0, 1.0)
	_cam_pos = _cam_pos.lerp(_desired_pos, k)
	_cam_target = _cam_target.lerp(_desired_target, k)

	var shake_off := Vector3.ZERO
	if _shake_trauma > 0.0:
		_shake_trauma = maxf(0.0, _shake_trauma - unscaled_dt * 2.6)
		var mag: float = _shake_trauma * _shake_trauma * 0.42
		shake_off = Vector3(randf_range(-mag, mag), randf_range(-mag, mag), randf_range(-mag, mag) * 0.5)

	if camera != null:
		camera.position = _cam_pos + shake_off
		camera.look_at(_cam_target, Vector3.UP)
