class_name GasingHudControls
extends Control

# GasingHudControls.gd — Kontrol sentuh multi-touch gaya 3D Translucent Glass Dome (ala The Cup Tip / 3D Ludo)
# + Full-Height Power Bar vertikal di sisi kanan layar + Virtual Joystick kaca 3D transparan di kiri bawah.
# Responsif penuh untuk semua rasio layar HP Landscape (16:9, 19.5:9, 20:9, tablet).

signal primary_pressed
signal primary_released
signal secondary1_pressed
signal secondary2_pressed
signal exit_pressed
signal arena_dragged(screen_pos: Vector2)

const JOY_RADIUS := 74.0
const JOY_KNOB_R := 32.0

var _joy_center: Vector2 = Vector2(126.0, 578.0)
var _bar_rect: Rect2 = Rect2(1210.0, 86.0, 50.0, 614.0)

# Right cluster 3D glass bullet buttons
var _btns: Array = []

# Multi-touch tracking (deduplicated against emulated mouse on Android!)
var _seen_touch: bool = false
var _joy_touch_id: int = -1
var _arena_touch_id: int = -1
var _joy_vec: Vector2 = Vector2.ZERO
var _joy_knob: Vector2 = Vector2(126.0, 578.0)

# Visual state updated from MatchController
var is_launch_phase: bool = true
var bar_value: float = 0.0
var bar_rival_value: float = -1.0
var bar_sweet_lo: float = 0.76
var bar_sweet_hi: float = 0.92
var bar_label_top: String = "KUAT"
var bar_value_text: String = "0%"
var bar_mode_rpm: bool = false

var primary_label: String = "LECUT!"
var primary_cd_ratio: float = 0.0
var primary_color: Color = Color(1.0, 0.66, 0.14)

var sec1_label: String = "LURUS"
var sec1_cd_ratio: float = 0.0
var sec1_icon: String = "curve"

var sec2_label: String = "KUNCI"
var sec2_active: bool = false
var sec2_icon: String = "lock"

var controls_enabled: bool = true
var _pulse_t: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_btns = [
		{
			"id": "primary",
			"pos": Vector2(1110.0, 588.0),
			"radius": 58.0,
			"color": Color(1.0, 0.66, 0.14),
			"pressed": false,
			"touch_id": -1
		},
		{
			"id": "sec1",
			"pos": Vector2(996.0, 624.0),
			"radius": 38.0,
			"color": Color(0.18, 0.78, 0.96),
			"pressed": false,
			"touch_id": -1
		},
		{
			"id": "sec2",
			"pos": Vector2(1018.0, 512.0),
			"radius": 38.0,
			"color": Color(0.20, 0.86, 0.56),
			"pressed": false,
			"touch_id": -1
		},
		{
			"id": "exit",
			"pos": Vector2(1232.0, 44.0),
			"radius": 24.0,
			"color": Color(0.92, 0.24, 0.20),
			"pressed": false,
			"touch_id": -1
		}
	]
	resized.connect(_relayout)
	_relayout()


func _relayout() -> void:
	var w: float = maxf(960.0, size.x)
	var h: float = maxf(540.0, size.y)
	_joy_center = Vector2(124.0, h - 134.0)
	if _joy_touch_id == -1:
		_joy_knob = _joy_center

	# Full-Height vertical 3D glass power bar flush on the far right edge!
	_bar_rect = Rect2(w - 68.0, 84.0, 50.0, h - 102.0)

	if _btns.size() >= 4:
		(_btns[0] as Dictionary)["pos"] = Vector2(w - 166.0, h - 128.0)
		(_btns[1] as Dictionary)["pos"] = Vector2(w - 280.0, h - 90.0)
		(_btns[2] as Dictionary)["pos"] = Vector2(w - 256.0, h - 204.0)
		(_btns[3] as Dictionary)["pos"] = Vector2(w - 44.0, 44.0)


func get_joy_vector() -> Vector2:
	return _joy_vec


