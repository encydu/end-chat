class_name CountBadge
extends Panel
















const RED: = Color(0.92, 0.08, 0.16, 1.0)




const MAX_SHOWN: = 9

var _label: Label
var _diameter: = 18.0
var _nudge: = Vector2.ZERO



var _pulse: = false
var _tween: Tween

func _init() -> void :
	name = "CountBadge"
	visible = false


	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_label = Label.new()
	_label.name = "Count"
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_label.add_theme_color_override("font_color", Color.WHITE)
	add_child(_label)





func configure(diameter: float, font_size: int, ring: Color, nudge: Vector2 = Vector2.ZERO) -> void :
	_diameter = diameter
	_nudge = nudge
	_label.add_theme_font_size_override("font_size", font_size)

	var box: = StyleBoxFlat.new()
	box.bg_color = RED
	var radius: = int(round(diameter * 0.5))
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.corner_radius_bottom_left = radius
	box.corner_radius_bottom_right = radius
	if ring.a > 0.0:
		var width: = maxi(1, int(round(diameter * 0.11)))
		box.border_width_left = width
		box.border_width_top = width
		box.border_width_right = width
		box.border_width_bottom = width
		box.border_color = ring
	add_theme_stylebox_override("panel", box)

	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_place(diameter)

func set_count(value: int) -> void :
	visible = value > 0
	if not visible:
		_stop_pulse()
		return


	if value > MAX_SHOWN:
		_label.text = "%d+" % MAX_SHOWN
		_place(_diameter * 1.45)
	else:
		_label.text = str(value)
		_place(_diameter)
	_sync_pulse()

func set_pulse(enabled: bool) -> void :
	if _pulse == enabled: return
	_pulse = enabled
	_sync_pulse()

func is_pulsing() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()

func _sync_pulse() -> void :
	if not _pulse or not visible or not is_inside_tree():
		_stop_pulse()
		return
	if is_pulsing(): return
	_tween = create_tween().set_loops()
	_tween.tween_property(self, "modulate:a", 0.25, 0.45).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "modulate:a", 1.0, 0.45).set_trans(Tween.TRANS_SINE)

func _stop_pulse() -> void :
	if _tween != null and _tween.is_valid(): _tween.kill()
	_tween = null
	modulate.a = 1.0

func _notification(what: int) -> void :
	if what == NOTIFICATION_ENTER_TREE: _sync_pulse()
	elif what == NOTIFICATION_EXIT_TREE: _stop_pulse()

func _place(width: float) -> void :
	offset_left = - width + _nudge.x
	offset_top = _nudge.y
	offset_right = _nudge.x
	offset_bottom = _diameter + _nudge.y
