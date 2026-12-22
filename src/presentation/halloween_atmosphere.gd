class_name HalloweenAtmosphere
extends Control



var _time: = 0.0
var _tick: = 0.0

func _ready() -> void :
	name = "HalloweenAtmosphere"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	DesktopAppearanceSettings.events.changed.connect(_refresh)
	visibility_changed.connect(_visibility)
	_refresh()

func _refresh() -> void :
	visible = HalloweenTheme.enabled()
	_visibility()
	queue_redraw()

func _visibility() -> void :
	set_process(visible and is_visible_in_tree())

func _process(delta: float) -> void :
	_time += delta
	_tick += delta
	if _tick < 0.05: return
	_tick = 0.0
	queue_redraw()

func _draw() -> void :
	if not visible: return
	for i in 14:
		var x: = fposmod(float(i) * 0.618 + sin(_time * 0.08 + i) * 0.018, 1.0) * size.x
		var y: = fposmod(float(i) * 0.391 - _time * 0.007, 1.0) * size.y
		var glow: = 0.18 + (sin(_time * 0.7 + i * 2.0) + 1.0) * 0.1
		var tint: = HalloweenTheme.MIST if i % 4 == 0 else HalloweenTheme.AMBER
		draw_circle(Vector2(x, y), 4.0, Color(tint, glow * 0.14))
		draw_circle(Vector2(x, y), 1.2, Color(tint, glow))
