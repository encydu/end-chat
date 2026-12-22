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



const BG: = GhostlinkFeedScript.BG
const LINE: = GhostlinkFeedScript.LINE
const PHOSPHOR: = GhostlinkFeedScript.PHOSPHOR
const PHOSPHOR_DIM: = GhostlinkFeedScript.PHOSPHOR_DIM
const ALERT: = GhostlinkFeedScript.ALERT

const INK: = Color("f2eefc")
const ACCENT: = Color("b79bff")
const OUTLINE: = Color(0.05, 0.03, 0.09, 0.92)

const TARGET_TINT: = Color("ffb3cf")

const SPEAKER: = Color("9ff7c0")

const FADE: = 0.7
const FADE_REDUCED: = 0.3
const CAMERA_SECONDS: = 16.0
const OPEN_SECONDS: = 0.8
const OPEN_REDUCED: = 0.4
const CLOSE_SECONDS: = 0.7
const CLOSE_REDUCED: = 0.4
const FLASH_ONE: = 0.52
const PREVIOUS_ALPHA: = 0.55
const DEFAULT_CAM: = [0.5, 0.45, 1.02, 1.08]

var phone_layout: = false
var reduced_motion: = false


var ui_scale: = 0.0

var player: LiveScenePlayer
var repository: StoryRepository
var localize: Callable = Callable()
var names: Dictionary = {}
var gl_names: Dictionary = {}
var choice: Dictionary = {}

var _live_id: = ""


var _messages: = false
var _since_line: = 0.0
var _built: = false
var _pending: Array = []
var _finished_sent: = false
var _chosen: = false
var _u: = 1.0


var _current: Dictionary = {}
var _previous: Dictionary = {}
var _fade: = 1.0
var _textures: Dictionary = {}

var _typing_from: = ""
var _last_sub: Dictionary = {}
var _opening: = -1.0
var _closing: = -1.0
var _flash_time: = -1.0
var _flash_count: = 0
var _pulse: = 0.0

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



func configure(step: Dictionary, progress: Dictionary, text_of: Callable, story: StoryRepository) -> void :
	if not is_inside_tree():
		_pending = [step, progress, text_of, story]
		return
	var opening: = player == null
	var same_scene: = not opening and str(step.get("id", "")) == _live_id
	localize = text_of
	repository = story
	names.merge(progress.get("names", {}), true)
	gl_names.merge(progress.get("gl_names", {}), true)
	player = LiveScenePlayerScript.new(step, progress)
	var messages: = not str(step.get("column", "ghost_")).begins_with("ghost_")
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

func show_choice(value: Dictionary) -> void :
	choice = value
	_chosen = false
	if player != null: player.choice_slide = int(value.get("slide", 0))
	if not _built: return


	_paint_state(true)
	_draw_choice()

func close_scene() -> void :
	if is_ending(): return
	_closing = 0.0
	if _hint != null: _hint.visible = false

func is_ending() -> bool:
	return _closing >= 0.0 or _closing == -2.0

func set_compact_layout(enabled: bool) -> void :
	if phone_layout == enabled: return
	phone_layout = enabled
	if _built: _rebuild()

func current_clock() -> int:
	return player.clock_now(_since_line) if player != null else 0

func waiting_choice() -> bool:
	return not choice.is_empty()



func next() -> void :
	if is_ending() or player == null or not choice.is_empty() or _chosen: return
	if player.is_done():
		if _finished_sent: return
		_finished_sent = true
		_hint.visible = false
		finished.emit()
		return
	_step()

func _step() -> void :
	var line: = player.advance()
	_since_line = 0.0
	_append_line(line, true)
	_paint_state(true)
	var flashes: = player.flash_count()
	if flashes > 0: _start_flash(flashes)
	progressed.emit(player.cursor, player.clock_s)

func _choose(index: int) -> void :
	if choice.is_empty(): return
	var options: Array = choice.get("options", [])
	if index < 0 or index >= options.size(): return
	choice = {}
	_chosen = true
	if player != null: player.choice_slide = 0
	if _choice_box != null: _choice_box.visible = false
	choice_made.emit(index)



func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	if not _pending.is_empty():
		var args: = _pending
		_pending = []
		configure(args[0], args[1], args[2], args[3])
	grab_focus()

func _notification(what: int) -> void :
	if what == NOTIFICATION_RESIZED and _built:
		var wanted: = _scale_for(size)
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

func _text(entry: Dictionary, field: = "body") -> String:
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
		var who: = str(line.get("sender", ""))
		if str(line.get("kind", "")) == "gl" and not who.is_empty() and who != _target() and not _is_hero(who): return who
	return ""



