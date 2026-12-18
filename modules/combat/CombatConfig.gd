class_name CombatConfig
extends RefCounted

# modules/combat/CombatConfig.gd — Loader & kontrak parameter tuning dari `res://data/combat_balance.json`.
# Tim gameplay/balancing dapat mengubah tempo Serang, Bertahan, Parry, & Jurus langsung di file JSON!

const BALANCE_JSON := "res://data/combat_balance.json"

static var _cache: Dictionary = {}
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if FileAccess.file_exists(BALANCE_JSON):
		var txt: String = FileAccess.get_file_as_string(BALANCE_JSON)
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary:
			_cache = parsed as Dictionary


static func reload() -> void:
	_loaded = false
	_cache.clear()
	ensure_loaded()


static func get_f(key: String, default_val: float) -> float:
	ensure_loaded()
	return float(_cache.get(key, default_val))


static func get_i(key: String, default_val: int) -> int:
	ensure_loaded()
	return int(_cache.get(key, default_val))
