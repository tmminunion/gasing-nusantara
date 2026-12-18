class_name UiTheme
extends RefCounted

# modules/ui/UiTheme.gd — Helper gaya panel & tombol kayu jati + kuningan emas Nusantara.

const COL_TEAK_DARK := Color(0.14, 0.08, 0.05, 0.90)
const COL_TEAK_MID := Color(0.22, 0.13, 0.07, 0.94)
const COL_BRASS := Color(0.92, 0.74, 0.28, 1.0)
const COL_BRASS_DIM := Color(0.68, 0.50, 0.20, 0.85)
const COL_CREAM := Color(0.98, 0.94, 0.84, 1.0)
const COL_SUBTEXT := Color(0.86, 0.78, 0.64, 1.0)
const COL_EMERALD := Color(0.16, 0.62, 0.40, 1.0)
const COL_CRIMSON := Color(0.76, 0.22, 0.18, 1.0)
const COL_AMBER := Color(0.84, 0.54, 0.14, 1.0)


static func make_panel(bg: Color = COL_TEAK_DARK, border: Color = COL_BRASS_DIM, radius: int = 16, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	sb.shadow_size = 8
	return sb


static func style_button(btn: Button, base_col: Color, text_col: Color = COL_CREAM, radius: int = 14, font_size: int = 18) -> void:
	var n := make_panel(base_col, base_col.lightened(0.32), radius, 2)
	var h := make_panel(base_col.lightened(0.10), COL_BRASS, radius, 2)
	var p := make_panel(base_col.darkened(0.14), COL_BRASS, radius, 2)
	var d := make_panel(Color(0.24, 0.20, 0.18, 0.75), Color(0.42, 0.36, 0.32, 0.6), radius, 1)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.96, 0.80))
	btn.add_theme_color_override("font_disabled_color", Color(0.65, 0.60, 0.55))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.focus_mode = Control.FOCUS_NONE


static func make_label(text: String, font_size: int = 18, col: Color = COL_CREAM, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var lb := Label.new()
	lb.text = text
	lb.horizontal_alignment = align
	lb.add_theme_font_size_override("font_size", font_size)
	lb.add_theme_color_override("font_color", col)
	lb.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.02, 0.85))
	lb.add_theme_constant_override("outline_size", 3)
	return lb


static func make_stat_bar(value: float, max_val: float, fill_col: Color, height_px: int = 12) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = max_val
	pb.value = value
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, height_px)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.05, 0.03, 0.85)
	bg.set_corner_radius_all(maxi(3, height_px / 2))
	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_col
	fg.set_corner_radius_all(maxi(3, height_px / 2))
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fg)
	return pb
