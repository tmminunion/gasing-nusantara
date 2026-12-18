class_name GlassHudRenderer
extends RefCounted

# modules/ui/GlassHudRenderer.gd — Renderer Vektor 2D Murni untuk Kontrol Kaca 3D Transparan yang Informatif.
# Menampilkan label MU/AI pada bar kanan, zona ★ EMAS/LEPAS!, peringatan Tangkis berkedip, & sisa detik cooldown!


static func draw_all(c: GasingHudControls) -> void:
	draw_power_bar(c)
	if c.controls_enabled:
		draw_joystick(c)
	draw_buttons(c)


static func draw_power_bar(c: GasingHudControls) -> void:
	var r: Rect2 = c.bar_rect
	var rad: float = 18.0
	var font := ThemeDB.fallback_font

	_draw_rounded_rect(c, Rect2(r.position + Vector2(3, 6), r.size), rad, Color(0.0, 0.0, 0.0, 0.28))
	_draw_rounded_rect(c, r, rad, Color(0.06, 0.08, 0.14, 0.48))

	var inner := Rect2(r.position + Vector2(7, 30), Vector2(r.size.x - 14.0, maxf(60.0, r.size.y - 60.0)))
	_draw_rounded_rect(c, inner, 11.0, Color(0.03, 0.04, 0.08, 0.62))

	var v: float = clampf(c.bar_value, 0.0, 1.0)
	var in_sweet: bool = (not c.bar_mode_rpm and v >= c.bar_sweet_lo and v <= c.bar_sweet_hi)
	var fill_h: float = inner.size.y * v
	if fill_h > 2.0:
		var fill_col: Color
		if c.bar_mode_rpm:
			fill_col = Color(0.20, 0.88, 0.56, 0.86) if v > 0.48 else (Color(1.0, 0.72, 0.18, 0.90) if v > 0.24 else Color(0.96, 0.24, 0.20, 0.92))
		elif in_sweet:
			fill_col = Color(1.0, 0.84, 0.18, 0.96)
		elif v > c.bar_sweet_hi:
			fill_col = Color(0.96, 0.28, 0.20, 0.90)
		else:
			fill_col = Color(0.24, 0.84, 0.56, 0.84)

		var fill_rect := Rect2(inner.position.x, inner.end.y - fill_h, inner.size.x, fill_h)
		_draw_rounded_rect(c, fill_rect, 9.0, fill_col)
		var gloss := Rect2(fill_rect.position.x + 4.0, fill_rect.position.y + 3.0, 8.0, maxf(0.0, fill_rect.size.y - 6.0))
		_draw_rounded_rect(c, gloss, 4.0, Color(1.0, 1.0, 1.0, 0.36))

	if not c.bar_mode_rpm:
		var y_hi: float = inner.end.y - inner.size.y * c.bar_sweet_hi
		var y_lo: float = inner.end.y - inner.size.y * c.bar_sweet_lo
		var sw_rect := Rect2(inner.position.x - 3.0, y_hi, inner.size.x + 6.0, maxf(8.0, y_lo - y_hi))
		var pulse_a: float = (0.48 if in_sweet else 0.28) + 0.14 * sin(c.pulse_t)
		c.draw_rect(sw_rect, Color(1.0, 0.86, 0.20, pulse_a), true)
		c.draw_rect(sw_rect, Color(1.0, 0.96, 0.52, 0.96), false, 3.0 if in_sweet else 2.4)
		var sw_mid_y: float = (y_hi + y_lo) * 0.5
		var tag_txt: String = "★ LEPAS!" if (c.is_charging_bar and in_sweet) else "★ EMAS"
		_draw_badge(c, Vector2(r.position.x - 44.0, sw_mid_y), tag_txt, Color(1.0, 0.84, 0.22), 11)

	if c.bar_mode_rpm and c.bar_rival_value >= 0.0:
		var rv: float = clampf(c.bar_rival_value, 0.0, 1.0)
		var ry: float = inner.end.y - inner.size.y * rv
		c.draw_line(Vector2(r.position.x - 4.0, ry), Vector2(r.end.x + 2.0, ry), Color(1.0, 0.28, 0.20, 0.96), 3.6, true)
		var tri := PackedVector2Array([
			Vector2(r.position.x - 2.0, ry),
			Vector2(r.position.x - 14.0, ry - 6.5),
			Vector2(r.position.x - 14.0, ry + 6.5)
		])
		c.draw_colored_polygon(tri, Color(1.0, 0.30, 0.22, 0.96))
		if font != null:
			c.draw_string(font, Vector2(r.position.x - 34.0, ry + 4.0), "AI", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.50, 0.42))

	var needle_y: float = inner.end.y - fill_h
	c.draw_line(Vector2(r.position.x + 2.0, needle_y), Vector2(r.end.x - 2.0, needle_y), Color(1.0, 1.0, 1.0, 0.96), 4.2, true)
	if c.bar_mode_rpm and font != null:
		c.draw_string(font, Vector2(r.position.x - 36.0, needle_y + 4.0), "MU", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.54, 0.98, 0.74))

	c.draw_rect(Rect2(r.position + Vector2(3.0, 12.0), Vector2(4.5, maxf(10.0, r.size.y - 24.0))), Color(1.0, 1.0, 1.0, 0.22), true)
	var border_col: Color = Color(1.0, 0.88, 0.32, 0.96) if in_sweet else Color(0.75, 0.92, 1.0, 0.64)
	_draw_rounded_border(c, r, rad, border_col, 2.8 if in_sweet else 2.4)

	if font != null:
		var t1 := font.get_string_size(c.bar_label_top, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
		c.draw_string(font, Vector2(r.get_center().x - t1.x * 0.5, r.position.y + 20.0), c.bar_label_top, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.92, 0.62))
		var t2 := font.get_string_size(c.bar_value_text, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
		c.draw_string(font, Vector2(r.get_center().x - t2.x * 0.5, r.end.y - 9.0), c.bar_value_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 1.0, 1.0, 0.96))


