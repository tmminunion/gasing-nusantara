class_name TargetBambu
extends Node3D

# TargetBambu.gd — Target bambu tradisional untuk mode Latihan Pangkah (akurasi lemparan!).

const RADIUS := 0.28

var standing: bool = true
var vel: Vector2 = Vector2.ZERO
var fall_axis: Vector3 = Vector3(1.0, 0.0, 0.0)
var fall_angle: float = 0.0
var pivot: Node3D


func setup(pos_xz: Vector2) -> void:
	position = Vector3(pos_xz.x, GasingBody.bowl_y(pos_xz.length()), pos_xz.y)
	standing = true
	vel = Vector2.ZERO
	fall_angle = 0.0

	for ch in get_children():
		ch.queue_free()

	pivot = Node3D.new()
	add_child(pivot)

	var m: Node3D = GasingCatalog.load_glb_scene(GasingCatalog.BAMBU_TARGET_GLB)
	if m == null:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.24
		cm.bottom_radius = 0.25
		cm.height = 1.15
		mi.mesh = cm
		mi.position.y = 0.575
		pivot.add_child(mi)
	else:
		pivot.add_child(m)


func check_hit(gasing: GasingBody) -> bool:
	if not standing or gasing == null or not gasing.is_alive():
		return false
	if gasing.state == GasingBody.State.AIRBORNE and gasing.position.y > 1.25:
		return false
	var delta := Vector2(position.x - gasing.position.x, position.z - gasing.position.z)
	var min_d: float = RADIUS + gasing.get_radius()
	if delta.length() < min_d:
		standing = false
		var dir: Vector2 = delta.normalized() if delta.length() > 0.01 else Vector2(0.0, -1.0)
		vel = dir * (4.6 + gasing.vel.length() * 0.65)
		fall_axis = Vector3(-dir.y, 0.0, dir.x).normalized()
		# Slight kick back on gasing
		gasing.vel *= 0.65
		return true
	return false


func step_physics(dt: float) -> void:
	if standing:
		return
	fall_angle = lerpf(fall_angle, 1.54, clampf(dt * 7.5, 0.0, 1.0))
	vel *= exp(-2.8 * dt)
	var p := Vector2(position.x, position.z) + vel * dt
	if p.length() > 5.2:
		p = p.normalized() * 5.2
		vel *= -0.25
	position = Vector3(p.x, GasingBody.bowl_y(p.length()) + sin(fall_angle) * 0.22, p.y)
	if pivot != null and fall_axis.length_squared() > 0.01:
		pivot.transform.basis = Basis(fall_axis, fall_angle)
