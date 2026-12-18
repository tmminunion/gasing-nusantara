extends Node

# modules/catalog/GasingCatalog.gd — Autoload Katalog Data Eksternal (data/*.json) & Loader Aset Sculta .glb!
# Dirancang modular: desainer / kontributor cukup mengedit data/gasings.json, data/parts.json, atau data/stages.json
# tanpa perlu mengubah kode gameplay utama.

const ARENA_GLB := "res://assets/models/arena_gelanggang.glb"
const CANDI_GLB := "res://assets/models/prop_candi_gate.glb"
const PILLAR_GLB := "res://assets/models/prop_pendopo_pillar.glb"
const BAMBU_TARGET_GLB := "res://assets/models/prop_target_bambu.glb"
const LENTERA_GLB := "res://assets/models/prop_lentera_pendopo.glb"
const PAYUNG_GLB := "res://assets/models/prop_payung_tedung.glb"
const BANGKU_GLB := "res://assets/models/prop_bangku_tali.glb"
const BAMBU_CLUMP_GLB := "res://assets/models/prop_rumpun_bambu.glb"

const GASINGS_JSON := "res://data/gasings.json"
const PARTS_JSON := "res://data/parts.json"
const STAGES_JSON := "res://data/stages.json"

var GASINGS: Array = []
var PAKUS: Array = []
var TALIS: Array = []
var STAGES: Array = []

var _scene_cache: Dictionary = {}


func _ready() -> void:
	reload_all()


func reload_all() -> void:
	GASINGS = _load_gasings()
	var parts_dict: Dictionary = _load_parts()
	PAKUS = parts_dict.get("pakus", []) as Array
	TALIS = parts_dict.get("talis", []) as Array
	STAGES = _load_stages()


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var txt: String = FileAccess.get_file_as_string(path)
	if txt.strip_edges() == "":
		return null
	var parsed: Variant = JSON.parse_string(txt)
	return parsed


func _rgb_to_color(raw: Variant, fallback: Color) -> Color:
	if raw is Color:
		return raw as Color
	if raw is Array:
		var arr: Array = raw as Array
		if arr.size() >= 3:
			return Color(float(arr[0]), float(arr[1]), float(arr[2]), float(arr[3]) if arr.size() >= 4 else 1.0)
	return fallback


func _load_gasings() -> Array:
	var raw: Variant = _read_json(GASINGS_JSON)
	var out: Array = []
	if raw is Array and (raw as Array).size() > 0:
		for item in (raw as Array):
			if item is Dictionary:
				var d: Dictionary = (item as Dictionary).duplicate(true)
				d["accent"] = _rgb_to_color(d.get("accent"), Color(0.92, 0.68, 0.24))
				out.append(d)
	if out.size() > 0:
		return out
	# Safe built-in fallback if JSON missing
	return [{
		"id": "panggal",
		"name": "Gasing Panggal",
		"region": "Jawa & Sunda",
		"style": "Seimbang (All-Rounder)",
		"desc": "Gasing klasik kayu nangka bersabuk jati.",
		"jurus_name": "PANGKAH KILAT",
		"jurus_style": "balanced",
		"glb": "res://assets/models/gasing_panggal.glb",
		"price": 0,
		"mass": 1.06,
		"radius": 0.465,
		"inertia": 1.12,
		"max_rpm": 3220.0,
		"pangkah": 82,
		"uri": 84,
		"stability": 84,
		"accent": Color(0.92, 0.68, 0.24)
	}]


func _load_parts() -> Dictionary:
	var raw: Variant = _read_json(PARTS_JSON)
	if raw is Dictionary:
		var d: Dictionary = raw as Dictionary
		var p: Array = d.get("pakus", []) as Array
		var t: Array = d.get("talis", []) as Array
		if p.size() > 0 and t.size() > 0:
			return {"pakus": p, "talis": t}
	return {
		"pakus": [{
			"id": "besi_tumpul",
			"name": "Paku Besi Tumpul",
			"desc": "Stabil saat mendarat & Tangkis Sempurna lebih ramah.",
			"price": 0,
			"friction_mult": 1.0,
			"pangkah_mult": 1.04,
			"stability_mult": 1.08,
			"drift_damp": 1.06,
			"parry_bonus": 0.05
		}],
		"talis": [{
			"id": "rami_klasik",
			"name": "Tali Rami Klasik",
			"desc": "Tali lilitan tradisional zona emas lebar.",
			"price": 0,
			"rpm_mult": 1.0,
			"sweet_spot_width": 0.16,
			"accuracy_mult": 1.0,
			"jurus_rate_mult": 1.0
		}]
	}


