class_name DesktopAppearancePreview
extends Control

var values: Dictionary = DesktopAppearanceSettings.DEFAULTS.duplicate()

func _init() -> void :
	custom_minimum_size = Vector2(260, 148)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("desktop_keep_palette", true)

func configure(settings: Dictionary) -> void :
	values = settings.duplicate()
	queue_redraw()

func _color(value: String) -> Color: return DesktopAppearanceSettings.color(Color(value), str(values.theme))
func _box(rect: Rect2, color: Color, radius: int = 5) -> void :
	draw_style_box(OsTheme.flat(color, radius), rect)

func _draw() -> void :
	_box(Rect2(Vector2.ZERO, size), _color("302044"), 12)
	_box(Rect2(1, 1, size.x - 2, 12 * float(values.top_bar) / 100.0), _color("21162f"), 9)
	var icon: = 13.0 * float(values.icons) / 100.0
	for i in 4:
		_box(Rect2(14 + (i % 2) * (icon + 10), 26 + (i / 2) * (icon + 13), icon, icon), _color("c7aaff"), 4)
	var frame: = Rect2(size.x * 0.37, 29, size.x * 0.57, 80)
	_box(frame.grow(1), _color("60447f"), 7)
	_box(frame, _color("140d21"), 6)
	_box(Rect2(frame.position, Vector2(frame.size.x, 17 * float(values.titles) / 100.0)), _color("34214d"), 6)
	for i in 3: draw_circle(frame.position + Vector2(9 + i * 9, 8), 2.5, _color("c7aaff"))
	_box(Rect2(frame.position + Vector2(12, 35), Vector2(frame.size.x * 0.7, 5)), _color("bcb0d1"), 2)
	_box(Rect2(frame.position + Vector2(12, 47), Vector2(frame.size.x * 0.48, 4)), _color("60447f"), 2)
	_box(Rect2(frame.position + Vector2(12, 60), Vector2(30, 9)), _color("9563f5"), 3)
	var dock_size: = Vector2(120, 20) * float(values.dock) / 100.0
	var dock_position: = Vector2((size.x - dock_size.x) / 2, size.y - dock_size.y - 8)
	_box(Rect2(dock_position, dock_size), _color("21162f"), 6)
	for i in 6:
		var width: = dock_size.y * 0.52
		_box(Rect2(dock_position + Vector2(9 + i * (dock_size.x - 18) / 6, dock_size.y * 0.24), Vector2(width, width)), _color("ae82ff"), 3)
