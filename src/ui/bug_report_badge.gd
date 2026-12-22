class_name BugReportBadge
extends Button






const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const CORAL: = Color(1.0, 0.55, 0.42)
const CORAL_DIM: = Color(1.0, 0.55, 0.42, 0.75)

var unit: = 1.0

var _glyph: Control

static func create(phone: bool) -> BugReportBadge:
	var badge: = BugReportBadge.new()
	badge.unit = 2.4 if phone else 1.0
	return badge

func _ready() -> void :
	name = "BugReport"
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tooltip_text = TextCatalogScript.ui_text("report.tooltip", "Report a problem or an idea")
	var height: = 26.0 * unit
	custom_minimum_size = Vector2(height, height)
	var face: = StyleBoxFlat.new()
	face.bg_color = Color(1.0, 1.0, 1.0, 0.0)
	face.set_corner_radius_all(int(round(height * 0.5)))
	add_theme_stylebox_override("normal", face)
	var hover: = face.duplicate()
	hover.bg_color = Color(1.0, 1.0, 1.0, 0.08)
	add_theme_stylebox_override("hover", hover)
	var pressed: = face.duplicate()
	pressed.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	add_theme_stylebox_override("pressed", pressed)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_glyph = Control.new()
	_glyph.name = "Glyph"
	_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_glyph.draw.connect(_draw_glyph)
	add_child(_glyph)

func _draw_glyph() -> void :
	var center: = _glyph.size * 0.5
	var radius: = 7.5 * unit
	var line: = maxf(1.5 * unit, 1.5)
	var tint: = CORAL if is_hovered() else CORAL_DIM
	_glyph.draw_arc(center, radius, 0.0, TAU, 40, tint, line, true)

	var top: = center + Vector2(0.0, -4.2 * unit)
	var bottom: = center + Vector2(0.0, 1.4 * unit)
	_glyph.draw_line(top, bottom, tint, line * 1.15, true)
	_glyph.draw_circle(center + Vector2(0.0, 4.0 * unit), line * 0.75, tint)

func _notification(what: int) -> void :
	if what == NOTIFICATION_MOUSE_ENTER or what == NOTIFICATION_MOUSE_EXIT:
		if _glyph != null:
			_glyph.queue_redraw()
