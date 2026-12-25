extends RefCounted
## Sibling UI builders/layout for VnSceneOverlay.
## No class_name; main script preloads this and keeps 1-line delegators.
## Every helper takes the overlay as `host` and mirrors the original code.

const BG_FALLBACK:= Color("0b0714")
const PANEL_BG:= Color(0.055, 0.032, 0.094, 0.93)
const PANEL_LINE:= Color(0.72, 0.61, 1.0, 0.42)
const NAME_COLOR:= Color("b79bff")
const BODY_COLOR:= Color("f2eefc")
const HINT_COLOR:= Color(0.72, 0.68, 0.82, 0.85)
const CONTROL_COLOR:= Color(0.78, 0.75, 0.90, 0.9)
const CONTROL_ACTIVE:= Color("7de2b0")
const LOG_BG:= Color(0.035, 0.02, 0.07, 0.96)

const DESKTOP_UNIT_FLOOR:= 1.0

static func build(host) -> void:
	if host._built:
		return
	host._built = true

	host._fallback = ColorRect.new()
	host._fallback.name = "Fallback"
	host._fallback.color = BG_FALLBACK
	host._fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._fallback.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(host._fallback)

	host._bg = TextureRect.new()
	host._bg.name = "Bg"
	host._bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host._bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	host._bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(host._bg)

	host._sprites_root = Control.new()
	host._sprites_root.name = "Sprites"
	host._sprites_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._sprites_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(host._sprites_root)

	host._caption_label = Label.new()
	host._caption_label.name = "Caption"
	host._caption_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._caption_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.94))
	host._caption_label.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.08, 0.9))
	host._caption_label.add_theme_constant_override("outline_size", 8)
	host._caption_label.visible = false
	host.add_child(host._caption_label)

	host._dialog = PanelContainer.new()
	host._dialog.name = "DialogueBox"
	host._dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._dialog.anchor_left = 0.0
	host._dialog.anchor_right = 1.0
	host._dialog.anchor_top = 1.0
	host._dialog.anchor_bottom = 1.0
	host._dialog.add_theme_stylebox_override("panel", host._panel_style())
	host.add_child(host._dialog)

	host._dialog_box = VBoxContainer.new()
	host._dialog_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._dialog_box.add_theme_constant_override("separation", 6)
	host._dialog.add_child(host._dialog_box)

	var top_row:= HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 8)
	host._dialog_box.add_child(top_row)

	host._name_label = Label.new()
	host._name_label.name = "Speaker"
	host._name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._name_label.add_theme_color_override("font_color", NAME_COLOR)
	top_row.add_child(host._name_label)

	host._progress_label = Label.new()
	host._progress_label.name = "Progress"
	host._progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host._progress_label.add_theme_color_override("font_color", HINT_COLOR)
	top_row.add_child(host._progress_label)

	host._body_label = Label.new()
	host._body_label.name = "Body"
	host._body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host._body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._body_label.add_theme_color_override("font_color", BODY_COLOR)
	host._dialog_box.add_child(host._body_label)

	var bottom_row:= HBoxContainer.new()
	bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_theme_constant_override("separation", 6)
	host._dialog_box.add_child(bottom_row)

	host._hint_label = Label.new()
	host._hint_label.name = "Hint"
	host._hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._hint_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._hint_label.text = host._t("vn.tap_to_continue", "Click or press Space to continue")
	host._hint_label.add_theme_color_override("font_color", HINT_COLOR)
	bottom_row.add_child(host._hint_label)

	host._controls = HBoxContainer.new()
	host._controls.name = "Controls"
	host._controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._controls.add_theme_constant_override("separation", 6)
	bottom_row.add_child(host._controls)

	host._auto_button = host._control_button("AUTO", host._toggle_auto)
	host._skip_button = host._control_button("SKIP", host._toggle_skip)
	host._log_button = host._control_button("LOG", host._toggle_log)
	host._speed_button = host._control_button("1×", host._cycle_speed)
	host._controls.add_child(host._auto_button)
	host._controls.add_child(host._skip_button)
	host._controls.add_child(host._log_button)
	host._controls.add_child(host._speed_button)
	host._refresh_controls()

	host._build_log_panel()
	host.resized.connect(host._layout)

static func build_log_panel(host) -> void:
	host._log_panel = PanelContainer.new()
	host._log_panel.name = "LogPanel"
	host._log_panel.visible = false
	host._log_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	host._log_panel.add_theme_stylebox_override("panel", host._log_style())
	host.add_child(host._log_panel)

	var box:= VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	host._log_panel.add_child(box)

	var head:= HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	box.add_child(head)
	var title:= Label.new()
	title.text = host._t("vn.log_title", "Dialogue history")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_color_override("font_color", NAME_COLOR)
	title.name = "LogTitle"
	head.add_child(title)
	var close = host._control_button("×", host._toggle_log)
	close.name = "LogClose"
	head.add_child(close)

	var scroll:= ScrollContainer.new()
	scroll.name = "LogScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	host._log_box = VBoxContainer.new()
	host._log_box.name = "LogLines"
	host._log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._log_box.add_theme_constant_override("separation", 8)
	scroll.add_child(host._log_box)

