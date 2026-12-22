class_name PulseDot
extends Control














const PERIOD: = 1.25
const ALPHA_LOW: = 0.35
const RING_SCALE: = 2.1

var color: = Color("ff3b30")
var radius: = 4.0

var _phase: = 0.0

static func create(dot_radius: float, dot_color: Color = Color("ff3b30")) -> PulseDot:
	var dot: = PulseDot.new()
	dot.radius = dot_radius
	dot.color = dot_color
	dot.custom_minimum_size = Vector2(dot_radius * RING_SCALE * 2.0, dot_radius * RING_SCALE * 2.0)
	return dot

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void :


	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void :
	_phase = fmod(_phase + delta / PERIOD, 1.0)
	queue_redraw()

func _draw() -> void :
	var center: = size * 0.5
	var beat: = 0.5 + 0.5 * sin(_phase * TAU)

	var ring: = radius * (1.0 + (RING_SCALE - 1.0) * _phase)
	draw_circle(center, ring, Color(color, 0.28 * (1.0 - _phase)))
	draw_circle(center, radius, Color(color, ALPHA_LOW + (1.0 - ALPHA_LOW) * beat))
