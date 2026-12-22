class_name CallOverlay
extends Control















signal finished

const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")

const BACKGROUND: = Color("07050c")
const PINK: = Color("ff4f9a")
const BLUE: = Color("3b82f6")
const RED: = Color("ff3b30")
const INK: = Color("ffffff")
const MUTED: = Color(1.0, 1.0, 1.0, 0.72)
const GLASS: = Color(1.0, 1.0, 1.0, 0.16)
const CONNECT_TIME: = 1.6
const IMAGE_FADE: = 0.45

var call_step: Dictionary = {}




var follow: Control
var repository: StoryRepository
var localize: Callable
var ui_scale: = 1.0

var _lines: Array = []
var _cursor: = -1
var _connected: = false
var _ending: = false
var _time: = 0.0
var _call_time: = 0.0
var _speaker: = ""

var _stage: Control
var _back: TextureRect
var _front: TextureRect
var _front_media: = ""
var _subs_holder: Control
var _subs: VBoxContainer
var _hint: Label
var _timer: Label
var _ring: Panel
var _self_view: PanelContainer
var _self_label: Label
var _connecting: Control
var _hangup: Button
var _toggles: = {}
var _media_order: Array = []
var _following: = false
var _placeholder: Label
var _placeholder_caption: Label

func _s(value: float) -> float:
	return value * ui_scale

func _i(value: int) -> int:
	return int(round(value * ui_scale))

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func configure(step: Dictionary, story: StoryRepository, text_of: Callable, scale_factor: float = 1.0) -> void :
	call_step = step
	repository = story
	localize = text_of
	ui_scale = scale_factor
	_lines = step.get("lines", [])

func _ready() -> void :
	_following = follow != null
	if not _following: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	else: _follow_view()
	_media_order = StoryEngine.call_media(call_step)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	var bg: = ColorRect.new()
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



func _build_stage() -> void :
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.clip_contents = true
	_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_stage)


	_back = _picture(Control.PRESET_FULL_RECT, TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	_back.modulate = Color(0.32, 0.3, 0.38, 1.0)
	_front = _picture(Control.PRESET_FULL_RECT, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	_front.name = "Camera"

func _picture(preset: int, stretch: int) -> TextureRect:
	var picture: = TextureRect.new()
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = stretch
	picture.set_anchors_and_offsets_preset(preset)
	_stage.add_child(picture)
	return picture




func _build_placeholder() -> void :
	var column: = VBoxContainer.new()
	column.name = "PlaceholderNumber"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	column.offset_bottom = - _s(260)
	column.visible = false
	add_child(column)
	_placeholder = _label("", _i(140), Color(1, 1, 1, 0.85))
	_placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_placeholder)
	_placeholder_caption = _label("", _i(16), MUTED)
	_placeholder_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_placeholder_caption)

static func is_black(texture: Texture2D) -> bool:
	if texture == null: return true
	var image: = texture.get_image()
	if image == null or image.is_empty(): return true
	if image.is_compressed():
		image = image.duplicate()
		if image.decompress() != OK: return false
	var w: = image.get_width()
	var h: = image.get_height()
	for spot in [Vector2(0.5, 0.5), Vector2(0.25, 0.33), Vector2(0.75, 0.33), Vector2(0.33, 0.75), Vector2(0.66, 0.66)]:
		var point: = Vector2i(int(w * spot.x), int(h * spot.y))
		var c: = image.get_pixelv(point)
		if c.r > 0.03 or c.g > 0.03 or c.b > 0.03: return false
	return true

func _show_placeholder(media_id: String, texture: Texture2D) -> void :
	var missing: = is_black(texture)
	(_placeholder.get_parent() as Control).visible = missing
	if not missing: return
	var number: = _media_order.find(media_id) + 1
	_placeholder.text = str(number)
	_placeholder_caption.text = "%s %d / %d · %s" % [_t("call.image", "image"), number, _media_order.size(), media_id]

