extends RefCounted
# R4: widget/style factories milik layar Crypto, dipisah dari crypto_screen.gd.
# Semua fungsi di sini adalah pemindahan verbatim method privat crypto_screen.gd;
# layar tetap memanggilnya lewat delegator bernama sama. Konstanta warna/ukuran
# dibaca dari host (const script utama) supaya nilainya tetap satu sumber.

const EndChatTheme = preload("res://src/presentation/endchat_theme.gd")
const CryptoStateScript = preload("res://src/domain/crypto_state.gd")

static func make_metric(host, caption: String, value_label: Label, caption_size: int = 24) -> Control:
	var column:= VBoxContainer.new()
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", 2)
	column.add_child(make_label(caption, caption_size, host.TEXT_MUTED))
	column.add_child(value_label)
	return column

static func make_label(text: String, font_size: int, color: Color) -> Label:
	return UiKit.plain_label(text, font_size, color)

static func make_empty_label(host, text: String) -> Label:
	var label:= make_label(text, 24, host.TEXT_MUTED)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(0, 120)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label

static func make_table_header(host, columns: Array) -> Control:
	var row:= HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 54)
	row.add_theme_constant_override("separation", int(host.TABLE_SEPARATION))

	host._table_design_width = 0.0
	host._table_column_count = columns.size()
	for column in columns:
		if not bool(column.get("expand", false)):
			host._table_design_width += float(column.get("width", 160.0))

	for column in columns:
		var label:= make_label(str(column.get("text", "")), 25, host.TEXT_MUTED)
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var text_width:= label_text_width(label, 25)
		if bool(column.get("expand", false)):
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			host._track_table_width(label, host.TABLE_NAME_WIDTH, 25, 25, true, text_width)
		else:
			host._track_table_width(label, float(column.get("width", 160.0)), 25, 25, true, text_width)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(label)
	return row

static func label_text_width(label: Label, font_size: int) -> float:
	if label == null:
		return 0.0
	var font: Font = label.get_theme_font("font")
	if font == null:
		return 0.0
	return font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x

static func make_table_row() -> HBoxContainer:
	var row:= HBoxContainer.new()
	row.custom_minimum_size = Vector2(0, 76)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 12)
	return row

static func make_cell(host, text: String, width: float, color: Color, expand: bool = false) -> Label:
	var label:= make_label(text, 26, color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		host._track_table_width(label, host.TABLE_NAME_WIDTH, 26)
	else:
		# P1-15/P1-16: sel tabel yang tidak muat di kolom sempit (desktop_min/1366) diturunkan
		# fontnya sampai lantai 18 (11.52 px >= target caption 11) daripada dipotong elipsis.
		var text_width:= label_text_width(label, 26)
		host._track_table_width(label, width, 26, 18, true, text_width)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return label

static func make_coin_badge(coin_id: String) -> Control:
	var badge:= PanelContainer.new()
	badge.custom_minimum_size = Vector2(62, 62)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style:= StyleBoxFlat.new()
	style.bg_color = CryptoStateScript.get_coin_color(coin_id)
	style.set_corner_radius_all(31)
	badge.add_theme_stylebox_override("panel", style)

	var initial:= UiKit.centered_label(CryptoStateScript.get_coin_symbol(coin_id).substr(0, 1), 30, Color(1, 1, 1, 1))
	badge.add_child(initial)
	return badge

static func make_segment_button(host, label: String) -> Button:
	var button:= Button.new()
	button.text = label

	# P0-01..06/P1-05..07: clip_text membuat lebar minimum tombol jatuh ke padding stylebox (~24 px).
	# Dengan clip_text = false, lebar teks + padding menjadi minimum tombol (label tidak pernah remuk).
	button.clip_text = false
	button.custom_minimum_size = Vector2(0, 58)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	style_segment(host, button, false)
	return button

static func fit_button_width(button: Button, minimum: float = 0.0) -> Button:
	# P0-01..06: lebar minimum tombol diturunkan dari lebar teks + padding stylebox
	# (bukan dari padding clip_text yang membuat tombol remuk jadi ~24 px).
	if button == null:
		return button
	var style: StyleBox = button.get_theme_stylebox("normal")
	var padding:= style.get_minimum_size().x if style != null else 0.0
	var font: Font = button.get_theme_font("font")
	var font_size: int = button.get_theme_font_size("font_size")
	var text_width:= font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x if font != null else 0.0
	button.custom_minimum_size.x = maxf(minimum, ceilf(text_width + padding))
	return button

static func style_segment(host, button: Button, active: bool) -> void:
	if button == null:
		return

	var background:= Color(host.ACCENT.r, host.ACCENT.g, host.ACCENT.b, 0.22) if active else EndChatTheme.FILL
	var border: Color = host.ACCENT if active else EndChatTheme.SEPARATOR_STRONG
	button.add_theme_stylebox_override("normal", segment_style(background, border))
	button.add_theme_stylebox_override("hover", segment_style(EndChatTheme.SURFACE_HOVER if not active else background.lightened(0.06), border))
	button.add_theme_stylebox_override("pressed", segment_style(EndChatTheme.SURFACE_PRESSED, border))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, host.TEXT_PRIMARY if active else host.TEXT_SECONDARY)

static func segment_style(background: Color, border: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(EndChatTheme.CORNER_SMALL)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 8
	style.content_margin_bottom = 8
	style.anti_aliasing = true
	return style

static func style_list_row(host, button: Button, selected: bool) -> void:
	var background:= Color(host.ACCENT.r, host.ACCENT.g, host.ACCENT.b, 0.16) if selected else Color(1, 1, 1, 0)
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	if selected:
		style.border_width_left = 5
		style.border_color = host.ACCENT
	button.add_theme_stylebox_override("normal", style)

	var hover:= style.duplicate()
	hover.bg_color = background if selected else Color(1, 1, 1, 0.05)
	button.add_theme_stylebox_override("hover", hover)

	var pressed:= style.duplicate()
	pressed.bg_color = Color(1, 1, 1, 0.08)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

static func panel_style(background: Color, radius: int, padding: int = 0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(radius)
	if padding > 0:
		style.set_content_margin_all(padding)
	return style

static func make_rule(host) -> Control:
	var rule:= ColorRect.new()
	rule.color = host.RULE
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

static func make_vertical_rule(host) -> Control:
	var rule:= ColorRect.new()
	rule.color = host.RULE
	rule.custom_minimum_size = Vector2(1, 56)
	rule.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule
