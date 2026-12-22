class_name OsTheme










const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")


const ACCENT: = Color("9563f5")
const ACCENT_HOVER: = Color("ae82ff")
const ACCENT_PRESSED: = Color("7746cf")
const ACCENT_TEXT: = Color("c7aaff")
const ACCENT_WASH: = Color(0.6, 0.36, 0.98, 0.18)


const DESKTOP_TOP: = Color("25123f")
const DESKTOP_BOTTOM: = Color("11091e")
const WALLPAPER_SCRIM: = Color(0.035, 0.024, 0.07, 0.34)


const CHROME: = Color(0.1, 0.055, 0.16, 0.96)
const CHROME_SOLID: = Color("1c112c")
const FLYOUT: = Color("281a3d")
const WINDOW_BODY: = Color("140d21")
const TITLE_ACTIVE: = Color("34214d")
const TITLE_INACTIVE: = Color("21162f")
const CARD: = Color(1.0, 1.0, 1.0, 0.055)
const CARD_HOVER: = Color(1.0, 1.0, 1.0, 0.09)


const STROKE: = Color(1.0, 1.0, 1.0, 0.09)
const STROKE_STRONG: = Color(1.0, 1.0, 1.0, 0.17)
const STROKE_ACTIVE: = Color(1.0, 1.0, 1.0, 0.24)
const HOVER: = Color(1.0, 1.0, 1.0, 0.075)
const PRESSED: = Color(1.0, 1.0, 1.0, 0.035)
const DANGER: = Color(0.769, 0.106, 0.153, 1.0)
const DANGER_PRESSED: = Color(0.588, 0.078, 0.114, 1.0)


const TEXT: = Color("f5efff")
const TEXT_DIM: = Color("bcb0d1")
const TEXT_FAINT: = Color("9181aa")



const SHADOW_WINDOW: = Color(0.0, 0.0, 0.0, 0.32)
const SHADOW_FLYOUT: = Color(0.0, 0.0, 0.0, 0.26)


const RADIUS_WINDOW: = 14
const RADIUS_FLYOUT: = 16
const RADIUS_CARD: = 10
const RADIUS_CTRL: = 8
const RADIUS_DOCK: = 18

const TOP_BAR_HEIGHT: = 42.0
const DOCK_HEIGHT: = 62.0


const DOCK_MARGIN: = 16.0
const TITLE_BAR_HEIGHT: = 44.0


const WINDOW_MIN_SIZE: = Vector2(380.0, 620.0)
const RESIZE_BORDER: = 7.0
const SNAP_MARGIN: = 12.0

const FONT_TITLE: = 14
const FONT_BODY: = 14
const FONT_SMALL: = 12
const FONT_TINY: = 11
const FONT_HEADING: = 19


const EASE_TIME_FAST: = 0.13
const EASE_TIME: = 0.19
const EASE_TIME_SLOW: = 0.28

static func tween(node: Node, parallel: bool = true) -> Tween:
	var new_tween: = node.create_tween()
	new_tween.set_parallel(parallel)
	new_tween.set_trans(Tween.TRANS_CUBIC)
	new_tween.set_ease(Tween.EASE_OUT)
	return new_tween


static func flat(
	bg: Color, 
	radius: int = RADIUS_CARD, 
	border_width: int = 0, 
	border_color: Color = STROKE, 
	content_margin: float = -1.0
) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(radius)
	if border_width > 0:
		style.set_border_width_all(border_width)
		style.border_color = border_color
	if content_margin >= 0.0:
		style.set_content_margin_all(content_margin)
	style.anti_aliasing = true
	return style

static func elevated(
	bg: Color, 
	radius: int = RADIUS_FLYOUT, 
	shadow_size: int = 14, 
	shadow_color: Color = SHADOW_FLYOUT
) -> StyleBoxFlat:
	var style: = flat(bg, radius, 1, STROKE_STRONG)
	style.shadow_color = shadow_color
	style.shadow_size = shadow_size
	style.shadow_offset = Vector2(0.0, 4.0)
	return style

static func empty_style() -> StyleBoxEmpty:
	return StyleBoxEmpty.new()