func reset_inputs() -> void:
	_joy_touch_id = -1
	_arena_touch_id = -1
	_joy_vec = Vector2.ZERO
	_joy_knob = _joy_center
	for b in _btns:
		var bd: Dictionary = b as Dictionary
		bd["pressed"] = false
		bd["touch_id"] = -1
	queue_redraw()


func _process(delta: float) -> void:
	var udt: float = delta / maxf(0.05, Engine.time_scale)
	_pulse_t += udt * 4.5
	if _btns.size() > 0:
		(_btns[0] as Dictionary)["color"] = primary_color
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
		var p: Vector2 = _to_canvas_pos(sd.position)
		_handle_drag(sd.index, p)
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
	# 1. Check circular 3D glass buttons first (always allow Exit button!)
	for b in _btns:
		var bd: Dictionary = b as Dictionary
		var bid: String = String(bd["id"])
		if bid != "exit" and not controls_enabled:
			continue
		var c: Vector2 = bd["pos"] as Vector2
		var r: float = float(bd["radius"]) * 1.12
		if pos.distance_to(c) <= r:
			bd["pressed"] = true
			bd["touch_id"] = tid
			if bid == "primary":
				emit_signal("primary_pressed")
			elif bid == "sec1":
				emit_signal("secondary1_pressed")
			elif bid == "sec2":
				emit_signal("secondary2_pressed")
			elif bid == "exit":
				emit_signal("exit_pressed")
			queue_redraw()
			return

	if not controls_enabled:
		return

	# 2. Check Full-Height Right Power Bar tap/hold (also charges primary throw cleanly!)
	if is_launch_phase and _bar_rect.grow(16.0).has_point(pos):
		var p_btn: Dictionary = _btns[0] as Dictionary
		p_btn["pressed"] = true
		p_btn["touch_id"] = tid
		emit_signal("primary_pressed")
		queue_redraw()
		return

	# 3. Check Left 3D Translucent Joystick zone
	if pos.distance_to(_joy_center) <= JOY_RADIUS * 1.48 and _joy_touch_id == -1:
		_joy_touch_id = tid
		_update_joystick(pos)
		return

	# 4. Direct touch on 3D arena (skip top HUD strip and right power bar)
	if is_launch_phase and pos.y > 100.0 and pos.x < (_bar_rect.position.x - 16.0) and _arena_touch_id == -1:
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
		_joy_knob = _joy_center
		queue_redraw()
	if tid == _arena_touch_id:
		_arena_touch_id = -1
	for b in _btns:
		var bd: Dictionary = b as Dictionary
		if int(bd["touch_id"]) == tid:
			var bid: String = String(bd["id"])
			bd["pressed"] = false
			bd["touch_id"] = -1
			if bid == "primary":
				emit_signal("primary_released")
			queue_redraw()


func _update_joystick(pos: Vector2) -> void:
	var delta: Vector2 = pos - _joy_center
	var max_d: float = JOY_RADIUS * 0.86
	if delta.length() > max_d:
		delta = delta.normalized() * max_d
	_joy_knob = _joy_center + delta
	_joy_vec = delta / max_d
	queue_redraw()


func _draw() -> void:
	_draw_full_height_power_bar()
	if controls_enabled:
		_draw_glass_joystick()
	_draw_3d_glass_buttons()


