class_name MediaViewer
extends ColorRect












const Design = preload("res://src/presentation/design_system.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")

const ACCENT: = Color("7c4dff")
const ACCENT_BRIGHT: = Color("a882ff")
const NARROW_WIDTH: = 720.0

signal closed

var engine: StoryEngine
var items: Array = []
var current_index: = 0
var image_rect: TextureRect
var title_label: Label
var counter_label: Label
var thumbnail_row: HBoxContainer
var previous_button: Button
var next_button: Button
var wallpaper_button: Button



var _header: BoxContainer
var _tools: HBoxContainer
var _close_button: Button
var _thumbs: ScrollContainer
var _narrow: = false
var _layout_applied: = false
var _drag_origin: = Vector2.ZERO
var _last_point: = Vector2.ZERO
var _dragging: = false
var _moved: = false
var _closing: = false





var _phone: = bool(Engine.get_meta("ec_phone_mode", false))

var _zoom_stage: Control
var _zoom: = 1.0
var _gesture_tween: Tween



func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func open(value: StoryEngine, media_id: String, source_items: Array) -> void :
	engine = value
	items = source_items.duplicate()
	if items.is_empty(): items = [media_id]
	current_index = maxi(items.find(media_id), 0)


	if _phone:
		var shell: = get_tree().get_first_node_in_group("ec_phone_shell")
		if shell != null and shell.has_method("get_overlay_host"):
			var host: Control = shell.call("get_overlay_host")
			if host != null and get_parent() != host:
				reparent.call_deferred(host, false)
	_build()
	_show_current()

func _build() -> void :
	color = Color(0.04, 0.03, 0.07, 0.96)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 200

	var layout: = UiKit.column(self, 12, false)
	UiKit.inset(layout, 18, 14, 18, 14)




	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_header = BoxContainer.new()
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_theme_constant_override("separation", 10)
	layout.add_child(_header)
	title_label = Label.new()
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.add_theme_font_size_override("font_size", 18)
	title_label.add_theme_color_override("font_color", Color.WHITE)
	_header.add_child(title_label)

	_tools = HBoxContainer.new()
	_tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tools.add_theme_constant_override("separation", 10)
	_header.add_child(_tools)
	counter_label = Label.new()
	counter_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	counter_label.add_theme_color_override("font_color", Color("cbc5d8"))
	_tools.add_child(counter_label)
	wallpaper_button = Button.new()
	wallpaper_button.text = _t("viewer.wallpaper", "Wallpaper")
	wallpaper_button.tooltip_text = _t("viewer.wallpaper_help", "Use this photo as your wallpaper")
	Design.apply_button(wallpaper_button, ACCENT, ACCENT_BRIGHT)
	wallpaper_button.add_theme_color_override("font_color", Color.WHITE)
	wallpaper_button.add_theme_color_override("font_hover_color", Color.WHITE)
	wallpaper_button.pressed.connect(_use_as_wallpaper)
	_tools.add_child(wallpaper_button)
	_close_button = Button.new()
	_close_button.text = _t("viewer.close", "Close  ×")
	Design.apply_button(_close_button, Color(1, 1, 1, 0.1), Color(1, 1, 1, 0.18))
	_close_button.add_theme_color_override("font_color", Color.WHITE)
	_close_button.add_theme_color_override("font_hover_color", Color.WHITE)
	_close_button.pressed.connect(close)
	_tools.add_child(_close_button)

	var stage: = HBoxContainer.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.add_theme_constant_override("separation", 12)
	layout.add_child(stage)
	previous_button = Button.new()
	previous_button.text = "‹"
	previous_button.custom_minimum_size.x = 58
	Design.apply_button(previous_button, Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.15))
	previous_button.add_theme_font_size_override("font_size", 32)
	previous_button.add_theme_color_override("font_color", Color.WHITE)
	previous_button.pressed.connect(_move.bind(-1))
	stage.add_child(previous_button)




	_zoom_stage = Control.new()
	_zoom_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_zoom_stage.clip_contents = true
	_zoom_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_zoom_stage.gui_input.connect(_on_image_input)
	_zoom_stage.resized.connect(_reset_zoom_layout)
	stage.add_child(_zoom_stage)

	image_rect = TextureRect.new()
	image_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_stage.add_child(image_rect)
	next_button = Button.new()
	next_button.text = "›"
	next_button.custom_minimum_size.x = 58
	Design.apply_button(next_button, Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.15))
	next_button.add_theme_font_size_override("font_size", 32)
	next_button.add_theme_color_override("font_color", Color.WHITE)
	next_button.pressed.connect(_move.bind(1))
	stage.add_child(next_button)

	_thumbs = ScrollContainer.new()
	_thumbs.custom_minimum_size.y = 92
	_thumbs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	_thumbs.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	DragScroll.attach(_thumbs, Callable(), true)
	layout.add_child(_thumbs)
	thumbnail_row = HBoxContainer.new()
	thumbnail_row.add_theme_constant_override("separation", 8)
	_thumbs.add_child(thumbnail_row)
	_rebuild_thumbnails()
	_apply_phone_chrome()

	resized.connect(_apply_responsive)

	gui_input.connect(_on_backdrop_input)
	_apply_responsive()