static func label(
	text: String, 
	font_size: int = FONT_BODY, 
	color: Color = TEXT, 
	alignment: int = HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var new_label: = UiKit.centered_label(text, font_size, color)
	new_label.horizontal_alignment = alignment
	return new_label

static func clipped_label(
	text: String, 
	font_size: int = FONT_BODY, 
	color: Color = TEXT, 
	alignment: int = HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var new_label: = label(text, font_size, color, alignment)
	new_label.clip_text = true
	new_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return new_label



static func style_ghost_button(
	button: BaseButton, 
	radius: int = RADIUS_CTRL, 
	text_color: Color = TEXT, 
	hover_color: Color = HOVER, 
	pressed_color: Color = PRESSED, 
	rest_color: Color = Color(0.0, 0.0, 0.0, 0.0)
) -> void :
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, radius, 2, ACCENT_TEXT))
	button.add_theme_stylebox_override("normal", flat(rest_color, radius))
	button.add_theme_stylebox_override("hover", flat(hover_color, radius))
	button.add_theme_stylebox_override("pressed", flat(pressed_color, radius))
	button.add_theme_stylebox_override("disabled", flat(rest_color, radius))
	if button is Button:
		button.add_theme_color_override("font_color", text_color)
		button.add_theme_color_override("font_hover_color", text_color)
		button.add_theme_color_override("font_pressed_color", text_color)
		button.add_theme_color_override("font_hover_pressed_color", text_color)
		button.add_theme_color_override("font_focus_color", text_color)
		button.add_theme_color_override("font_disabled_color", TEXT_FAINT)

static func style_accent_button(button: BaseButton, radius: int = RADIUS_CTRL) -> void :
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, RADIUS_CTRL, 2, ACCENT_TEXT))
	button.add_theme_stylebox_override("normal", flat(ACCENT, radius, 1, Color(1.0, 1.0, 1.0, 0.11)))
	button.add_theme_stylebox_override("hover", flat(ACCENT_HOVER, radius, 1, Color(1.0, 1.0, 1.0, 0.14)))
	button.add_theme_stylebox_override("pressed", flat(ACCENT_PRESSED, radius, 1, Color(1.0, 1.0, 1.0, 0.08)))
	if button is Button:
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, TEXT)

static func style_line_edit(line_edit: LineEdit) -> void :
	line_edit.add_theme_stylebox_override("normal", flat(Color(1.0, 1.0, 1.0, 0.05), RADIUS_CTRL, 1, STROKE))
	line_edit.add_theme_stylebox_override("focus", flat(Color(1.0, 1.0, 1.0, 0.08), RADIUS_CTRL, 1, ACCENT))
	line_edit.add_theme_color_override("font_color", TEXT)
	line_edit.add_theme_color_override("font_placeholder_color", TEXT_FAINT)
	line_edit.add_theme_color_override("caret_color", ACCENT_TEXT)
	line_edit.add_theme_color_override("font_selected_color", TEXT)
	line_edit.add_theme_color_override("selection_color", ACCENT_WASH)
	line_edit.add_theme_font_size_override("font_size", FONT_BODY)

static func style_scroll(scroll: ScrollContainer) -> void :
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grabber: = flat(Color(1.0, 1.0, 1.0, 0.18), 3)
	var grabber_hover: = flat(Color(1.0, 1.0, 1.0, 0.3), 3)
	var v_scroll: = scroll.get_v_scroll_bar()
	if v_scroll != null:
		v_scroll.add_theme_stylebox_override("scroll", empty_style())
		v_scroll.add_theme_stylebox_override("grabber", grabber)
		v_scroll.add_theme_stylebox_override("grabber_highlight", grabber_hover)
		v_scroll.add_theme_stylebox_override("grabber_pressed", grabber_hover)
		v_scroll.custom_minimum_size = Vector2(6.0, 0.0)





static func anchor_to(
	control: Control, 
	preset: int, 
	left: float = 0.0, 
	top: float = 0.0, 
	right: float = 0.0, 
	bottom: float = 0.0
) -> Control:
	control.set_anchors_preset(preset)
	control.offset_left = left
	control.offset_top = top
	control.offset_right = right
	control.offset_bottom = bottom
	return control

static func full_rect(control: Control) -> Control:
	control.set_anchors_preset(Control.PRESET_FULL_RECT)
	control.offset_left = 0.0
	control.offset_top = 0.0
	control.offset_right = 0.0
	control.offset_bottom = 0.0
	return control

static func spacer(minimum: Vector2 = Vector2.ZERO, expand: bool = true) -> Control:
	var control: = Control.new()
	control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control.custom_minimum_size = minimum
	if expand:
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return control





static func tr_os(key: String, fallback: String) -> String:
	return TextCatalog.ui_text("os.%s" % key, fallback)

static func separator(vertical: bool = false, color: Color = STROKE) -> ColorRect:
	var rect: = ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if vertical:
		rect.custom_minimum_size = Vector2(1.0, 0.0)
		rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER | Control.SIZE_FILL
	else:
		rect.custom_minimum_size = Vector2(0.0, 1.0)
	return rect