func _draw_full_height_power_bar() -> void:
	var r: Rect2 = _bar_rect
	var rad: float = 16.0

	# Soft outer shadow + dark translucent 3D glass housing
	var sh_rect := Rect2(r.position + Vector2(3, 6), r.size)
	_draw_rounded_rect(sh_rect, rad, Color(0.0, 0.0, 0.0, 0.28))
	_draw_rounded_rect(r, rad, Color(0.06, 0.08, 0.14, 0.42))

	var inner := Rect2(r.position + Vector2(7, 28), Vector2(r.size.x - 14.0, maxf(60.0, r.size.y - 56.0)))
	_draw_rounded_rect(inner, 10.0, Color(0.03, 0.04, 0.08, 0.56))

	# Fill height from bottom to top
	var v: float = clampf(bar_value, 0.0, 1.0)
	var fill_h: float = inner.size.y * v
	if fill_h > 2.0:
		var fill_col: Color
		if bar_mode_rpm:
			fill_col = Color(0.20, 0.88, 0.56, 0.84) if v > 0.48 else (Color(1.0, 0.72, 0.18, 0.88) if v > 0.24 else Color(0.96, 0.24, 0.20, 0.90))
		else:
			if v >= bar_sweet_lo and v <= bar_sweet_hi:
				fill_col = Color(1.0, 0.82, 0.18, 0.94)
			elif v > bar_sweet_hi:
				fill_col = Color(0.96, 0.28, 0.20, 0.90)
			else:
				fill_col = Color(0.24, 0.84, 0.56, 0.84)

		var fill_rect := Rect2(inner.position.x, inner.end.y - fill_h, inner.size.x, fill_h)
		_draw_rounded_rect(fill_rect, 8.0, fill_col)
		var gloss := Rect2(fill_rect.position.x + 4.0, fill_rect.position.y + 3.0, 7.0, maxf(0.0, fill_rect.size.y - 6.0))
		_draw_rounded_rect(gloss, 3.0, Color(1.0, 1.0, 1.0, 0.36))

	# Sweet-Spot Golden Zone overlay (during Launch phase!)
	if not bar_mode_rpm:
		var y_hi: float = inner.end.y - inner.size.y * bar_sweet_hi
		var y_lo: float = inner.end.y - inner.size.y * bar_sweet_lo
		var sw_rect := Rect2(inner.position.x - 3.0, y_hi, inner.size.x + 6.0, maxf(8.0, y_lo - y_hi))
		var pulse_a: float = 0.28 + 0.14 * sin(_pulse_t)
		draw_rect(sw_rect, Color(1.0, 0.86, 0.20, pulse_a), true)
		draw_rect(sw_rect, Color(1.0, 0.94, 0.48, 0.92), false, 2.5)
		var font := ThemeDB.fallback_font
		if font != null:
			var star_y: float = (y_hi + y_lo) * 0.5 + 6.0
			draw_string(font, Vector2(r.position.x - 24.0, star_y), "★", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.88, 0.28))

	# Rival RPM marker overlay (during live duel so player compares RPM at a single glance!)
	if bar_mode_rpm and bar_rival_value >= 0.0:
		var rv: float = clampf(bar_rival_value, 0.0, 1.0)
		var ry: float = inner.end.y - inner.size.y * rv
		draw_line(Vector2(r.position.x - 4.0, ry), Vector2(r.end.x + 2.0, ry), Color(1.0, 0.28, 0.20, 0.95), 3.2, true)
		var tri := PackedVector2Array([
			Vector2(r.position.x - 2.0, ry),
			Vector2(r.position.x - 13.0, ry - 6.0),
			Vector2(r.position.x - 13.0, ry + 6.0)
		])
		draw_colored_polygon(tri, Color(1.0, 0.30, 0.22, 0.96))

	# Glowing horizontal needle indicator
	var needle_y: float = inner.end.y - fill_h
	draw_line(Vector2(r.position.x + 2.0, needle_y), Vector2(r.end.x - 2.0, needle_y), Color(1.0, 1.0, 1.0, 0.96), 4.0, true)

	# 3D glass rim border + specular reflection streak on left tube edge
	draw_rect(Rect2(r.position + Vector2(3.0, 12.0), Vector2(4.0, maxf(10.0, r.size.y - 24.0))), Color(1.0, 1.0, 1.0, 0.22), true)
	var border_col: Color = Color(1.0, 0.86, 0.36, 0.78) if (not bar_mode_rpm and v >= bar_sweet_lo and v <= bar_sweet_hi) else Color(0.75, 0.92, 1.0, 0.58)
	_draw_rounded_border(r, rad, border_col, 2.5)

	# Top & bottom readout labels
	var f := ThemeDB.fallback_font
	if f != null:
		var t1 := f.get_string_size(bar_label_top, HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
		draw_string(f, Vector2(r.get_center().x - t1.x * 0.5, r.position.y + 19.0), bar_label_top, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.92, 0.62))
		var t2 := f.get_string_size(bar_value_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
		draw_string(f, Vector2(r.get_center().x - t2.x * 0.5, r.end.y - 9.0), bar_value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 1.0, 1.0, 0.96))


