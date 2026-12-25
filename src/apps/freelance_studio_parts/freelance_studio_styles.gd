extends RefCounted
# Gaya dan factory widget kecil untuk FreelanceStudioScreen (dipindah dari
# freelance_studio_screen.gd tanpa perubahan perilaku).

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")

const ACCENT:= Color(0.588, 0.365, 0.898, 1.0)
const POSITIVE:= Color(0.204, 0.78, 0.451, 1.0)
const TEXT_SCALE:= 1.55

static func radius(design_radius: int) -> int:
	return int(round(design_radius * TEXT_SCALE))

static func font_size(design_size: int) -> int:
	return int(round(design_size * TEXT_SCALE))

static func make_label(text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", int(round(font_size * TEXT_SCALE)))
	label.add_theme_color_override("font_color", color)
	return label

static func make_rule() -> Control:
	var rule:= ColorRect.new()
	rule.color = EndChatTheme.SEPARATOR
	rule.custom_minimum_size.y = 1.6
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rule

static func bold_font(host) -> Font:
	var font: Font = host.get_theme_default_font()
	if font == null:
		return null
	var variation:= FontVariation.new()
	variation.base_font = font
	variation.variation_embolden = 0.5
	return variation

static func panel_style(color: Color, radius: int, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(round(radius * TEXT_SCALE)))
	if border.a > 0.0:
		style.set_border_width_all(1)
		style.border_color = border
	return style

static func segment_style(bg: Color, border: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(int(round(10 * TEXT_SCALE)))
	style.set_border_width_all(1)
	style.border_color = border
	style.content_margin_left = 21.7
	style.content_margin_right = 21.7
	style.content_margin_top = 10.8
	style.content_margin_bottom = 10.8
	return style

static func button_style(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(int(round(11 * TEXT_SCALE)))
	style.content_margin_left = 34.1
	style.content_margin_right = 34.1
	style.content_margin_top = 15.5
	style.content_margin_bottom = 15.5
	if width > 0:
		style.set_border_width_all(width)
		style.border_color = border
	return style

static func card_style(selected: bool) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(ACCENT, 0.14) if selected else EndChatTheme.SURFACE_RAISED
	style.set_corner_radius_all(int(round(14 * TEXT_SCALE)))
	style.set_border_width_all(1)
	style.border_color = Color(ACCENT, 0.7) if selected else Color(1.0, 1.0, 1.0, 0.07)
	return style

static func card_style_hover() -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = EndChatTheme.SURFACE_HOVER
	style.set_corner_radius_all(int(round(14 * TEXT_SCALE)))
	style.set_border_width_all(1)
	style.border_color = Color(ACCENT, 0.32)
	return style

static func chrome_style() -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(0.106, 0.11, 0.125, 1.0)
	style.set_corner_radius_all(int(round(16 * TEXT_SCALE)))
	style.set_border_width_all(1)
	style.border_color = Color(1.0, 1.0, 1.0, 0.09)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 18
	style.shadow_offset = Vector2(0.0, 8.0)
	style.content_margin_left = 12.4
	style.content_margin_right = 12.4
	style.content_margin_top = 9.3
	style.content_margin_bottom = 12.4
	return style

static func make_app_icon() -> Control:
	var icon:= TextureRect.new()
	icon.custom_minimum_size = Vector2(110.5, 110.5)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = load("res://assets/app_icons/wixel.png")
	return icon

static func make_dot(tint: Color, side: float = 17.0) -> Control:
	var dot:= Panel.new()
	dot.custom_minimum_size = Vector2(side, side)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_stylebox_override("panel", panel_style(tint, int(side * 0.5)))
	return dot

static func make_chip(text: String, tint: Color, with_dot: bool = false) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.add_theme_stylebox_override("panel", panel_style(Color(tint, 0.18), 9, Color(tint, 0.4)))

	var margin:= UiKit.pad(panel, 16, 5, 16, 6)

	var row:= UiKit.row(margin, 11)
	if with_dot:
		row.add_child(make_dot(tint, 14.0))
	row.add_child(make_label(text, 13, tint))

	return panel

static func make_notice(host, title: String, body: String) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", panel_style(EndChatTheme.SURFACE_RAISED, 12))

	var column:= UiKit.column(UiKit.pad(panel, 25, 25, 25, 28), 9)

	var heading:= make_label(title, 16, EndChatTheme.LABEL)
	heading.add_theme_font_override("font", host._bold_font())
	column.add_child(heading)

	var text:= make_label(body, 14, EndChatTheme.LABEL_TERTIARY)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(text)

	return panel

static func make_segment(text: String) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 58.9
	button.add_theme_font_size_override("font_size", int(round(14 * TEXT_SCALE)))
	style_segment(button, false, ACCENT)
	return button

static func style_segment(button: Button, active: bool, tint: Color) -> void:
	if button == null:
		return
	var bg:= Color(tint, 0.24) if active else Color(1.0, 1.0, 1.0, 0.05)
	var border:= Color(tint, 0.7) if active else Color(1.0, 1.0, 1.0, 0.09)
	button.add_theme_stylebox_override("normal", segment_style(bg, border))
	button.add_theme_stylebox_override("hover", segment_style(bg.lightened(0.06), Color(tint, 0.55)))
	button.add_theme_stylebox_override("pressed", segment_style(Color(tint, 0.3), Color(tint, 0.8)))
	var ink:= EndChatTheme.LABEL if active else EndChatTheme.LABEL_SECONDARY
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", EndChatTheme.LABEL)
	button.add_theme_color_override("font_pressed_color", EndChatTheme.LABEL)

static func make_button(text: String, tint: Color, primary: bool) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 71.3
	button.add_theme_font_size_override("font_size", int(round(16 * TEXT_SCALE)))

	if primary:
		button.add_theme_stylebox_override("normal", button_style(tint, tint, 0))
		button.add_theme_stylebox_override("hover", button_style(tint.lightened(0.1), tint, 0))
		button.add_theme_stylebox_override("pressed", button_style(tint.darkened(0.14), tint, 0))
		button.add_theme_stylebox_override("disabled", button_style(Color(tint, 0.22), Color(tint, 0.28), 1))
		var ink:= Color(0.06, 0.07, 0.09, 1.0) if tint.get_luminance() > 0.55 else Color(1, 1, 1, 1)
		button.add_theme_color_override("font_color", ink)
		button.add_theme_color_override("font_hover_color", ink)
		button.add_theme_color_override("font_pressed_color", ink)
		button.add_theme_color_override("font_disabled_color", Color(1.0, 1.0, 1.0, 0.38))
	else:
		button.add_theme_stylebox_override("normal", button_style(Color(tint, 0.12), Color(tint, 0.4), 1))
		button.add_theme_stylebox_override("hover", button_style(Color(tint, 0.2), Color(tint, 0.55), 1))
		button.add_theme_stylebox_override("pressed", button_style(Color(tint, 0.28), Color(tint, 0.7), 1))
		button.add_theme_color_override("font_color", tint)
		button.add_theme_color_override("font_hover_color", tint.lightened(0.2))
		button.add_theme_color_override("font_pressed_color", tint)

	return button
