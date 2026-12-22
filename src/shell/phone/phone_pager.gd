class_name PhonePager
extends Control















signal page_changed(index: int)


const THRESHOLD: = 10.0


const FLING_SPEED: = 420.0

const TURN_RATIO: = 0.24
const SNAP_TIME: = 0.3


const RUBBER: = 0.32
const SAMPLE_WINDOW_MS: = 120

var _strip: Control
var _pages: Array[Control] = []
var _index: = 0
var _tween: Tween

var _armed: = false
var _dragging: = false
var _origin: = 0.0
var _strip_origin: = 0.0

var _samples: Array = []



func _init() -> void :
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	_strip = Control.new()
	_strip.name = "Strip"
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_strip)
	resized.connect(_relayout)



func set_pages(pages: Array) -> void :
	for child in _strip.get_children():
		child.queue_free()
	_pages.clear()
	for page in pages:
		var control: = page as Control
		if control == null:
			continue
		_pages.append(control)
		_strip.add_child(control)
	_index = clampi(_index, 0, maxi(_pages.size() - 1, 0))
	_relayout()

func page_count() -> int:
	return _pages.size()




func scroll_progress() -> float:
	if size.x <= 1.0:
		return 0.0
	return _strip.position.x / size.x

func current_index() -> int:
	return _index



func page_of(node: Node) -> int:
	var walker: = node
	while walker != null and walker != self:


		if walker is Control:
			var found: = _pages.find(walker)
			if found >= 0:
				return found
		walker = walker.get_parent()
	return -1

func go_to(index: int, animate: bool = true) -> void :
	var target: = clampi(index, 0, maxi(_pages.size() - 1, 0))
	var moved: = target != _index
	_index = target
	_settle(animate)
	if moved:
		page_changed.emit(_index)

func _relayout() -> void :
	var page_size: = size
	if page_size.x <= 1.0 or page_size.y <= 1.0:
		return
	_strip.size = Vector2(page_size.x * maxf(float(_pages.size()), 1.0), page_size.y)
	for page_index in _pages.size():
		var page: = _pages[page_index]
		page.position = Vector2(page_size.x * float(page_index), 0.0)
		page.size = page_size
	_settle(false)

func _settle(animate: bool) -> void :
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var destination: = Vector2( - size.x * float(_index), 0.0)
	if not animate:
		_strip.position = destination
		return
	_tween = PhoneTheme.tween(self, false)
	_tween.tween_property(_strip, "position", destination, SNAP_TIME)


func _input(event: InputEvent) -> void :
	if not is_inside_tree() or not is_visible_in_tree() or _pages.size() < 2:
		return
	if event is InputEventMouseButton:
		_on_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_on_motion(event as InputEventMouseMotion)

func _on_button(event: InputEventMouseButton) -> void :
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		var hovered: = _hovered_on_pager()
		if hovered == null or _owns_its_drag(hovered):
			return
		if _tween != null and _tween.is_valid():
			_tween.kill()
		_armed = true
		_dragging = false
		_origin = event.global_position.x
		_strip_origin = _strip.position.x
		_samples = [[Time.get_ticks_msec(), _origin]]
		return
	if _dragging:
		_swallow()
		_release(event.global_position.x)
	_armed = false
	_dragging = false

func _on_motion(event: InputEventMouseMotion) -> void :
	if not _armed:
		return
	var x: = event.global_position.x
	_samples.append([Time.get_ticks_msec(), x])
	while _samples.size() > 2 and int(_samples[0][0]) < Time.get_ticks_msec() - SAMPLE_WINDOW_MS:
		_samples.pop_front()
	var travelled: = (x - _origin) / _canvas_scale()
	if not _dragging and absf(travelled) < THRESHOLD:
		return
	_dragging = true
	_strip.position.x = _rubber_band(_strip_origin + travelled)
	_swallow()





func _canvas_scale() -> float:
	if not is_inside_tree():
		return 1.0
	return maxf(get_global_transform().get_scale().x, 0.001)


func _release(x: float) -> void :
	var travelled: = (x - _origin) / _canvas_scale()
	var speed: = _release_speed(x) / _canvas_scale()
	var target: = _index
	if absf(speed) > FLING_SPEED:
		target += 1 if speed < 0.0 else -1
	elif absf(travelled) > size.x * TURN_RATIO:
		target += 1 if travelled < 0.0 else -1
	go_to(target)

func _release_speed(x: float) -> float:
	_samples.append([Time.get_ticks_msec(), x])
	var last: Array = _samples[_samples.size() - 1]
	var first: Array = _samples[0]
	for sample in _samples:
		if int(sample[0]) >= int(last[0]) - SAMPLE_WINDOW_MS:
			first = sample
			break
	var elapsed: = float(int(last[0]) - int(first[0])) / 1000.0
	if elapsed <= 0.0:
		return 0.0
	return (float(last[1]) - float(first[1])) / elapsed


func _rubber_band(wanted: float) -> float:
	var lowest: = - size.x * float(_pages.size() - 1)
	if wanted > 0.0:
		return wanted * RUBBER
	if wanted < lowest:
		return lowest + (wanted - lowest) * RUBBER
	return wanted


func _hovered_on_pager() -> Control:
	var viewport: = get_viewport()
	if viewport == null:
		return null
	var hovered: = viewport.gui_get_hovered_control()
	if hovered == null:
		return null
	if hovered == self or is_ancestor_of(hovered):
		return hovered
	return null

func _owns_its_drag(hovered: Control) -> bool:
	var node: Node = hovered
	while node != null and node != self:
		if node is Range or node is LineEdit or node is TextEdit:
			return true
		if node.has_meta("ec_owns_drag"):
			return true
		node = node.get_parent()
	return false

func _swallow() -> void :
	var viewport: = get_viewport()
	if viewport != null:
		viewport.set_input_as_handled()