static func draw_joystick(c: GasingHudControls) -> void:
	var jc: Vector2 = c.joy_center
	var jr: float = GasingHudControls.JOY_RADIUS
	c.draw_circle(jc + Vector2(0, 9), jr, Color(0, 0, 0, 0.20))
	c.draw_circle(jc, jr, Color(0.06, 0.10, 0.18, 0.30))
	c.draw_arc(jc, jr, 0.0, TAU, 56, Color(0.95, 0.82, 0.42, 0.64), 3.5, true)
	c.draw_arc(jc, jr * 0.62, 0.0, TAU, 40, Color(0.95, 0.82, 0.42, 0.22), 2.2, true)
	c.draw_arc(jc, jr - 3.5, deg_to_rad(200.0), deg_to_rad(340.0), 22, Color(1, 1, 1, 0.42), 3.6, true)

	for ang in [0.0, PI * 0.5, PI, PI * 1.5]:
		var d := Vector2(cos(ang), sin(ang))
		var perp := Vector2(-d.y, d.x)
		var tip: Vector2 = jc + d * (jr * 0.83)
		c.draw_colored_polygon(PackedVector2Array([tip, tip - d * 12.0 - perp * 8.5, tip - d * 12.0 + perp * 8.5]), Color(1, 1, 1, 0.36))

	var kc: Vector2 = c.joy_knob
	var kr: float = GasingHudControls.JOY_KNOB_R
	c.draw_circle(kc + Vector2(0, 9), kr, Color(0, 0, 0, 0.24))
	c.draw_circle(kc + Vector2(0, 5.5), kr, Color(0.32, 0.22, 0.06, 0.58))
	c.draw_circle(kc, kr, Color(0.98, 0.78, 0.26, 0.44))
	c.draw_circle(kc, kr * 0.72, Color(1.0, 0.92, 0.64, 0.22))
	c.draw_arc(kc, kr, 0.0, TAU, 36, Color(1.0, 0.92, 0.58, 0.88), 3.4, true)
	c.draw_arc(kc, kr * 0.76, deg_to_rad(205.0), deg_to_rad(335.0), 18, Color(1, 1, 1, 0.60), 4.5, true)

	var lbl: String = "BIDIK" if c.is_launch_phase else "GERAK"
	_draw_badge(c, Vector2(jc.x, jc.y + jr + 16.0), lbl, Color(0.95, 0.80, 0.34), 12)