func _build() -> void :
	_built = true
	_u = _scale_for(size)
	var base: Font = get_theme_default_font()
	if base == null: base = ThemeDB.fallback_font
	_italic = FontVariation.new()
	_italic.base_font = base


	_italic.variation_transform = Transform2D(Vector2(1.0, 0.2), Vector2(0.0, 1.0), Vector2.ZERO)
	_bold = FontVariation.new()
	_bold.base_font = base
	_bold.variation_embolden = 0.75
	_painter = GhostlinkFeedScript.new()
	_mono = _painter.mono()
	var emoji: Font = UiKit.emoji_font()
	if emoji != null:
		var chain: Array[Font] = [emoji]
		_italic.fallbacks = chain
		_bold.fallbacks = chain
		_mono.fallbacks = chain
	_painter.ui_scale = _u * (0.95 if phone_layout else 0.85)
	_painter.name_of = func(entry: Dictionary) -> String: return _gl_name(str(entry.get("sender", "")))
	_painter.localize = func(entry: Dictionary, field: String) -> String: return _text(entry, field)

	var backdrop: = ColorRect.new()
	backdrop.color = Color.BLACK
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	_image_pane = Control.new()
	_image_pane.name = "ImagePane"
	_image_pane.clip_contents = true
	_image_pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_image_pane)
	_ghost = PanelContainer.new()
	_ghost.name = "GhostLink"
	_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ghost)
	if phone_layout:
		_image_pane.anchor_right = 1.0
		_image_pane.anchor_bottom = 0.55
		_ghost.anchor_top = 0.55
		_ghost.anchor_right = 1.0
		_ghost.anchor_bottom = 1.0


		_ghost.offset_top = - _p(18.0)
	else:
		_image_pane.anchor_right = 0.62
		_image_pane.anchor_bottom = 1.0
		_ghost.anchor_left = 0.62
		_ghost.anchor_right = 1.0
		_ghost.anchor_bottom = 1.0

	_slide_view = Control.new()
	_slide_view.name = "Slide"
	_slide_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slide_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_view.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_slide_view.draw.connect(_draw_slide)
	_image_pane.add_child(_slide_view)
	_build_scrims()
	_build_top()
	_build_subtitles()
	_build_ghost()

	_flash = ColorRect.new()
	_flash.name = "Flash"
	_flash.color = Color(1, 1, 1, 0)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_black = ColorRect.new()
	_black.name = "Black"


	_black.color = Color.BLACK
	_black.modulate.a = 0.0
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)



func _rebuild() -> void :
	var black: = _black.modulate.a if _black != null else 0.0
	var column: = _column_log.duplicate()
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



func _build_scrims() -> void :
	for top in [true, false]:
		var gradient: = Gradient.new()
		gradient.set_color(0, Color(0, 0, 0, 0.0))
		gradient.set_color(1, Color(0, 0, 0, 0.55 if top else 0.84))
		var texture: = GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill_from = Vector2(0, 1) if top else Vector2(0, 0)
		texture.fill_to = Vector2(0, 0) if top else Vector2(0, 1)
		texture.width = 4
		texture.height = 64
		var rect: = TextureRect.new()
		rect.texture = texture
		rect.stretch_mode = TextureRect.STRETCH_SCALE
		rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rect.anchor_right = 1.0
		if top:
			rect.offset_bottom = _p(76.0 if not phone_layout else 120.0) + _safe_top()
		else:
			rect.anchor_top = 1.0
			rect.anchor_bottom = 1.0
			rect.offset_top = - _p(270.0 if not phone_layout else 330.0)
		_image_pane.add_child(rect)


func _safe_inset(top: bool) -> float:
	if not phone_layout: return 0.0
	var window: = DisplayServer.window_get_size()
	var inset: = UiKit.safe_insets()
	var value: = inset.x if top else inset.y
	if window.y <= 0 or value <= 0.0: return 0.0
	return value * get_viewport_rect().size.y / float(window.y)

func _safe_top() -> float: return _safe_inset(true)
func _safe_bottom() -> float: return _safe_inset(false)

