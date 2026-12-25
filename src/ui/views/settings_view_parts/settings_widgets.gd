extends RefCounted
# Primitif widget untuk SettingsView (dipindah dari settings_view.gd tanpa
# perubahan perilaku). Semua fungsi statis menerima `host` (instance
# SettingsView) bila butuh state; nilai konstanta palet disalin identik.

const CARD:= Color("1a1330")
const CARD_HOVER:= Color("241a42")
const LINE:= Color("332552")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")

static func make_panel(host, color: Color, radius: float, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	if not host.compact_layout: radius = minf(radius, 12.0)
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	if border.a > 0.0:
		box.set_border_width_all(1)
		box.border_color = border
	box.content_margin_left = host._s(16)
	box.content_margin_top = host._s(12)
	box.content_margin_right = host._s(16)
	box.content_margin_bottom = host._s(12)
	return box

static func make_bar(host, color: Color) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	box.content_margin_top = host._s(3)
	box.content_margin_bottom = host._s(3)
	return box

static func make_chip_button(host, text: String) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(host._s(120), host._s(44))
	button.add_theme_font_size_override("font_size", host._i(14))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_stylebox_override("normal", make_panel(host, CARD_HOVER, host._s(22), LINE))
	button.add_theme_stylebox_override("hover", make_panel(host, ACCENT, host._s(22), ACCENT_BRIGHT))
	button.add_theme_stylebox_override("pressed", make_panel(host, ACCENT, host._s(22), ACCENT_BRIGHT))
	return button

static func style_toggle(host, button: Button, enabled: bool) -> void:
	button.text = host._t("settings.on", "On") if enabled else host._t("settings.off", "Off")
	button.add_theme_color_override("font_color", Color.WHITE if enabled else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var box:= make_panel(host, ACCENT if enabled else CARD_HOVER, host._s(22), ACCENT_BRIGHT if enabled else LINE)
	for state in ["normal", "pressed"]:
		button.add_theme_stylebox_override(state, box)
	button.add_theme_stylebox_override("hover", make_panel(host, ACCENT_BRIGHT if enabled else CARD_HOVER, host._s(22), ACCENT_BRIGHT))

static func mark_chip(host, chip: Button, selected: bool) -> void:
	chip.add_theme_color_override("font_color", Color.WHITE if selected else INK)
	chip.add_theme_stylebox_override("normal", make_panel(host, ACCENT if selected else CARD_HOVER, host._s(22), ACCENT_BRIGHT if selected else LINE))

static func style_apply(host, button: Button, dirty: bool) -> void:
	button.add_theme_color_override("font_color", Color.WHITE if dirty else MUTED)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_disabled_color", MUTED)
	button.add_theme_stylebox_override("normal", make_panel(host, ACCENT if dirty else CARD_HOVER, host._s(14), ACCENT_BRIGHT if dirty else LINE))
	button.add_theme_stylebox_override("disabled", make_panel(host, CARD_HOVER, host._s(14), LINE))
	button.add_theme_stylebox_override("hover", make_panel(host, ACCENT_BRIGHT if dirty else CARD_HOVER, host._s(14), ACCENT_BRIGHT))
	button.add_theme_stylebox_override("pressed", make_panel(host, ACCENT.darkened(0.15), host._s(14), ACCENT_BRIGHT))

static func scale_option_popup(host, picker: OptionButton) -> void:
	var popup:= picker.get_popup()
	if popup == null: return
	# The dropdown list is an embedded window and doesn't inherit the phone view's
	# scale, so match its font size to the scaled interface when it opens.
	popup.about_to_popup.connect( func() -> void:
		var sv:= picker.get_global_transform().get_scale().x
		popup.add_theme_font_size_override("font_size", maxi(int(round(host._i(15) * sv)), 1)))

static func add_separator(parent: VBoxContainer) -> void:
	var line:= ColorRect.new()
	line.color = LINE
	line.custom_minimum_size.y = 1
	parent.add_child(line)

static func add_row(host, parent: VBoxContainer, title: String, help: String, control: Control) -> void:
	var padding:= MarginContainer.new()
	for side in ["top", "bottom"]: padding.add_theme_constant_override("margin_" + side, host._i(8))
	parent.add_child(padding)

	var row:= BoxContainer.new()
	row.vertical = host.compact_layout
	if not host.compact_layout:
		row.resized.connect( func() -> void: row.vertical = row.size.x < 620)
	row.add_theme_constant_override("separation", host._i(12))
	padding.add_child(row)

	var labels:= VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	labels.add_theme_constant_override("separation", host._i(2))
	row.add_child(labels)

	var name_label:= Label.new()
	name_label.text = title
	if not host.compact_layout: name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.add_theme_font_size_override("font_size", host._i(16))
	name_label.add_theme_color_override("font_color", INK)
	labels.add_child(name_label)

	var help_label:= Label.new()
	help_label.text = help
	help_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help_label.add_theme_font_size_override("font_size", host._i(13))
	help_label.add_theme_color_override("font_color", MUTED)
	labels.add_child(help_label)

	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)

static func add_soon_row(host, parent: VBoxContainer, title: String, help: String) -> void:
	var badge:= Label.new()
	badge.text = host._t("settings.soon", "Soon")
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.custom_minimum_size = Vector2(host._s(120), host._s(44))
	badge.add_theme_font_size_override("font_size", host._i(14))
	badge.add_theme_color_override("font_color", ACCENT_BRIGHT)
	badge.add_theme_stylebox_override("normal", make_panel(host, CARD_HOVER, host._s(22), LINE))
	add_row(host, parent, title, help, badge)

	var row:= parent.get_child(parent.get_child_count() - 1) as Control
	row.modulate.a = 0.55
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

static func add_switch_row(host, parent: VBoxContainer, title: String, help: String, value: bool, callback: Callable) -> Button:
	var toggle:= Button.new()
	toggle.toggle_mode = true
	toggle.button_pressed = value
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.custom_minimum_size = Vector2(host._s(120), host._s(44))
	toggle.add_theme_font_size_override("font_size", host._i(14))
	style_toggle(host, toggle, value)
	toggle.toggled.connect( func(enabled: bool) -> void:
		style_toggle(host, toggle, enabled)
		callback.call(enabled)
	)
	add_row(host, parent, title, help, toggle)
	return toggle

static func add_slider_row(host, parent: VBoxContainer, title: String, help: String, minimum: float, maximum: float, current: float, callback: Callable, format: String) -> void:
	var holder:= HBoxContainer.new()
	holder.add_theme_constant_override("separation", host._i(10))
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL if host.compact_layout else Control.SIZE_SHRINK_END

	var slider:= HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 1.0 if maximum > 10.0 else 0.1
	slider.value = current
	slider.custom_minimum_size.x = host._s(200)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.add_theme_stylebox_override("slider", make_bar(host, Color(1.0, 1.0, 1.0, 0.09)))
	slider.add_theme_stylebox_override("grabber_area", make_bar(host, ACCENT))
	slider.add_theme_stylebox_override("grabber_area_highlight", make_bar(host, ACCENT_BRIGHT))
	holder.add_child(slider)

	var value_label:= Label.new()
	value_label.text = format % current
	value_label.custom_minimum_size.x = host._s(64)
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", host._i(14))
	value_label.add_theme_color_override("font_color", ACCENT_BRIGHT)
	holder.add_child(value_label)
	slider.value_changed.connect( func(value: float) -> void:
		value_label.text = format % value
		callback.call(value)
	)
	add_row(host, parent, title, help, holder)

static func add_card(host, parent: VBoxContainer, heading: String) -> VBoxContainer:
	if not host.compact_layout:
		var section:= UiKit.column(parent, 16)
		var index: int = host._desktop_sections.size()
		host._desktop_sections.append(section)
		var title:= UiKit.plain_label(heading.capitalize(), 24, OsTheme.TEXT)
		section.add_child(title)
		var button:= Button.new()
		button.text = heading.capitalize()
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(186, 46)
		button.toggle_mode = true
		button.icon = OsAppCatalog.icon(["wallpaper", "messages", "browser", "saves", "settings"][index])
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 22)
		button.add_theme_constant_override("h_separation", 10)
		button.add_theme_font_size_override("font_size", 14)
		OsTheme.style_ghost_button(button, 10)
		button.pressed.connect(host._select_desktop_section.bind(index))
		host._desktop_sidebar.add_child(button)
		host._desktop_navigation.append(button)
		host._desktop_picker.add_item(heading.capitalize())
		var panel:= PanelContainer.new()
		panel.add_theme_stylebox_override("panel", make_panel(host, OsTheme.WINDOW_BODY.lightened(0.035), 14, OsTheme.STROKE))
		section.add_child(panel)
		return UiKit.column(panel, 8)
	var label:= Label.new()
	label.text = heading
	label.add_theme_font_size_override("font_size", host._i(13))
	label.add_theme_color_override("font_color", ACCENT_BRIGHT)
	parent.add_child(label)

	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", make_panel(host, CARD, host._s(18), LINE))
	parent.add_child(card)
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", host._i(4))
	card.add_child(column)
	return column

