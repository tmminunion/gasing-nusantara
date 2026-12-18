extends Node

# GasingCatalog.gd — Autoload katalog 5 Gasing Nusantara (.glb Sculta), Paku, Tali, & 5 Gelanggang Turnamen.
# Termasuk loader .glb dual-mode (PackedScene res:// + GLTFDocument fallback) agar aman di Editor & Android APK.

const ARENA_GLB := "res://assets/models/arena_gelanggang.glb"
const CANDI_GLB := "res://assets/models/prop_candi_gate.glb"
const PILLAR_GLB := "res://assets/models/prop_pendopo_pillar.glb"
const BAMBU_TARGET_GLB := "res://assets/models/prop_target_bambu.glb"

var _scene_cache: Dictionary = {}

const GASINGS: Array = [
	{
		"id": "panggal",
		"name": "Panggal Nangka Sunda",
		"region": "Jawa Barat & Sunda",
		"style": "Panggal Klasik (Seimbang)",
		"desc": "Gasing panggal klasik kayu nangka dengan sabuk jati gelap. Seimbang untuk Pangkah maupun Adu Uri.",
		"glb": "res://assets/models/gasing_panggal.glb",
		"price": 0,
		"mass": 1.00,
		"radius": 0.465,
		"inertia": 1.00,
		"max_rpm": 3100.0,
		"pangkah": 76,
		"uri": 78,
		"stability": 80,
		"accent": Color(0.86, 0.62, 0.24)
	},
	{
		"id": "panggal_bambu",
		"name": "Panggal Bambu Betawi",
		"region": "Betawi & Pantura",
		"style": "Panggal Lincah (Cepat)",
		"desc": "Panggal ramping kayu bambu kuning berlapis lak merah-krem & 8 paku kuningan. Putaran puncak sangat responsif.",
		"glb": "res://assets/models/gasing_panggal_bambu.glb",
		"price": 0,
		"mass": 0.94,
		"radius": 0.450,
		"inertia": 1.08,
		"max_rpm": 3380.0,
		"pangkah": 74,
		"uri": 88,
		"stability": 82,
		"accent": Color(0.92, 0.28, 0.22)
	},
	{
		"id": "panggal_maung",
		"name": "Panggal Maung Pajajaran",
		"region": "Sunda Pajajaran",
		"style": "Panggal Pemangkah Buas",
		"desc": "Kayu sonokeling gelap dengan 8 rusuk loreng emas & taring kuningan. Benturan pangkah brutal mementalkan lawan!",
		"glb": "res://assets/models/gasing_panggal_maung.glb",
		"price": 0,
		"mass": 1.30,
		"radius": 0.510,
		"inertia": 1.18,
		"max_rpm": 3120.0,
		"pangkah": 94,
		"uri": 74,
		"stability": 86,
		"accent": Color(0.96, 0.62, 0.14)
	},
	{
		"id": "panggal_keraton",
		"name": "Panggal Keraton Jogja",
		"region": "Yogyakarta",
		"style": "Panggal Bangsawan (Stabil)",
		"desc": "Kayu mahoni poles berbalut sabuk merah keraton, cincin emas ganda & 12 mutiara radial. Sangat halus dan anggun.",
		"glb": "res://assets/models/gasing_panggal_keraton.glb",
		"price": 0,
		"mass": 1.16,
		"radius": 0.510,
		"inertia": 1.34,
		"max_rpm": 3340.0,
		"pangkah": 84,
		"uri": 90,
		"stability": 93,
		"accent": Color(0.98, 0.80, 0.28)
	},
	{
		"id": "panggal_baja",
		"name": "Panggal Baja Cirebon",
		"region": "Cirebon Pesisir",
		"style": "Panggal Tank Simpai Besi",
		"desc": "Panggal nila pesisir berpelindung simpai baja lebar dengan 10 paku keling tembaga. Kebal pangkahan keras!",
		"glb": "res://assets/models/gasing_panggal_baja.glb",
		"price": 0,
		"mass": 1.38,
		"radius": 0.555,
		"inertia": 1.24,
		"max_rpm": 2980.0,
		"pangkah": 95,
		"uri": 76,
		"stability": 94,
		"accent": Color(0.32, 0.64, 0.96)
	},
	{
		"id": "panggal_merapi",
		"name": "Panggal Bara Merapi",
		"region": "Lereng Merapi",
		"style": "Panggal Faset Oktagonal",
		"desc": "Panggal berfaset 8-sisi warna arang vulkanik dengan 8 sirip api tembaga. Hantaman sudut tajam memecah ritme lawan!",
		"glb": "res://assets/models/gasing_panggal_merapi.glb",
		"price": 0,
		"mass": 1.22,
		"radius": 0.525,
		"inertia": 1.20,
		"max_rpm": 3420.0,
		"pangkah": 92,
		"uri": 82,
		"stability": 84,
		"accent": Color(1.0, 0.40, 0.12)
	},
	{
		"id": "panggal_jade",
		"name": "Panggal Zamrud Parahyangan",
		"region": "Priangan",
		"style": "Panggal Raja Adu Uri",
		"desc": "Panggal lak zamrud berbingkai cincin perak ganda & 6 permata giok. Keseimbangan presisi untuk rekor Adu Uri.",
		"glb": "res://assets/models/gasing_panggal_jade.glb",
		"price": 0,
		"mass": 1.10,
		"radius": 0.555,
		"inertia": 1.50,
		"max_rpm": 3480.0,
		"pangkah": 78,
		"uri": 97,
		"stability": 92,
		"accent": Color(0.18, 0.88, 0.62)
	},
	{
		"id": "jantung",
		"name": "Gasing Jantung",
		"region": "Melayu Riau",
		"style": "Pemangkah Berat",
		"desc": "Kayu merbau berbalut simpai timah berpaku kuningan. Hantaman Pangkah berat yang mudah mementalkan lawan!",
		"glb": "res://assets/models/gasing_jantung.glb",
		"price": 0,
		"mass": 1.32,
		"radius": 0.525,
		"inertia": 1.12,
		"max_rpm": 2950.0,
		"pangkah": 93,
		"uri": 68,
		"stability": 82,
		"accent": Color(0.78, 0.34, 0.22)
	},
	{
		"id": "piring",
		"name": "Gasing Piring Leper",
		"region": "Kepri & Natuna",
		"style": "Raja Adu Uri (Stamina)",
		"desc": "Cakram lebar kayu jati bercincin kuningan luar. Momen inersia besar membuat putarannya sangat awet.",
		"glb": "res://assets/models/gasing_piring.glb",
		"price": 0,
		"mass": 1.08,
		"radius": 0.635,
		"inertia": 1.48,
		"max_rpm": 3350.0,
		"pangkah": 68,
		"uri": 96,
		"stability": 84,
		"accent": Color(0.92, 0.75, 0.28)
	},
	{
		"id": "berembang",
		"name": "Begasing Sasak",
		"region": "Lombok NTB",
		"style": "Tahan Banting (Anti-Oleng)",
		"desc": "Kayu ulin besi bertingkat dengan cincin perunggu ganda. Sangat kokoh saat menahan pangkahan keras.",
		"glb": "res://assets/models/gasing_berembang.glb",
		"price": 0,
		"mass": 1.24,
		"radius": 0.495,
		"inertia": 1.26,
		"max_rpm": 3180.0,
		"pangkah": 82,
		"uri": 84,
		"stability": 95,
		"accent": Color(0.76, 0.24, 0.20)
	},
	{
		"id": "pusaka",
		"name": "Pusaka Surya Majapahit",
		"region": "Pusaka Nusantara",
		"style": "Legendaris",
		"desc": "Kayu eboni gelap berukir ring surya emas 16-gigi. Daya pangkah dahsyat sekaligus putaran sangat stabil.",
		"glb": "res://assets/models/gasing_pusaka.glb",
		"price": 0,
		"mass": 1.28,
		"radius": 0.560,
		"inertia": 1.42,
		"max_rpm": 3550.0,
		"pangkah": 96,
		"uri": 92,
		"stability": 94,
		"accent": Color(0.96, 0.78, 0.24)
	}
]