func _follow_view() -> void :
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
	var record: = repository.get_media(media_id)
	var path: = str(record.get("path", ""))
	return TextureProvider.load_texture(path) if not path.is_empty() else null

func _show_image(media_id: String) -> void :
	if media_id.is_empty() or media_id == _front_media: return
	var texture: = _texture_of(media_id)
	_show_placeholder(media_id, texture)
	if texture == null: return
	_front_media = media_id


	var incoming: = _picture(Control.PRESET_FULL_RECT, TextureRect.STRETCH_KEEP_ASPECT_CENTERED)
	incoming.texture = texture
	incoming.modulate.a = 0.0
	_stage.move_child(incoming, _stage.get_child_count() - 1)
	_back.texture = texture
	var tween: = incoming.create_tween()
	tween.tween_property(incoming, "modulate:a", 1.0, IMAGE_FADE)
	var previous: = _front
	_front = incoming
	_front.name = "Camera"
	tween.tween_callback( func() -> void :
		if is_instance_valid(previous): previous.queue_free())



func _build_top_bar() -> void :
	var shade: = _gradient(true)
	shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	shade.custom_minimum_size.y = _s(150)
	shade.offset_bottom = _s(150)
	add_child(shade)
	var bar: = HBoxContainer.new()
	bar.name = "TopBar"
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_constant_override("separation", _i(14))
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	bar.position = Vector2(_s(24), _s(20))
	add_child(bar)
	var avatar_box: = Control.new()
	avatar_box.custom_minimum_size = Vector2(_s(54), _s(54))
	avatar_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(avatar_box)

	_ring = Panel.new()
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.offset_left = - _s(4);_ring.offset_top = - _s(4);_ring.offset_right = _s(4);_ring.offset_bottom = _s(4)
	var ring_style: = StyleBoxFlat.new()
	ring_style.bg_color = Color.TRANSPARENT
	ring_style.set_corner_radius_all(_i(40))
	ring_style.set_border_width_all(maxi(_i(3), 2))
	ring_style.border_color = PINK
	_ring.add_theme_stylebox_override("panel", ring_style)
	_ring.modulate.a = 0.0
	avatar_box.add_child(_ring)
	var avatar: = TextureRect.new()
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	avatar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avatar.material = _round_material()
	var profile: = _callee()
	var avatar_path: = str(profile.get("avatar", ""))
	if not avatar_path.is_empty(): avatar.texture = TextureProvider.load_texture(avatar_path)
	avatar_box.add_child(avatar)
	var names: = VBoxContainer.new()
	names.add_theme_constant_override("separation", _i(2))
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(names)
	names.add_child(_label(TextCatalog.content_field(profile, "name", "?"), _i(24), INK))
	_timer = _label(_t("call.connecting", "Connecting…"), _i(15), MUTED)
	_timer.name = "CallTimer"
	names.add_child(_timer)
	var badge: = _label(_t("call.encrypted", "Video call · end-to-end encrypted"), _i(13), MUTED)
	badge.name = "Encrypted"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


	badge.anchor_left = 1.0;badge.anchor_right = 1.0;badge.anchor_top = 0.0;badge.anchor_bottom = 0.0
	badge.offset_left = - _s(420);badge.offset_right = - _s(24)
	badge.offset_top = _s(26);badge.offset_bottom = _s(46)
	add_child(badge)

func _callee() -> Dictionary:
	if repository == null: return {}
	return repository.get_profile(str(call_step.get("with", "")))

func _round_material() -> ShaderMaterial:
	var shader: = Shader.new()
	shader.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); float d = distance(UV, vec2(0.5)); c.a *= 1.0 - smoothstep(0.47, 0.5, d); COLOR = c; }"
	var material: = ShaderMaterial.new()
	material.shader = shader
	return material

