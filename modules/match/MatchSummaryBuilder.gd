class_name MatchSummaryBuilder
extends RefCounted

# modules/match/MatchSummaryBuilder.gd — Kalkulator Ringkasan Akhir & Rekor per Mode Pertandingan.
# Memisahkan logika penilaian akhir & penyimpanan rekor dari MatchController!


static func finalize_and_build(mc: MatchController) -> Dictionary:
	var won: bool = false
	var reward: int = 0
	var subtitle: String = ""
	var stat_cards: Array = []

	if mc.mode == MatchController.Mode.LATIHAN:
		won = mc.practice_handler.hits >= 3
		reward = 30 + mc.practice_handler.hits * 18 + mc.perfect_throws * 10
		SaveData.add_coins(reward)
		SaveData.record_practice_score(mc.practice_handler.score)
		subtitle = "Target Bambu: %d / %d  •  Skor: %d" % [
			mc.practice_handler.hits,
			mc.practice_handler.targets.size(),
			mc.practice_handler.score
		]
		stat_cards = [
			{"label": "TARGET KENA", "val": "%d / %d" % [mc.practice_handler.hits, mc.practice_handler.targets.size()]},
			{"label": "ZONA EMAS ★", "val": "%d×" % mc.perfect_throws},
			{"label": "SKOR TOTAL", "val": "%d" % mc.practice_handler.score}
		]
	elif mc.mode == MatchController.Mode.ADU_URI:
		won = mc.player_score > mc.ai_score
		reward = int(round(float(mc.stage["reward"]) * 0.75)) + mc.parries_match * 12 if won else 30 + mc.parries_match * 8
		SaveData.add_coins(reward)
		subtitle = "Durasi: %.1f dtk  •  Bentrok: %d×  •  Tangkis: %d" % [
			mc.duel_handler.uri_elapsed,
			mc.clash_count,
			mc.parries_match
		]
		stat_cards = [
			{"label": "DURASI PUTAR", "val": "%.1f dtk" % mc.duel_handler.uri_elapsed},
			{"label": "TOTAL BENTROK", "val": "%d×" % mc.clash_count},
			{"label": "TANGKIS ★", "val": "%d×" % mc.parries_match}
		]
	else:
		won = mc.player_score > mc.ai_score
		var skill_bonus: int = mc.parries_match * 15 + mc.jurus_match * 10
		if won:
			reward = int(mc.stage["reward"]) + mc.pangkah_kos_match * 15 + skill_bonus
			SaveData.record_stage_win(int(mc.stage["index"]), reward)
		else:
			reward = 30 + skill_bonus
			SaveData.add_coins(reward)
		subtitle = "Skor %d - %d  •  Bentrok: %d×  •  Tangkis ★: %d  •  Jurus: %d" % [
			mc.player_score,
			mc.ai_score,
			mc.clash_count,
			mc.parries_match,
			mc.jurus_match
		]
		stat_cards = [
			{"label": "SKOR AKHIR", "val": "%d - %d" % [mc.player_score, mc.ai_score]},
			{"label": "TOTAL BENTROK", "val": "%d×" % mc.clash_count},
			{"label": "TANGKIS / JURUS", "val": "%d★ / %d🔥" % [mc.parries_match, mc.jurus_match]}
		]

	return {
		"won": won,
		"mode": mc.mode,
		"stage_index": int(mc.stage["index"]),
		"stage_name": String(mc.stage["name"]),
		"opponent": String(mc.stage["opponent"]),
		"reward": reward,
		"subtitle": subtitle,
		"stat_cards": stat_cards
	}
