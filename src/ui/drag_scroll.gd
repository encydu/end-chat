class_name DragScroll
extends Node



























const THRESHOLD: = 6.0





const FRICTION: = 2.6
const MIN_FLING: = 120.0
const MAX_FLING: = 5000.0
const STOP_SPEED: = 40.0


const SAMPLE_WINDOW_MS: = 120

var _scroll: ScrollContainer
var _horizontal: = false
var _after_drag: Callable

var _armed: = false
var _dragging: = false


var _catch: = false
var _origin: = 0.0
var _origin_offset: = 0

var _samples: Array = []




var _flying: = false
var _velocity: = 0.0
var _fly_offset: = 0.0



static func attach(scroll: ScrollContainer, after_drag: = Callable(), horizontal: = false) -> DragScroll:



	for child in scroll.get_children():
		if child is DragScroll and (child as DragScroll)._horizontal == horizontal:
			var existing: = child as DragScroll
			if after_drag.is_valid():
				existing._after_drag = after_drag
			return existing
	var node: = DragScroll.new()
	node.name = "DragScrollH" if horizontal else "DragScroll"
	node._scroll = scroll
	node._horizontal = horizontal
	node._after_drag = after_drag
	scroll.add_child(node)
	return node

func _ready() -> void :
	set_process(false)

func is_dragging() -> bool:
	return _dragging

func _input(event: InputEvent) -> void :
	if _scroll == null or not _scroll.is_inside_tree() or not _scroll.is_visible_in_tree():
		return
	if event is InputEventMouseButton:
		_on_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_on_motion(event as InputEventMouseMotion)

func _on_button(event: InputEventMouseButton) -> void :
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		var hovered: = _hovered_on_list()
		if hovered == null:
			return
		if _owns_its_drag(hovered):
			return
		_catch = _flying
		_stop_fling()
		_armed = true
		_dragging = false
		_origin = _axis(event.global_position)
		_origin_offset = _current_offset()
		_samples = [[Time.get_ticks_msec(), _origin]]
		return




	if _dragging:
		_swallow()
		_launch_fling(event.global_position)
	elif _armed and _catch:
		_swallow()
	_armed = false
	_dragging = false
	_catch = false

func _on_motion(event: InputEventMouseMotion) -> void :
	if not _armed:
		return
	var position: = _axis(event.global_position)
	_samples.append([Time.get_ticks_msec(), position])
	while _samples.size() > 2 and int(_samples[0][0]) < Time.get_ticks_msec() - SAMPLE_WINDOW_MS:
		_samples.pop_front()
	var travelled: = (position - _origin) / _canvas_scale()
	if not _dragging and absf(travelled) < THRESHOLD:
		return
	_dragging = true
	_set_offset(_origin_offset - int(travelled))
	if _after_drag.is_valid():
		_after_drag.call()
	_swallow()







func _canvas_scale() -> float:
	if _scroll == null or not _scroll.is_inside_tree():
		return 1.0
	var scale: = _scroll.get_global_transform().get_scale()
	return maxf(scale.x if _horizontal else scale.y, 0.001)



func _launch_fling(release_position: Vector2) -> void :
	_samples.append([Time.get_ticks_msec(), _axis(release_position)])
	var last: Array = _samples[_samples.size() - 1]
	var first: Array = _samples[0]
	for sample in _samples:
		if int(sample[0]) >= int(last[0]) - SAMPLE_WINDOW_MS:
			first = sample
			break
	var elapsed: = float(int(last[0]) - int(first[0])) / 1000.0
	if elapsed <= 0.0:
		return


	var speed: = (float(last[1]) - float(first[1])) / elapsed / _canvas_scale()
	if absf(speed) < MIN_FLING:
		return
	_velocity = clampf(speed, - MAX_FLING, MAX_FLING)
	_fly_offset = float(_current_offset())
	_flying = true
	set_process(true)

func _process(delta: float) -> void :
	if not _flying or _scroll == null or not _scroll.is_inside_tree():
		_stop_fling()
		return
	_velocity *= exp( - FRICTION * delta)
	_fly_offset -= _velocity * delta
	var target: = int(round(_fly_offset))
	_set_offset(target)


	if _current_offset() != target:
		_stop_fling()
		return
	if _after_drag.is_valid():
		_after_drag.call()
	if absf(_velocity) < STOP_SPEED:
		_stop_fling()

func _stop_fling() -> void :
	_flying = false
	_velocity = 0.0
	set_process(false)






func _hovered_on_list() -> Control:
	var viewport: = _scroll.get_viewport()
	if viewport == null:
		return null
	var hovered: = viewport.gui_get_hovered_control()
	if hovered == null:
		return null
	if hovered == _scroll or _scroll.is_ancestor_of(hovered):
		return hovered
	return null




func _owns_its_drag(hovered: Control) -> bool:
	var node: Node = hovered
	while node != null and node != _scroll:
		if node is Range or node is LineEdit or node is TextEdit:
			return true
		if node.has_meta("ec_owns_drag"):
			return true
		node = node.get_parent()
	return false

func _axis(point: Vector2) -> float:
	return point.x if _horizontal else point.y

func _current_offset() -> int:
	return _scroll.scroll_horizontal if _horizontal else _scroll.scroll_vertical

func _set_offset(value: int) -> void :
	if _horizontal:
		_scroll.scroll_horizontal = value
	else:
		_scroll.scroll_vertical = value

func _swallow() -> void :
	var viewport: = _scroll.get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
