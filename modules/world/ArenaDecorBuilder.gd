class_name ArenaDecorBuilder
extends Node3D

# modules/world/ArenaDecorBuilder.gd — Pembangun Lingkungan 3D Gelanggang Nusantara (Sculta Props + Pelataran + Atmosfer).
# Terpisah dari ArenaWorld agar tata letak prop, warna stage, & animasi lentera/kunang-kunang mudah dimodifikasi Tim World!

var _ground_mat: StandardMaterial3D
var _plaza_mat: StandardMaterial3D
var _hills_mat: StandardMaterial3D
var _fabric_mats: Array[StandardMaterial3D] = []
var _lantern_lights: Array[OmniLight3D] = []
var _lantern_base_energy: float = 0.9
var _motes: Array[Dictionary] = []
var _mote_mat: StandardMaterial3D
var _time_acc: float = 0.0


func build_all() -> void:
	_build_ground_and_plaza()
	_build_bowl_guide_rings()
	_build_distant_hills()
	_build_sculta_props()
	_build_ambient_motes()


func _make_subtle_noise_tex() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = 0.045
	noise.fractal_octaves = 3
	var grad := Gradient.new()
	grad.set_color(0, Color(0.84, 0.84, 0.84, 1.0))
	grad.set_color(1, Color(1.0, 1.0, 1.0, 1.0))
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	tex.seamless = true
	tex.noise = noise
	tex.color_ramp = grad
	return tex


func _build_ground_and_plaza() -> void:
	var noise_tex := _make_subtle_noise_tex()

	# 1. Hamparan Tanah / Air / Pasir Luar Bertekstur
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(128.0, 128.0)
	ground.mesh = pm
	ground.position = Vector3(0.0, -0.46, 0.0)
	_ground_mat = StandardMaterial3D.new()
	_ground_mat.albedo_color = Color(0.24, 0.38, 0.19)
	_ground_mat.albedo_texture = noise_tex
	_ground_mat.uv1_scale = Vector3(16.0, 16.0, 1.0)
	_ground_mat.roughness = 0.92
	ground.material_override = _ground_mat
	add_child(ground)

	# 2. Pelataran Batu / Papan Melingkar Bertingkat di Sekeliling Mangkok
	var plaza := MeshInstance3D.new()
	var pl_m := CylinderMesh.new()
	pl_m.top_radius = 10.6
	pl_m.bottom_radius = 11.1
	pl_m.height = 0.24
	pl_m.radial_segments = 48
	plaza.mesh = pl_m
	plaza.position = Vector3(0.0, -0.34, 0.0)
	_plaza_mat = StandardMaterial3D.new()
	_plaza_mat.albedo_color = Color(0.46, 0.40, 0.33)
	_plaza_mat.albedo_texture = noise_tex
	_plaza_mat.uv1_scale = Vector3(5.0, 5.0, 1.0)
	_plaza_mat.roughness = 0.86
	plaza.material_override = _plaza_mat
	add_child(plaza)

	# Bingkai Batu/Kuningan Luar Pelataran
	var rim_outer := MeshInstance3D.new()
	var rt := TorusMesh.new()
	rt.inner_radius = 10.42
	rt.outer_radius = 10.74
	rt.rings = 48
	rt.ring_segments = 10
	rim_outer.mesh = rt
	rim_outer.position = Vector3(0.0, -0.22, 0.0)
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = Color(0.68, 0.54, 0.28)
	rim_mat.metallic = 0.35
	rim_mat.roughness = 0.55
	rim_outer.material_override = rim_mat
	add_child(rim_outer)

	# 16 Batu Pijakan Radial Nusantara di Pelataran
	var slab_mesh := BoxMesh.new()
	slab_mesh.size = Vector3(1.15, 0.04, 1.75)
	var slab_mat := StandardMaterial3D.new()
	slab_mat.albedo_color = Color(0.36, 0.31, 0.26)
	slab_mat.roughness = 0.88
	for i in range(16):
		var ang: float = (float(i) / 16.0) * TAU
		var slab := MeshInstance3D.new()
		slab.mesh = slab_mesh
		slab.material_override = slab_mat
		slab.position = Vector3(sin(ang) * 8.15, -0.21, cos(ang) * 8.15)
		slab.rotation.y = ang
		add_child(slab)

	# Cincin Dudukan Batu Dekat Tepi Luar Mangkok
	var collar := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = 5.95
	cm.outer_radius = 6.38
	cm.rings = 48
	cm.ring_segments = 10
	collar.mesh = cm
	collar.position = Vector3(0.0, -0.18, 0.0)
	collar.material_override = slab_mat
	add_child(collar)


