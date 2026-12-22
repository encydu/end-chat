class_name DesignSystem
extends RefCounted

const INK: = Color("f5f5f7")
const MUTED: = Color("98989f")
const PAPER: = Color("111114")
const SURFACE: = Color("1c1c1e")
const VIOLET: = Color("8e7dff")
const VIOLET_DARK: = Color("5546bd")
const MINT: = Color("30d99a")
const CORAL: = Color("ff6b73")
const LINE: = Color("35353a")

static func panel(color: Color = SURFACE, radius: float = 18.0, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box: = StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = int(radius)
	box.corner_radius_top_right = int(radius)
	box.corner_radius_bottom_left = int(radius)
	box.corner_radius_bottom_right = int(radius)
	box.border_width_left = 1 if border.a > 0.0 else 0
	box.border_width_top = 1 if border.a > 0.0 else 0
	box.border_width_right = 1 if border.a > 0.0 else 0
	box.border_width_bottom = 1 if border.a > 0.0 else 0
	box.border_color = border
	box.content_margin_left = 18.0
	box.content_margin_top = 14.0
	box.content_margin_right = 18.0
	box.content_margin_bottom = 14.0
	return box

static func button_style(color: Color, hover: Color) -> Dictionary:
	return {
		"normal": panel(color, 12.0), 
		"hover": panel(hover, 12.0), 
		"pressed": panel(hover.darkened(0.08), 12.0), 
	}

static func apply_button(button: Button, color: Color = SURFACE, hover: Color = PAPER) -> void :
	var styles: = button_style(color, hover)
	for state in styles:
		button.add_theme_stylebox_override(state, styles[state])
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_color_override("font_pressed_color", INK)
	button.add_theme_font_size_override("font_size", 16)
	button.custom_minimum_size.y = 48.0
	button.focus_mode = Control.FOCUS_NONE