func _gradient(top: bool) -> TextureRect:
	var gradient: = Gradient.new()
	gradient.set_color(0, Color(0, 0, 0, 0.78) if top else Color(0, 0, 0, 0.0))
	gradient.set_color(1, Color(0, 0, 0, 0.0) if top else Color(0, 0, 0, 0.82))
	var texture: = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	var rect: = TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect



func _build_self_view() -> void :
	_self_view = PanelContainer.new()
	_self_view.name = "SelfView"
	_self_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_self_view.custom_minimum_size = Vector2(_s(120), _s(160))
	_self_view.anchor_left = 1.0;_self_view.anchor_right = 1.0;_self_view.anchor_top = 0.0;_self_view.anchor_bottom = 0.0
	_self_view.offset_left = - _s(24) - _s(120);_self_view.offset_right = - _s(24)
	_self_view.offset_top = _s(64);_self_view.offset_bottom = _s(64) + _s(160)
	_self_view.add_theme_stylebox_override("panel", _self_style(false))
	add_child(_self_view)
	var inside: = VBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_END
	inside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_self_view.add_child(inside)
	var glyph: = CallGlyph.new()
	glyph.kind = "person"
	glyph.color = Color(1, 1, 1, 0.22)
	glyph.custom_minimum_size = Vector2(_s(70), _s(80))
	glyph.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	glyph.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.add_child(glyph)
	_self_label = _label(_t("call.you", "You"), _i(13), MUTED)
	inside.add_child(_self_label)

func _self_style(speaking: bool) -> StyleBoxFlat:
	var style: = StyleBoxFlat.new()
	style.bg_color = Color("1a1430")
	style.set_corner_radius_all(_i(16))
	style.set_border_width_all(maxi(_i(3), 2) if speaking else maxi(_i(1), 1))
	style.border_color = BLUE if speaking else Color(1, 1, 1, 0.18)
	style.content_margin_left = _s(10);style.content_margin_right = _s(10)
	style.content_margin_top = _s(10);style.content_margin_bottom = _s(8)
	return style



func _build_subtitles() -> void :
	var shade: = _gradient(false)
	shade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	shade.offset_top = - _s(320)
	add_child(shade)


	_subs_holder = Control.new()
	_subs_holder.name = "Subtitles"
	_subs_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subs_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_subs_holder.offset_bottom = - _s(130)
	add_child(_subs_holder)
	_subs = VBoxContainer.new()
	_subs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_subs.add_theme_constant_override("separation", _i(10))
	_subs_holder.add_child(_subs)
	_hint = _label(_t("call.tap", "Tap the screen to continue"), _i(13), Color(1, 1, 1, 0.5))
	_hint.name = "Hint"
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = - _s(126)
	_hint.offset_bottom = - _s(104)
	_hint.modulate.a = 0.0
	add_child(_hint)

func _bubble(text: String, who: String) -> PanelContainer:
	var lina: = who != "mc"
	var bubble: = PanelContainer.new()
	bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style: = StyleBoxFlat.new()
	style.bg_color = Color(PINK if lina else BLUE, 0.9)
	style.set_corner_radius_all(_i(22))
	style.content_margin_left = _s(20);style.content_margin_right = _s(20)
	style.content_margin_top = _s(11);style.content_margin_bottom = _s(12)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = _i(10)
	bubble.add_theme_stylebox_override("panel", style)
	var column: = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", _i(2))
	bubble.add_child(column)
	var who_label: = _label(TextCatalog.content_field(_callee(), "name", "?") if lina else _t("call.you", "You"), _i(12), Color(1, 1, 1, 0.78))
	column.add_child(who_label)
	var line: = _label(text, _i(20), INK)
	var font: = line.get_theme_default_font()
	var widest: = _subs_width() - _s(40)
	if font != null and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _i(20)).x > widest:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.custom_minimum_size.x = widest
	column.add_child(line)
	return bubble

func _subs_width() -> float:
	var width: = size.x if size.x > 0.0 else get_viewport_rect().size.x
	return clampf(width * 0.72, _s(260), _s(760))