func _load_stages() -> Array:
	var raw: Variant = _read_json(STAGES_JSON)
	var out: Array = []
	if raw is Array and (raw as Array).size() > 0:
		for item in (raw as Array):
			if item is Dictionary:
				var d: Dictionary = (item as Dictionary).duplicate(true)
				d["sky_top"] = _rgb_to_color(d.get("sky_top"), Color(0.32, 0.56, 0.78))
				d["sky_horizon"] = _rgb_to_color(d.get("sky_horizon"), Color(0.92, 0.78, 0.54))
				d["sun_color"] = _rgb_to_color(d.get("sun_color"), Color(1.0, 0.92, 0.78))
				d["clay_tint"] = _rgb_to_color(d.get("clay_tint"), Color(0.70, 0.51, 0.34))
				d["ground_color"] = _rgb_to_color(d.get("ground_color"), Color(0.24, 0.36, 0.19))
				d["plaza_color"] = _rgb_to_color(d.get("plaza_color"), Color(0.46, 0.40, 0.33))
				d["accent_fabric"] = _rgb_to_color(d.get("accent_fabric"), Color(0.84, 0.24, 0.15))
				d["fog_color"] = _rgb_to_color(d.get("fog_color"), Color(0.88, 0.80, 0.66))
				out.append(d)
	if out.size() > 0:
		return out
	return [{
		"id": "kampung_jawa",
		"index": 0,
		"name": "Halaman Pendopo Jawa",
		"region": "Jawa Tengah",
		"opponent": "Kang Bagas",
		"opponent_title": "Jawara Kampung",
		"ai_gasing": "panggal",
		"ai_paku": "besi_tumpul",
		"ai_tali": "rami_klasik",
		"ai_skill": 0.42,
		"reward": 95,
		"sky_top": Color(0.32, 0.56, 0.78),
		"sky_horizon": Color(0.92, 0.78, 0.54),
		"sun_color": Color(1.0, 0.92, 0.78),
		"sun_energy": 1.35,
		"clay_tint": Color(0.70, 0.51, 0.34)
	}]


func get_gasing(gasing_id: String) -> Dictionary:
	for item in GASINGS:
		var d: Dictionary = item as Dictionary
		if String(d["id"]) == gasing_id:
			return d
	return GASINGS[0] as Dictionary


func get_paku(paku_id: String) -> Dictionary:
	for item in PAKUS:
		var d: Dictionary = item as Dictionary
		if String(d["id"]) == paku_id:
			return d
	return PAKUS[0] as Dictionary


func get_tali(tali_id: String) -> Dictionary:
	for item in TALIS:
		var d: Dictionary = item as Dictionary
		if String(d["id"]) == tali_id:
			return d
	return TALIS[0] as Dictionary


func get_stage(stage_idx: int) -> Dictionary:
	var clamped: int = clampi(stage_idx, 0, STAGES.size() - 1)
	return STAGES[clamped] as Dictionary


func compute_stats(gasing_id: String, paku_id: String, tali_id: String) -> Dictionary:
	var g: Dictionary = get_gasing(gasing_id)
	var p: Dictionary = get_paku(paku_id)
	var t: Dictionary = get_tali(tali_id)
	return {
		"gasing_id": String(g["id"]),
		"name": String(g["name"]),
		"jurus_name": String(g.get("jurus_name", "PANGKAH NUSANTARA")),
		"jurus_style": String(g.get("jurus_style", "balanced")),
		"glb": String(g["glb"]),
		"mass": float(g["mass"]),
		"radius": float(g["radius"]),
		"inertia": float(g["inertia"]),
		"max_rpm": float(g["max_rpm"]) * float(t["rpm_mult"]),
		"friction_mult": float(p["friction_mult"]),
		"pangkah_mult": float(p["pangkah_mult"]),
		"stability_mult": float(p["stability_mult"]),
		"drift_damp": float(p["drift_damp"]),
		"parry_bonus": float(p.get("parry_bonus", 0.0)),
		"sweet_spot_width": float(t["sweet_spot_width"]),
		"accuracy_mult": float(t["accuracy_mult"]),
		"jurus_rate_mult": float(t.get("jurus_rate_mult", 1.0)),
		"display_pangkah": clampi(int(round(float(g["pangkah"]) * float(p["pangkah_mult"]))), 1, 100),
		"display_uri": clampi(int(round(float(g["uri"]) / float(p["friction_mult"]))), 1, 100),
		"display_stability": clampi(int(round(float(g["stability"]) * float(p["stability_mult"]))), 1, 100),
		"display_rpm": int(round(float(g["max_rpm"]) * float(t["rpm_mult"]))),
		"accent": g["accent"]
	}


func load_glb_scene(glb_path: String) -> Node3D:
	if glb_path == "":
		return null
	if _scene_cache.has(glb_path):
		var cached: PackedScene = _scene_cache[glb_path] as PackedScene
		if cached != null:
			var inst: Node = cached.instantiate()
			if inst is Node3D:
				return inst as Node3D

	if glb_path.begins_with("res://") and ResourceLoader.exists(glb_path):
		var loaded: Resource = load(glb_path)
		if loaded is PackedScene:
			_scene_cache[glb_path] = loaded
			var inst2: Node = (loaded as PackedScene).instantiate()
			if inst2 is Node3D:
				return inst2 as Node3D

	if FileAccess.file_exists(glb_path):
		var bytes: PackedByteArray = FileAccess.get_file_as_bytes(glb_path)
		if bytes.size() >= 12:
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			if doc.append_from_buffer(bytes, "", state) == OK:
				var root: Node = doc.generate_scene(state)
				if root is Node3D:
					var packed := PackedScene.new()
					_set_owner_recursive(root, root)
					if packed.pack(root) == OK:
						_scene_cache[glb_path] = packed
						root.queue_free()
						var inst3: Node = packed.instantiate()
						if inst3 is Node3D:
							return inst3 as Node3D
					return root as Node3D
	return null


func _set_owner_recursive(node: Node, root_owner: Node) -> void:
	for ch in node.get_children():
		ch.owner = root_owner
		_set_owner_recursive(ch, root_owner)
