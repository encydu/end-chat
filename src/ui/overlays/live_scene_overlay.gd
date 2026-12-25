class_name LiveSceneOverlay
extends Control

signal progressed(cursor: int, clock_s: int)
signal choice_made(index: int)
signal finished
signal closed

const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const LiveScenePlayerScript = preload("res://src/domain/live_scene_player.gd")
const GhostlinkFeedScript = preload("res://src/apps/ghostlink_feed.gd")
const LiveSceneBuild = preload("res://src/ui/overlays/live_scene_build.gd")

const BG:= GhostlinkFeedScript.BG
const LINE:= GhostlinkFeedScript.LINE
const PHOSPHOR:= GhostlinkFeedScript.PHOSPHOR
const PHOSPHOR_DIM:= GhostlinkFeedScript.PHOSPHOR_DIM
const ALERT:= GhostlinkFeedScript.ALERT

const INK:= Color("f2eefc")
const ACCENT:= Color("b79bff")
const OUTLINE:= Color(0.05, 0.03, 0.09, 0.92)

const TARGET_TINT:= Color("ffb3cf")

const SPEAKER:= Color("9ff7c0")

const FADE:= 0.7
const FADE_REDUCED:= 0.3
const CAMERA_SECONDS:= 16.0
const OPEN_SECONDS:= 0.8
const OPEN_REDUCED:= 0.4
const CLOSE_SECONDS:= 0.7
const CLOSE_REDUCED:= 0.4
const FLASH_ONE:= 0.52
const PREVIOUS_ALPHA:= 0.55
const DEFAULT_CAM:= [0.5, 0.45, 1.02, 1.08]

var phone_layout:= false
var reduced_motion:= false

var ui_scale:= 0.0

var player: LiveScenePlayer
var repository: StoryRepository
var localize: Callable = Callable()
var names: Dictionary = {}
var gl_names: Dictionary = {}
var choice: Dictionary = {}

var _live_id:= ""

var _messages:= false
var _since_line:= 0.0
var _built:= false
var _pending: Array = []
var _finished_sent:= false
var _chosen:= false
var _u:= 1.0

var _current: Dictionary = {}
var _previous: Dictionary = {}
var _fade:= 1.0
var _textures: Dictionary = {}

var _typing_from:= ""
var _last_sub: Dictionary = {}
var _opening:= -1.0
var _closing:= -1.0
var _flash_time:= -1.0
var _flash_count:= 0
var _pulse:= 0.0

var _column_log: Array = []

var _image_pane: Control
var _slide_view: Control
var _ticks: HBoxContainer
var _place: Label
var _subs: VBoxContainer
var _choice_box: VBoxContainer
var _hint: Label
var _ghost: PanelContainer
var _target_label: Label
var _call_bar: PanelContainer
var _call_title: Label
var _call_sub: Label
var _clock: Label
var _call_wave: Control
var _feed_scroll: ScrollContainer
var _feed: VBoxContainer
var _typing: Label
var _flash: ColorRect
var _black: ColorRect
var _italic: FontVariation
var _bold: FontVariation
var _mono: Font
var _painter: GhostlinkFeed
var _focus_tween: Tween

func configure(step: Dictionary, progress: Dictionary, text_of: Callable, story: StoryRepository) -> void:
	if not is_inside_tree():
		_pending = [step, progress, text_of, story]
		return
	var opening:= player == null
	var same_scene:= not opening and str(step.get("id", "")) == _live_id
	localize = text_of
	repository = story
	names.merge(progress.get("names", {}), true)
	gl_names.merge(progress.get("gl_names", {}), true)
	player = LiveScenePlayerScript.new(step, progress)
	var messages:= not str(step.get("column", "ghost_")).begins_with("ghost_")
	if messages != _messages:
		_messages = messages

		if _built:
			for child in get_children(): _drop(child)
			_built = false
			_current = {}
			_previous = {}
	_live_id = str(step.get("id", ""))
	choice = {}
	_chosen = false
	_finished_sent = false
	_since_line = 0.0
	if not same_scene: _textures = {}
	if not _built: _build()
	_refresh_head()
	_choice_box.visible = false
	_hint.visible = true
	if opening:

		_paint_all()
	else:

		for index in player.cursor: _append_line(player.lines[index], false)
		_paint_state(true)
	if player.cursor == 0 and not player.is_done():

		_step()
	if opening and not bool(progress.get("resume", false)) and bool(step.get("first", true)):
		_opening = 0.0
		_black.modulate.a = 1.0
	elif opening:
		_black.modulate.a = 0.0

