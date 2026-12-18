class_name PhysicsConfig
extends RefCounted

# modules/physics/PhysicsConfig.gd — Pembaca parameter fisika eksternal dari `data/physics_config.json`.
# Tim Physics dapat mengubah rasa berat mangkok, pantulan dinding kayu, atau fase oleng langsung di JSON!

const PATH := "res://data/physics_config.json"

static var _cache: Dictionary = {}
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		return
	var txt: String = FileAccess.get_file_as_string(PATH)
	if txt.strip_edges() == "":
		return
	var parsed: Variant = JSON.parse_string(txt)
	if parsed is Dictionary:
		_cache = parsed as Dictionary


static func reload() -> void:
	_loaded = false
	_cache.clear()
	ensure_loaded()


static func get_f(key: String, fallback: float) -> float:
	ensure_loaded()
	return float(_cache.get(key, fallback))