static func draw_buttons(c: GasingHudControls) -> void:
	for b in c.btns:
		var bd: Dictionary = b as Dictionary
		var bid: String = String(bd["id"])
		if bid == "fast" and not c.show_fast_btn:
			continue
		if bid != "exit" and bid != "fast" and not c.controls_enabled:
			continue

		var pos: Vector2 = bd["pos"] as Vector2
		var r: float = float(bd["radius"])
		var base_c: Color = bd["color"] as Color
		var is_down: bool = bool(bd["pressed"])
		var cd_ratio: float = 0.0
		var cd_sec: float = 0.0
		var disabled_dim: bool = false
		if bid == "primary":
			cd_ratio = c.primary_cd_ratio
			cd_sec = c.primary_cd_sec
		elif bid == "sec1":
			cd_ratio = c.sec1_cd_ratio
			cd_sec = c.sec1_cd_sec
		elif bid == "sec2" and c.sec2_icon == "jurus" and not c.sec2_ready:
			disabled_dim = true
		var on_cd: bool = (cd_ratio > 0.01)

		var draw_col: Color = base_c.darkened(0.46) if (on_cd or disabled_dim) else base_c
		if bid == "sec1" and c.sec1_alert_glow and not on_cd:
			draw_col = Color(0.24, 0.96, 1.0)
		var face_c: Vector2 = pos + Vector2(0, 6.0 if is_down else 0.0)

		_draw_button_halo(c, bid, pos, r, draw_col, is_down, on_cd)
		_draw_glass_dome(c, pos, face_c, r, draw_col, is_down)

		if on_cd:
			c.draw_arc(face_c, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cd_ratio), 36, Color(1.0, 0.92, 0.42, 0.92), 4.8, true)
		elif bid == "sec2" and c.sec2_icon == "jurus":
			var gr: float = clampf(c.sec2_gauge_ratio, 0.0, 1.0)
			if gr > 0.01:
				var gcol: Color = Color(1.0, 0.86, 0.24, 0.98) if c.sec2_ready else Color(0.92, 0.48, 1.0, 0.90)
				c.draw_arc(face_c, r + 5.0, -PI * 0.5, -PI * 0.5 + TAU * gr, 36, gcol, 5.2, true)

		var sh := Color(0, 0, 0, 0.34)
		var ic := Color(1, 1, 1, 0.42 if on_cd else (0.60 if disabled_dim else 0.98))
		_draw_button_icon_and_badge(c, bid, face_c, r, draw_col, sh, ic)

		if on_cd and cd_sec > 0.05:
			var f := ThemeDB.fallback_font
			if f != null:
				var cd_txt: String = "%.1fd" % cd_sec
				var tsz := f.get_string_size(cd_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, 20)
				c.draw_string(f, Vector2(face_c.x - tsz.x * 0.5 + 1.5, face_c.y + 8.5), cd_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0, 0, 0, 0.82))
				c.draw_string(f, Vector2(face_c.x - tsz.x * 0.5, face_c.y + 7.0), cd_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1.0, 0.95, 0.64))


static func _draw_button_halo(c: GasingHudControls, bid: String, pos: Vector2, r: float, draw_col: Color, is_down: bool, on_cd: bool) -> void:
	if is_down:
		c.draw_circle(pos, r * 1.18, Color(draw_col.r, draw_col.g, draw_col.b, 0.30))
	elif bid == "primary" and not on_cd:
		var pr: float = r + 6.0 + sin(c.pulse_t) * (4.5 if c.primary_crit_glow else 3.0)
		c.draw_arc(pos, pr, 0.0, TAU, 40, Color(draw_col.r, draw_col.g, draw_col.b, 0.78 if c.primary_crit_glow else 0.54), 3.8 if c.primary_crit_glow else 2.8, true)
	elif bid == "sec1" and (c.sec1_active or (c.sec1_alert_glow and not on_cd)):
		var pulse_r: float = r + 7.0 + sin(c.pulse_t * 2.2) * (6.5 if c.sec1_alert_glow else 2.0)
		var ring_c: Color = Color(1.0, 0.88, 0.24, 0.96) if c.sec1_alert_glow else Color(0.42, 0.98, 1.0, 0.92)
		c.draw_arc(pos, pulse_r, 0.0, TAU, 36, ring_c, 5.2 if c.sec1_alert_glow else 4.2, true)
	elif bid == "sec2" and c.sec2_icon == "jurus" and c.sec2_ready:
		var jr_p: float = r + 6.0 + sin(c.pulse_t * 1.4) * 5.0
		c.draw_arc(pos, jr_p, 0.0, TAU, 40, Color(1.0, 0.84, 0.24, 0.92), 4.5, true)
	elif bid == "fast" and c.fast_active:
		c.draw_arc(pos, r + 5.0, 0.0, TAU, 32, Color(1.0, 0.92, 0.36, 0.84), 3.0, true)