func show_choice(value: Dictionary) -> void:
	choice = value
	_chosen = false
	if player != null: player.choice_slide = int(value.get("slide", 0))
	if not _built: return

	_paint_state(true)
	_draw_choice()

func close_scene() -> void:
	if is_ending(): return
	_closing = 0.0
	if _hint != null: _hint.visible = false

func is_ending() -> bool:
	return _closing >= 0.0 or _closing == -2.0

func set_compact_layout(enabled: bool) -> void:
	if phone_layout == enabled: return
	phone_layout = enabled
	if _built: _rebuild()

func current_clock() -> int:
	return player.clock_now(_since_line) if player != null else 0

func waiting_choice() -> bool:
	return not choice.is_empty()

func next() -> void:
	if is_ending() or player == null or not choice.is_empty() or _chosen: return
	if player.is_done():
		if _finished_sent: return
		_finished_sent = true
		_hint.visible = false
		finished.emit()
		return
	_step()

func _step() -> void:
	var line:= player.advance()
	_since_line = 0.0
	_append_line(line, true)
	_paint_state(true)
	var flashes:= player.flash_count()
	if flashes > 0: _start_flash(flashes)
	progressed.emit(player.cursor, player.clock_s)

func _choose(index: int) -> void:
	if choice.is_empty(): return
	var options: Array = choice.get("options", [])
	if index < 0 or index >= options.size(): return
	choice = {}
	_chosen = true
	if player != null: player.choice_slide = 0
	if _choice_box != null: _choice_box.visible = false
	choice_made.emit(index)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	if not _pending.is_empty():
		var args:= _pending
		_pending = []
		configure(args[0], args[1], args[2], args[3])
	grab_focus()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _built:
		var wanted:= _scale_for(size)
		if absf(wanted - _u) > _u * 0.02: _rebuild()

func _scale_for(area: Vector2) -> float:
	if ui_scale > 0.0: return ui_scale
	if area.x < 1.0 or area.y < 1.0: area = get_viewport_rect().size
	if phone_layout: return maxf(minf(area.x / 540.0, area.y / 1200.0), 0.5)
	return maxf(minf(area.x / 1280.0, area.y / 720.0), 0.5)

func _p(v: float) -> float: return v * _u
func _f(v: float) -> int: return int(round(v * _u))
func _px(v: float) -> int: return maxi(int(round(v * _u)), 1)

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func _text(entry: Dictionary, field:= "body") -> String:
	if localize.is_valid(): return str(localize.call(entry, field))
	return TextCatalog.content_field(entry, field, "")

func _name(sender: String) -> String:
	return str(names.get(sender, gl_names.get(sender, sender)))

func _gl_name(sender: String) -> String:
	return str(gl_names.get(sender, names.get(sender, sender)))

func _target() -> String:
	return str(player.step.get("column_player", "")) if player != null else ""

func _is_hero(sender: String) -> bool:
	return sender.is_empty() or sender.begins_with("mc_") or sender == "mc"

func _other() -> String:
	if player == null: return ""
	for raw in player.played() + player.lines:
		var line: Dictionary = raw
		var who:= str(line.get("sender", ""))
		if str(line.get("kind", "")) == "gl" and not who.is_empty() and who != _target() and not _is_hero(who): return who
	return ""

func _build() -> void: LiveSceneBuild.build(self)

func _rebuild() -> void:
	var black:= _black.modulate.a if _black != null else 0.0
	var column:= _column_log.duplicate()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_built = false
	_current = {}
	_previous = {}
	_build()
	_refresh_head()
	_column_log.clear()
	for entry in column: _render_entry(entry, false)
	_last_sub = {}
	_paint_state(false)
	if not choice.is_empty(): _draw_choice()
	_hint.visible = choice.is_empty() and not _finished_sent and not _chosen and not is_ending()
	_black.modulate.a = black

func _build_scrims() -> void: LiveSceneBuild.build_scrims(self)

func _safe_inset(top: bool) -> float:
	if not phone_layout: return 0.0
	var window:= DisplayServer.window_get_size()
	var inset:= UiKit.safe_insets()
	var value:= inset.x if top else inset.y
	if window.y <= 0 or value <= 0.0: return 0.0
	return value * get_viewport_rect().size.y / float(window.y)

func _safe_top() -> float: return _safe_inset(true)
func _safe_bottom() -> float: return _safe_inset(false)

func _build_top() -> void: LiveSceneBuild.build_top(self)

