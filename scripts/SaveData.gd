extends Node

# SaveData.gd — Simpan progres koin, koleksi gasing/paku/tali, turnamen Nusantara, rekor Adu Uri & audio.

const SAVE_PATH := "user://gasing_nusantara_save.cfg"

var coins: int = 120
var unlocked_gasings: Array[String] = ["panggal"]
var unlocked_pakus: Array[String] = ["besi_tumpul"]
var unlocked_talis: Array[String] = ["rami_klasik"]

var equipped_gasing: String = "panggal"
var equipped_paku: String = "besi_tumpul"
var equipped_tali: String = "rami_klasik"

var unlocked_stage: int = 0
var wins_total: int = 0
var pangkah_kos: int = 0
var best_uri_sec: float = 0.0
var best_practice_score: int = 0

var sfx_enabled: bool = true
var bgm_enabled: bool = true


func _ready() -> void:
	load_save()


func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	coins = int(cfg.get_value("player", "coins", 120))
	equipped_gasing = String(cfg.get_value("player", "equipped_gasing", "panggal"))
	equipped_paku = String(cfg.get_value("player", "equipped_paku", "besi_tumpul"))
	equipped_tali = String(cfg.get_value("player", "equipped_tali", "rami_klasik"))
	unlocked_stage = int(cfg.get_value("progress", "unlocked_stage", 0))
	wins_total = int(cfg.get_value("stats", "wins_total", 0))
	pangkah_kos = int(cfg.get_value("stats", "pangkah_kos", 0))
	best_uri_sec = float(cfg.get_value("stats", "best_uri_sec", 0.0))
	best_practice_score = int(cfg.get_value("stats", "best_practice_score", 0))
	sfx_enabled = bool(cfg.get_value("audio", "sfx_enabled", true))
	bgm_enabled = bool(cfg.get_value("audio", "bgm_enabled", true))

	_load_string_list(cfg.get_value("unlocks", "gasings", ["panggal"]), unlocked_gasings, "panggal")
	_load_string_list(cfg.get_value("unlocks", "pakus", ["besi_tumpul"]), unlocked_pakus, "besi_tumpul")
	_load_string_list(cfg.get_value("unlocks", "talis", ["rami_klasik"]), unlocked_talis, "rami_klasik")


func _load_string_list(raw: Variant, target: Array[String], required_default: String) -> void:
	target.clear()
	if raw is Array:
		for item in (raw as Array):
			var s: String = String(item)
			if s != "" and not target.has(s):
				target.append(s)
	elif raw is PackedStringArray:
		for s in (raw as PackedStringArray):
			if s != "" and not target.has(s):
				target.append(s)
	if not target.has(required_default):
		target.append(required_default)


func save_now() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("player", "coins", coins)
	cfg.set_value("player", "equipped_gasing", equipped_gasing)
	cfg.set_value("player", "equipped_paku", equipped_paku)
	cfg.set_value("player", "equipped_tali", equipped_tali)
	cfg.set_value("progress", "unlocked_stage", unlocked_stage)
	cfg.set_value("stats", "wins_total", wins_total)
	cfg.set_value("stats", "pangkah_kos", pangkah_kos)
	cfg.set_value("stats", "best_uri_sec", best_uri_sec)
	cfg.set_value("stats", "best_practice_score", best_practice_score)
	cfg.set_value("audio", "sfx_enabled", sfx_enabled)
	cfg.set_value("audio", "bgm_enabled", bgm_enabled)
	cfg.set_value("unlocks", "gasings", unlocked_gasings)
	cfg.set_value("unlocks", "pakus", unlocked_pakus)
	cfg.set_value("unlocks", "talis", unlocked_talis)
	cfg.save(SAVE_PATH)


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	save_now()


func is_gasing_unlocked(gid: String) -> bool:
	return unlocked_gasings.has(gid)


func is_paku_unlocked(pid: String) -> bool:
	return unlocked_pakus.has(pid)


func is_tali_unlocked(tid: String) -> bool:
	return unlocked_talis.has(tid)


func buy_or_equip_gasing(gid: String, price: int) -> bool:
	if is_gasing_unlocked(gid):
		equipped_gasing = gid
		save_now()
		return true
	if coins >= price:
		coins -= price
		unlocked_gasings.append(gid)
		equipped_gasing = gid
		save_now()
		return true
	return false


func buy_or_equip_paku(pid: String, price: int) -> bool:
	if is_paku_unlocked(pid):
		equipped_paku = pid
		save_now()
		return true
	if coins >= price:
		coins -= price
		unlocked_pakus.append(pid)
		equipped_paku = pid
		save_now()
		return true
	return false


func buy_or_equip_tali(tid: String, price: int) -> bool:
	if is_tali_unlocked(tid):
		equipped_tali = tid
		save_now()
		return true
	if coins >= price:
		coins -= price
		unlocked_talis.append(tid)
		equipped_tali = tid
		save_now()
		return true
	return false


func record_stage_win(stage_idx: int, reward_coins: int) -> void:
	wins_total += 1
	coins += reward_coins
	if stage_idx >= unlocked_stage and stage_idx + 1 < GasingCatalog.STAGES.size():
		unlocked_stage = stage_idx + 1
	save_now()


func record_pangkah_ko() -> void:
	pangkah_kos += 1
	save_now()


func record_uri_time(seconds: float) -> void:
	if seconds > best_uri_sec:
		best_uri_sec = seconds
		save_now()


func record_practice_score(score: int) -> void:
	if score > best_practice_score:
		best_practice_score = score
		save_now()
