class_name UiKit

















static func clear(node: Node) -> void :
	if node == null:
		return
	for child in node.get_children():
		child.queue_free()




static func pad(parent: Node, left: int, top: int, right: int, bottom: int) -> MarginContainer:
	var margin: = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_bottom", bottom)
	if parent != null:
		parent.add_child(margin)
	return margin


static func pad_all(parent: Node, amount: int) -> MarginContainer:
	return pad(parent, amount, amount, amount, amount)





static func column(parent: Node, separation: int, expand_h: bool = true, center_v: bool = false) -> VBoxContainer:
	var box: = VBoxContainer.new()
	if expand_h:
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if center_v:
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if separation >= 0:
		box.add_theme_constant_override("separation", separation)
	if parent != null:
		parent.add_child(box)
	return box



static func row(parent: Node, separation: int, expand_h: bool = false, center_v: bool = false) -> HBoxContainer:
	var box: = HBoxContainer.new()
	if expand_h:
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if center_v:
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if separation >= 0:
		box.add_theme_constant_override("separation", separation)
	if parent != null:
		parent.add_child(box)
	return box



static func flow(parent: Node, h_separation: int, v_separation: int = -1) -> HFlowContainer:
	var box: = HFlowContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("h_separation", h_separation)
	box.add_theme_constant_override("v_separation", v_separation if v_separation >= 0 else h_separation)
	if parent != null:
		parent.add_child(box)
	return box


static func grid(parent: Node, columns: int, h_separation: int, v_separation: int) -> GridContainer:
	var box: = GridContainer.new()
	box.columns = columns
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("h_separation", h_separation)
	box.add_theme_constant_override("v_separation", v_separation)
	if parent != null:
		parent.add_child(box)
	return box




static func scroll(parent: Node) -> ScrollContainer:
	var view: = ScrollContainer.new()
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED


	DragScroll.attach(view)
	if parent != null:
		parent.add_child(view)
	return view



static func plain_label(text: String, font_size: int, color: Color) -> Label:
	var label: = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label



static func centered_label(text: String, font_size: int, color: Color) -> Label:
	var label: = plain_label(text, font_size, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label



static func slide_tween(host: Node) -> Tween:
	var tween: = host.create_tween()
	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	return tween



static func wrapped_label(text: String, font_size: int, color: Color) -> Label:
	var label: = plain_label(text, font_size, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return label



static func inset(node: Control, left: float, top: float, right: float, bottom: float) -> Control:
	node.set_anchors_preset(Control.PRESET_FULL_RECT)
	node.offset_left = left
	node.offset_top = top
	node.offset_right = - right
	node.offset_bottom = - bottom
	return node




static func sized_button(text: String, min_size: Vector2, font_size: int, h_flags: int = Control.SIZE_SHRINK_BEGIN) -> Button:
	var control: = Button.new()
	control.text = text
	control.custom_minimum_size = min_size
	control.size_flags_horizontal = h_flags
	control.add_theme_font_size_override("font_size", font_size)
	return control



static func card_style(background: Color, radius: int = 18, shadow: int = 0, shadow_color: Color = Color(0, 0, 0, 0.18)) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(radius)
	if shadow > 0:
		style.shadow_color = shadow_color
		style.shadow_size = shadow
		style.shadow_offset = Vector2(0, 2)
	return style








static func is_tap(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		var button: = event as InputEventMouseButton
		return button.pressed and button.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		return not bool(ProjectSettings.get_setting("input_devices/pointing/emulate_mouse_from_touch", true))
	return false








const EMOJI_FONT_PATH: = "res://assets/fonts/NotoColorEmoji.ttf"
static var _emoji_font: FontFile

static func emoji_font() -> FontFile:
	if _emoji_font == null and ResourceLoader.exists(EMOJI_FONT_PATH):
		_emoji_font = load(EMOJI_FONT_PATH) as FontFile
		if _emoji_font != null:


			_emoji_font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
			_emoji_font.generate_mipmaps = true
	return _emoji_font

static func install_emoji_font(base: Font = null) -> void :
	if base == null: base = ThemeDB.fallback_font
	var font: = emoji_font()
	if base == null or font == null or base.fallbacks.has(font): return
	var chain: Array[Font] = base.fallbacks.duplicate()
	chain.append(font)
	base.fallbacks = chain




static func is_mobile() -> bool:
	return OS.has_feature("mobile") or bool(Engine.get_meta("ec_test_mobile", false))






static func safe_insets() -> Vector2:
	if Engine.has_meta("ec_test_safe_insets"):
		return Engine.get_meta("ec_test_safe_insets")
	if not OS.has_feature("mobile"):
		return Vector2.ZERO
	var window: = DisplayServer.window_get_size()
	var safe: = DisplayServer.get_display_safe_area()
	if window.y <= 0 or safe.size.y <= 0:
		return Vector2.ZERO
	var top: = clampf(float(safe.position.y), 0.0, window.y * 0.12)
	var bottom: = clampf(float(window.y - safe.end.y), 0.0, window.y * 0.12)
	return Vector2(top, bottom)