static func _draw_glass_dome(c: GasingHudControls, pos: Vector2, face_c: Vector2, r: float, draw_col: Color, is_down: bool) -> void:
	c.draw_circle(pos + Vector2(0, 14), r * 0.98, Color(0, 0, 0, 0.22))
	c.draw_circle(pos + Vector2(0, 2.5 if is_down else 7.0), r, Color(draw_col.r * 0.34, draw_col.g * 0.34, draw_col.b * 0.34, 0.66))
	c.draw_circle(face_c, r, Color(draw_col.r, draw_col.g, draw_col.b, 0.60 if is_down else 0.38))
	for k in range(1, 5):
		var kr: float = r * (1.0 - float(k) * 0.16)
		c.draw_circle(face_c + Vector2(0, -float(k) * 1.6), kr, Color(1, 1, 1, 0.040 + float(k) * 0.009))
	c.draw_arc(face_c, r - 1.8, deg_to_rad(190.0), deg_to_rad(350.0), 28, Color(1, 1, 1, 0.84), 4.0, true)
	c.draw_arc(face_c, r - 1.8, deg_to_rad(10.0), deg_to_rad(170.0), 28, Color(0, 0, 0, 0.36), 4.0, true)
	var rim_c := draw_col.lightened(0.46)
	c.draw_arc(face_c, r, 0.0, TAU, 44, Color(rim_c.r, rim_c.g, rim_c.b, 0.78), 2.6, true)
	c.draw_arc(face_c, r * 0.72, deg_to_rad(205.0), deg_to_rad(320.0), 20, Color(1, 1, 1, 0.54), maxf(3.0, r * 0.10), true)


static func _draw_button_icon_and_badge(c: GasingHudControls, bid: String, face_c: Vector2, r: float, draw_col: Color, sh: Color, ic: Color) -> void:
	if bid == "primary":
		if c.is_launch_phase:
			_icon_spin_launch(c, face_c + Vector2(0, -3.0), r * 0.46, sh, ic)
		else:
			_icon_serang(c, face_c + Vector2(0, -3.0), r * 0.48, sh, ic)
		_draw_badge(c, face_c + Vector2(0, r - 2.0), c.primary_label, draw_col, 14)
	elif bid == "sec1":
		if c.sec1_icon == "curve":
			_icon_curve(c, face_c + Vector2(0, -3.0), r * 0.46, sh, ic)
		else:
			_icon_shield(c, face_c + Vector2(0, -3.0), r * 0.48, sh, ic)
		_draw_badge(c, face_c + Vector2(0, r - 1.0), c.sec1_label, draw_col, 13)
	elif bid == "sec2":
		if c.sec2_icon == "lock":
			_icon_crosshair(c, face_c + Vector2(0, -3.0), r * 0.46, sh, ic)
		else:
			_icon_jurus(c, face_c + Vector2(0, -3.0), r * 0.48, sh, ic)
		_draw_badge(c, face_c + Vector2(0, r - 1.0), c.sec2_label, draw_col, 13)
	elif bid == "fast":
		_icon_fast(c, face_c, r * 0.42, sh, ic)
		_draw_badge(c, face_c + Vector2(0, r + 1.0), "1×" if c.fast_active else "2×", draw_col, 11)
	elif bid == "exit":
		_icon_close(c, face_c, r * 0.36, sh, ic)


static func _icon_spin_launch(canvas: CanvasItem, c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 3.0) if pass_i == 0 else Vector2.ZERO
		canvas.draw_arc(c + o, s * 0.78, -PI * 0.85, PI * 0.35, 24, col, 5.2, true)
		canvas.draw_arc(c + o, s * 0.42, PI * 0.1, PI * 1.45, 20, col, 4.4, true)
		var tip := c + o + Vector2(cos(PI * 0.35) * s * 0.78, sin(PI * 0.35) * s * 0.78)
		canvas.draw_line(tip, tip + Vector2(-14, -4), col, 4.8)
		canvas.draw_line(tip, tip + Vector2(-3, -15), col, 4.8)


static func _icon_serang(canvas: CanvasItem, c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 3.0) if pass_i == 0 else Vector2.ZERO
		var pts := PackedVector2Array([
			c + o + Vector2(s * 0.20, -s * 0.94),
			c + o + Vector2(-s * 0.60, s * 0.08),
			c + o + Vector2(s * 0.02, s * 0.08),
			c + o + Vector2(-s * 0.24, s * 0.96),
			c + o + Vector2(s * 0.62, -s * 0.10),
			c + o + Vector2(0.0, -s * 0.10)
		])
		canvas.draw_colored_polygon(pts, col)


static func _icon_jurus(canvas: CanvasItem, c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.5) if pass_i == 0 else Vector2.ZERO
		var pts := PackedVector2Array()
		for i in range(16):
			var ang: float = (float(i) / 16.0) * TAU - PI * 0.5
			var rr: float = s * (0.94 if (i % 2 == 0) else 0.42)
			pts.append(c + o + Vector2(cos(ang) * rr, sin(ang) * rr))
		canvas.draw_colored_polygon(pts, col)


