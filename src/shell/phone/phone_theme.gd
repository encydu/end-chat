class_name PhoneTheme









const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")


const DESIGN_WIDTH: = 1080.0
const DESIGN_HEIGHT: = 1920.0
const STATUS_BAR_HEIGHT: = 96.0
const NAV_BAR_HEIGHT: = 128.0



const DEVICE_HEIGHT: = DESIGN_HEIGHT + STATUS_BAR_HEIGHT + NAV_BAR_HEIGHT
const DEVICE_SIZE: = Vector2(DESIGN_WIDTH, DEVICE_HEIGHT)
const DEVICE_RADIUS: = 54.0



const TOUCH_MIN: = 96.0
const HOME_ICON_SIZE: = 150.0
const HOME_TILE_SIZE: = Vector2(210.0, 280.0)
const HOME_COLUMNS: = 4
const HOME_SEPARATION: = 24.0
const HOME_MARGIN: = 72.0
const HOME_LABEL_FONT: = 28


const HOME_DOCK_HEIGHT: = 208.0
const HOME_DOCK_RADIUS: = 60.0
const HOME_DOCK_GAP: = 84.0

const HOME_DOT_SIZE: = 16.0
const HOME_DOT_GAP: = 26.0
const STATUS_FONT: = 30
const NAV_GLYPH_SIZE: = 52.0
const RECENTS_CARD_RATIO: = 0.62


const BACKDROP_TOP: = Color(0.086, 0.055, 0.157, 1.0)
const BACKDROP_BOTTOM: = Color(0.031, 0.024, 0.063, 1.0)
const DEVICE_BODY: = Color(0.043, 0.039, 0.071, 1.0)
const CHROME: = Color(0.071, 0.063, 0.114, 0.96)
const CHROME_SOLID: = Color(0.071, 0.063, 0.114, 1.0)
const SURFACE: = Color(1.0, 1.0, 1.0, 0.06)
const SURFACE_HOVER: = Color(1.0, 1.0, 1.0, 0.11)
const SURFACE_PRESSED: = Color(1.0, 1.0, 1.0, 0.04)
const STROKE: = Color(1.0, 1.0, 1.0, 0.1)
const STROKE_STRONG: = Color(1.0, 1.0, 1.0, 0.2)
const ACCENT: = Color(0.639, 0.365, 0.996, 1.0)
const ACCENT_SOFT: = Color(0.639, 0.365, 0.996, 0.22)
const TEXT: = Color(0.957, 0.953, 0.976, 1.0)
const TEXT_DIM: = Color(0.694, 0.682, 0.761, 1.0)
const TEXT_FAINT: = Color(0.478, 0.467, 0.549, 1.0)
const SHADOW: = Color(0.0, 0.0, 0.0, 0.45)
const BADGE: = Color(0.92, 0.08, 0.16, 1.0)






const MIN_DEVICE_ASPECT: = 1.7
const MAX_DEVICE_ASPECT: = 2.6



static func fit_scale(available: Vector2, design: Vector2 = DEVICE_SIZE) -> float:
	if available.x <= 1.0 or available.y <= 1.0:
		return 1.0

	return maxf(minf(available.x / design.x, available.y / design.y), 0.05)



static func device_size(viewport: Vector2) -> Vector2:
	if viewport.x <= 1.0 or viewport.y <= viewport.x:
		return DEVICE_SIZE
	var aspect: = clampf(viewport.y / viewport.x, MIN_DEVICE_ASPECT, MAX_DEVICE_ASPECT)
	return Vector2(DESIGN_WIDTH, roundf(DESIGN_WIDTH * aspect))


static func device_rect(viewport: Vector2) -> Rect2:
	var design: = device_size(viewport)
	var scale: = fit_scale(viewport, design)
	var size: = design * scale
	return Rect2(((viewport - size) * 0.5).floor(), size)


static func flat(
	bg: Color, 
	radius: float = 24.0, 
	border_width: float = 0.0, 
	border_color: Color = STROKE
) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = bg
	style.set_corner_radius_all(int(round(radius)))
	if border_width > 0.0:
		style.set_border_width_all(int(round(border_width)))
		style.border_color = border_color
	style.anti_aliasing = true
	return style

static func style_touch_button(
	button: BaseButton, 
	radius: float = 24.0, 
	text_color: Color = TEXT, 
	rest_color: Color = Color(0.0, 0.0, 0.0, 0.0)
) -> void :
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_stylebox_override("normal", flat(rest_color, radius))



	button.add_theme_stylebox_override("hover", flat(rest_color, radius))
	button.add_theme_stylebox_override("pressed", flat(SURFACE_HOVER, radius))
	button.add_theme_stylebox_override("hover_pressed", flat(SURFACE_HOVER, radius))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled", flat(rest_color, radius))
	if button is Button:
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			button.add_theme_color_override(state, text_color)
		button.add_theme_color_override("font_disabled_color", TEXT_FAINT)

static func label(
	text: String, 
	font_size: int, 
	color: Color = TEXT, 
	alignment: int = HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var new_label: = UiKit.centered_label(text, font_size, color)
	new_label.horizontal_alignment = alignment
	return new_label

static func tween(node: Node, parallel: bool = true) -> Tween:
	var new_tween: = node.create_tween()
	new_tween.set_parallel(parallel)
	new_tween.set_trans(Tween.TRANS_CUBIC)
	new_tween.set_ease(Tween.EASE_OUT)
	return new_tween




static func tr_phone(key: String, fallback: String) -> String:
	return TextCatalog.ui_text("phone.%s" % key, fallback)
