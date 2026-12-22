extends Node






















var _target: Control
var _box: Container
var _duration: = 0.28
var _fade: = 0.12
var _delay: = 0.0
var _elapsed: = 0.0
var _offset: = Vector2.ZERO
var _scale_from: = 1.0
var _pivot: = Vector2.ZERO
var _overshoot: = 1.7

var _applied: = Vector2.ZERO

var _glow: StyleBoxFlat
var _glow_color: = Color.TRANSPARENT
var _glow_width: = 0
var _glow_border: = Color.TRANSPARENT




static func arrive(target: Control, duration: float, offset: Vector2, scale_from: float, 
		pivot: Vector2, overshoot: float, fade: float, delay: = 0.0) -> Node:
	if target == null: return null
	var motion: Node = (load("res://src/ui/chat/chat_motion.gd") as GDScript).new()
	motion.name = "ChatMotion"
	motion._target = target
	motion._box = target.get_parent() as Container
	motion._duration = maxf(duration, 0.01)
	motion._fade = maxf(fade, 0.01)
	motion._delay = maxf(delay, 0.0)
	motion._offset = offset
	motion._scale_from = scale_from
	motion._pivot = pivot
	motion._overshoot = overshoot
	target.add_child(motion, false, Node.INTERNAL_MODE_BACK)


	motion._apply(0.0)
	return motion



func glow(style: StyleBoxFlat, color: Color, width: int) -> void :
	if style == null: return
	_glow = style
	_glow_color = color
	_glow_width = style.border_width_top
	_glow_border = style.border_color
	style.set_border_width_all(maxi(width, _glow_width))
	style.border_color = Color(color, 0.0)

func _ready() -> void :
	if _box != null and not _box.sort_children.is_connected(_on_sorted):
		_box.sort_children.connect(_on_sorted)

func _exit_tree() -> void :
	if _box != null and is_instance_valid(_box) and _box.sort_children.is_connected(_on_sorted):
		_box.sort_children.disconnect(_on_sorted)

func _process(delta: float) -> void :
	_elapsed += delta
	var total: = _delay + maxf(_duration, _glow_time())
	if _elapsed >= total:
		_finish()
		return
	_apply(maxf(_elapsed - _delay, 0.0))

func _glow_time() -> float:
	return 0.6 if _glow != null else 0.0



func _on_sorted() -> void :
	_applied = Vector2.ZERO
	_apply(maxf(_elapsed - _delay, 0.0))

func _apply(time: float) -> void :
	if _target == null or not is_instance_valid(_target): return
	var t: = clampf(time / _duration, 0.0, 1.0)
	var eased: = _ease_out_back(t, _overshoot)
	var shift: = _offset * (1.0 - eased)
	_target.position += shift - _applied
	_applied = shift
	var grow: = lerpf(_scale_from, 1.0, eased)
	_target.pivot_offset = _target.size * _pivot
	_target.scale = Vector2(grow, grow)
	var alpha: = clampf(time / _fade, 0.0, 1.0)
	_target.modulate.a = alpha * alpha * (3.0 - 2.0 * alpha)
	if _glow != null:

		var g: = clampf(time / 0.6, 0.0, 1.0)
		var light: = g / 0.25 if g < 0.25 else 1.0 - (g - 0.25) / 0.75
		_glow.border_color = _glow_border.lerp(_glow_color, clampf(light, 0.0, 1.0)) if _glow_width > 0\
		else Color(_glow_color, _glow_color.a * clampf(light, 0.0, 1.0))



static func _ease_out_back(t: float, overshoot: float) -> float:
	var u: = t - 1.0
	return 1.0 + (overshoot + 1.0) * u * u * u + overshoot * u * u

func _finish() -> void :
	if _target != null and is_instance_valid(_target):
		_target.position -= _applied
		_applied = Vector2.ZERO
		_target.scale = Vector2.ONE
		_target.modulate.a = 1.0
	if _glow != null:
		_glow.set_border_width_all(_glow_width)
		_glow.border_color = _glow_border
	set_process(false)
	queue_free()