const PAKUS: Array = [
	{
		"id": "besi_tumpul",
		"name": "Paku Besi Tumpul",
		"desc": "Stabil saat mendarat & tidak mudah tergelincir ketika menerima pangkahan.",
		"price": 0,
		"friction_mult": 1.00,
		"pangkah_mult": 1.04,
		"stability_mult": 1.08,
		"drift_damp": 1.08
	},
	{
		"id": "baja_runcing",
		"name": "Paku Baja Runcing",
		"desc": "Gesekan tanah sangat minim — memperpanjang durasi Adu Uri secara drastis.",
		"price": 0,
		"friction_mult": 0.78,
		"pangkah_mult": 0.96,
		"stability_mult": 0.96,
		"drift_damp": 0.94
	},
	{
		"id": "kuningan_tempa",
		"name": "Paku Kuningan Tempa",
		"desc": "Mencengkeram tanah liat untuk bantingan pangkah eksplosif & pantulan dinding kokoh.",
		"price": 0,
		"friction_mult": 0.90,
		"pangkah_mult": 1.15,
		"stability_mult": 1.12,
		"drift_damp": 1.16
	}
]

const TALIS: Array = [
	{
		"id": "rami_klasik",
		"name": "Tali Rami Klasik",
		"desc": "Tali lilitan tradisional yang ramah dikendalikan dengan zona emas lebar.",
		"price": 0,
		"rpm_mult": 1.00,
		"sweet_spot_width": 0.16,
		"accuracy_mult": 1.00
	},
	{
		"id": "nilon_lentur",
		"name": "Tali Nilon Anyam",
		"desc": "Lecutan lebih cepat (+10% RPM puncak) dengan akurasi bidikan lebih rapat.",
		"price": 0,
		"rpm_mult": 1.10,
		"sweet_spot_width": 0.14,
		"accuracy_mult": 1.14
	},
	{
		"id": "rotan_halus",
		"name": "Tali Kulit & Rotan Halus",
		"desc": "Tali para jawara (+18% RPM puncak) dan daya lecut pangkah maksimal!",
		"price": 0,
		"rpm_mult": 1.18,
		"sweet_spot_width": 0.125,
		"accuracy_mult": 1.24
	}
]