func _build_top() -> void :
	var top: = MarginContainer.new()
	top.name = "Top"
	top.anchor_right = 1.0
	top.add_theme_constant_override("margin_left", _f(18))
	top.add_theme_constant_override("margin_right", _f(18))
	top.add_theme_constant_override("margin_top", _f(14 if not phone_layout else 30) + int(_safe_top()))
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image_pane.add_child(top)
	var column: = VBoxContainer.new()
	column.add_theme_constant_override("separation", _f(8))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(column)


	_ticks = HBoxContainer.new()
	_ticks.name = "Ticks"
	_ticks.add_theme_constant_override("separation", _f(4))
	_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_ticks)
	_place = Label.new()
	_place.name = "Place"
	_place.add_theme_font_override("font", _bold)
	_place.add_theme_font_size_override("font_size", _f(11))
	_place.add_theme_color_override("font_color", Color(INK, 0.78))
	_place.add_theme_constant_override("outline_size", _f(4))
	_place.add_theme_color_override("font_outline_color", OUTLINE)
	_place.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_place.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_place)

func _refresh_head() -> void :
	if not _built or player == null: return
	_place.text = _text(player.step, "title").to_upper()
	for child in _ticks.get_children(): _drop(child)
	for i in player.slides().size():
		var tick: = ColorRect.new()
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

func _build_subtitles() -> void :
	var bottom: = MarginContainer.new()
	bottom.name = "Subtitles"
	bottom.anchor_top = 1.0
	bottom.anchor_right = 1.0
	bottom.anchor_bottom = 1.0
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN


	var width: = (size.x if size.x > 0.0 else get_viewport_rect().size.x) * (1.0 if phone_layout else 0.62)
	var side: = maxf(_p(40.0 if not phone_layout else 22.0), (width - _p(620.0)) * 0.5)
	bottom.add_theme_constant_override("margin_left", int(side))
	bottom.add_theme_constant_override("margin_right", int(side))
	bottom.add_theme_constant_override("margin_bottom", _f(34 if not phone_layout else 46))
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image_pane.add_child(bottom)
	var stack: = VBoxContainer.new()
	stack.add_theme_constant_override("separation", _f(12))
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(stack)
	_subs = VBoxContainer.new()
	_subs.name = "Lines"
	_subs.alignment = BoxContainer.ALIGNMENT_END
	_subs.add_theme_constant_override("separation", _f(10))
	_subs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_subs)
	_choice_box = VBoxContainer.new()
	_choice_box.name = "Choices"
	_choice_box.add_theme_constant_override("separation", _f(8))
	_choice_box.visible = false
	_choice_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(_choice_box)

	_hint = Label.new()
	_hint.name = "Hint"
	_hint.text = _t("live_scene.hint_phone", "Tap ▸") if phone_layout else _t("live_scene.hint_desktop", "Space ▸")
	_hint.anchor_left = 1.0
	_hint.anchor_top = 1.0
	_hint.anchor_right = 1.0
	_hint.anchor_bottom = 1.0
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_right = - _p(14.0)
	_hint.offset_bottom = - _p(9.0 if not phone_layout else 26.0)
	_hint.add_theme_font_size_override("font_size", _f(10))
	_hint.add_theme_color_override("font_color", Color(INK, 0.45))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image_pane.add_child(_hint)