func _refresh_head() -> void:
	if not _built or player == null: return
	_place.text = _text(player.step, "title").to_upper()
	for child in _ticks.get_children(): _drop(child)
	for i in player.slides().size():
		var tick:= ColorRect.new()
		tick.custom_minimum_size = Vector2(0, maxf(_p(3.0), 2.0))
		tick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tick.color = Color(1, 1, 1, 0.18)
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ticks.add_child(tick)
	if _messages: _target_label.text = _name(_other()).to_upper()
	else: _target_label.text = _t("live_scene.target", "TARGET: %s ↔ %s") % [_gl_name(_target()).to_upper(), _gl_name(_other()).to_upper()]
	_painter.target_profile = _target()
	_painter.repository = repository
	_refresh_ticks()

func _build_subtitles() -> void: LiveSceneBuild.build_subtitles(self)

func _build_ghost() -> void: LiveSceneBuild.build_ghost(self)

func _mono_label(text: String, size_px: int, color: Color) -> Label: return LiveSceneBuild.mono_label(self, text, size_px, color)

func _paint_all() -> void:
	for child in _feed.get_children():
		if child.name != "Headroom": _drop(child)
	_column_log.clear()
	_typing_from = ""
	for line in player.column(): _append_line(line, false)
	_last_sub = {}
	_paint_state(false)

func _append_line(line: Dictionary, live: bool) -> void:
	if str(line.get("kind", "")) != "gl": return
	var sender:= str(line.get("sender", ""))
	var gl:= str(line.get("gl", ""))
	if gl == "typing": _typing_from = sender
	elif sender == _typing_from: _typing_from = ""
	var entry:= _feed_entry(line)
	if not entry.is_empty(): _render_entry(entry, live)

func _feed_entry(line: Dictionary) -> Dictionary: return LiveSceneBuild.feed_entry(line)

func _render_entry(entry: Dictionary, animate: bool) -> void:
	var node: Control = _bubble(entry) if _messages else _painter.render(_feed, entry)
	_column_log.append(entry)
	if node == null: return
	_quiet(node)
	if animate:
		node.modulate.a = 0.0
		node.create_tween().tween_property(node, "modulate:a", 1.0, 0.2)
	call_deferred("_scroll_feed")

func _column_bg() -> Color: return Color("171026") if _messages else BG
func _column_ink() -> Color: return ACCENT if _messages else PHOSPHOR
func _column_dim() -> Color: return Color(ACCENT, 0.6) if _messages else PHOSPHOR_DIM

func _bubble(entry: Dictionary) -> Control: return LiveSceneBuild.bubble(self, entry)

func _quiet(node: Node) -> void:
	var control:= node as Control
	if control != null: control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children(): _quiet(child)

func _paint_state(live: bool) -> void:
	if player == null: return
	_show_slide(player.slide(), live)
	_paint_call()
	_paint_typing()
	_paint_subtitles(live)
	var last:= player.last_line()
	_ghost_focus(str(last.get("kind", "")) == "gl", live)
	_refresh_ticks()

func _paint_call() -> void:
	var state:= player.call_state()
	var kind:= str(state.get("state", "idle"))
	if kind != "ring" and kind != "active":
		_call_bar.visible = false
		_call_bar.position.x = 0.0
		return
	var face:= StyleBoxFlat.new()
	face.set_corner_radius_all(_f(8))
	face.set_border_width_all(_px(1))
	face.set_content_margin_all(_p(10.0))
	var who:= _gl_name(str(state.get("from", ""))).to_upper()
	if kind == "ring":
		face.bg_color = Color(ALERT, 0.12)
		face.border_color = ALERT
		_call_title.text = _t("live_scene.call_incoming", "INCOMING CALL — %s") % who
		_call_sub.text = _t("live_scene.ring_sub", "her phone is buzzing")
		_call_title.add_theme_color_override("font_color", ALERT)
		_clock.visible = false
		_call_wave.visible = false
	else:
		face.bg_color = Color(_column_ink(), 0.1)
		face.border_color = _column_ink()
		if player.step.get("video_call") is Dictionary:
			_call_title.text = _t("live_scene.video_active", "VIDEO CALL IN PROGRESS — %s") % who
		else:
			_call_title.text = _t("live_scene.call_active", "VOICE CALL IN PROGRESS — %s") % who
		_call_sub.text = _t("live_scene.speaker_sub", "🔊 speakerphone") if _has_speaker() else ""
		_call_title.add_theme_color_override("font_color", _column_ink())
		_clock.visible = true
		_clock.text = LiveScenePlayerScript.mmss(player.clock_now(_since_line))
		_call_wave.visible = true
	_call_sub.visible = not _call_sub.text.is_empty()
	_call_bar.add_theme_stylebox_override("panel", face)
	_call_bar.visible = true