static func _icon_curve(canvas: CanvasItem, c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.5) if pass_i == 0 else Vector2.ZERO
		canvas.draw_arc(c + o + Vector2(0, s * 0.25), s * 0.74, deg_to_rad(205.0), deg_to_rad(335.0), 20, col, 4.6, true)
		var lt := c + o + Vector2(-s * 0.68, -s * 0.06)
		canvas.draw_line(lt, lt + Vector2(11, -8), col, 4.0)
		canvas.draw_line(lt, lt + Vector2(11, 8), col, 4.0)
		var rt := c + o + Vector2(s * 0.68, -s * 0.06)
		canvas.draw_line(rt, rt + Vector2(-11, -8), col, 4.0)
		canvas.draw_line(rt, rt + Vector2(-11, 8), col, 4.0)


static func _icon_shield(canvas: CanvasItem, c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.5) if pass_i == 0 else Vector2.ZERO
		var pts := PackedVector2Array([
			c + o + Vector2(0, -s * 0.88),
			c + o + Vector2(s * 0.76, -s * 0.46),
			c + o + Vector2(s * 0.58, s * 0.40),
			c + o + Vector2(0, s * 0.90),
			c + o + Vector2(-s * 0.58, s * 0.40),
			c + o + Vector2(-s * 0.76, -s * 0.46),
			c + o + Vector2(0, -s * 0.88)
		])
		canvas.draw_polyline(pts, col, 4.8, true)
		canvas.draw_circle(c + o, s * 0.24, col)


static func _icon_crosshair(canvas: CanvasItem, c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.5) if pass_i == 0 else Vector2.ZERO
		canvas.draw_arc(c + o, s * 0.68, 0.0, TAU, 30, col, 4.2, true)
		canvas.draw_circle(c + o, s * 0.18, col)
		canvas.draw_line(c + o + Vector2(0, -s), c + o + Vector2(0, -s * 0.42), col, 4.2)
		canvas.draw_line(c + o + Vector2(0, s * 0.42), c + o + Vector2(0, s), col, 4.2)
		canvas.draw_line(c + o + Vector2(-s, 0), c + o + Vector2(-s * 0.42, 0), col, 4.2)
		canvas.draw_line(c + o + Vector2(s * 0.42, 0), c + o + Vector2(s, 0), col, 4.2)


static func _icon_fast(canvas: CanvasItem, c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.0) if pass_i == 0 else Vector2.ZERO
		for dx in [-s * 0.42, s * 0.14]:
			var pts := PackedVector2Array([
				c + o + Vector2(dx, -s * 0.58),
				c + o + Vector2(dx + s * 0.56, 0.0),
				c + o + Vector2(dx, s * 0.58)
			])
			canvas.draw_colored_polygon(pts, col)


static func _icon_close(canvas: CanvasItem, c: Vector2, s: float, sh: Color, ic: Color) -> void:
	for pass_i in range(2):
		var col: Color = sh if pass_i == 0 else ic
		var o: Vector2 = Vector2(0, 2.0) if pass_i == 0 else Vector2.ZERO
		canvas.draw_line(c + o + Vector2(-s, -s), c + o + Vector2(s, s), col, 4.0, true)
		canvas.draw_line(c + o + Vector2(s, -s), c + o + Vector2(-s, s), col, 4.0, true)


static func _draw_badge(canvas: CanvasItem, pos: Vector2, label_txt: String, accent: Color, fsize: int = 13) -> void:
	var font := ThemeDB.fallback_font
	if font == null or label_txt == "":
		return
	var tsz := font.get_string_size(label_txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
	var w: float = tsz.x + 18.0
	var h: float = float(fsize) + 10.0
	var rect := Rect2(pos.x - w * 0.5, pos.y - h * 0.5, w, h)
	canvas.draw_rect(rect, Color(0.05, 0.04, 0.03, 0.90), true)
	canvas.draw_rect(rect, accent.lightened(0.30), false, 2.0)
	canvas.draw_string(font, Vector2(pos.x - tsz.x * 0.5, pos.y + tsz.y * 0.28), label_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, Color(1, 1, 1))


static func _draw_rounded_rect(canvas: CanvasItem, rect: Rect2, radius: float, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	canvas.draw_style_box(sb, rect)


static func _draw_rounded_border(canvas: CanvasItem, rect: Rect2, radius: float, col: Color, width: float) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = col
	sb.set_border_width_all(int(maxf(1.0, width)))
	sb.set_corner_radius_all(int(radius))
	canvas.draw_style_box(sb, rect)
