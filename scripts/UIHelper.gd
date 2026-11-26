extends RefCounted
class_name UIHelper

const TEXT := Color(0.94, 0.94, 0.88)
const GOLD := Color(0.92, 0.76, 0.32)
const GREEN := Color(0.10, 0.30, 0.21)


static func panel(pos: Vector2, size: Vector2, color: Color = Color(0.02, 0.09, 0.06, 0.88)) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = size
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func label(text: String, pos: Vector2, size: Vector2, font_size: int = 18,
		color: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.size = size
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(text: String, pos: Vector2, size: Vector2,
		bg: Color = GREEN, font_size: int = 17) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", font_size)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.57, 0.55))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg
	normal.set_corner_radius_all(7)
	normal.set_border_width_all(1)
	normal.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.45)
	normal.content_margin_left = 6.0
	normal.content_margin_right = 6.0

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.18)
	hover.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.9)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.22)

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.14, 0.16, 0.15, 0.9)
	disabled.border_color = Color(0.3, 0.3, 0.3, 0.5)

	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	return b