static func log_style(host) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = LOG_BG
	style.border_color = PANEL_LINE
	style.set_border_width_all(maxi(int(round(1.5 * host._u)), 1))
	style.set_corner_radius_all(int(round(18.0 * host._u)))
	var pad = int(round(20.0 * host._u))
	style.content_margin_left = pad
	style.content_margin_right = pad
	style.content_margin_top = pad
	style.content_margin_bottom = pad
	return style

static func panel_style(host) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = PANEL_BG
	style.border_color = PANEL_LINE
	style.border_width_left = maxi(int(round(1.5 * host._u)), 1)
	style.border_width_right = maxi(int(round(1.5 * host._u)), 1)
	style.border_width_top = maxi(int(round(1.5 * host._u)), 1)
	style.border_width_bottom = maxi(int(round(1.5 * host._u)), 1)
	style.set_corner_radius_all(int(round(20.0 * host._u)))
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = int(round(14.0 * host._u))
	var pad_x = int(round(26.0 * host._u))
	var pad_top = int(round(14.0 * host._u))
	var pad_bottom = int(round(12.0 * host._u))
	style.content_margin_left = pad_x
	style.content_margin_right = pad_x
	style.content_margin_top = pad_top
	style.content_margin_bottom = pad_bottom
	return style

static func layout(host) -> void:
	if not host._built:
		return
	var w = host.size.x
	var h = host.size.y
	if w <= 0.0 or h <= 0.0:
		return
	host._hint_label.text = host._t("vn.tap_short", "Tap to continue") if host.phone_layout else host._t("vn.tap_to_continue", "Click or press Space to continue")
	var side_margin: float
	var bottom_margin: float
	var box_height: float
	if host.phone_layout:
		host._u = clampf(minf(w / 860.0, h / 1700.0), 0.6, 2.4)
		side_margin = w * 0.04
		bottom_margin = h * 0.06
		box_height = clampf(h * 0.21, 260.0 * host._u, h * 0.34)
	else:
		# Desktop. Root stretch is off (1 px = 1 px), so the design ratio would
		# shrink the VN below its design size on 1320x960 / 1366x768 windows.
		host._u = clampf(minf(w / 1600.0, h / 1000.0), DESKTOP_UNIT_FLOOR, 2.4)
		side_margin = w * 0.055
		bottom_margin = h * 0.03
		# The floor keeps the design box height, so the dialog content (3-line
		# body + controls at unit 1.0) can never push the box past the window
		# edge on short windows such as 1024x640.
		box_height = clampf(h * 0.28, 280.0 * host._u, h * 0.45)

	host._dialog.add_theme_stylebox_override("panel", host._panel_style())
	host._dialog.offset_left = side_margin
	host._dialog.offset_right = - side_margin
	host._dialog.offset_top = - box_height - bottom_margin
	host._dialog.offset_bottom = - bottom_margin

	if host.phone_layout:
		host._caption_label.position = Vector2(side_margin + 4.0 * host._u, h * 0.062)
	else:
		host._caption_label.position = Vector2(side_margin + 6.0 * host._u, h * 0.045)
	host._caption_label.add_theme_font_size_override("font_size", int(round(22.0 * host._u)))
	host._caption_label.add_theme_constant_override("outline_size", int(round(8.0 * host._u)))

	host._log_panel.offset_left = side_margin
	host._log_panel.offset_right = - side_margin
	host._log_panel.offset_top = h * (0.10 if host.phone_layout else 0.12)
	host._log_panel.offset_bottom = - (box_height + bottom_margin + 12.0 * host._u)
	host._log_panel.add_theme_stylebox_override("panel", host._log_style())

	host._dialog_box.add_theme_constant_override("separation", int(round(6.0 * host._u)))
	host._name_label.add_theme_font_size_override("font_size", int(round((26.0 if host.phone_layout else 25.0) * host._u)))
	host._progress_label.add_theme_font_size_override("font_size", int(round((20.0 if host.phone_layout else 15.0) * host._u)))
	host._body_label.add_theme_font_size_override("font_size", int(round((30.0 if host.phone_layout else 28.0) * host._u)))
	host._hint_label.add_theme_font_size_override("font_size", int(round((20.0 if host.phone_layout else 15.0) * host._u)))
	for button in host._control_buttons:
		button.add_theme_font_size_override("font_size", int(round((20.0 if host.phone_layout else 13.0) * host._u)))
		button.custom_minimum_size = Vector2(0.0, (38.0 if host.phone_layout else 30.0) * host._u)
		host._style_control(button)
	var log_title: Label = host._log_panel.find_child("LogTitle", true, false) as Label
	if log_title != null:
		log_title.add_theme_font_size_override("font_size", int(round((24.0 if host.phone_layout else 20.0) * host._u)))

	var dialog_top = h - box_height - bottom_margin
	var count = maxi(host._sprite_nodes.size(), 1)
	for who in host._sprite_nodes:
		var node: TextureRect = host._sprite_nodes[who]
		if node == null or node.texture == null:
			continue
		var source:= node.texture.get_size()
		if source.x <= 0.0 or source.y <= 0.0:
			continue
		var ratio:= source.x / source.y
		var max_width: float = w * (0.52 if count > 1 else 0.78) if host.phone_layout else w * (0.43 if count > 1 else 0.56)
		var height: float = minf(h * 0.58, dialog_top * 0.92) if host.phone_layout else h * 0.88
		var width: float = height * ratio
		if width > max_width:
			width = max_width
			height = width / ratio
		var left_side = str(host._cast_side.get(who, "left")) == "left"
		var x: float
		var y: float
		if host.phone_layout:
			x = w * 0.06 if left_side else w - width - w * 0.06
			y = dialog_top - height + 4.0 * host._u
		else:
			var margin: float = w * (0.045 if count > 1 else 0.08)
			x = margin if left_side else w - width - margin
			y = h - height - h * 0.015
		node.position = Vector2(round(x), round(y))
		node.size = Vector2(round(width), round(height))
	host._sync_log_fonts()

