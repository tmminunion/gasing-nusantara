extends Node

# modules/core/GameEvents.gd — Autoload Event Bus Global untuk komunikasi antar-modul yang longgar (decoupled).
# Modul baru (VFX, Achievement, Analytics, Tutorial, Multiplayer) cukup connect ke sinyal di sini
# tanpa perlu mengubah MatchController.gd atau Main.gd!

signal map_selected(stage_index: int)
signal loadout_changed(gasing_id: String, paku_id: String, tali_id: String)
signal match_started(mode: int, stage_index: int)
signal round_started(round_num: int, player_is_attacker: bool)
signal skill_activated(is_player: bool, skill_name: String, extra: Dictionary)
signal clash_occurred(outcome: String, round_clashes: int, pos: Vector3)
signal gasing_toppled(is_player: bool, round_clashes: int)
signal round_finished(player_won: bool, player_score: int, ai_score: int)
signal match_finished(summary: Dictionary)