func _build_bowl_guide_rings() -> void:
	# Cincin halus di permukaan mangkok kerucut agar kedalaman & zona tengah mudah dibaca!
	var center_dot := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.28
	dm.bottom_radius = 0.28
	dm.height = 0.014
	dm.radial_segments = 24
	center_dot.mesh = dm
	center_dot.position = Vector3(0.0, ConeSurface.bowl_y(0.0) + 0.012, 0.0)
	var dot_mat := StandardMaterial3D.new()
	dot_mat.albedo_color = Color(0.96, 0.82, 0.38, 0.42)
	dot_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dot_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	center_dot.material_override = dot_mat
	add_child(center_dot)

	var rings_spec: Array = [
		{"r": 1.15, "w": 0.045, "col": Color(0.96, 0.84, 0.44, 0.34)},
		{"r": 2.65, "w": 0.040, "col": Color(0.98, 0.90, 0.64, 0.22)},
		{"r": 4.25, "w": 0.040, "col": Color(0.96, 0.68, 0.32, 0.20)}
	]
	for spec in rings_spec:
		var rd: Dictionary = spec as Dictionary
		var rad: float = float(rd["r"])
		var rw: float = float(rd["w"])
		var ring_mi := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rad - rw
		tm.outer_radius = rad + rw
		tm.rings = 48
		tm.ring_segments = 6
		ring_mi.mesh = tm
		ring_mi.scale = Vector3(1.0, 0.22, 1.0)
		ring_mi.position = Vector3(0.0, ConeSurface.bowl_y(rad) + 0.018, 0.0)
		var rmat := StandardMaterial3D.new()
		rmat.albedo_color = rd["col"] as Color
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_mi.material_override = rmat
		add_child(ring_mi)


func _build_distant_hills() -> void:
	# Siluet perbukitan tropis lembut melingkar 360 derajat agar horizon tidak kosong!
	_hills_mat = StandardMaterial3D.new()
	_hills_mat.albedo_color = Color(0.20, 0.30, 0.18)
	_hills_mat.roughness = 0.98
	var hill_mesh := SphereMesh.new()
	hill_mesh.radius = 1.0
	hill_mesh.height = 1.2
	hill_mesh.radial_segments = 14
	hill_mesh.rings = 8

	for i in range(14):
		var ang: float = (float(i) / 14.0) * TAU + 0.12
		var dist: float = 42.0 + float(i % 3) * 6.5
		var h_mi := MeshInstance3D.new()
		h_mi.mesh = hill_mesh
		h_mi.material_override = _hills_mat
		var sx: float = 11.0 + float((i * 5) % 7) * 1.4
		var sy: float = 4.2 + float((i * 3) % 5) * 1.15
		h_mi.scale = Vector3(sx, sy, sx * 0.85)
		h_mi.position = Vector3(sin(ang) * dist, -0.65, cos(ang) * dist)
		add_child(h_mi)


func _build_sculta_props() -> void:
	# Gapura Candi Nusantara (sisi utara / belakang)
	var gate: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.CANDI_GLB)
	if gate != null:
		gate.position = Vector3(0.0, -0.24, -11.4)
		gate.scale = Vector3(1.52, 1.52, 1.52)
		add_child(gate)

	# 4 Tiang Pendopo Kayu Jati
	var pillar_coords: Array[Vector3] = [
		Vector3(-9.6, -0.26, -8.2),
		Vector3(9.6, -0.26, -8.2),
		Vector3(-11.4, -0.26, 2.6),
		Vector3(11.4, -0.26, 2.6)
	]
	for p in pillar_coords:
		var pil: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.PILLAR_GLB)
		if pil != null:
			pil.position = p
			pil.scale = Vector3(1.18, 1.18, 1.18)
			add_child(pil)

	# 4 Lentera Pendopo Bercahaya (Sculta .glb + OmniLight3D hangat)
	var lantern_angles: Array[float] = [42.0, 138.0, 222.0, 318.0]
	for deg in lantern_angles:
		var rad: float = deg_to_rad(deg)
		var pos := Vector3(sin(rad) * 7.35, -0.22, cos(rad) * 7.35)
		var lant: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.LENTERA_GLB)
		if lant != null:
			lant.position = pos
			lant.rotation.y = rad + PI
			lant.scale = Vector3(0.92, 0.92, 0.92)
			add_child(lant)
		var light := OmniLight3D.new()
		light.position = pos + Vector3(0.0, 2.35, 0.0)
		light.light_color = Color(1.0, 0.78, 0.40)
		light.light_energy = 0.9
		light.omni_range = 10.5
		light.omni_attenuation = 1.45
		light.shadow_enabled = false
		add_child(light)
		_lantern_lights.append(light)

	# 4 Payung Tedung Adat Nusantara (kain dapat berganti warna sesuai stage!)
	var payung_coords: Array[Vector3] = [
		Vector3(-6.8, -0.22, -6.9),
		Vector3(6.8, -0.22, -6.9),
		Vector3(-8.6, -0.22, 4.8),
		Vector3(8.6, -0.22, 4.8)
	]
	for pc in payung_coords:
		var payung: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.PAYUNG_GLB)
		if payung != null:
			payung.position = pc
			payung.scale = Vector3(1.06, 1.06, 1.06)
			add_child(payung)
			_collect_fabric_materials(payung)

	# 2 Bangku Bambu & Gulungan Tali Gasing (kiri & kanan gelanggang)
	var bench_specs: Array = [
		{"pos": Vector3(-7.9, -0.22, 0.35), "ry": PI * 0.52},
		{"pos": Vector3(7.9, -0.22, 0.35), "ry": -PI * 0.52}
	]
	for bs in bench_specs:
		var bd: Dictionary = bs as Dictionary
		var bench: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.BANGKU_GLB)
		if bench != null:
			bench.position = bd["pos"] as Vector3
			bench.rotation.y = float(bd["ry"])
			bench.scale = Vector3(1.05, 1.05, 1.05)
			add_child(bench)

	# 8 Rumpun Bambu & Batu Taman Tropis (lingkar luar 360 derajat, bebas jalur kamera selatan!)
	var clump_angles: Array[float] = [-156.0, -124.0, -90.0, -56.0, 56.0, 90.0, 124.0, 156.0]
	for idx in range(clump_angles.size()):
		var ang: float = deg_to_rad(clump_angles[idx])
		var dist: float = 13.8 + float(idx % 2) * 2.1
		var clump: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.BAMBU_CLUMP_GLB)
		if clump != null:
			clump.position = Vector3(sin(ang) * dist, -0.44, cos(ang) * dist)
			clump.rotation.y = ang + float(idx) * 0.7
			var sc: float = 1.02 + float(idx % 3) * 0.14
			clump.scale = Vector3(sc, sc, sc)
			add_child(clump)