func _show_line(index: int) -> void :
	var line: Dictionary = _lines[index]
	var who: = str(line.get("who", "lina"))
	var item: = line.duplicate()
	item["sender"] = str(call_step.get("caller", "")) if who == "mc" else str(call_step.get("with", ""))
	var text: = str(localize.call(item)) if localize.is_valid() else TextCatalog.content_field(item, "body")
	_show_image(str(line.get("image", "")))

	while _subs.get_child_count() >= 2:
		var old: = _subs.get_child(0)
		_subs.remove_child(old)
		old.queue_free()
	for child in _subs.get_children():
		create_tween().tween_property(child, "modulate:a", 0.38, 0.25)
	var bubble: = _bubble(text, who)
	bubble.modulate.a = 0.0
	bubble.scale = Vector2(0.94, 0.94)
	_subs.add_child(bubble)
	var tween: = bubble.create_tween().set_parallel(true)
	tween.tween_property(bubble, "modulate:a", 1.0, 0.28)
	tween.tween_property(bubble, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_set_speaker(who)

func _set_speaker(who: String) -> void :
	_speaker = who
	create_tween().tween_property(_ring, "modulate:a", 1.0 if who != "mc" else 0.0, 0.2)
	_self_view.add_theme_stylebox_override("panel", _self_style(who == "mc"))



func _build_controls() -> void :
	var row: = HBoxContainer.new()
	row.name = "Controls"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _i(22))
	row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	row.offset_top = - _s(100)
	row.offset_bottom = - _s(28)
	add_child(row)
	for kind in ["mic", "cam", "share"]:
		row.add_child(_round_button(kind, GLASS, _s(58)))
	_hangup = _round_button("hangup", RED, _s(66))
	_hangup.name = "HangUp"
	_hangup.modulate.a = 0.45
	row.add_child(_hangup)

func _round_button(kind: String, fill: Color, edge: float) -> Button:
	var button: = Button.new()
	button.name = kind.capitalize()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(edge, edge)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style: = StyleBoxFlat.new()
		style.bg_color = fill.lightened(0.12) if state == "hover" else fill
		style.set_corner_radius_all(int(edge))
		button.add_theme_stylebox_override(state, style)
	var glyph: = CallGlyph.new()
	glyph.kind = kind
	glyph.color = INK
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset: = edge * 0.27
	glyph.offset_left = inset;glyph.offset_top = inset;glyph.offset_right = - inset;glyph.offset_bottom = - inset
	button.add_child(glyph)
	if kind == "hangup":
		button.pressed.connect(_on_hangup)
	else:

		_toggles[kind] = false
		button.pressed.connect( func() -> void :
			_toggles[kind] = not bool(_toggles[kind])
			glyph.off = bool(_toggles[kind])
			glyph.queue_redraw()
			for state in ["normal", "hover", "pressed"]:
				var style: = StyleBoxFlat.new()
				style.bg_color = Color(1, 1, 1, 0.9) if glyph.off else fill
				style.set_corner_radius_all(int(edge))
				button.add_theme_stylebox_override(state, style)
			glyph.color = Color("1a1430") if glyph.off else INK
			if kind == "cam": _self_label.text = _t("call.camera_off", "Camera off") if glyph.off else _t("call.you", "You"))
	return button