func _draw_glass_joystick() -> void:
	var jc: Vector2 = _joy_center
	var jr: float = JOY_RADIUS
	draw_circle(jc + Vector2(0, 8), jr, Color(0, 0, 0, 0.18))
	draw_circle(jc, jr, Color(0.06, 0.10, 0.18, 0.24))
	draw_arc(jc, jr, 0.0, TAU, 56, Color(0.95, 0.82, 0.42, 0.56), 3.0, true)
	draw_arc(jc, jr * 0.62, 0.0, TAU, 40, Color(0.95, 0.82, 0.42, 0.20), 2.0, true)
	draw_arc(jc, jr - 3.0, deg_to_rad(200.0), deg_to_rad(340.0), 20, Color(1, 1, 1, 0.38), 3.0, true)

	for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
		var d := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-d.y, d.x)
		var tip: Vector2 = jc + d * (jr * 0.82)
		draw_colored_polygon(PackedVector2Array([tip, tip - d * 10.0 - perp * 7.0, tip - d * 10.0 + perp * 7.0]), Color(1, 1, 1, 0.30))

	var kc: Vector2 = _joy_knob
	draw_circle(kc + Vector2(0, 8), JOY_KNOB_R, Color(0, 0, 0, 0.22))
	draw_circle(kc + Vector2(0, 5), JOY_KNOB_R, Color(0.32, 0.22, 0.06, 0.56))
	draw_circle(kc, JOY_KNOB_R, Color(0.98, 0.78, 0.26, 0.38))
	draw_circle(kc, JOY_KNOB_R * 0.72, Color(1.0, 0.92, 0.64, 0.18))
	draw_arc(kc, JOY_KNOB_R, 0.0, TAU, 32, Color(1.0, 0.92, 0.58, 0.86), 3.0, true)
	draw_arc(kc, JOY_KNOB_R * 0.76, deg_to_rad(205.0), deg_to_rad(335.0), 16, Color(1, 1, 1, 0.58), 4.0, true)

	var f := ThemeDB.fallback_font
	if f != null:
		var lbl: String = "BIDIK" if is_launch_phase else "MIRING"
		var sz := f.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
		draw_string(f, Vector2(jc.x - sz.x * 0.5, jc.y + jr + 20.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.95, 0.80, 0.90))


