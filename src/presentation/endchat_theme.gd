extends RefCounted

const SURFACE:= Color("151518")
const SURFACE_GROUPED:= Color("0b0b0d")
const SURFACE_RAISED:= Color("232326")
const SURFACE_HOVER:= Color("303036")
const SURFACE_PRESSED:= Color("3a3a42")
const FILL:= Color("2a2a2e")
const FILL_STRONG:= Color("3a3a40")
const LABEL:= Color("f5f5f7")
const LABEL_SOFT:= Color("dedee3")
const LABEL_SECONDARY:= Color("b5b5bd")
const LABEL_TERTIARY:= Color("8e8e98")
const LABEL_QUATERNARY:= Color("90909a")
const ON_ACCENT:= Color.WHITE
const SEPARATOR:= Color("34343a")
const SEPARATOR_STRONG:= Color("4a4a52")
const BLUE:= Color("4b78d1")
const BLUE_TEXT:= Color("365eb6")
const GREEN:= Color("3b9f7d")
const INDIGO:= Color("6657d9")
const ORANGE:= Color("db794f")
const PINK:= Color("d95d82")
const PURPLE:= Color("8856c5")
const RED:= Color("d94b55")
const RED_FILL:= Color("bd3946")
const TEAL:= Color("268e91")
const YELLOW:= Color("b88a24")
const GRAY:= Color("96969f")
const SCRIM:= Color(0.04, 0.03, 0.07, 0.72)
const FOCUS:= Color("9db4ff")
const FOCUS_WIDTH:= 2
const ACCENT_TEXT:= Color.WHITE
const ACCENT_FILL_CAP:= 0.10
const ACCENT_HOVER_CAP:= 0.16
const ACCENT_PRESSED_CAP:= 0.085
const CORNER_SMALL:= 10
const CORNER_MEDIUM:= 14
const CORNER_LARGE:= 18

static func palette(name: String) -> Dictionary:
	var accents:= {
		"wallet": INDIGO, "crypto": GREEN, "browser": BLUE_TEXT,
		"mail": BLUE_TEXT, "freelance_studio": PURPLE, "story_tree": INDIGO,
	}
	return {"background": SURFACE_GROUPED, "header": SURFACE, "rule": SEPARATOR, "title": LABEL, "subtitle": LABEL_TERTIARY, "accent": accents.get(name, INDIGO)}

static func accent(name: String) -> Color:
	return palette(name).accent

static func surface(raised: bool = false) -> Color:
	return SURFACE_RAISED if raised else SURFACE

static func text_primary() -> Color:
	return LABEL

static func hairline() -> Color:
	return SEPARATOR

static func paint_screen(root: Control, palette: String) -> void:
	if root == null:
		return
	root.add_theme_color_override("font_color", text_primary())
	style_scroll_bars(root)

static func style_scroll_bars(_root: Node) -> void:
	pass

static func filled_button_style(bg: Color, radius: int = CORNER_MEDIUM) -> StyleBoxFlat:
	return _box(bg, radius)

static func control_style(state: String = "normal", radius: int = CORNER_MEDIUM) -> StyleBoxFlat:
	var color:= SURFACE
	if state == "hover": color = SURFACE_HOVER
	elif state == "pressed": color = SURFACE_PRESSED
	return _box(color, radius, SEPARATOR)

static func focus_style(radius: int = CORNER_MEDIUM) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = Color.TRANSPARENT
	box.draw_center = false
	box.set_corner_radius_all(radius)
	box.set_border_width_all(FOCUS_WIDTH)
	box.border_color = FOCUS
	box.set_expand_margin_all(2.0)
	return box

static func readable_fill(tint: Color, max_luminance: float = ACCENT_FILL_CAP) -> Color:
	# Teks putih di atas tint terang gagal WCAG AA (1,42-3,99:1). Gelapkan tint sampai
	# luminance linear <= max_luminance supaya putih selalu >= 4,5:1 (cap 0,16 -> 5,0:1).
	var fill:= Color(tint.r, tint.g, tint.b, 1.0)
	var guard:= 0
	while fill.srgb_to_linear().get_luminance() > max_luminance and guard < 64:
		fill = fill.darkened(0.05)
		guard += 1
	return fill

static func apply_control_button(button: Button, radius: int = CORNER_MEDIUM) -> void:
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, control_style(state, radius))
	button.add_theme_stylebox_override("focus", focus_style(radius))
	button.add_theme_color_override("font_color", LABEL)
	button.add_theme_color_override("font_hover_color", LABEL)
	button.add_theme_color_override("font_pressed_color", LABEL)
	button.add_theme_color_override("font_hover_pressed_color", LABEL)
	button.add_theme_color_override("font_focus_color", LABEL)

static func apply_accent_button(button: Button, tint: Color = BLUE, radius: int = CORNER_MEDIUM) -> void:
	var base:= Color(tint.r, tint.g, tint.b, 1.0)
	button.add_theme_stylebox_override("normal", _box(readable_fill(base, ACCENT_FILL_CAP), radius))
	button.add_theme_stylebox_override("hover", _box(readable_fill(base.lightened(0.14), ACCENT_HOVER_CAP), radius))
	button.add_theme_stylebox_override("pressed", _box(readable_fill(base.darkened(0.14), ACCENT_PRESSED_CAP), radius))
	button.add_theme_stylebox_override("focus", focus_style(radius))
	button.add_theme_color_override("font_color", ACCENT_TEXT)
	button.add_theme_color_override("font_hover_color", ACCENT_TEXT)
	button.add_theme_color_override("font_pressed_color", ACCENT_TEXT)
	button.add_theme_color_override("font_hover_pressed_color", ACCENT_TEXT)
	button.add_theme_color_override("font_focus_color", ACCENT_TEXT)

static func field_style(focused: bool = false) -> StyleBoxFlat:
	return _box(SURFACE_RAISED, CORNER_SMALL, FOCUS if focused else SEPARATOR)

static func apply_line_edit(line_edit: LineEdit) -> void:
	line_edit.add_theme_stylebox_override("normal", field_style(false))
	line_edit.add_theme_stylebox_override("focus", field_style(true))
	line_edit.add_theme_color_override("font_color", LABEL)
	line_edit.add_theme_color_override("font_placeholder_color", LABEL_TERTIARY)

static func _box(color: Color, radius: int, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	return box