func _build_connecting() -> void :
	_connecting = Control.new()
	_connecting.name = "Connecting"
	_connecting.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_connecting.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_connecting)
	var veil: = ColorRect.new()
	veil.color = Color(BACKGROUND, 0.92)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_connecting.add_child(veil)
	var column: = VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", _i(22))
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_connecting.add_child(column)

	var portrait_box: = Control.new()
	portrait_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_box.custom_minimum_size = Vector2(_s(132), _s(132))
	portrait_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(portrait_box)
	var wave: = Panel.new()
	wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wave.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var wave_style: = StyleBoxFlat.new()
	wave_style.bg_color = Color.TRANSPARENT
	wave_style.set_corner_radius_all(_i(80))
	wave_style.set_border_width_all(maxi(_i(3), 2))
	wave_style.border_color = PINK
	wave.add_theme_stylebox_override("panel", wave_style)
	portrait_box.add_child(wave)
	wave.pivot_offset = Vector2(_s(66), _s(66))
	var ripple: = wave.create_tween().set_loops()
	ripple.tween_property(wave, "scale", Vector2.ONE * 1.35, 1.1).from(Vector2.ONE)
	ripple.parallel().tween_property(wave, "modulate:a", 0.0, 1.1).from(1.0)
	var portrait: = TextureRect.new()
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	portrait.material = _round_material()
	var avatar_path: = str(_callee().get("avatar", ""))
	if not avatar_path.is_empty(): portrait.texture = TextureProvider.load_texture(avatar_path)
	portrait_box.add_child(portrait)
	var label: = _label(_t("call.ringing", "Calling %s…") % TextCatalog.content_field(_callee(), "name", "?"), _i(22), INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	var pulse: = label.create_tween().set_loops()
	pulse.tween_property(label, "modulate:a", 0.45, 0.6)
	pulse.tween_property(label, "modulate:a", 1.0, 0.6)

func _connect_call() -> void :
	_connected = true
	var fade: = _connecting.create_tween()
	fade.tween_property(_connecting, "modulate:a", 0.0, 0.4)
	fade.tween_callback(_connecting.queue_free)
	_next()



func _process(delta: float) -> void :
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

	var width: = _subs_width()
	_subs.size = Vector2(width, _subs.get_combined_minimum_size().y)
	_subs.position = Vector2((_subs_holder.size.x - width) * 0.5 + sin(_time * 1.1) * _s(1.5), 
		_subs_holder.size.y - _subs.size.y + sin(_time * 1.7) * _s(3.5))
	for child in _subs.get_children():
		var bubble: = child as Control
		bubble.pivot_offset = bubble.size * 0.5
		bubble.rotation = sin(_time * 1.3 + float(bubble.get_index())) * 0.006

func _gui_input(event: InputEvent) -> void :


	if UiKit.is_tap(event):
		_next()
		accept_event()
	elif event is InputEventScreenTouch:
		accept_event()

func _unhandled_key_input(event: InputEvent) -> void :
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_next()
		get_viewport().set_input_as_handled()

func _next() -> void :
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


func _invite_hangup() -> void :
	_hangup.modulate.a = 1.0
	_hint.text = _t("call.hangup_hint", "Hang up whenever you want")
	_hint.modulate.a = 1.0
	if _hangup.has_meta("pulsing"): return
	_hangup.set_meta("pulsing", true)
	_hangup.pivot_offset = _hangup.custom_minimum_size * 0.5
	var beat: = _hangup.create_tween().set_loops()
	beat.tween_property(_hangup, "scale", Vector2.ONE * 1.08, 0.5).set_trans(Tween.TRANS_SINE)
	beat.tween_property(_hangup, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)

func _on_hangup() -> void :
	if not _connected or _ending: return
	if not is_finished_reading():


		AchievementsScript.bump("calls_hung_up")
		_next()
		return


	AchievementsScript.bump("calls_completed")
	hang_up()


func hang_up() -> void :
	if _ending: return
	_ending = true
	var fade: = create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.3)
	fade.tween_callback( func() -> void :
		finished.emit()
		queue_free())

func _label(text: String, font_size: int, color: Color) -> Label:
	var label: = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label



class CallGlyph extends Control:
	var kind: = "mic"
	var color: = Color.WHITE
	var off: = false

	func _draw() -> void :
		var w: = size.x
		var h: = size.y
		var stroke: = maxf(w * 0.09, 1.5)
		match kind:
			"mic":
				var body: = Rect2(w * 0.36, h * 0.05, w * 0.28, h * 0.5)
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
