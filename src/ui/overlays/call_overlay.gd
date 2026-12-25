class_name CallOverlay
extends Control

signal finished

const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const CallBuild = preload("res://src/ui/overlays/call_build.gd")

const BACKGROUND:= Color("07050c")
const PINK:= Color("ff4f9a")
const BLUE:= Color("3b82f6")
const RED:= Color("ff3b30")
const INK:= Color("ffffff")
const MUTED:= Color(1.0, 1.0, 1.0, 0.72)
const GLASS:= Color(1.0, 1.0, 1.0, 0.16)
const CONNECT_TIME:= 1.6
const IMAGE_FADE:= 0.45

var call_step: Dictionary = {}

var follow: Control
var repository: StoryRepository
var localize: Callable
var ui_scale:= 1.0

var _lines: Array = []
var _cursor:= -1
var _connected:= false
var _ending:= false
var _time:= 0.0
var _call_time:= 0.0
var _speaker:= ""

var _stage: Control
var _back: TextureRect
var _front: TextureRect
var _front_media:= ""
var _subs_holder: Control
var _subs: VBoxContainer
var _hint: Label
var _timer: Label
var _ring: Panel
var _self_view: PanelContainer
var _self_label: Label
var _connecting: Control
var _hangup: Button
var _toggles:= {}
var _media_order: Array = []
var _following:= false
var _placeholder: Label
var _placeholder_caption: Label

func _s(value: float) -> float:
	return value * ui_scale

func _i(value: int) -> int:
	return int(round(value * ui_scale))

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func configure(step: Dictionary, story: StoryRepository, text_of: Callable, scale_factor: float = 1.0) -> void:
	call_step = step
	repository = story
	localize = text_of
	ui_scale = scale_factor
	_lines = step.get("lines", [])

func _ready() -> void:
	_following = follow != null
	if not _following: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else: _follow_view()
	_media_order = StoryEngine.call_media(call_step)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	var bg:= ColorRect.new()
	bg.color = BACKGROUND
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	_build_stage()
	_build_placeholder()
	_build_top_bar()
	_build_self_view()
	_build_subtitles()
	_build_controls()
	_build_connecting()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)
	grab_focus()

func _build_stage() -> void: CallBuild.build_stage(self)

func _picture(preset: int, stretch: int) -> TextureRect: return CallBuild.picture(self, preset, stretch)

func _build_placeholder() -> void: CallBuild.build_placeholder(self)

static func is_black(texture: Texture2D) -> bool:
	if texture == null: return true
	var image:= texture.get_image()
	if image == null or image.is_empty(): return true
	if image.is_compressed():
		image = image.duplicate()
		if image.decompress() != OK: return false
	var w:= image.get_width()
	var h:= image.get_height()
	for spot in [Vector2(0.5, 0.5), Vector2(0.25, 0.33), Vector2(0.75, 0.33), Vector2(0.33, 0.75), Vector2(0.66, 0.66)]:
		var point:= Vector2i(int(w * spot.x), int(h * spot.y))
		var c:= image.get_pixelv(point)
		if c.r > 0.03 or c.g > 0.03 or c.b > 0.03: return false
	return true

func _show_placeholder(media_id: String, texture: Texture2D) -> void:
	var missing:= is_black(texture)
	(_placeholder.get_parent() as Control).visible = missing
	if not missing: return
	var number:= _media_order.find(media_id) + 1
	_placeholder.text = str(number)
	_placeholder_caption.text = "%s %d / %d · %s" % [_t("call.image", "image"), number, _media_order.size(), media_id]

func _follow_view() -> void:
	if not _following: return

	if not is_instance_valid(follow):
		_following = false
		queue_free()
		return
	if top_level:
		global_position = follow.global_position
		scale = follow.get_global_transform().get_scale()
	else:
		position = follow.position
		scale = follow.scale
	size = follow.size
	visible = follow.is_visible_in_tree()

func _texture_of(media_id: String) -> Texture2D:
	if repository == null or media_id.is_empty(): return null
	var record:= repository.get_media(media_id)
	var path:= str(record.get("path", ""))
	return TextureProvider.load_texture(path) if not path.is_empty() else null