func _build_ghost() -> void :
	var face: = StyleBoxFlat.new()
	face.bg_color = _column_bg()
	if phone_layout:
		face.corner_radius_top_left = _f(18)
		face.corner_radius_top_right = _f(18)
		face.border_width_top = _px(1)
		face.border_color = LINE
	else:
		face.border_width_left = _px(1)
		face.border_color = LINE
	face.content_margin_left = _p(16.0 if not phone_layout else 14.0)
	face.content_margin_right = _p(16.0 if not phone_layout else 14.0)
	face.content_margin_top = _p(14.0 if not phone_layout else 10.0)
	face.content_margin_bottom = _p(14.0 if not phone_layout else 22.0) + _safe_bottom()
	_ghost.add_theme_stylebox_override("panel", face)
	var column: = VBoxContainer.new()
	column.add_theme_constant_override("separation", _f(8))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ghost.add_child(column)
	if phone_layout:

		var handle: = ColorRect.new()
		handle.color = Color(_column_dim(), 0.6)
		handle.custom_minimum_size = Vector2(_p(44.0), maxf(_p(4.0), 2.0))
		handle.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(handle)

	var head: = HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	head.add_child(_mono_label(_t("live_scene.messages", "MESSAGES") if _messages else "GHOSTLINK", 17, _column_ink()))
	var spacer: = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(spacer)
	var live: = _mono_label("● " + _t("live_scene.live", "LIVE"), 11, ALERT)
	live.name = "Live"
	live.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(live)
	_target_label = _mono_label("", 11, _column_dim())
	_target_label.name = "Target"
	_target_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_target_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_target_label)
	var rule: = ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(0, maxf(_p(1.0), 1.0))
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)



	_call_bar = PanelContainer.new()
	_call_bar.name = "CallBar"
	_call_bar.visible = false
	_call_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_call_bar)
	var bar_row: = HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", _f(10))
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call_bar.add_child(bar_row)
	var bar_text: = VBoxContainer.new()
	bar_text.add_theme_constant_override("separation", _f(1))
	bar_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_row.add_child(bar_text)
	_call_title = _mono_label("", 12, _column_ink())
	_call_title.name = "CallTitle"
	_call_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_call_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_text.add_child(_call_title)
	_call_sub = _mono_label("", 11, _column_dim())
	_call_sub.name = "CallSub"
	_call_sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_call_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_text.add_child(_call_sub)
	_call_wave = Control.new()
	_call_wave.name = "Wave"
	_call_wave.custom_minimum_size = Vector2(_p(34.0), _p(22.0))
	_call_wave.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_call_wave.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_call_wave.draw.connect(_draw_wave)
	bar_row.add_child(_call_wave)
	_clock = _mono_label("00:00", 22, _column_ink())
	_clock.name = "Clock"
	_clock.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_row.add_child(_clock)



	var feed_box: = Control.new()
	feed_box.name = "FeedBox"
	feed_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	feed_box.clip_contents = true
	feed_box.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(feed_box)
	_feed_scroll = ScrollContainer.new()
	_feed_scroll.name = "FeedScroll"
	_feed_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_feed_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_feed_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_feed_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	feed_box.add_child(_feed_scroll)
	var veil_gradient: = Gradient.new()
	veil_gradient.set_color(0, _column_bg())
	veil_gradient.set_color(1, Color(_column_bg(), 0.0))
	var veil_texture: = GradientTexture2D.new()
	veil_texture.gradient = veil_gradient
	veil_texture.fill_from = Vector2(0, 0)
	veil_texture.fill_to = Vector2(0, 1)
	veil_texture.width = 4
	veil_texture.height = 32
	var veil: = TextureRect.new()
	veil.name = "Veil"
	veil.texture = veil_texture
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.anchor_right = 1.0
	veil.offset_bottom = _p(44.0)
	feed_box.add_child(veil)
	_feed = VBoxContainer.new()
	_feed.name = "Feed"
	_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feed.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_feed.add_theme_constant_override("separation", _f(6))
	_feed.mouse_filter = Control.MOUSE_FILTER_PASS
	_feed_scroll.add_child(_feed)

	var headroom: = Control.new()
	headroom.name = "Headroom"
	headroom.custom_minimum_size = Vector2(0, _p(30.0))
	headroom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feed.add_child(headroom)
	_typing = _mono_label("", 11, PHOSPHOR_DIM)
	_typing.name = "Typing"
	_typing.modulate.a = 0.0
	_typing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_typing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(_typing)

func _mono_label(text: String, size_px: int, color: Color) -> Label:
	var label: = Label.new()
	label.text = text
	label.add_theme_font_override("font", _mono)
	label.add_theme_font_size_override("font_size", _f(size_px))
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label




func _paint_all() -> void :
	for child in _feed.get_children():
		if child.name != "Headroom": _drop(child)
	_column_log.clear()
	_typing_from = ""
	for line in player.column(): _append_line(line, false)
	_last_sub = {}
	_paint_state(false)


func _append_line(line: Dictionary, live: bool) -> void :
	if str(line.get("kind", "")) != "gl": return
	var sender: = str(line.get("sender", ""))
	var gl: = str(line.get("gl", ""))
	if gl == "typing": _typing_from = sender
	elif sender == _typing_from: _typing_from = ""
	var entry: = _feed_entry(line)
	if not entry.is_empty(): _render_entry(entry, live)




func _feed_entry(line: Dictionary) -> Dictionary:
	if line.get("entry") is Dictionary: return line["entry"]
	var entry: = {"sender": str(line.get("sender", "")), "time": str(line.get("time", ""))}
	match str(line.get("gl", "")):
		"msg":
			entry.merge(line)
			entry["kind"] = "message"
		"missed": entry["kind"] = "call_missed"
		"ended":
			entry["kind"] = "call_log"
			entry["duration"] = str(line.get("clock", ""))
			entry["ended"] = true
		"contact":
			entry.merge(line)
			entry["kind"] = "contact"
		_: return {}
	return entry

func _render_entry(entry: Dictionary, animate: bool) -> void :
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


func _bubble(entry: Dictionary) -> Control:
	var text: = _text(entry, "body")
	if text.is_empty(): return null
	var mine: = _is_hero(str(entry.get("sender", "")))
	var row: = HBoxContainer.new()
	row.name = "Bubble_mine" if mine else "Bubble_other"
	row.alignment = BoxContainer.ALIGNMENT_END if mine else BoxContainer.ALIGNMENT_BEGIN
	var card: = PanelContainer.new()
	var face: = StyleBoxFlat.new()
	face.bg_color = Color("6d4fd6") if mine else Color("2b2144")
	face.set_corner_radius_all(_f(14))
	face.content_margin_left = _p(12.0)
	face.content_margin_right = _p(12.0)
	face.content_margin_top = _p(7.0)
	face.content_margin_bottom = _p(8.0)
	card.add_theme_stylebox_override("panel", face)
	var label: = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _f(15))
	label.add_theme_color_override("font_color", Color.WHITE)
	if text.length() > 30:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(_p(270.0), 0)
	card.add_child(label)
	row.add_child(card)
	_feed.add_child(row)
	return row



func _quiet(node: Node) -> void :
	var control: = node as Control
	if control != null: control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children(): _quiet(child)


func _paint_state(live: bool) -> void :
	if player == null: return
	_show_slide(player.slide(), live)
	_paint_call()
	_paint_typing()
	_paint_subtitles(live)
	var last: = player.last_line()
	_ghost_focus(str(last.get("kind", "")) == "gl", live)
	_refresh_ticks()

func _paint_call() -> void :
	var state: = player.call_state()
	var kind: = str(state.get("state", "idle"))
	if kind != "ring" and kind != "active":
		_call_bar.visible = false
		_call_bar.position.x = 0.0
		return
	var face: = StyleBoxFlat.new()
	face.set_corner_radius_all(_f(8))
	face.set_border_width_all(_px(1))
	face.set_content_margin_all(_p(10.0))
	var who: = _gl_name(str(state.get("from", ""))).to_upper()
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

func _paint_typing() -> void :
	if _typing_from.is_empty():
		_typing.modulate.a = 0.0
		return
	_typing.text = _t("live_scene.typing", "%s is typing…") % _gl_name(_typing_from).to_upper()
	_typing.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if _typing_from == _target() else HORIZONTAL_ALIGNMENT_LEFT
	_typing.modulate.a = 1.0





func _paint_subtitles(live: bool) -> void :
	if not choice.is_empty(): return
	var current: = player.subtitle()
	if not current.is_empty() and is_same(current, _last_sub): return
	_last_sub = current
	for child in _subs.get_children(): _drop(child)
	if current.is_empty(): return
	var previous: = player.previous_subtitle()
	if not previous.is_empty():
		var old: = _voice_line(previous)
		old.modulate = Color(1, 1, 1, PREVIOUS_ALPHA)
		_subs.add_child(old)
	var node: = _voice_line(current)
	_subs.add_child(node)
	if live:
		node.modulate.a = 0.0
		node.create_tween().tween_property(node, "modulate:a", 1.0, 0.18)



func _voice_line(line: Dictionary) -> Control:
	var kind: = str(line.get("kind", ""))
	var text: = _text(line, "body")
	if kind == "thought":


		var thought: = _subtitle_label(text, _italic, 19, Color(INK, 0.94))
		thought.name = "Voice_thought"
		return thought
	var voice: = str(line.get("voice", "aloud"))
	var sender: = str(line.get("sender", ""))
	match voice:
		"speaker", "speaker_low":


			var low: = voice == "speaker_low"
			var wrap: = CenterContainer.new()
			wrap.name = "Voice_speaker_low" if low else "Voice_speaker"
			wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var card: = PanelContainer.new()
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var face: = StyleBoxFlat.new()
			face.bg_color = Color(BG, 0.86 if not low else 0.74)
			face.border_color = Color(PHOSPHOR, 0.55 if not low else 0.32)
			face.border_width_left = maxi(_f(3), 2)
			face.set_corner_radius_all(_f(6))
			face.content_margin_left = _p(12.0)
			face.content_margin_right = _p(14.0)
			face.content_margin_top = _p(6.0)
			face.content_margin_bottom = _p(8.0)
			card.add_theme_stylebox_override("panel", face)
			wrap.add_child(card)
			var column: = VBoxContainer.new()
			column.add_theme_constant_override("separation", _f(3))
			column.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(column)
			var how: = _t("live_scene.speaker_low", "VERY QUIETLY") if low else _t("live_scene.speaker", "SPEAKERPHONE")
			column.add_child(_mono_label("🔊 %s · %s" % [_gl_name(sender).to_upper(), how], 10, Color(SPEAKER, 0.6 if not low else 0.45)))

			var said: = _mono_label(_unquote(text), 14 if low else 16, Color(SPEAKER, 0.7) if low else SPEAKER)



			if said.text.length() > 28:
				said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				said.custom_minimum_size = Vector2(_p(400.0 if not phone_layout else 420.0), 0)
			column.add_child(said)
			return wrap
		"whisper":
			var box: = VBoxContainer.new()
			box.add_theme_constant_override("separation", _f(2))
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if _is_hero(sender):


				box.name = "Voice_whisper"
				var tag: = _subtitle_label(_t("live_scene.whisper", "in her ear"), _italic, 12, Color(ACCENT, 0.95))
				tag.add_theme_constant_override("outline_size", _f(3))
				box.add_child(tag)
				box.add_child(_subtitle_label(text, _italic, 19, Color(INK, 0.94)))
			else:

				box.name = "Voice_whisper_other"
				box.add_child(_subtitle_label(("%s · %s" % [_name(sender), _t("live_scene.low", "quietly")]).to_upper(), 
					_bold, 10, Color(_tint(sender), 0.8)))
				box.add_child(_subtitle_label(text, _bold, 18, Color(1, 1, 1, 0.8)))
			return box

	var aloud: = VBoxContainer.new()
	aloud.name = "Voice_aloud"
	aloud.add_theme_constant_override("separation", _f(2))
	aloud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aloud.add_child(_subtitle_label(_name(sender).to_upper(), _bold, 10, _tint(sender)))
	aloud.add_child(_subtitle_label(text, _bold, 21, Color.WHITE))
	return aloud

func _tint(sender: String) -> Color:
	return ACCENT if _is_hero(sender) else TARGET_TINT


static func _unquote(text: String) -> String:
	var clean: = text.strip_edges()
	for pair in [["«", "»"], ["“", "”"], ["\"", "\""]]:
		if clean.length() > 2 and clean.begins_with(pair[0]) and clean.ends_with(pair[1]):
			return clean.substr(pair[0].length(), clean.length() - pair[0].length() - pair[1].length()).strip_edges()
	return clean

func _subtitle_label(text: String, font: Font, size_px: int, color: Color) -> Label:
	var label: = Label.new()
	label.text = text
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", _f(size_px))
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", _f(6))
	label.add_theme_color_override("font_outline_color", OUTLINE)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _draw_choice() -> void :
	_last_sub = {}
	for child in _subs.get_children(): _drop(child)
	for child in _choice_box.get_children(): _drop(child)
	var prompt: = _text(choice, "prompt")
	if not prompt.is_empty():
		var thought: = _subtitle_label(prompt, _italic, 19, Color(INK, 0.94))
		thought.name = "Prompt"
		_subs.add_child(thought)
	var ask: = Label.new()
	ask.name = "Ask"

	ask.text = _t("live_scene.whisper_choice", "YOU WHISPER IN HER EAR") if bool(choice.get("whisper", false))\
	else _t("live_scene.choice", "YOUR CHOICE")
	ask.add_theme_font_override("font", _bold)
	ask.add_theme_font_size_override("font_size", _f(10))
	ask.add_theme_color_override("font_color", Color(ACCENT, 0.9))
	ask.add_theme_constant_override("outline_size", _f(3))
	ask.add_theme_color_override("font_outline_color", OUTLINE)
	ask.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_choice_box.add_child(ask)
	var options: Array = choice.get("options", [])
	for i in options.size():
		var option: Dictionary = options[i] if options[i] is Dictionary else {"label": str(options[i])}
		var button: = Button.new()
		button.name = "Option_%d" % i
		button.text = "%d   %s" % [i + 1, _text(option, "label")]
		button.focus_mode = Control.FOCUS_NONE
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_override("font", _italic)
		button.add_theme_font_size_override("font_size", _f(17))
		button.add_theme_color_override("font_color", INK)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_pressed_color", Color.WHITE)
		button.custom_minimum_size = Vector2(0, _p(42.0 if not phone_layout else 52.0))
		var face: = StyleBoxFlat.new()
		face.bg_color = Color("1a1230", 0.84)
		face.border_color = Color(ACCENT, 0.7)
		face.set_border_width_all(_px(1))
		face.set_corner_radius_all(_f(10))
		face.content_margin_left = _p(16.0)
		face.content_margin_right = _p(16.0)
		face.content_margin_top = _p(8.0)
		face.content_margin_bottom = _p(8.0)
		button.add_theme_stylebox_override("normal", face)
		var hover: = face.duplicate() as StyleBoxFlat
		hover.bg_color = Color("2a1d4d", 0.94)
		hover.border_color = ACCENT
		button.add_theme_stylebox_override("hover", hover)
		button.add_theme_stylebox_override("pressed", hover)
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(_choose.bind(i))
		_choice_box.add_child(button)
	_choice_box.visible = true
	_hint.visible = false
	_ghost_focus(false, false)



func _texture_for(slide: Dictionary) -> Texture2D:
	if slide.get("texture") is Texture2D: return slide["texture"]
	var key: = str(slide.get("media_id", ""))
	if _textures.has(key): return _textures[key]
	var path: = str(slide.get("path", ""))
	if path.is_empty() and repository != null and not key.is_empty():
		path = str(repository.get_media(key).get("path", ""))
	var texture: Texture2D = TextureProvider.load_texture(path) if not path.is_empty() else null
	_textures[key] = texture
	return texture

func _show_slide(slide: Dictionary, live: bool) -> void :
	if slide.is_empty(): return
	var key: = "%s#%d" % [str(slide.get("media_id", "")), int(slide.get("n", 0))]
	if not _current.is_empty() and str(_current.get("key", "")) == key: return
	var incoming: = {"key": key, "n": int(slide.get("n", 0)), "data": slide, "texture": _texture_for(slide), 
		"age": 0.0, "count": player.slides().size()}
	if live and not _current.is_empty():

		_previous = _current
		_fade = 0.0
	else:
		_previous = {}
		_fade = 1.0
	_current = incoming
	_slide_view.queue_redraw()

func _refresh_ticks() -> void :
	if _ticks == null: return
	var at: = int(_current.get("n", 0)) - 1
	for i in _ticks.get_child_count():
		var tick: = _ticks.get_child(i) as ColorRect
		if i < at: tick.color = Color(INK, 0.55)
		elif i == at: tick.color = ACCENT
		else: tick.color = Color(1, 1, 1, 0.18)



func _camera(view: Dictionary) -> Array:
	var data: Dictionary = view.get("data", {})
	var cam: Array = data["cam"] if data.get("cam") is Array else DEFAULT_CAM
	if cam.size() < 4: cam = DEFAULT_CAM
	var k: = 0.0 if reduced_motion else ease(clampf(float(view.get("age", 0.0)) / CAMERA_SECONDS, 0.0, 1.0), -1.6)
	return [Vector2(float(cam[0]), float(cam[1])), lerpf(float(cam[2]), float(cam[3]), k)]

func _draw_slide() -> void :
	var area: = _slide_view.size
	_slide_view.draw_rect(Rect2(Vector2.ZERO, area), Color.BLACK)
	if not _previous.is_empty() and _fade < 1.0: _draw_view(_previous, 1.0)
	if not _current.is_empty(): _draw_view(_current, smoothstep(0.0, 1.0, _fade))

func _draw_view(view: Dictionary, alpha: float) -> void :
	var area: = _slide_view.size
	var texture: Texture2D = view.get("texture")
	if texture == null:


		_slide_view.draw_rect(Rect2(Vector2.ZERO, area), Color(0.09, 0.07, 0.12, alpha))
		var caption: = _t("live_scene.image", "Image %d / %d") % [int(view.get("n", 0)), int(view.get("count", 0))]
		var font_size: = _f(13)
		var width: = _bold.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		_slide_view.draw_string(_bold, Vector2((area.x - width) * 0.5, area.y * 0.42), caption, 
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(INK, 0.4 * alpha))
		return
	var rect: = _image_rect(view)
	if rect.size.x < area.x - 1.0:

		var source: = Vector2(texture.get_size())
		var cover: = source * maxf(area.x / source.x, area.y / source.y)
		_slide_view.draw_rect(Rect2(Vector2.ZERO, area), Color(0, 0, 0, alpha))
		_slide_view.draw_texture_rect(texture, Rect2((area - cover) * 0.5, cover), false, Color(0.2, 0.18, 0.24, alpha))
	_slide_view.draw_texture_rect(texture, rect, false, Color(1, 1, 1, alpha))



func _image_rect(view: Dictionary) -> Rect2:
	var texture: Texture2D = view.get("texture")
	if texture == null: return Rect2()
	var area: = _slide_view.size
	var cam: = _camera(view)
	var focus: Vector2 = cam[0]
	var source: = Vector2(texture.get_size())
	if source.y > source.x * 1.2:

		var whole: = source * minf(area.x / source.x, area.y / source.y)
		return Rect2((area - whole) * 0.5, whole)
	var scale_k: = maxf(area.x / source.x, area.y / source.y) * float(cam[1])
	var drawn: = source * scale_k
	var origin: = area * 0.5 - drawn * focus
	origin.x = clampf(origin.x, area.x - drawn.x, 0.0)
	origin.y = clampf(origin.y, area.y - drawn.y, 0.0)
	return Rect2(origin, drawn)


func _draw_wave() -> void :
	if player == null or str(player.call_state().get("state", "")) != "active": return
	var bars: = 5
	var gap: = _call_wave.size.x / float(bars * 2 - 1)
	for i in bars:
		var swing: = 0.55 if reduced_motion else absf(sin(_pulse * (3.0 + i * 1.3) + i))
		var h: = _call_wave.size.y * (0.3 + 0.7 * swing)
		_call_wave.draw_rect(Rect2(Vector2(i * gap * 2.0, (_call_wave.size.y - h) * 0.5), Vector2(gap, h)), Color(_column_ink(), 0.85))





func _ghost_focus(active: bool, animate: bool) -> void :
	if _ghost == null: return
	if _focus_tween != null: _focus_tween.kill()
	var target: = Color(1, 1, 1, 1.0 if active else 0.8)
	if not animate:
		_ghost.modulate = target
		return
	_focus_tween = create_tween()
	_focus_tween.tween_property(_ghost, "modulate", target, 0.25)




func _start_flash(count: int) -> void :
	_flash_count = maxi(count, 1)
	_flash_time = 0.0

func _flash_alpha(t: float) -> float:
	if reduced_motion:
		if t >= 0.9: return -1.0
		return 0.3 * sin(PI * t / 0.9)
	if t >= FLASH_ONE * _flash_count: return -1.0
	var phase: = fmod(t, FLASH_ONE) / FLASH_ONE
	if phase < 0.1: return phase / 0.1
	return pow(1.0 - (phase - 0.1) / 0.9, 2.0)

func _process(delta: float) -> void :
	tick(delta)

func tick(delta: float) -> void :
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

		var burst: = fmod(_pulse, 1.2) < 0.5
		_call_bar.position.x = sin(_pulse * 70.0) * _p(2.0) if burst else 0.0
	if _flash_time >= 0.0:
		_flash_time += delta
		var alpha: = _flash_alpha(_flash_time)
		if alpha < 0.0:
			_flash_time = -1.0
			_flash.color.a = 0.0
		else:
			_flash.color.a = alpha
	if _opening >= 0.0:
		_opening += delta
		var open_time: = OPEN_REDUCED if reduced_motion else OPEN_SECONDS
		_black.modulate.a = 1.0 - clampf(_opening / open_time, 0.0, 1.0)
		if _opening >= open_time: _opening = -1.0
	if _closing >= 0.0:
		_closing += delta
		var close_time: = CLOSE_REDUCED if reduced_motion else CLOSE_SECONDS
		_black.modulate.a = clampf(_closing / close_time, 0.0, 1.0)
		if _closing >= close_time + 0.15:
			_closing = -2.0
			closed.emit()
			queue_free()
			return
	if _hint.visible: _hint.modulate.a = 0.55 + 0.45 * sin(_pulse * 2.4)
	_slide_view.queue_redraw()





func settle(camera_seconds: = 6.0) -> void :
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
	var lines_shown: = _subs.get_child_count()
	if lines_shown > 0: (_subs.get_child(lines_shown - 1) as CanvasItem).modulate.a = 1.0
	_slide_view.queue_redraw()
	_call_wave.queue_redraw()

func set_fade(value: float) -> void :
	_fade = value
	_slide_view.queue_redraw()

func set_camera_age(seconds: float) -> void :
	if not _current.is_empty(): _current["age"] = seconds
	_slide_view.queue_redraw()

func set_flash_time(t: float) -> void :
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



func _gui_input(event: InputEvent) -> void :
	if UiKit.is_tap(event):
		accept_event()
		next()
		return
	if _key(event): accept_event()

func _unhandled_key_input(event: InputEvent) -> void :
	if _key(event): get_viewport().set_input_as_handled()

func _key(event: InputEvent) -> bool:
	var key: = event as InputEventKey
	if key == null or not key.pressed or key.echo: return false
	if not choice.is_empty():
		var index: = int(key.keycode) - int(KEY_1)
		if index >= 0 and index < 9:
			_choose(index)
			return true
		return false
	if key.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_RIGHT]:
		next()
		return true
	return false

func _scroll_feed() -> void :
	if _feed_scroll == null or not is_instance_valid(_feed_scroll) or not is_inside_tree(): return
	_feed_scroll.scroll_vertical = int(_feed_scroll.get_v_scroll_bar().max_value)

	await get_tree().process_frame
	if is_instance_valid(_feed_scroll):
		_feed_scroll.scroll_vertical = int(_feed_scroll.get_v_scroll_bar().max_value)



func _drop(node: Node) -> void :
	if node.get_parent() != null: node.get_parent().remove_child(node)
	node.queue_free()