func _collect_fabric_materials(root: Node) -> void:
	for ch in root.get_children():
		if ch is MeshInstance3D:
			var mi := ch as MeshInstance3D
			var nm: String = String(mi.name).to_lower()
			if nm.contains("kain") and mi.mesh != null and mi.mesh.get_surface_count() > 0:
				var base_mat: Material = mi.get_active_material(0)
				var dup := (base_mat.duplicate() as StandardMaterial3D) if (base_mat is StandardMaterial3D) else StandardMaterial3D.new()
				mi.set_surface_override_material(0, dup)
				_fabric_mats.append(dup)
		_collect_fabric_materials(ch)


func _build_ambient_motes() -> void:
	var sm := SphereMesh.new()
	sm.radius = 0.055
	sm.height = 0.11
	sm.radial_segments = 6
	sm.rings = 4
	_mote_mat = StandardMaterial3D.new()
	_mote_mat.albedo_color = Color(1.0, 0.90, 0.52, 0.72)
	_mote_mat.emission_enabled = true
	_mote_mat.emission = Color(1.0, 0.84, 0.36)
	_mote_mat.emission_energy_multiplier = 1.6
	_mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for i in range(18):
		var mi := MeshInstance3D.new()
		mi.mesh = sm
		mi.material_override = _mote_mat
		var ang: float = (float(i) / 18.0) * TAU
		var rad: float = 6.2 + float(i % 4) * 1.45
		var base_y: float = 0.85 + float(i % 5) * 0.52
		mi.position = Vector3(sin(ang) * rad, base_y, cos(ang) * rad)
		add_child(mi)
		_motes.append({
			"node": mi,
			"ang": ang,
			"rad": rad,
			"base_y": base_y,
			"spd": 0.12 + float(i % 3) * 0.05,
			"phase": float(i) * 0.9
		})


func apply_theme(stage: Dictionary) -> void:
	if _ground_mat != null:
		var gcol: Color = stage.get("ground_color", Color(0.24, 0.38, 0.19))
		_ground_mat.albedo_color = gcol
		if _hills_mat != null:
			_hills_mat.albedo_color = gcol.darkened(0.24)
	if _plaza_mat != null:
		_plaza_mat.albedo_color = stage.get("plaza_color", Color(0.46, 0.40, 0.33))

	var fab_col: Color = stage.get("accent_fabric", Color(0.84, 0.24, 0.15))
	for fm in _fabric_mats:
		fm.albedo_color = fab_col

	_lantern_base_energy = float(stage.get("lantern_energy", 0.9))
	for l in _lantern_lights:
		l.light_energy = _lantern_base_energy

	if _mote_mat != null:
		var warm: Color = stage.get("sun_color", Color(1.0, 0.90, 0.60))
		_mote_mat.albedo_color = Color(warm.r, warm.g, warm.b, 0.62 if _lantern_base_energy < 1.2 else 0.86)
		_mote_mat.emission = warm
		_mote_mat.emission_energy_multiplier = 1.2 + _lantern_base_energy * 0.65


func step_ambient(unscaled_dt: float) -> void:
	_time_acc += unscaled_dt
	for i in range(_lantern_lights.size()):
		var flick: float = 1.0 + 0.08 * sin(_time_acc * 4.2 + float(i) * 1.7) + 0.04 * sin(_time_acc * 9.5 + float(i))
		_lantern_lights[i].light_energy = _lantern_base_energy * flick

	for m in _motes:
		var md: Dictionary = m as Dictionary
		var node: MeshInstance3D = md["node"] as MeshInstance3D
		if node == null:
			continue
		var a: float = float(md["ang"]) + _time_acc * float(md["spd"])
		var r: float = float(md["rad"]) + sin(_time_acc * 0.7 + float(md["phase"])) * 0.35
		var y: float = float(md["base_y"]) + sin(_time_acc * 1.15 + float(md["phase"])) * 0.36
		node.position = Vector3(sin(a) * r, y, cos(a) * r)
