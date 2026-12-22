class_name DesktopImageView
extends Control

const MIN_ZOOM: = 0.05
const MAX_ZOOM: = 8.0
var image_id: = ""
var zoom: = 1.0
var fit_mode: = true
var pan: = Vector2.ZERO
var _stage: Control
var _picture: TextureRect
var _zoom_label: Label
var _details: Label
var _missing: Label
var _minus: Button
var _plus: Button
var _dragging: = false
var _check_time: = 0.0

func _init() -> void :
	set_meta("desktop_native_layout", true)
	set_meta("desktop_disposable", true)

func get_max_logical_width() -> float: return 10000.0

func _ready() -> void :
	var panel: = Panel.new()
	panel.add_theme_stylebox_override("panel", OsTheme.flat(Color("181020"), 0))
	OsTheme.full_rect(panel)
	add_child(panel)
	var body: = UiKit.column(panel, 0)
	OsTheme.full_rect(body)
	var tools: = UiKit.row(UiKit.pad(body, 16, 10, 16, 10), 8)
	var title: = OsTheme.label(_t("image_app", "Images"), 14, OsTheme.TEXT_DIM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tools.add_child(title)
	_minus = _button("−", _t("image_zoom_out", "Zoom out"), func(): set_zoom(zoom / 1.25))
	tools.add_child(_minus)
	_zoom_label = OsTheme.label("100%", 12, OsTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_zoom_label.custom_minimum_size.x = 52
	tools.add_child(_zoom_label)
	_plus = _button("+", _t("image_zoom_in", "Zoom in"), func(): set_zoom(zoom * 1.25))
	tools.add_child(_plus)
	tools.add_child(_button("1:1", _t("image_actual", "Actual size"), func(): set_zoom(1.0)))
	tools.add_child(_button(_t("image_fit", "Fit"), _t("image_fit_help", "Fit image to window"), fit))
	body.add_child(OsTheme.separator())
	_stage = Control.new()
	_stage.name = "ImageStage"
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.clip_contents = true
	_stage.mouse_filter = Control.MOUSE_FILTER_STOP
	_stage.focus_mode = Control.FOCUS_ALL
	_stage.gui_input.connect(_on_input)
	_stage.resized.connect(_layout)
	body.add_child(_stage)
	_picture = TextureRect.new()
	_picture.name = "Photo"
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_picture)
	_missing = OsTheme.label("", 14, OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_missing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_missing.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_missing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	OsTheme.full_rect(_missing)
	_missing.offset_left = 30
	_missing.offset_right = -30
	_stage.add_child(_missing)
	body.add_child(OsTheme.separator())
	_details = OsTheme.clipped_label("", 12, OsTheme.TEXT_FAINT)
	UiKit.pad(body, 16, 10, 16, 10).add_child(_details)
	visibility_changed.connect( func():
		if not is_visible_in_tree(): _dragging = false)
	_reload()

func _button(text: String, hint: String, action: Callable) -> Button:
	var button: = Button.new()
	button.text = text
	button.tooltip_text = hint
	button.custom_minimum_size = Vector2(34, 32)
	button.add_theme_font_size_override("font_size", 13)
	OsTheme.style_ghost_button(button, 8)
	button.pressed.connect(action)
	return button

func _reload() -> void :
	_picture.texture = DesktopImageLibrary.texture(image_id)
	var available: = _picture.texture != null
	_missing.visible = not available
	_missing.text = _t("image_unavailable", "This photo is unavailable. Check that its content pack is installed in Premium Content.")
	if DesktopImageLibrary.record(image_id).is_empty():
		_missing.text = _t("image_locked", "This photo is not unlocked in your collection.")
	if available:
		_details.text = "%d × %d px  ·  PNG  ·  %s" % [_picture.texture.get_width(), _picture.texture.get_height(), _t("image_pan_hint", "Scroll to zoom · Drag to move")]
	else: _details.text = _t("image_app", "Images")
	fit()

func fit() -> void :
	fit_mode = true
	pan = Vector2.ZERO
	_layout()

func set_zoom(value: float, anchor: Vector2 = Vector2(-1, -1)) -> void :
	if _picture.texture == null: return
	if anchor.x < 0: anchor = _stage.size * 0.5
	var image_point: = (anchor - _picture.position) / maxf(zoom, 0.001)
	zoom = clampf(value, MIN_ZOOM, MAX_ZOOM)
	fit_mode = false
	var new_size: = _picture.texture.get_size() * zoom
	pan = anchor - image_point * zoom - (_stage.size - new_size) * 0.5
	_layout()

func _layout() -> void :
	if _picture == null or _picture.texture == null:
		if _plus != null: _plus.disabled = true;_minus.disabled = true
		return
	var original: = _picture.texture.get_size()
	if fit_mode:
		zoom = minf(1.0, minf(maxf(1, _stage.size.x - 32) / original.x, maxf(1, _stage.size.y - 32) / original.y))
		pan = Vector2.ZERO
	var extent: = original * zoom
	var limit: = (extent - _stage.size) * 0.5
	pan.x = clampf(pan.x, - maxf(0, limit.x), maxf(0, limit.x))
	pan.y = clampf(pan.y, - maxf(0, limit.y), maxf(0, limit.y))
	_picture.size = extent
	_picture.position = (_stage.size - extent) * 0.5 + pan
	_zoom_label.text = "%d%%" % roundi(zoom * 100)
	_minus.disabled = zoom <= MIN_ZOOM
	_plus.disabled = zoom >= MAX_ZOOM
	_stage.mouse_default_cursor_shape = Control.CURSOR_DRAG if extent.x > _stage.size.x or extent.y > _stage.size.y else Control.CURSOR_ARROW

func _on_input(event: InputEvent) -> void :
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and event.pressed:
			set_zoom(zoom * (1.15 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), event.position)
			_stage.accept_event()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_stage.grab_focus()
			_dragging = event.pressed
			if event.pressed and event.double_click:
				if fit_mode: set_zoom(1.0, event.position)
				else: fit()
			_stage.accept_event()
	elif event is InputEventMouseMotion and _dragging:
		pan += event.relative
		_layout()
		_stage.accept_event()
	elif event is InputEventMagnifyGesture:
		set_zoom(zoom * event.factor, event.position)
		_stage.accept_event()
	elif event is InputEventPanGesture:
		pan -= event.delta * 16
		_layout()
		_stage.accept_event()

func _process(delta: float) -> void :

	_check_time += delta
	if _check_time < 0.5: return
	_check_time = 0
	if DesktopImageLibrary.record(image_id).is_empty():
		if _picture.texture != null: _reload()
	elif _picture.texture == null and is_visible_in_tree(): _reload()

static func _t(key: String, fallback: String) -> String: return OsTheme.tr_os(key, fallback)
