class_name ChatTypingDots
extends Control











@export var color: = Color("8696a0")
@export var animated: = true: set = set_animated
@export var wave: = true


const WAVE_PERIOD: = 1.25
const WAVE_STEP: = 0.16

const WAVE_JUMP: = 0.34

var _elapsed: = 0.0

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(40, 18)

func set_animated(value: bool) -> void :
	animated = value
	_sync_process()
	queue_redraw()

func _ready() -> void :
	_sync_process()

func _notification(what: int) -> void :
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_sync_process()

func _sync_process() -> void :
	set_process(animated and is_inside_tree() and is_visible_in_tree())

func _process(delta: float) -> void :
	_elapsed += delta
	queue_redraw()

func _draw() -> void :


	var radius: = minf(size.y * 0.22, size.x * 0.095)
	var spacing: = radius * 3.4
	var origin: = Vector2(size.x * 0.5 - spacing, size.y * 0.5)
	for index in range(3):
		var lift: = 0.0
		if animated:
			lift = _wave_lift(index) if wave else maxf(sin(_elapsed * 5.0 - float(index) * 0.65), 0.0)
		var tint: = color
		tint.a = color.a * (0.45 + 0.55 * lift)
		draw_circle(origin + Vector2(spacing * float(index), - lift * radius * (1.25 if wave else 1.5)), radius, tint)



func _wave_lift(index: int) -> float:
	var cycle: = fposmod(_elapsed - float(index) * WAVE_STEP, WAVE_PERIOD) / WAVE_PERIOD
	if cycle >= WAVE_JUMP: return 0.0
	return sin(PI * cycle / WAVE_JUMP)