const STAGES: Array = [
	{
		"id": "kampung_jawa",
		"index": 0,
		"name": "Halaman Pendopo Jawa",
		"region": "Jawa Tengah",
		"opponent": "Kang Bagas",
		"opponent_title": "Jawara Kampung",
		"ai_gasing": "panggal",
		"ai_paku": "besi_tumpul",
		"ai_tali": "rami_klasik",
		"ai_skill": 0.45,
		"reward": 90,
		"sky_top": Color(0.32, 0.56, 0.78),
		"sky_horizon": Color(0.92, 0.78, 0.54),
		"sun_color": Color(1.0, 0.92, 0.78),
		"sun_energy": 1.35,
		"clay_tint": Color(0.70, 0.51, 0.34)
	},
	{
		"id": "melayu_riau",
		"index": 1,
		"name": "Gelanggang Pangkah Riau",
		"region": "Kepulauan Riau",
		"opponent": "Bang Iskandar",
		"opponent_title": "Pemangkah Pesisir",
		"ai_gasing": "jantung",
		"ai_paku": "besi_tumpul",
		"ai_tali": "nilon_lentur",
		"ai_skill": 0.58,
		"reward": 130,
		"sky_top": Color(0.20, 0.52, 0.74),
		"sky_horizon": Color(0.88, 0.84, 0.66),
		"sun_color": Color(1.0, 0.96, 0.84),
		"sun_energy": 1.45,
		"clay_tint": Color(0.74, 0.56, 0.36)
	},
	{
		"id": "natuna_uri",
		"index": 2,
		"name": "Dermaga Kayu Natuna",
		"region": "Natuna",
		"opponent": "Datuk Sulaiman",
		"opponent_title": "Empu Adu Uri",
		"ai_gasing": "piring",
		"ai_paku": "baja_runcing",
		"ai_tali": "nilon_lentur",
		"ai_skill": 0.70,
		"reward": 180,
		"sky_top": Color(0.18, 0.36, 0.62),
		"sky_horizon": Color(0.95, 0.64, 0.40),
		"sun_color": Color(1.0, 0.82, 0.58),
		"sun_energy": 1.28,
		"clay_tint": Color(0.64, 0.45, 0.30)
	},
	{
		"id": "tanah_sasak",
		"index": 3,
		"name": "Alun-Alun Begasing Sasak",
		"region": "Lombok NTB",
		"opponent": "Lalu Wirata",
		"opponent_title": "Ksatria Begasing",
		"ai_gasing": "berembang",
		"ai_paku": "kuningan_tempa",
		"ai_tali": "rotan_halus",
		"ai_skill": 0.82,
		"reward": 240,
		"sky_top": Color(0.28, 0.48, 0.72),
		"sky_horizon": Color(0.96, 0.72, 0.48),
		"sun_color": Color(1.0, 0.88, 0.68),
		"sun_energy": 1.40,
		"clay_tint": Color(0.62, 0.42, 0.28)
	},
	{
		"id": "pelataran_majapahit",
		"index": 4,
		"name": "Pelataran Surya Majapahit",
		"region": "Trowulan",
		"opponent": "Ki Ageng Surya",
		"opponent_title": "Mahaguru Gasing",
		"ai_gasing": "pusaka",
		"ai_paku": "kuningan_tempa",
		"ai_tali": "rotan_halus",
		"ai_skill": 0.92,
		"reward": 350,
		"sky_top": Color(0.16, 0.20, 0.38),
		"sky_horizon": Color(0.92, 0.54, 0.28),
		"sun_color": Color(1.0, 0.78, 0.46),
		"sun_energy": 1.22,
		"clay_tint": Color(0.56, 0.37, 0.25)
	}
]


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
		"gasing_id": g["id"],
		"name": g["name"],
		"glb": g["glb"],
		"mass": float(g["mass"]),
		"radius": float(g["radius"]),
		"inertia": float(g["inertia"]),
		"max_rpm": float(g["max_rpm"]) * float(t["rpm_mult"]),
		"friction_mult": float(p["friction_mult"]),
		"pangkah_mult": float(p["pangkah_mult"]),
		"stability_mult": float(p["stability_mult"]),
		"drift_damp": float(p["drift_damp"]),
		"sweet_spot_width": float(t["sweet_spot_width"]),
		"accuracy_mult": float(t["accuracy_mult"]),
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

	# Runtime GLTFDocument fallback (works even on unimported raw .glb bytes)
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