static func build_footer(host) -> Control:
	var footer:= VBoxContainer.new()
	footer.add_theme_constant_override("separation", host._i(8))

	var rule:= ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size.y = 1
	footer.add_child(rule)

	var row:= BoxContainer.new()
	row.vertical = host.compact_layout
	row.add_theme_constant_override("separation", host._i(10))
	footer.add_child(row)

	host._apply_note = Label.new()
	host._apply_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host._apply_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._apply_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._apply_note.add_theme_font_size_override("font_size", host._i(13))
	row.add_child(host._apply_note)

	host._apply_button = Button.new()
	host._apply_button.text = host._t("settings.apply", "Apply")
	host._apply_button.focus_mode = Control.FOCUS_NONE
	host._apply_button.custom_minimum_size = Vector2(host._s(170), host._s(46))
	host._apply_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._apply_button.add_theme_font_size_override("font_size", host._i(16))
	host._apply_button.pressed.connect(host.apply_pending)
	row.add_child(host._apply_button)
	return footer
static func open_overlay(host) -> VBoxContainer:
	host._close_overlay()
	host._overlay = Control.new()

	host._overlay.top_level = true
	host._overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(host._overlay)
	host._place_overlay()
	host.set_process(true)

	var scrim:= ColorRect.new()
	scrim.color = Color(0.02, 0.015, 0.05, 0.72)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	host._overlay.add_child(scrim)

	var centre:= CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._overlay.add_child(centre)

	var panel:= PanelContainer.new()
	panel.custom_minimum_size.x = minf(host._s(460), maxf(host.size.x - host._s(60), host._s(280)))
	var style:= make_panel(host, CARD, host._s(18), Color(ACCENT, 0.5))
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)

	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", host._i(14))
	panel.add_child(column)
	return column

static func close_overlay(host) -> void:
	host.set_process(false)
	if host._overlay == null or not is_instance_valid(host._overlay): return
	host._overlay.queue_free()
	host._overlay = null

static func place_overlay(host) -> void:
	if host._overlay == null or not is_instance_valid(host._overlay): return
	# The overlay is top_level, so it ignores the phone shell's scale transform.
	# Match the view's global transform so the dialog stays centred on screen.
	var xform: Transform2D = host.get_global_transform()
	host._overlay.global_position = xform.origin
	host._overlay.scale = xform.get_scale()
	host._overlay.size = host.size