func close() -> void :
	closed.emit()
	queue_free()



func _apply_responsive() -> void :
	var narrow: = size.x < NARROW_WIDTH
	if _layout_applied and narrow == _narrow: return
	_layout_applied = true
	_narrow = narrow
	_header.vertical = narrow
	_header.alignment = BoxContainer.ALIGNMENT_CENTER if narrow else BoxContainer.ALIGNMENT_BEGIN
	_tools.alignment = BoxContainer.ALIGNMENT_CENTER if narrow else BoxContainer.ALIGNMENT_END
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if narrow else HORIZONTAL_ALIGNMENT_LEFT
	previous_button.visible = not narrow and not _phone
	next_button.visible = not narrow and not _phone




func _apply_phone_chrome() -> void :
	if not _phone: return
	_close_button.visible = false
	_thumbs.visible = false
	previous_button.visible = false
	next_button.visible = false
	title_label.add_theme_font_size_override("font_size", 34)
	counter_label.add_theme_font_size_override("font_size", 28)
	wallpaper_button.add_theme_font_size_override("font_size", 30)
	wallpaper_button.custom_minimum_size = Vector2(0.0, 88.0)



func _reset_zoom_layout() -> void :
	if _zoom_stage == null or image_rect == null: return
	if _zoom <= 1.01:
		image_rect.size = _zoom_stage.size
		image_rect.position = Vector2.ZERO
		return
	image_rect.size = _zoom_stage.size * _zoom
	image_rect.position = _clamp_pan(image_rect.position)

func _clamp_pan(wanted: Vector2) -> Vector2:
	var low: = _zoom_stage.size - image_rect.size
	return Vector2(clampf(wanted.x, minf(low.x, 0.0), 0.0), clampf(wanted.y, minf(low.y, 0.0), 0.0))

func _use_as_wallpaper() -> void :
	if items.is_empty(): return
	var record: = engine.repository.get_media(str(items[current_index]))
	var path: = str(record.get("path", ""))
	if path.is_empty() or not ResourceLoader.exists(path): return


	UiPreferences.set_wallpaper_interval(0)
	UiPreferences.set_wallpaper_path(path)
	UiPreferences.remember_wallpaper_photo(path)
	_refresh_shell_wallpapers()
	wallpaper_button.text = _t("viewer.wallpaper_done", "Wallpaper ✓")



func _refresh_shell_wallpapers() -> void :
	for node in get_tree().root.find_children("*", "Control", true, false):
		if node.has_method("refresh_wallpaper"):
			node.call("refresh_wallpaper")

func _on_backdrop_input(event: InputEvent) -> void :
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		accept_event()
		close()

func _unhandled_key_input(event: InputEvent) -> void :
	if event.is_action_pressed("ui_cancel"):
		close()
	elif event.is_action_pressed("ui_left"):
		_move(-1)
	elif event.is_action_pressed("ui_right"):
		_move(1)

func _move(offset: int) -> void :
	if items.is_empty():
		return
	current_index = posmod(current_index + offset, items.size())

	_zoom = 1.0
	_reset_zoom_layout()
	image_rect.modulate.a = 1.0
	_show_current()

func _show_current() -> void :
	if items.is_empty():
		return
	var media_id: = str(items[current_index])
	var record: = engine.repository.get_media(media_id)
	var path: = str(record.get("path", ""))

	image_rect.texture = TextureProvider.media_texture(record)
	title_label.text = TextCatalog.content_field(record, "title", media_id)
	counter_label.text = "%d / %d   " % [current_index + 1, items.size()]

	wallpaper_button.text = _t("viewer.wallpaper_done", "Wallpaper ✓") if path == UiPreferences.get_wallpaper_path() else _t("viewer.wallpaper", "Wallpaper")
	previous_button.disabled = items.size() < 2
	next_button.disabled = items.size() < 2
	engine.mark_media_viewed(media_id)
	_update_thumbnail_selection()

func _rebuild_thumbnails() -> void :
	for media_id in items:
		var record: = engine.repository.get_media(str(media_id))
		var button: = TextureButton.new()
		button.custom_minimum_size = Vector2(78, 78)
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		var path: = str(record.get("path", ""))
		if ResourceLoader.exists(path):
			button.texture_normal = load(path)
		button.tooltip_text = TextCatalog.content_field(record, "title", str(media_id))
		button.pressed.connect(_select.bind(str(media_id)))
		thumbnail_row.add_child(button)

func _select(media_id: String) -> void :
	current_index = maxi(items.find(media_id), 0)
	_show_current()

