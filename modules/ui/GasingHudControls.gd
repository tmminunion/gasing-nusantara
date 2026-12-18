class_name GasingHudControls
extends Control

# modules/ui/GasingHudControls.gd — Router Input Multi-Touch & Tata Letak Kontrol Kaca 3D Transparan.
# Seluruh gambar vektor 2D (kubah kaca, ikon, bar kanan, joystick) didelegasikan ke `GlassHudRenderer.gd`!

signal primary_pressed
signal primary_released
signal secondary1_pressed
signal secondary2_pressed
signal fast_pressed
signal exit_pressed
signal arena_dragged(screen_pos: Vector2)

const JOY_RADIUS := 88.0
const JOY_KNOB_R := 38.0

var joy_center: Vector2 = Vector2(142.0, 572.0)
var joy_knob: Vector2 = Vector2(142.0, 572.0)
var bar_rect: Rect2 = Rect2(1206.0, 86.0, 56.0, 616.0)
var btns: Array = []

# Multi-touch tracking (deduplicated against emulated mouse on Android)
var _seen_touch: bool = false
var _joy_touch_id: int = -1
var _arena_touch_id: int = -1
var _joy_vec: Vector2 = Vector2.ZERO

# Visual state driven by MatchHudSync
var is_launch_phase: bool = true
var show_fast_btn: bool = false
var fast_active: bool = false

var bar_value: float = 0.0
var bar_rival_value: float = -1.0
var bar_sweet_lo: float = 0.76
var bar_sweet_hi: float = 0.92
var bar_label_top: String = "TENAGA"
var bar_value_text: String = "0%"
var bar_mode_rpm: bool = false
var is_charging_bar: bool = false

var primary_label: String = "TAHAN!"
var primary_cd_ratio: float = 0.0
var primary_cd_sec: float = 0.0
var primary_color: Color = Color(1.0, 0.66, 0.14)
var primary_crit_glow: bool = false

var sec1_label: String = "LURUS"
var sec1_cd_ratio: float = 0.0
var sec1_cd_sec: float = 0.0
var sec1_active: bool = false
var sec1_alert_glow: bool = false
var sec1_icon: String = "curve"

var sec2_label: String = "TENGAH"
var sec2_gauge_ratio: float = 0.0
var sec2_ready: bool = false
var sec2_icon: String = "lock"

var controls_enabled: bool = true
var pulse_t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	btns = [
		{"id": "primary", "pos": Vector2(1096.0, 586.0), "radius": 74.0, "color": Color(1.0, 0.66, 0.14), "pressed": false, "touch_id": -1},
		{"id": "sec1", "pos": Vector2(948.0, 612.0), "radius": 58.0, "color": Color(0.16, 0.78, 0.98), "pressed": false, "touch_id": -1},
		{"id": "sec2", "pos": Vector2(1002.0, 468.0), "radius": 56.0, "color": Color(0.20, 0.86, 0.56), "pressed": false, "touch_id": -1},
		{"id": "fast", "pos": Vector2(1166.0, 44.0), "radius": 30.0, "color": Color(0.24, 0.82, 0.56), "pressed": false, "touch_id": -1},
		{"id": "exit", "pos": Vector2(1234.0, 44.0), "radius": 30.0, "color": Color(0.92, 0.24, 0.20), "pressed": false, "touch_id": -1}
	]
	resized.connect(_relayout)
	_relayout()


func _relayout() -> void:
	var w: float = maxf(960.0, size.x)
	var h: float = maxf(540.0, size.y)
	joy_center = Vector2(142.0, h - 148.0)
	if _joy_touch_id == -1:
		joy_knob = joy_center

	bar_rect = Rect2(w - 74.0, 86.0, 56.0, h - 104.0)

	if btns.size() >= 5:
		(btns[0] as Dictionary)["pos"] = Vector2(w - 184.0, h - 134.0)
		(btns[1] as Dictionary)["pos"] = Vector2(w - 332.0, h - 108.0)
		(btns[2] as Dictionary)["pos"] = Vector2(w - 278.0, h - 252.0)
		(btns[3] as Dictionary)["pos"] = Vector2(w - 114.0, 44.0)
		(btns[4] as Dictionary)["pos"] = Vector2(w - 46.0, 44.0)


func get_joy_vector() -> Vector2:
	return _joy_vec


func reset_inputs() -> void:
	_joy_touch_id = -1
	_arena_touch_id = -1
	_joy_vec = Vector2.ZERO
	joy_knob = joy_center
	for b in btns:
		var bd: Dictionary = b as Dictionary
		bd["pressed"] = false
		bd["touch_id"] = -1
	queue_redraw()