func _has_speaker() -> bool:
	for raw in player.lines:
		var line: Dictionary = raw
		if str(line.get("kind", "")) == "say" and str(line.get("voice", "")).begins_with("speaker"): return true
	return false

func _paint_typing() -> void:
	if _typing_from.is_empty():
		_typing.modulate.a = 0.0
		return
	_typing.text = _t("live_scene.typing", "%s is typing…") % _gl_name(_typing_from).to_upper()
	_typing.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _typing_from == _target() else HORIZONTAL_ALIGNMENT_LEFT
	_typing.modulate.a = 1.0

func _paint_subtitles(live: bool) -> void:
	if not choice.is_empty(): return
	var current:= player.subtitle()
	if not current.is_empty() and is_same(current, _last_sub): return
	_last_sub = current
	for child in _subs.get_children(): _drop(child)
	if current.is_empty(): return
	var previous:= player.previous_subtitle()
	if not previous.is_empty():
		var old:= _voice_line(previous)
		old.modulate = Color(1, 1, 1, PREVIOUS_ALPHA)
		_subs.add_child(old)
	var node:= _voice_line(current)
	_subs.add_child(node)
	if live:
		node.modulate.a = 0.0
		node.create_tween().tween_property(node, "modulate:a", 1.0, 0.18)

func _voice_line(line: Dictionary) -> Control: return LiveSceneBuild.voice_line(self, line)

func _tint(sender: String) -> Color:
	return ACCENT if _is_hero(sender) else TARGET_TINT

static func _unquote(text: String) -> String: return LiveSceneBuild.unquote(text)

func _subtitle_label(text: String, font: Font, size_px: int, color: Color) -> Label: return LiveSceneBuild.subtitle_label(self, text, font, size_px, color)

func _draw_choice() -> void: LiveSceneBuild.draw_choice(self)

func _texture_for(slide: Dictionary) -> Texture2D:
	if slide.get("texture") is Texture2D: return slide["texture"]
	var key:= str(slide.get("media_id", ""))
	if _textures.has(key): return _textures[key]
	var path:= str(slide.get("path", ""))
	if path.is_empty() and repository != null and not key.is_empty():
		path = str(repository.get_media(key).get("path", ""))
	var texture: Texture2D = TextureProvider.load_texture(path) if not path.is_empty() else null
	_textures[key] = texture
	return texture

func _show_slide(slide: Dictionary, live: bool) -> void:
	if slide.is_empty(): return
	var key:= "%s#%d" % [str(slide.get("media_id", "")), int(slide.get("n", 0))]
	if not _current.is_empty() and str(_current.get("key", "")) == key: return
	var incoming:= {"key": key, "n": int(slide.get("n", 0)), "data": slide, "texture": _texture_for(slide),
		"age": 0.0, "count": player.slides().size()}
	if live and not _current.is_empty():

		_previous = _current
		_fade = 0.0
	else:
		_previous = {}
		_fade = 1.0
	_current = incoming
	_slide_view.queue_redraw()

func _refresh_ticks() -> void:
	if _ticks == null: return
	var at:= int(_current.get("n", 0)) - 1
	for i in _ticks.get_child_count():
		var tick:= _ticks.get_child(i) as ColorRect
		if i < at: tick.color = Color(INK, 0.55)
		elif i == at: tick.color = ACCENT
		else: tick.color = Color(1, 1, 1, 0.18)

func _camera(view: Dictionary) -> Array: return LiveSceneBuild.camera(self, view)

func _draw_slide() -> void: LiveSceneBuild.draw_slide(self)

func _draw_view(view: Dictionary, alpha: float) -> void: LiveSceneBuild.draw_view(self, view, alpha)

func _image_rect(view: Dictionary) -> Rect2: return LiveSceneBuild.image_rect(self, view)

func _draw_wave() -> void: LiveSceneBuild.draw_wave(self)

func _ghost_focus(active: bool, animate: bool) -> void:
	if _ghost == null: return
	if _focus_tween != null: _focus_tween.kill()
	var target:= Color(1, 1, 1, 1.0 if active else 0.8)
	if not animate:
		_ghost.modulate = target
		return
	_focus_tween = create_tween()
	_focus_tween.tween_property(_ghost, "modulate", target, 0.25)

func _start_flash(count: int) -> void:
	_flash_count = maxi(count, 1)
	_flash_time = 0.0