static func sync_log_fonts(host) -> void:
	if host._log_box == null:
		return
	for child in host._log_box.get_children():
		var name_label: Label = child.find_child("LogName", true, false) as Label
		var body_label: Label = child.find_child("LogBody", true, false) as Label
		if name_label != null:
			name_label.add_theme_font_size_override("font_size", int(round((22.0 if host.phone_layout else 16.0) * host._u)))
		if body_label != null:
			body_label.add_theme_font_size_override("font_size", int(round((26.0 if host.phone_layout else 19.0) * host._u)))

static func style_control(host, button: Button) -> void:
	if button == null:
		return
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.09)
	style.set_corner_radius_all(int(round(8.0 * host._u)))
	style.content_margin_left = int(round(10.0 * host._u))
	style.content_margin_right = int(round(10.0 * host._u))
	style.content_margin_top = int(round(4.0 * host._u))
	style.content_margin_bottom = int(round(4.0 * host._u))
	button.add_theme_stylebox_override("normal", style)
	var hover:= style.duplicate()
	hover.bg_color = Color(1, 1, 1, 0.18)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)

static func control_button(host, text: String, callback: Callable) -> Button:
	var button:= Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.add_theme_color_override("font_color", CONTROL_COLOR)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.pressed.connect(callback)
	host._control_buttons.append(button)
	return button

static func populate_log(host) -> void:
	if host._log_box == null:
		return
	for child in host._log_box.get_children():
		host._log_box.remove_child(child)
		child.free()
	if host._history.is_empty():
		var empty:= Label.new()
		empty.text = host._t("vn.log_empty", "Nothing yet.")
		empty.add_theme_color_override("font_color", HINT_COLOR)
		host._log_box.add_child(empty)
		return
	for entry in host._history:
		var block:= VBoxContainer.new()
		block.add_theme_constant_override("separation", 2)
		var speaker:= Label.new()
		speaker.name = "LogName"
		speaker.text = str(entry.get("name", ""))
		speaker.add_theme_color_override("font_color", NAME_COLOR)
		speaker.add_theme_font_size_override("font_size", int(round((22.0 if host.phone_layout else 16.0) * host._u)))
		block.add_child(speaker)
		var body:= Label.new()
		body.name = "LogBody"
		body.text = str(entry.get("text", ""))
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_color_override("font_color", BODY_COLOR)
		body.add_theme_font_size_override("font_size", int(round((26.0 if host.phone_layout else 19.0) * host._u)))
		block.add_child(body)
		host._log_box.add_child(block)
	host._sync_log_fonts()

static func prefill_history(host) -> void:
	host._history.clear()
	for index in mini(host.cursor, host.lines.size()):
		var raw: Variant = host.lines[index]
		if not (raw is Dictionary):
			continue
		var line: Dictionary = raw
		var who:= str(line.get("who", "narrator"))
		if who == "narrator":
			continue
		var entry = {"name": host._speaker_name(who), "text": host._line_text(line, "body")}
		if not str(entry["text"]).is_empty():
			host._history.append(entry)
