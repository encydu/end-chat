class_name WallpaperBadge
extends Control





signal pressed

const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const INK: = Color(0.93, 0.92, 0.98, 0.92)
const INK_HOVER: = Color(0.66, 0.51, 1.0, 1.0)

var _hover: = false

static func create() -> WallpaperBadge:
	return WallpaperBadge.new()

func _ready() -> void :
	name = "WallpaperBadge"
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = Vector2(26, 26)
	tooltip_text = TextCatalogScript.ui_text("wallpaper.badge", "Wallpaper")
	mouse_entered.connect( func() -> void : _hover = true;queue_redraw())
	mouse_exited.connect( func() -> void : _hover = false;queue_redraw())

func _gui_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()

func _draw() -> void :
	var color: = INK_HOVER if _hover else INK
	var line: = 1.5
	var frame: = Rect2(Vector2(4.0, 6.0), Vector2(18.0, 14.0))
	draw_rect(frame, color, false, line)

	var base: = frame.position.y + frame.size.y - 1.5
	draw_polyline(PackedVector2Array([
		Vector2(frame.position.x + 1.5, base), 
		Vector2(frame.position.x + 6.5, base - 6.0), 
		Vector2(frame.position.x + 9.5, base - 2.5), 
		Vector2(frame.position.x + 12.0, base - 5.0), 
		Vector2(frame.position.x + frame.size.x - 1.5, base), 
	]), color, line, true)
	draw_circle(Vector2(frame.position.x + 13.5, frame.position.y + 4.5), 1.8, color)