func _flash_alpha(t: float) -> float:
	if reduced_motion:
		if t >= 0.9: return -1.0
		return 0.3 * sin(PI * t / 0.9)
	if t >= FLASH_ONE * _flash_count: return -1.0
	var phase:= fmod(t, FLASH_ONE) / FLASH_ONE
	if phase < 0.1: return phase / 0.1
	return pow(1.0 - (phase - 0.1) / 0.9, 2.0)

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	if not _built: return
	_since_line += delta
	_pulse += delta
	if _fade < 1.0:
		_fade = minf(_fade + delta / (FADE_REDUCED if reduced_motion else FADE), 1.0)
		if _fade >= 1.0: _previous = {}
	if not _current.is_empty(): _current["age"] = float(_current["age"]) + delta
	if not _previous.is_empty(): _previous["age"] = float(_previous["age"]) + delta
	if player != null and _clock.visible:
		_clock.text = LiveScenePlayerScript.mmss(player.clock_now(_since_line))
		_call_wave.queue_redraw()
	if _call_bar.visible and not _clock.visible and not reduced_motion:

		var burst:= fmod(_pulse, 1.2) < 0.5
		_call_bar.position.x = sin(_pulse * 70.0) * _p(2.0) if burst else 0.0
	if _flash_time >= 0.0:
		_flash_time += delta
		var alpha:= _flash_alpha(_flash_time)
		if alpha < 0.0:
			_flash_time = -1.0
			_flash.color.a = 0.0
		else:
			_flash.color.a = alpha
	if _opening >= 0.0:
		_opening += delta
		var open_time:= OPEN_REDUCED if reduced_motion else OPEN_SECONDS
		_black.modulate.a = 1.0 - clampf(_opening / open_time, 0.0, 1.0)
		if _opening >= open_time: _opening = -1.0
	if _closing >= 0.0:
		_closing += delta
		var close_time:= CLOSE_REDUCED if reduced_motion else CLOSE_SECONDS
		_black.modulate.a = clampf(_closing / close_time, 0.0, 1.0)
		if _closing >= close_time + 0.15:
			_closing = -2.0
			closed.emit()
			queue_free()
			return
	if _hint.visible: _hint.modulate.a = 0.55 + 0.45 * sin(_pulse * 2.4)
	_slide_view.queue_redraw()

func settle(camera_seconds:= 6.0) -> void:
	_fade = 1.0
	_previous = {}
	if not _current.is_empty(): _current["age"] = camera_seconds
	_opening = -1.0
	if _closing < 0.0: _black.modulate.a = 0.0
	_call_bar.position.x = 0.0
	_hint.modulate.a = 1.0
	if _focus_tween != null: _focus_tween.custom_step(1.0)
	for node in _feed.get_children():
		(node as CanvasItem).modulate.a = 1.0
	var lines_shown:= _subs.get_child_count()
	if lines_shown > 0: (_subs.get_child(lines_shown - 1) as CanvasItem).modulate.a = 1.0
	_slide_view.queue_redraw()
	_call_wave.queue_redraw()

func set_fade(value: float) -> void:
	_fade = value
	_slide_view.queue_redraw()

func set_camera_age(seconds: float) -> void:
	if not _current.is_empty(): _current["age"] = seconds
	_slide_view.queue_redraw()

func set_flash_time(t: float) -> void:
	_flash_time = t
	_flash.color.a = maxf(_flash_alpha(t), 0.0)

func current_slide() -> int:
	return int(_current.get("n", 0))

func camera_zoom() -> float:
	return float(_camera(_current)[1]) if not _current.is_empty() else 1.0

func flash_alpha() -> float:
	return _flash.color.a

func image_rect() -> Rect2:
	return _image_rect(_current) if not _current.is_empty() else Rect2()

func _gui_input(event: InputEvent) -> void:
	if UiKit.is_tap(event):
		accept_event()
		next()
		return
	if _key(event): accept_event()

func _unhandled_key_input(event: InputEvent) -> void:
	if _key(event): get_viewport().set_input_as_handled()

func _key(event: InputEvent) -> bool:
	var key:= event as InputEventKey
	if key == null or not key.pressed or key.echo: return false
	if not choice.is_empty():
		var index:= int(key.keycode) - int(KEY_1)
		if index >= 0 and index < 9:
			_choose(index)
			return true
		return false
	if key.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT]:
		next()
		return true
	return false

func _scroll_feed() -> void:
	if _feed_scroll == null or not is_instance_valid(_feed_scroll) or not is_inside_tree(): return
	_feed_scroll.scroll_vertical = int(_feed_scroll.get_v_scroll_bar().max_value)

	await get_tree().process_frame
	if is_instance_valid(_feed_scroll):
		_feed_scroll.scroll_vertical = int(_feed_scroll.get_v_scroll_bar().max_value)

func _drop(node: Node) -> void:
	if node.get_parent() != null: node.get_parent().remove_child(node)
	node.queue_free()
