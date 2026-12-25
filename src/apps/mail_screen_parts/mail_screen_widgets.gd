extends RefCounted

# Factory widget & style kotak surat MailScreen (dipindah dari mail_screen.gd, perilaku sama).
# Semua fungsi statis menerima host (MailScreen) sebagai parameter pertama bila perlu.

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")

static func _make_avatar(host, text: String, tint: Color, side: float = 71.0) -> Control:
	var panel:= PanelContainer.new()
	panel.custom_minimum_size = Vector2(side, side)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", host._panel_style(Color(tint, 0.22), int(side * 0.5), tint))

	var label = host._make_label(text, int(side * 0.36 / host.TEXT_SCALE), tint)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", host._bold_font())
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)

	return panel

static func _make_app_icon() -> Control:
	var icon:= TextureRect.new()
	icon.custom_minimum_size = Vector2(110.5, 110.5)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = load("res://assets/app_icons/mail.png")
	return icon

static func _make_dot(host, tint: Color, side: float = 17.0) -> Control:
	var dot:= Panel.new()
	dot.custom_minimum_size = Vector2(side, side)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_stylebox_override("panel", host._panel_style(tint, int(side * 0.5)))
	return dot

static func _make_swatch(host, color_id: String) -> Control:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)

	var chip:= Panel.new()
	chip.custom_minimum_size = Vector2(52.9, 52.9)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_theme_stylebox_override("panel", host._panel_style(
		FreelanceDataScript.color_of(color_id),
		6,
		Color(1.0, 1.0, 1.0, 0.22)
	))
	row.add_child(chip)

	row.add_child(host._make_label(FreelanceDataScript.color_label(color_id), 15, EndChatTheme.LABEL))
	return row

static func _make_chip(host, text: String, tint: Color, with_dot: bool = false) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", host._panel_style(Color(tint, 0.18), 9, Color(tint, 0.4)))

	var margin:= MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 11)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)

	if with_dot:
		row.add_child(host._make_dot(tint, 14.0))

	# Caption floor for the 0.64 shell group: 14 design px -> 22 px -> 14.08 px on screen.
	# (13 design px was 20 px -> 12.80 px, the only caption role below the 13 px target in the audit.)
	var label = host._make_label(text, 14, tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)

	return panel

static func _make_notice(host, title: String, body: String) -> Control:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", host._panel_style(EndChatTheme.SURFACE_RAISED, 12))

	var margin:= UiKit.pad(panel, 28, 28, 28, 31)
	var column:= UiKit.column(margin, 9)

	var heading = host._make_label(title, 16, EndChatTheme.LABEL)
	heading.add_theme_font_override("font", host._bold_font())
	column.add_child(heading)

	var text = host._make_label(body, 15, EndChatTheme.LABEL_TERTIARY)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(text)

	return panel

static func _make_button(host, text: String, tint: Color, primary: bool) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = maxf(71.3, PhoneTheme.TOUCH_MIN)
	button.add_theme_font_size_override("font_size", host._font_size(16))
	button.add_theme_constant_override("h_separation", 12)

	if primary:
		button.add_theme_stylebox_override("normal", host._button_style(tint, tint, 0))
		button.add_theme_stylebox_override("hover", host._button_style(tint.lightened(0.1), tint, 0))
		button.add_theme_stylebox_override("pressed", host._button_style(tint.darkened(0.14), tint, 0))
		button.add_theme_stylebox_override("disabled", host._button_style(Color(tint, 0.28), Color(tint, 0.3), 1))
		var ink:= Color(0.06, 0.07, 0.09, 1.0) if tint.get_luminance() > 0.55 else Color(1, 1, 1, 1)
		button.add_theme_color_override("font_color", ink)
		button.add_theme_color_override("font_hover_color", ink)
		button.add_theme_color_override("font_pressed_color", ink)
		button.add_theme_color_override("font_disabled_color", Color(ink, 0.45))
	else:
		button.add_theme_stylebox_override("normal", host._button_style(Color(tint, 0.12), Color(tint, 0.4), 1))
		button.add_theme_stylebox_override("hover", host._button_style(Color(tint, 0.2), Color(tint, 0.55), 1))
		button.add_theme_stylebox_override("pressed", host._button_style(Color(tint, 0.28), Color(tint, 0.7), 1))
		button.add_theme_stylebox_override("disabled", host._button_style(Color(tint, 0.06), Color(tint, 0.18), 1))
		button.add_theme_color_override("font_color", tint)
		button.add_theme_color_override("font_hover_color", tint.lightened(0.2))
		button.add_theme_color_override("font_pressed_color", tint)
		button.add_theme_color_override("font_disabled_color", Color(tint, 0.4))

	return button

static func _radius(host, design_radius: int) -> int:
	return int(round(design_radius * host.TEXT_SCALE))

static func _font_size(host, design_size: int) -> int:
	return int(round(design_size * host.TEXT_SCALE))

static func _make_label(host, text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", host._font_size(font_size))
	label.add_theme_color_override("font_color", color)
	return label

static func _make_rule() -> Control:
	var rule:= ColorRect.new()
	rule.color = EndChatTheme.SEPARATOR
	rule.custom_minimum_size.y = 1.6
	rule.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return rule

static func _bold_font(host) -> Font:
	var font = host.get_theme_default_font()
	if font == null:
		return null
	var variation:= FontVariation.new()
	variation.base_font = font
	variation.variation_embolden = 0.5
	return variation

static func _panel_style(host, color: Color, radius: int, border: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(host._radius(radius))
	if border.a > 0.0:
		style.set_border_width_all(1)
		style.border_color = border
	return style

static func _button_style(host, bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(host._radius(11))
	style.content_margin_left = 31.0
	style.content_margin_right = 31.0
	style.content_margin_top = 15.5
	style.content_margin_bottom = 15.5
	if width > 0:
		style.set_border_width_all(width)
		style.border_color = border
	return style

static func _card_style(host, tint: Color, fill: float = 0.0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = EndChatTheme.SURFACE_RAISED if fill <= 0.0 else Color(tint, fill)
	style.set_corner_radius_all(host._radius(14))
	style.set_border_width_all(1)
	style.border_color = Color(tint, 0.35)
	return style

static func _row_style(host, selected: bool, tint: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(tint, 0.16) if selected else EndChatTheme.SURFACE_RAISED
	style.set_corner_radius_all(host._radius(12))
	if selected:
		style.set_border_width_all(1)
		style.border_color = Color(tint, 0.55)
	return style

static func _row_style_hover(host, tint: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = EndChatTheme.SURFACE_HOVER
	style.set_corner_radius_all(host._radius(12))
	style.set_border_width_all(1)
	style.border_color = Color(tint, 0.28)
	return style