func _draw_3d_glass_buttons() -> void:
	for b in _btns:
		var bd: Dictionary = b as Dictionary
		var bid: String = String(bd["id"])
		if bid != "exit" and not controls_enabled:
			continue

		var c: Vector2 = bd["pos"] as Vector2
		var r: float = float(bd["radius"])
		var base_c: Color = bd["color"] as Color
		var is_down: bool = bool(bd["pressed"])
		var cd_ratio: float = 0.0
		if bid == "primary":
			cd_ratio = primary_cd_ratio
		elif bid == "sec1":
			cd_ratio = sec1_cd_ratio
		var on_cd: bool = (cd_ratio > 0.01)

		var draw_col: Color = base_c.darkened(0.45) if on_cd else base_c
		var press_off: float = 5.0 if is_down else 0.0
		var face_c: Vector2 = c + Vector2(0, press_off)

		if is_down:
			draw_circle(c, r * 1.18, Color(draw_col.r, draw_col.g, draw_col.b, 0.28))
		elif bid == "primary" and not on_cd:
			var pr: float = r + 5.0 + sin(_pulse_t) * 3.0
			draw_arc(c, pr, 0.0, TAU, 36, Color(draw_col.r, draw_col.g, draw_col.b, 0.52), 2.5, true)
		elif bid == "sec2" and sec2_active:
			draw_arc(c, r + 5.0, 0.0, TAU, 32, Color(1.0, 0.92, 0.36, 0.72), 2.6, true)

		# 3D Translucent Glass Dome layers (exact signature look of crate-buddies / 3d-ludo!)
		draw_circle(c + Vector2(0, 12), r * 0.98, Color(0, 0, 0, 0.20))
		draw_circle(c + Vector2(0, 2.0 if is_down else 6.0), r, Color(draw_col.r * 0.35, draw_col.g * 0.35, draw_col.b * 0.35, 0.64))
		draw_circle(face_c, r, Color(draw_col.r, draw_col.g, draw_col.b, 0.58 if is_down else 0.36))
		for k in range(1, 5):
			var kr: float = r * (1.0 - float(k) * 0.16)
			draw_circle(face_c + Vector2(0, -float(k) * 1.4), kr, Color(1, 1, 1, 0.038 + float(k) * 0.008))

		# Sharp 3D Bevel arcs + outer luminous rim + specular crescent highlight
		draw_arc(face_c, r - 1.5, deg_to_rad(190.0), deg_to_rad(350.0), 24, Color(1, 1, 1, 0.82), 3.4, true)
		draw_arc(face_c, r - 1.5, deg_to_rad(10.0), deg_to_rad(170.0), 24, Color(0, 0, 0, 0.34), 3.4, true)
		var rim_c := draw_col.lightened(0.45)
		draw_arc(face_c, r, 0.0, TAU, 40, Color(rim_c.r, rim_c.g, rim_c.b, 0.74), 2.2, true)
		draw_arc(face_c, r * 0.72, deg_to_rad(205.0), deg_to_rad(320.0), 18, Color(1, 1, 1, 0.52), maxf(2.4, r * 0.10), true)

		if on_cd:
			draw_arc(face_c, r + 4.5, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cd_ratio), 32, Color(1.0, 0.92, 0.42, 0.90), 4.0, true)

		var sh := Color(0, 0, 0, 0.32)
		var ic := Color(1, 1, 1, 0.65 if on_cd else 0.98)
		if bid == "primary":
			if is_launch_phase:
				_draw_icon_spin_launch(face_c + Vector2(0, -2.0), r * 0.44, sh, ic)
			else:
				_draw_icon_serbu(face_c + Vector2(0, -2.0), r * 0.44, sh, ic)
			_draw_badge(face_c + Vector2(0, r - 2.0), primary_label, draw_col)
		elif bid == "sec1":
			if sec1_icon == "curve":
				_draw_icon_curve(face_c + Vector2(0, -2.0), r * 0.44, sh, ic)
			else:
				_draw_icon_shield(face_c + Vector2(0, -2.0), r * 0.44, sh, ic)
			_draw_badge(face_c + Vector2(0, r - 1.0), sec1_label, draw_col)
		elif bid == "sec2":
			if sec2_icon == "lock":
				_draw_icon_crosshair(face_c + Vector2(0, -2.0), r * 0.44, sh, ic)
			else:
				_draw_icon_fast(face_c + Vector2(0, -2.0), r * 0.44, sh, ic)
			_draw_badge(face_c + Vector2(0, r - 1.0), sec2_label, draw_col)
		elif bid == "exit":
			_draw_icon_close(face_c, r * 0.36, sh, ic)


func _draw_icon_spin_launch(c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.5) if pass_i == 0 else Vector2.ZERO
		draw_arc(c + o, s * 0.78, -PI * 0.85, PI * 0.35, 22, col, 4.2, true)
		draw_arc(c + o, s * 0.42, PI * 0.1, PI * 1.45, 18, col, 3.6, true)
		var tip := c + o + Vector2(cos(PI * 0.35) * s * 0.78, sin(PI * 0.35) * s * 0.78)
		draw_line(tip, tip + Vector2(-11, -3), col, 4.0)
		draw_line(tip, tip + Vector2(-2, -12), col, 4.0)


func _draw_icon_serbu(c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.5) if pass_i == 0 else Vector2.ZERO
		var pts := PackedVector2Array([
			c + o + Vector2(s * 0.18, -s * 0.92),
			c + o + Vector2(-s * 0.56, s * 0.08),
			c + o + Vector2(s * 0.02, s * 0.08),
			c + o + Vector2(-s * 0.22, s * 0.94),
			c + o + Vector2(s * 0.58, -s * 0.10),
			c + o + Vector2(0.0, -s * 0.10)
		])
		draw_colored_polygon(pts, col)


