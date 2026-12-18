class_name ConeSurface
extends RefCounted

# modules/physics/ConeSurface.gd — Kontrak matematika tunggal Arena Mangkok Kerucut Nusantara.
# Wajib sinkron 100% dengan pahatan Sculta `assets/models/arena_gelanggang.glb`:
#   z(r) = 0.085*r + 0.025*r^2  (dalam koordinat Y-up Godot: y(r) = 0.085*r + 0.025*r^2)

const PASANG_RADIUS := 2.05
const AIM_MAX_RADIUS := 4.20
const WALL_RADIUS := 5.34
const MAX_CLAMP_R := 5.55


static func bowl_y(r: float) -> float:
	var rc: float = clampf(r, 0.0, MAX_CLAMP_R)
	return 0.085 * rc + 0.025 * rc * rc


static func bowl_slope(r: float) -> float:
	var rc: float = clampf(r, 0.0, MAX_CLAMP_R)
	return 0.085 + 0.050 * rc
