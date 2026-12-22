class_name PhoneLockScreen
extends Control










signal finished

const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const StoryContext = preload("res://src/services/story_context.gd")



const HOLD_TIME: = 0.95

const SENSOR_RING: = 128.0
const SENSOR_EDGE: = 360.0

var _canvas: Control
var _wallpaper: TextureRect
var _fx: Control
var _content: Control
var _lock_glyph: Control
var _clock_label: Label
var _date_label: Label
var _sensor: Control
var _hint: Label

var _scale: = 1.0
var _device_rect: = Rect2()
var _time: = 0.0
var _holding: = false
var _progress: = 0.0
var _unlocking: = false
var _lock_open: = false

var _flash: = 0.0
var _rewind_tween: Tween
var _clock_shown: = ""
var _glow_accent: = OnboardingFlow.make_glow(Color(0.486, 0.302, 1.0, 0.055))
var _glow_pink: = OnboardingFlow.make_glow(Color(1.0, 0.18, 0.53, 0.035))

func _init() -> void :
	mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas = Control.new()
	_canvas.name = "DeviceCanvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.clip_contents = true
	add_child(_canvas)

	_wallpaper = TextureRect.new()
	_wallpaper.name = "Wallpaper"
	_wallpaper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wallpaper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wallpaper.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_canvas.add_child(_wallpaper)

	_fx = Control.new()
	_fx.name = "Fx"
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.draw.connect(_draw_fx)
	_canvas.add_child(_fx)

	_content = Control.new()
	_content.name = "LockContent"
	_content.mouse_filter = Control.MOUSE_FILTER_PASS
	_canvas.add_child(_content)

	_lock_glyph = Control.new()
	_lock_glyph.name = "LockGlyph"
	_lock_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lock_glyph.draw.connect(_draw_lock_glyph)
	_content.add_child(_lock_glyph)

	_clock_label = PhoneTheme.label("", 176, PhoneTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_content.add_child(_clock_label)

	_date_label = PhoneTheme.label("", 42, PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_content.add_child(_date_label)

	_sensor = Control.new()
	_sensor.name = "Sensor"
	_sensor.mouse_filter = Control.MOUSE_FILTER_STOP
	_sensor.draw.connect(_draw_sensor)
	_sensor.gui_input.connect(_on_sensor_input)
	_content.add_child(_sensor)

	_hint = PhoneTheme.label(
		PhoneTheme.tr_phone("lock_hint", "Hold the sensor to unlock"), 
		31, PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_content.add_child(_hint)

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wallpaper.stretch_mode = UiPreferences.wallpaper_stretch_mode()
	TextureProvider.apply_texture(_wallpaper, UiPreferences.get_wallpaper_path())
	_relayout()
	get_viewport().size_changed.connect(_relayout)
	_refresh_clock()

	modulate = Color(1.0, 1.0, 1.0, 0.0)
	_content.position.y = -44.0
	var tween: = PhoneTheme.tween(self)
	tween.tween_property(self, "modulate:a", 1.0, 0.3)
	tween.tween_property(_content, "position:y", 0.0, 0.5)



	var drift: = create_tween().set_loops()
	drift.tween_property(_wallpaper, "scale", Vector2(1.05, 1.05), 9.0)\
	.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	drift.tween_property(_wallpaper, "scale", Vector2.ONE, 9.0)\
	.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _relayout() -> void :
	var viewport: = get_viewport_rect().size
	_device_rect = PhoneTheme.device_rect(viewport)
	_scale = _device_rect.size.x / PhoneTheme.DESIGN_WIDTH


	var device: Vector2 = _device_rect.size / _scale
	_canvas.position = _device_rect.position
	_canvas.scale = Vector2(_scale, _scale)
	_canvas.size = device
	for full in [_wallpaper, _fx, _content]:
		(full as Control).position = Vector2.ZERO
		(full as Control).size = device
	_wallpaper.pivot_offset = device * 0.5

	var width: = PhoneTheme.DESIGN_WIDTH
	_lock_glyph.size = Vector2(64.0, 64.0)
	_lock_glyph.position = Vector2((width - 64.0) * 0.5, 262.0)
	_clock_label.size = Vector2(width, 240.0)
	_clock_label.position = Vector2(0.0, 352.0)
	_date_label.size = Vector2(width, 60.0)
	_date_label.position = Vector2(0.0, 610.0)
	var sensor_top: = device.y - 744.0
	_sensor.size = Vector2(SENSOR_EDGE, SENSOR_EDGE)
	_sensor.position = Vector2((width - SENSOR_EDGE) * 0.5, sensor_top)
	_sensor.pivot_offset = _sensor.size * 0.5
	_hint.size = Vector2(width, 44.0)
	_hint.position = Vector2(0.0, sensor_top + SENSOR_EDGE + 26.0)




func _draw() -> void :
	var area: = get_rect().size
	draw_polygon(
		[Vector2.ZERO, Vector2(area.x, 0.0), area, Vector2(0.0, area.y)], 
		[PhoneTheme.BACKDROP_TOP, PhoneTheme.BACKDROP_TOP, PhoneTheme.BACKDROP_BOTTOM, PhoneTheme.BACKDROP_BOTTOM])

func _process(delta: float) -> void :
	_time += delta
	if _holding and not _unlocking:
		_advance_hold(delta)
	_refresh_clock()
	_fx.queue_redraw()
	_sensor.queue_redraw()



func _advance_hold(delta: float) -> void :
	_progress = minf(_progress + delta / HOLD_TIME, 1.0)
	if _progress >= 1.0:
		_begin_unlock()

func _refresh_clock() -> void :
	var clock: = StoryContext.display_clock()
	if clock == _clock_shown:
		return
	_clock_shown = clock
	_clock_label.text = clock
	var engine: Variant = Engine.get_meta("ec_story_engine") if Engine.has_meta("ec_story_engine") else null
	var date_text: = ""
	if engine != null:
		date_text = str(engine.call("date_label"))
	if date_text.is_empty():
		var now: = Time.get_datetime_dict_from_system()
		date_text = "%02d/%02d" % [int(now.day), int(now.month)]
	_date_label.text = date_text


func _on_sensor_input(event: InputEvent) -> void :
	if _unlocking:
		return
	var press: = event as InputEventMouseButton
	if press != null and press.button_index == MOUSE_BUTTON_LEFT:
		if press.pressed:
			_start_hold()
		else:
			_stop_hold()
		return


	var motion: = event as InputEventMouseMotion
	if motion != null and _holding:
		if motion.position.distance_to(_sensor.size * 0.5) > SENSOR_EDGE * 0.62:
			_stop_hold()

func _start_hold() -> void :
	if _rewind_tween != null and _rewind_tween.is_valid():
		_rewind_tween.kill()
	_holding = true

func _stop_hold() -> void :
	if not _holding:
		return
	_holding = false
	if _unlocking:
		return


	_rewind_tween = create_tween()
	_rewind_tween.tween_method( func(value: float) -> void : _progress = value, _progress, 0.0, 0.22)
	var shake: = create_tween()
	var rest: = _hint.position.x
	shake.tween_property(_hint, "position:x", rest - 14.0, 0.05)
	shake.tween_property(_hint, "position:x", rest + 10.0, 0.07)
	shake.tween_property(_hint, "position:x", rest, 0.08)

func _begin_unlock() -> void :
	if _unlocking:
		return
	_unlocking = true
	_holding = false
	_flash = 1.0
	_lock_open = true
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(35)
	_lock_glyph.queue_redraw()



	_lock_glyph.pivot_offset = _lock_glyph.size * 0.5
	var pop: = PhoneTheme.tween(self)
	pop.tween_property(_lock_glyph, "scale", Vector2(1.35, 1.35), 0.14)
	pop.tween_property(_lock_glyph, "scale", Vector2.ONE, 0.22).set_delay(0.14)
	pop.tween_method( func(value: float) -> void : _flash = value, 1.0, 0.0, 0.5)
	var leave: = PhoneTheme.tween(self)
	leave.tween_property(_content, "position:y", -220.0, 0.42).set_delay(0.24)
	leave.tween_property(_content, "modulate:a", 0.0, 0.34).set_delay(0.24)
	leave.tween_property(self, "modulate:a", 0.0, 0.3).set_delay(0.42)
	leave.tween_callback(_finish).set_delay(0.74)

var _finished: = false

func _finish() -> void :
	if _finished:
		return
	_finished = true
	finished.emit()
	queue_free()



func unlock_now() -> void :
	if _unlocking:
		return
	_unlocking = true
	_finish()

func is_holding() -> bool:
	return _holding

func hold_progress() -> float:
	return _progress





func _draw_fx() -> void :
	var area: = _fx.size
	_fx.draw_polygon(
		[Vector2.ZERO, Vector2(area.x, 0.0), Vector2(area.x, area.y * 0.42), Vector2(0.0, area.y * 0.42)], 
		[Color(0.0, 0.0, 0.0, 0.42), Color(0.0, 0.0, 0.0, 0.42), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0)])
	_fx.draw_polygon(
		[Vector2(0.0, area.y * 0.6), Vector2(area.x, area.y * 0.6), area, Vector2(0.0, area.y)], 
		[Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.0), Color(0.0, 0.0, 0.0, 0.5), Color(0.0, 0.0, 0.0, 0.5)])
	_draw_glow(_glow_accent, Vector2(area.x * (0.28 + 0.1 * sin(_time * 0.21)), area.y * (0.3 + 0.06 * sin(_time * 0.17))), 380.0)
	_draw_glow(_glow_pink, Vector2(area.x * (0.74 + 0.08 * sin(_time * 0.16 + 2.1)), area.y * (0.68 + 0.05 * cos(_time * 0.19))), 430.0)



func _draw_glow(glow: Texture2D, center: Vector2, radius: float) -> void :
	_fx.draw_texture_rect(glow, 
		Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false)


func _draw_lock_glyph() -> void :
	var area: = _lock_glyph.size
	var tint: = Color(0.72, 0.55, 1.0, 0.95) if _lock_open else Color(PhoneTheme.TEXT, 0.8)
	var body: = Rect2(area.x * 0.5 - 17.0, area.y - 27.0, 34.0, 26.0)
	var style: = StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(7)
	style.draw(_lock_glyph.get_canvas_item(), body)


	var hinge: = Vector2(area.x * 0.5, body.position.y)
	if _lock_open:
		_lock_glyph.draw_arc(hinge + Vector2(-2.0, -7.0), 13.0, PI, TAU * 0.93, 20, tint, 6.0, true)
	else:
		_lock_glyph.draw_arc(hinge, 13.0, PI, TAU, 20, tint, 6.0, true)



func _draw_sensor() -> void :
	var center: = _sensor.size * 0.5
	var engaged: = _holding or _unlocking


	_sensor.draw_circle(center, SENSOR_RING + 14.0, Color(0.0, 0.0, 0.0, 0.22))
	_sensor.draw_arc(center, SENSOR_RING, 0.0, TAU, 72, Color(1.0, 1.0, 1.0, 0.22), 5.0, true)



	if engaged and not _unlocking:
		for wave in 2:
			var phase: = fmod(_time * 0.9 + float(wave) * 0.5, 1.0)
			_sensor.draw_arc(center, SENSOR_RING + 8.0 + phase * 46.0, 0.0, TAU, 72, 
				Color(0.639, 0.365, 0.996, 0.3 * (1.0 - phase)), 3.0, true)
		_sensor.draw_circle(center, SENSOR_RING - 10.0, 
			Color(0.639, 0.365, 0.996, 0.1 + 0.05 * sin(_time * 6.0)))


	if _progress > 0.001:
		var sweep: = TAU * _progress
		_sensor.draw_arc(center, SENSOR_RING, - PI * 0.5, - PI * 0.5 + sweep, 72, 
			PhoneTheme.ACCENT, 11.0, true)

		for angle in [ - PI * 0.5, - PI * 0.5 + sweep]:
			_sensor.draw_circle(center + Vector2(cos(angle), sin(angle)) * SENSOR_RING, 
				5.5, PhoneTheme.ACCENT)


	if _flash > 0.001:
		_sensor.draw_arc(center, SENSOR_RING, 0.0, TAU, 72, 
			Color(1.0, 1.0, 1.0, 0.85 * _flash), 11.0, true)
		_sensor.draw_circle(center, SENSOR_RING - 8.0, Color(0.72, 0.55, 1.0, 0.2 * _flash))



	var lit: = clampf(0.45 + _progress * 0.55 + (0.15 if engaged else 0.0), 0.0, 1.0)
	var ridge: = Color(PhoneTheme.TEXT, 0.35).lerp(Color(0.78, 0.62, 1.0, 1.0), lit)
	for index in 5:
		var radius: = 24.0 + float(index) * 15.0
		var reach: = 2.05 - float(index) * 0.14
		var start: = - PI * 0.5 - reach
		var stop: = - PI * 0.5 + reach
		if index % 2 == 1:

			var gap_at: = lerpf(start, stop, 0.32 if index == 1 else 0.68)
			var gap: = 0.24
			_sensor.draw_arc(center, radius, start, gap_at - gap * 0.5, 24, ridge, 7.0, true)
			_sensor.draw_arc(center, radius, gap_at + gap * 0.5, stop, 24, ridge, 7.0, true)
		else:
			_sensor.draw_arc(center, radius, start, stop, 30, ridge, 7.0, true)

	_sensor.draw_circle(center + Vector2(0.0, 2.0), 6.5, ridge)