func _process(delta: float) -> void:
	var udt: float = delta / maxf(0.05, Engine.time_scale)
	pulse_t += udt * 4.8
	if btns.size() >= 3:
		(btns[0] as Dictionary)["color"] = Color(1.0, 0.80, 0.16) if primary_crit_glow else primary_color
		if sec2_icon == "jurus":
			(btns[2] as Dictionary)["color"] = Color(0.94, 0.40, 1.0) if sec2_ready else Color(0.56, 0.34, 0.74)
		else:
			(btns[2] as Dictionary)["color"] = Color(0.20, 0.86, 0.56)
	queue_redraw()


func _to_canvas_pos(ev_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * ev_pos


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		_seen_touch = true
		var st := event as InputEventScreenTouch
		var p: Vector2 = _to_canvas_pos(st.position)
		if st.pressed:
			_handle_press(st.index, p)
		else:
			_handle_release(st.index)
	elif event is InputEventScreenDrag:
		_seen_touch = true
		var sd := event as InputEventScreenDrag
		_handle_drag(sd.index, _to_canvas_pos(sd.position))
	elif not _seen_touch and event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var p: Vector2 = _to_canvas_pos(mb.position)
			if mb.pressed:
				_handle_press(999, p)
			else:
				_handle_release(999)
	elif not _seen_touch and event is InputEventMouseMotion:
		if _joy_touch_id == 999 or _arena_touch_id == 999:
			var mm := event as InputEventMouseMotion
			_handle_drag(999, _to_canvas_pos(mm.position))


func _handle_press(tid: int, pos: Vector2) -> void:
	for b in btns:
		var bd: Dictionary = b as Dictionary
		var bid: String = String(bd["id"])
		if bid == "fast" and not show_fast_btn:
			continue
		if bid != "exit" and bid != "fast" and not controls_enabled:
			continue
		var c: Vector2 = bd["pos"] as Vector2
		if pos.distance_to(c) <= float(bd["radius"]) * 1.10:
			bd["pressed"] = true
			bd["touch_id"] = tid
			if bid == "primary":
				emit_signal("primary_pressed")
			elif bid == "sec1":
				emit_signal("secondary1_pressed")
			elif bid == "sec2":
				emit_signal("secondary2_pressed")
			elif bid == "fast":
				emit_signal("fast_pressed")
			elif bid == "exit":
				emit_signal("exit_pressed")
			queue_redraw()
			return

	if not controls_enabled:
		return

	if is_launch_phase and bar_rect.grow(16.0).has_point(pos):
		var p_btn: Dictionary = btns[0] as Dictionary
		p_btn["pressed"] = true
		p_btn["touch_id"] = tid
		emit_signal("primary_pressed")
		queue_redraw()
		return

	if pos.distance_to(joy_center) <= JOY_RADIUS * 1.44 and _joy_touch_id == -1:
		_joy_touch_id = tid
		_update_joystick(pos)
		return

	if is_launch_phase and pos.y > 100.0 and pos.x < (bar_rect.position.x - 16.0) and _arena_touch_id == -1:
		_arena_touch_id = tid
		emit_signal("arena_dragged", pos)


func _handle_drag(tid: int, pos: Vector2) -> void:
	if tid == _joy_touch_id:
		_update_joystick(pos)
	elif tid == _arena_touch_id and is_launch_phase:
		emit_signal("arena_dragged", pos)


func _handle_release(tid: int) -> void:
	if tid == _joy_touch_id:
		_joy_touch_id = -1
		_joy_vec = Vector2.ZERO
		joy_knob = joy_center
		queue_redraw()
	if tid == _arena_touch_id:
		_arena_touch_id = -1
	for b in btns:
		var bd: Dictionary = b as Dictionary
		if int(bd["touch_id"]) == tid:
			var bid: String = String(bd["id"])
			bd["pressed"] = false
			bd["touch_id"] = -1
			if bid == "primary":
				emit_signal("primary_released")
			queue_redraw()


func _update_joystick(pos: Vector2) -> void:
	var delta: Vector2 = pos - joy_center
	var max_d: float = JOY_RADIUS * 0.86
	if delta.length() > max_d:
		delta = delta.normalized() * max_d
	joy_knob = joy_center + delta
	_joy_vec = delta / max_d
	queue_redraw()


func _draw() -> void:
	GlassHudRenderer.draw_all(self)
