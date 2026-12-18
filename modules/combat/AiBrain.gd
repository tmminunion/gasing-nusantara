class_name AiBrain
extends RefCounted

# modules/combat/AiBrain.gd — Otak AI Modular untuk Lawan Gelanggang Nusantara.
# Fitur kunci:
# - Memberi TELEGRAPH (ancang-ancang merah + bunyi desing 0.56 dtk) sebelum SERANG / JURUS
#   agar pemain yang cekatan bisa membaca serangan & menekan 🛡️ BERTAHAN untuk TANGKIS SEMPURNA!
# - Di stage atas, AI juga bisa menggunakan 🛡️ BERTAHAN & 🔥 JURUS secara adil (tidak curang).

var skill_level: float = 0.5
var _atk_cd: float = 3.6
var _guard_cd: float = 3.2
var _telegraph_left: float = 0.0
var _pending_jurus: bool = false


func reset(p_skill: float) -> void:
	skill_level = clampf(p_skill, 0.25, 0.95)
	_atk_cd = lerpf(4.4, 2.6, skill_level)
	_guard_cd = lerpf(4.2, 2.5, skill_level)
	_telegraph_left = 0.0
	_pending_jurus = false


func pick_launch_delay() -> float:
	return randf_range(lerpf(1.75, 0.95, skill_level), lerpf(3.30, 2.05, skill_level))


func should_timeout_launch() -> bool:
	return randf() < maxf(0.0, (0.56 - skill_level) * 0.22)


func step(dt: float, ai: GasingBody, player: GasingBody) -> Dictionary:
	# Returns event dict: {"event": "none"|"telegraph"|"serang"|"bertahan"|"jurus", "data": ...}
	if ai == null or player == null:
		return {"event": "none"}
	if ai.state != GasingBody.State.SPINNING or player.state != GasingBody.State.SPINNING:
		return {"event": "none"}

	var to_player := Vector2(player.position.x - ai.position.x, player.position.z - ai.position.z)
	var dist: float = to_player.length()

	# Subtle natural cone lean (keeps free-spinning bowl physics feeling organic!)
	if dist > 1.7:
		ai.apply_lean_steer(to_player.normalized() * lerpf(0.18, 0.42, skill_level), dt)

	_atk_cd = maxf(0.0, _atk_cd - dt)
	_guard_cd = maxf(0.0, _guard_cd - dt)

	# 1. Execute telegraphed strike once telegraph windup finishes!
	if _telegraph_left > 0.0:
		_telegraph_left -= dt
		if _telegraph_left <= 0.0:
			if _pending_jurus and ai.jurus_gauge >= 0.999:
				_pending_jurus = false
				var jr: Dictionary = SkillSystem.activate_jurus(ai, player)
				if bool(jr.get("ok", false)):
					_atk_cd = lerpf(4.8, 3.0, skill_level)
					return {"event": "jurus", "data": jr}
			_pending_jurus = false
			var sr: Dictionary = SkillSystem.activate_serang(ai, player)
			_atk_cd = lerpf(4.8, 2.8, skill_level)
			if bool(sr.get("ok", false)):
				return {"event": "serang", "data": sr}
		return {"event": "none"}

	# 2. Defensive reaction if player charges toward AI (fair probability scaled by stage skill!)
	if _guard_cd <= 0.0 and player.is_attacking() and dist < 3.4 and ai.rpm > 420.0:
		_guard_cd = lerpf(5.0, 2.9, skill_level)
		if randf() < lerpf(0.18, 0.56, skill_level):
			var gr: Dictionary = SkillSystem.activate_bertahan(ai)
			if bool(gr.get("ok", false)):
				return {"event": "bertahan", "data": gr}

	# 3. Begin telegraph windup before launching JURUS or SERANG!
	if _atk_cd <= 0.0 and dist > 0.95 and dist < 4.2 and ai.rpm > 720.0:
		var windup: float = CombatConfig.get_f("ai_telegraph_sec", 0.56)
		_telegraph_left = windup
		_pending_jurus = (ai.jurus_gauge >= 0.999)
		ai.telegraph_timer = windup + 0.05
		return {"event": "telegraph", "is_jurus": _pending_jurus}

	return {"event": "none"}