func _draw_icon_curve(c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.0) if pass_i == 0 else Vector2.ZERO
		draw_arc(c + o + Vector2(0, s * 0.25), s * 0.72, deg_to_rad(205.0), deg_to_rad(335.0), 18, col, 3.6, true)
		var lt := c + o + Vector2(-s * 0.66, -s * 0.06)
		draw_line(lt, lt + Vector2(8, -6), col, 3.2)
		draw_line(lt, lt + Vector2(8, 6), col, 3.2)
		var rt := c + o + Vector2(s * 0.66, -s * 0.06)
		draw_line(rt, rt + Vector2(-8, -6), col, 3.2)
		draw_line(rt, rt + Vector2(-8, 6), col, 3.2)


func _draw_icon_shield(c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.0) if pass_i == 0 else Vector2.ZERO
		var pts := PackedVector2Array([
			c + o + Vector2(0, -s * 0.85),
			c + o + Vector2(s * 0.72, -s * 0.45),
			c + o + Vector2(s * 0.56, s * 0.38),
			c + o + Vector2(0, s * 0.88),
			c + o + Vector2(-s * 0.56, s * 0.38),
			c + o + Vector2(-s * 0.72, -s * 0.45),
			c + o + Vector2(0, -s * 0.85)
		])
		draw_polyline(pts, col, 3.6, true)
		draw_circle(c + o, s * 0.22, col)


func _draw_icon_crosshair(c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.0) if pass_i == 0 else Vector2.ZERO
		draw_arc(c + o, s * 0.68, 0.0, TAU, 28, col, 3.2, true)
		draw_circle(c + o, s * 0.16, col)
		draw_line(c + o + Vector2(0, -s), c + o + Vector2(0, -s * 0.42), col, 3.2)
		draw_line(c + o + Vector2(0, s * 0.42), c + o + Vector2(0, s), col, 3.2)
		draw_line(c + o + Vector2(-s, 0), c + o + Vector2(-s * 0.42, 0), col, 3.2)
		draw_line(c + o + Vector2(s * 0.42, 0), c + o + Vector2(s, 0), col, 3.2)


func _draw_icon_fast(c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.0) if pass_i == 0 else Vector2.ZERO
		for dx in [-s * 0.42, s * 0.14]:
			var pts := PackedVector2Array([
				c + o + Vector2(dx, -s * 0.58),
				c + o + Vector2(dx + s * 0.56, 0.0),
				c + o + Vector2(dx, s * 0.58)
			])
			draw_colored_polygon(pts, col)


func _draw_icon_close(c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 1.8) if pass_i == 0 else Vector2.ZERO
		draw_line(c + o + Vector2(-s, -s), c + o + Vector2(s, s), col, 3.4, true)
		draw_line(c + o + Vector2(s, -s), c + o + Vector2(-s, s), col, 3.4, true)


func _draw_badge(pos: Vector2, label_txt: String, accent: Color) -> void:
	var font := ThemeDB.fallback_font
	if font == null or label_txt == "":
		return
	var tsz := font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 11)
	var w: float = tsz.x + 16.0
	var h: float = 20.0
	var rect := Rect2(pos.x - w * 0.5, pos.y - h * 0.5, w, h)
	draw_rect(rect, Color(0.06, 0.04, 0.03, 0.88), true)
	draw_rect(rect, accent.lightened(0.28), false, 1.6)
	draw_string(font, Vector2(pos.x - tsz.x * 0.5, pos.y + tsz.y * 0.28), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1))


func _draw_rounded_rect(rect: Rect2, radius: float, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	draw_style_box(sb, rect)


func _draw_rounded_border(rect: Rect2, radius: float, col: Color, width: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = col
	sb.set_border_width_all(int(maxf(1.0, width)))
	sb.set_corner_radius_all(int(radius))
	draw_style_box(sb, rect)