func _show_image(media_id: String) -> void:
	if media_id.is_empty() or media_id == _front_media: return
	var texture:= _texture_of(media_id)
	_show_placeholder(media_id, texture)
	if texture == null: return
	_front_media = media_id

	var incoming:= _picture(Control.PRESET_FULL_RECT, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	incoming.texture = texture
	incoming.modulate.a = 0.0
	_stage.move_child(incoming, _stage.get_child_count() - 1)
	_back.texture = texture
	var tween:= incoming.create_tween()
	tween.tween_property(incoming, "modulate:a", 1.0, IMAGE_FADE)
	var previous:= _front
	_front = incoming
	_front.name = "Camera"
	tween.tween_callback( func() -> void:
		if is_instance_valid(previous): previous.queue_free())

func _build_top_bar() -> void: CallBuild.build_top_bar(self)

func _callee() -> Dictionary: return CallBuild.callee(self)

func _round_material() -> ShaderMaterial: return CallBuild.round_material(self)

func _gradient(top: bool) -> TextureRect: return CallBuild.gradient(self, top)

func _build_self_view() -> void: CallBuild.build_self_view(self)

func _self_style(speaking: bool) -> StyleBoxFlat: return CallBuild.self_style(self, speaking)

func _build_subtitles() -> void: CallBuild.build_subtitles(self)

func _bubble(text: String, who: String) -> PanelContainer: return CallBuild.bubble(self, text, who)

func _subs_width() -> float: return CallBuild.subs_width(self)

func _show_line(index: int) -> void:
	var line: Dictionary = _lines[index]
	var who:= str(line.get("who", "lucia"))
	var item:= line.duplicate()
	item["sender"] = str(call_step.get("caller", "")) if who == "mc" else str(call_step.get("with", ""))
	var text:= str(localize.call(item)) if localize.is_valid() else TextCatalog.content_field(item, "body")
	_show_image(str(line.get("image", "")))

	while _subs.get_child_count() >= 2:
		var old:= _subs.get_child(0)
		_subs.remove_child(old)
		old.queue_free()
	for child in _subs.get_children():
		create_tween().tween_property(child, "modulate:a", 0.38, 0.25)
	var bubble:= _bubble(text, who)
	bubble.modulate.a = 0.0
	bubble.scale = Vector2(0.94, 0.94)
	_subs.add_child(bubble)
	var tween:= bubble.create_tween().set_parallel(true)
	tween.tween_property(bubble, "modulate:a", 1.0, 0.28)
	tween.tween_property(bubble, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_set_speaker(who)

func _set_speaker(who: String) -> void:
	_speaker = who
	create_tween().tween_property(_ring, "modulate:a", 1.0 if who != "mc" else 0.0, 0.2)
	_self_view.add_theme_stylebox_override("panel", _self_style(who == "mc"))

func _build_controls() -> void: CallBuild.build_controls(self)

func _round_button(kind: String, fill: Color, edge: float) -> Button: return CallBuild.round_button(self, kind, fill, edge)

func _build_connecting() -> void: CallBuild.build_connecting(self)

func _connect_call() -> void:
	_connected = true
	var fade:= _connecting.create_tween()
	fade.tween_property(_connecting, "modulate:a", 0.0, 0.4)
	fade.tween_callback(_connecting.queue_free)
	_next()

func _process(delta: float) -> void:
	_time += delta
	_follow_view()
	if not _connected:
		if _time >= CONNECT_TIME: _connect_call()
		return
	if not _ending:
		_call_time += delta
		_timer.text = "%s · %02d:%02d" % [_t("call.video", "Video call"), int(_call_time / 60.0), int(_call_time) % 60]

	if is_instance_valid(_front):
		_front.pivot_offset = _front.size * 0.5
		_front.scale = Vector2.ONE * 1.03
		_front.position = Vector2(sin(_time * 0.7) * _s(3.0), cos(_time * 0.53) * _s(2.5))

	var width:= _subs_width()
	_subs.size = Vector2(width, _subs.get_combined_minimum_size().y)
	_subs.position = Vector2((_subs_holder.size.x - width) * 0.5 + sin(_time * 1.1) * _s(1.5),
		_subs_holder.size.y - _subs.size.y + sin(_time * 1.7) * _s(3.5))
	for child in _subs.get_children():
		var bubble:= child as Control
		bubble.pivot_offset = bubble.size * 0.5
		bubble.rotation = sin(_time * 1.3 + float(bubble.get_index())) * 0.006

func _gui_input(event: InputEvent) -> void:

	if UiKit.is_tap(event):
		_next()
		accept_event()
	elif event is InputEventScreenTouch:
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_next()
		get_viewport().set_input_as_handled()

func _next() -> void:
	if not _connected or _ending: return
	if _cursor + 1 < _lines.size():
		_cursor += 1
		_show_line(_cursor)
		_hint.modulate.a = 1.0 if _cursor == 0 else 0.0
		if _cursor == _lines.size() - 1: _invite_hangup()
		return
	_invite_hangup()

func is_finished_reading() -> bool:
	return _cursor >= _lines.size() - 1

func _invite_hangup() -> void:
	_hangup.modulate.a = 1.0
	_hint.text = _t("call.hangup_hint", "Hang up whenever you want")
	_hint.modulate.a = 1.0
	if _hangup.has_meta("pulsing"): return
	_hangup.set_meta("pulsing", true)
	_hangup.pivot_offset = _hangup.custom_minimum_size * 0.5
	var beat:= _hangup.create_tween().set_loops()
	beat.tween_property(_hangup, "scale", Vector2.ONE * 1.08, 0.5).set_trans(Tween.TRANS_SINE)
	beat.tween_property(_hangup, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)

func _on_hangup() -> void:
	if not _connected or _ending: return
	if not is_finished_reading():

		AchievementsScript.bump("calls_hung_up")
		_next()
		return

	AchievementsScript.bump("calls_completed")
	hang_up()

func hang_up() -> void:
	if _ending: return
	_ending = true
	var fade:= create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.3)
	fade.tween_callback( func() -> void:
		finished.emit()
		queue_free())

func _label(text: String, font_size: int, color: Color) -> Label: return CallBuild.label(self, text, font_size, color)

class CallGlyph extends Control:
	var kind:= "mic"
	var color:= Color.WHITE
	var off:= false

	func _draw() -> void:
		var w:= size.x
		var h:= size.y
		var stroke:= maxf(w * 0.09, 1.5)
		match kind:
			"mic":
				var body:= Rect2(w * 0.36, h * 0.05, w * 0.28, h * 0.5)
				draw_rect(Rect2(body.position + Vector2(0, body.size.x * 0.5), body.size - Vector2(0, body.size.x)), color)
				draw_circle(body.position + Vector2(body.size.x * 0.5, body.size.x * 0.5), body.size.x * 0.5, color)
				draw_circle(body.position + Vector2(body.size.x * 0.5, body.size.y - body.size.x * 0.5), body.size.x * 0.5, color)
				draw_arc(Vector2(w * 0.5, h * 0.42), w * 0.3, 0.0, PI, 18, color, stroke)
				draw_line(Vector2(w * 0.5, h * 0.72), Vector2(w * 0.5, h * 0.9), color, stroke)
				draw_line(Vector2(w * 0.32, h * 0.92), Vector2(w * 0.68, h * 0.92), color, stroke)
			"cam":
				draw_rect(Rect2(w * 0.05, h * 0.25, w * 0.62, h * 0.5), color)
				draw_colored_polygon(PackedVector2Array([Vector2(w * 0.7, h * 0.5), Vector2(w * 0.95, h * 0.28), Vector2(w * 0.95, h * 0.72)]), color)
			"share":
				draw_rect(Rect2(w * 0.08, h * 0.15, w * 0.84, h * 0.58), color, false, stroke)
				draw_line(Vector2(w * 0.5, h * 0.6), Vector2(w * 0.5, h * 0.3), color, stroke)
				draw_colored_polygon(PackedVector2Array([Vector2(w * 0.5, h * 0.22), Vector2(w * 0.36, h * 0.38), Vector2(w * 0.64, h * 0.38)]), color)
				draw_line(Vector2(w * 0.3, h * 0.88), Vector2(w * 0.7, h * 0.88), color, stroke)
			"hangup":
				draw_arc(Vector2(w * 0.5, h * 0.72), w * 0.42, PI * 1.12, PI * 1.88, 24, color, stroke * 2.2)
				draw_circle(Vector2(w * 0.5, h * 0.72) + Vector2(cos(PI * 1.12), sin(PI * 1.12)) * w * 0.42, stroke * 1.6, color)
				draw_circle(Vector2(w * 0.5, h * 0.72) + Vector2(cos(PI * 1.88), sin(PI * 1.88)) * w * 0.42, stroke * 1.6, color)
			"person":
				draw_circle(Vector2(w * 0.5, h * 0.32), minf(w, h) * 0.2, color)
				draw_arc(Vector2(w * 0.5, h * 1.0), minf(w, h) * 0.42, PI, TAU, 24, color, minf(w, h) * 0.2)
		if off:
			draw_line(Vector2(w * 0.08, h * 0.08), Vector2(w * 0.92, h * 0.92), color, stroke * 1.2)
