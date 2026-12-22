class_name CinematicOverlay
extends Control
















signal dismissed

const SCRIM: = Color(0.015, 0.017, 0.04, 0.9)
const ACCENT: = Color(0.553, 0.447, 1.0)
const FADE_IN: = 0.32
const FADE_OUT: = 0.42





const PHONE_FACTOR: = 1.8

var _compact: bool = bool(Engine.get_meta("ec_phone_mode", false))
var _closing: = false

func _m(value: float) -> float:
	return value * PHONE_FACTOR if _compact else value

func _mf(value: int) -> int:
	return int(round(_m(float(value))))

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 900
	modulate.a = 0.0
	resized.connect(queue_redraw)

	_build()
	create_tween().tween_property(self, "modulate:a", 1.0, FADE_IN)
	_play()





func _draw() -> void :
	draw_rect(Rect2(Vector2.ZERO, size), SCRIM)



func _build() -> void :
	pass

func _play() -> void :
	pass






func _gui_input(event: InputEvent) -> void :
	if event is InputEventMouseButton or event is InputEventScreenTouch:
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void :
	if not _closing:
		get_viewport().set_input_as_handled()

func dismiss() -> void :
	if _closing:
		return
	_closing = true
	var tween: = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE_OUT)
	tween.tween_callback( func() -> void :
		dismissed.emit()
		queue_free()
	)



func _dismiss_after(seconds: float) -> void :
	var timer: = get_tree().create_timer(seconds)
	timer.timeout.connect(dismiss)



static func minutes_of(text: String) -> int:
	var parts: = text.strip_edges().split(":")
	if parts.size() < 2:
		return 0
	return posmod(int(parts[0]) * 60 + int(parts[1]), 1440)

static func format_minutes(minutes: int) -> String:
	var wrapped: = posmod(minutes, 1440)
	return "%02d:%02d" % [wrapped / 60, wrapped % 60]