func _update_thumbnail_selection() -> void :
	for index in range(thumbnail_row.get_child_count()):
		var button: = thumbnail_row.get_child(index) as TextureButton
		button.modulate = Color.WHITE if index == current_index else Color(1, 1, 1, 0.48)










const SWIPE_RATIO: = 0.12
const SWIPE_MIN: = 48.0
const SWIPE_FADE: = 0.28

func _on_image_input(event: InputEvent) -> void :
	if event is InputEventScreenTouch:
		var touch: = event as InputEventScreenTouch
		if touch.pressed: _begin_swipe(touch.position)
		else: _end_swipe(touch.position)
		accept_event()
	elif event is InputEventScreenDrag:
		_track_swipe((event as InputEventScreenDrag).position)
		accept_event()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button: = event as InputEventMouseButton
		if button.pressed: _begin_swipe(button.position)
		else: _end_swipe(button.position)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_track_swipe((event as InputEventMouseMotion).position)
		accept_event()

func swipe_threshold() -> float:
	return maxf(SWIPE_MIN, _zoom_stage.size.x * SWIPE_RATIO)

func _dismiss_threshold() -> float:
	return maxf(96.0, _zoom_stage.size.y * 0.11)

func _begin_swipe(position: Vector2) -> void :
	if _gesture_tween != null and _gesture_tween.is_valid(): _gesture_tween.kill()
	_drag_origin = position
	_last_point = position
	_dragging = true
	_moved = false

func _track_swipe(position: Vector2) -> void :
	if not _dragging:
		return
	var step: = position - _last_point
	_last_point = position
	var delta: = position - _drag_origin
	if delta.length() > 8.0: _moved = true
	if _phone and _zoom > 1.01:

		image_rect.position = _clamp_pan(image_rect.position + step)
		return
	if _phone:

		image_rect.position = delta
		var pull: = maxf(absf(delta.x) / swipe_threshold(), absf(delta.y) / _dismiss_threshold())
		image_rect.modulate.a = 1.0 - SWIPE_FADE * clampf(pull, 0.0, 1.0)
		return
	var progress: = clampf(absf(position.x - _drag_origin.x) / swipe_threshold(), 0.0, 1.0)
	image_rect.modulate.a = 1.0 - SWIPE_FADE * progress

func _end_swipe(position: Vector2) -> void :
	if not _dragging:
		return
	_dragging = false
	var delta: = position - _drag_origin
	if _phone:
		_end_phone_gesture(position, delta)
		return
	image_rect.modulate.a = 1.0


	if absf(delta.x) >= swipe_threshold() and absf(delta.x) > absf(delta.y):
		_move(-1 if delta.x > 0.0 else 1)




func _end_phone_gesture(position: Vector2, delta: Vector2) -> void :
	if _zoom > 1.01:
		if not _moved:
			_set_zoom(1.0, position)
		return
	if not _moved:
		_set_zoom(2.4, position)
		return
	if absf(delta.y) >= _dismiss_threshold() and absf(delta.y) > absf(delta.x):
		_animate_dismiss(signf(delta.y))
		return
	if absf(delta.x) >= swipe_threshold() and absf(delta.x) > absf(delta.y):
		_move(-1 if delta.x > 0.0 else 1)
		return
	_snap_back()

func _set_zoom(level: float, at: Vector2 = Vector2.ZERO) -> void :
	_zoom = level
	if _gesture_tween != null and _gesture_tween.is_valid(): _gesture_tween.kill()
	_gesture_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if level <= 1.01:
		_gesture_tween.tween_property(image_rect, "size", _zoom_stage.size, 0.22)
		_gesture_tween.tween_property(image_rect, "position", Vector2.ZERO, 0.22)
		_gesture_tween.tween_property(image_rect, "modulate:a", 1.0, 0.22)
		return

	var target_size: = _zoom_stage.size * level
	var target: = at * (1.0 - level)
	_gesture_tween.tween_property(image_rect, "size", target_size, 0.22)
	_gesture_tween.tween_property(image_rect, "position", Vector2(
		clampf(target.x, _zoom_stage.size.x - target_size.x, 0.0), 
		clampf(target.y, _zoom_stage.size.y - target_size.y, 0.0)), 0.22)
	_gesture_tween.tween_property(image_rect, "modulate:a", 1.0, 0.22)

func _snap_back() -> void :
	if _gesture_tween != null and _gesture_tween.is_valid(): _gesture_tween.kill()
	_gesture_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_gesture_tween.tween_property(image_rect, "position", Vector2.ZERO, 0.2)
	_gesture_tween.tween_property(image_rect, "modulate:a", 1.0, 0.2)



func _animate_dismiss(direction: float) -> void :
	if _closing: return
	_closing = true
	var tween: = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(image_rect, "position:y", direction * _zoom_stage.size.y, 0.22)
	tween.tween_property(self, "modulate:a", 0.0, 0.22)
	tween.chain().tween_callback(close)
