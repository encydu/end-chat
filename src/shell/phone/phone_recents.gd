class_name PhoneRecents
extends Control












signal app_selected(app_id: String)
signal app_closed(app_id: String)
signal close_all_requested
signal dismissed

const CARD_WIDTH: = 640.0
const CARD_HEIGHT: = 1150.0
const CARD_GAP: = 44.0

const FLICK_UP: = 90.0

var _backdrop: ColorRect
var _canvas: Control
var _rail: ScrollContainer
var _cards_row: HBoxContainer
var _empty_label: Label
var _close_all_button: Button
var _scale: = 1.0

func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()

func _build() -> void :
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.color = Color(0.016, 0.012, 0.035, 0.88)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP




	_backdrop.gui_input.connect(_on_backdrop_input)
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.offset_left = 0.0
	_backdrop.offset_top = 0.0
	_backdrop.offset_right = 0.0
	_backdrop.offset_bottom = 0.0
	add_child(_backdrop)

	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_canvas)

	var column: = VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_theme_constant_override("separation", 30)
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 0.0
	column.offset_top = 96.0
	column.offset_right = 0.0
	column.offset_bottom = -96.0
	_canvas.add_child(column)

	_empty_label = PhoneTheme.label(
		PhoneTheme.tr_phone("recents_empty", "No open apps"), 
		34, 
		PhoneTheme.TEXT_FAINT, 
		HORIZONTAL_ALIGNMENT_CENTER
	)
	_empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_empty_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_empty_label)


	_rail = ScrollContainer.new()
	_rail.name = "Rail"
	_rail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rail.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_rail.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_rail.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	DragScroll.attach(_rail, Callable(), true)
	column.add_child(_rail)

	_cards_row = HBoxContainer.new()
	_cards_row.name = "Cards"
	_cards_row.mouse_filter = Control.MOUSE_FILTER_PASS
	_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_cards_row.add_theme_constant_override("separation", int(CARD_GAP))
	_rail.add_child(_cards_row)

	var footer: = CenterContainer.new()
	footer.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(footer)
	_close_all_button = Button.new()
	_close_all_button.text = PhoneTheme.tr_phone("close_all", "Close all")
	_close_all_button.custom_minimum_size = Vector2(360.0, PhoneTheme.TOUCH_MIN)
	_close_all_button.add_theme_font_size_override("font_size", 30)
	PhoneTheme.style_touch_button(_close_all_button, PhoneTheme.TOUCH_MIN * 0.5, PhoneTheme.TEXT, PhoneTheme.SURFACE)
	_close_all_button.pressed.connect( func() -> void : close_all_requested.emit())
	footer.add_child(_close_all_button)

func _on_backdrop_input(event: InputEvent) -> void :
	if UiKit.is_tap(event):
		close()

func layout(rect: Rect2, scale: float) -> void :
	_scale = scale
	position = rect.position
	size = rect.size
	if _canvas != null:
		_canvas.scale = Vector2(scale, scale)
		_canvas.size = rect.size / scale

func open(entries: Array) -> void :
	_rebuild(entries)
	visible = true
	modulate = Color(1.0, 1.0, 1.0, 0.0)
	var tween: = PhoneTheme.tween(self)
	tween.tween_property(self, "modulate:a", 1.0, 0.16)
	_animate_cards_in()



func _animate_cards_in() -> void :
	var index: = 0
	for card in _cards_row.get_children():
		var control: = card as Control
		if control == null:
			continue
		control.pivot_offset = Vector2(CARD_WIDTH * 0.5, CARD_HEIGHT * 0.55)
		control.scale = Vector2(0.92, 0.92)
		control.modulate = Color(1.0, 1.0, 1.0, 0.0)
		var tween: = PhoneTheme.tween(control)
		tween.tween_property(control, "scale", Vector2.ONE, 0.26).set_delay(index * 0.05)
		tween.tween_property(control, "modulate:a", 1.0, 0.2).set_delay(index * 0.05)
		index += 1

func close() -> void :
	if not visible:
		return

	visible = false
	dismissed.emit()

func _rebuild(entries: Array) -> void :
	UiKit.clear(_cards_row)

	_empty_label.visible = entries.is_empty()
	_rail.visible = not entries.is_empty()
	_close_all_button.visible = not entries.is_empty()


	for entry in entries:
		_cards_row.add_child(_make_card(entry))

func _make_card(entry: Dictionary) -> Control:
	var app_id: = str(entry.get("id", ""))
	var accent: Color = OsAppCatalog.get_app(app_id).get("accent", PhoneTheme.ACCENT)

	var slot: = VBoxContainer.new()
	slot.name = "Card_%s" % app_id
	slot.mouse_filter = Control.MOUSE_FILTER_PASS
	slot.add_theme_constant_override("separation", 18)


	var heading: = HBoxContainer.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.alignment = BoxContainer.ALIGNMENT_CENTER
	heading.add_theme_constant_override("separation", 14)
	slot.add_child(heading)

	var mini_icon: = TextureRect.new()
	mini_icon.texture = OsAppCatalog.icon(app_id)
	mini_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mini_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mini_icon.custom_minimum_size = Vector2(44.0, 44.0)
	mini_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(mini_icon)

	var name_label: = PhoneTheme.label(str(entry.get("label", OsAppCatalog.title(app_id))), 28, PhoneTheme.TEXT)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.add_child(name_label)



	var card: = Button.new()
	card.custom_minimum_size = Vector2(CARD_WIDTH, CARD_HEIGHT)
	card.focus_mode = Control.FOCUS_NONE
	var face: = StyleBoxFlat.new()
	face.bg_color = Color(0.075, 0.065, 0.125, 1.0)
	face.set_corner_radius_all(44)
	face.set_border_width_all(1)
	face.border_color = Color(accent, 0.4)
	face.anti_aliasing = true
	card.add_theme_stylebox_override("normal", face)
	card.add_theme_stylebox_override("hover", face)
	var held: = StyleBoxFlat.new()
	held.bg_color = Color(0.1, 0.09, 0.165, 1.0)
	held.set_corner_radius_all(44)
	held.set_border_width_all(1)
	held.border_color = Color(accent, 0.62)
	held.anti_aliasing = true
	card.add_theme_stylebox_override("pressed", held)
	card.add_theme_stylebox_override("hover_pressed", held)
	card.pressed.connect( func() -> void : app_selected.emit(app_id))

	card.gui_input.connect(_on_card_input.bind(app_id, slot))
	slot.add_child(card)

	var wash: = Control.new()
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.offset_left = 0.0
	wash.offset_top = 0.0
	wash.offset_right = 0.0
	wash.offset_bottom = 0.0
	wash.draw.connect( func() -> void :


		var tint: = StyleBoxFlat.new()
		tint.bg_color = Color(accent, 0.1)
		tint.set_corner_radius_all(44)
		tint.anti_aliasing = true
		wash.draw_style_box(tint, Rect2(Vector2.ZERO, wash.size))
		var crown: = StyleBoxFlat.new()
		crown.bg_color = Color(accent, 0.12)
		crown.corner_radius_top_left = 44
		crown.corner_radius_top_right = 44
		crown.anti_aliasing = true
		wash.draw_style_box(crown, Rect2(Vector2.ZERO, Vector2(wash.size.x, wash.size.y * 0.38)))
	)
	card.add_child(wash)

	var big_icon: = TextureRect.new()
	big_icon.texture = OsAppCatalog.icon(app_id)
	big_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	big_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	big_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	big_icon.set_anchors_preset(Control.PRESET_CENTER)
	big_icon.offset_left = -120.0
	big_icon.offset_top = -120.0
	big_icon.offset_right = 120.0
	big_icon.offset_bottom = 120.0
	big_icon.modulate = Color(1.0, 1.0, 1.0, 0.9)
	card.add_child(big_icon)

	var subtitle_text: = str(entry.get("subtitle", "")).strip_edges()
	if not subtitle_text.is_empty():
		var subtitle: = PhoneTheme.label(subtitle_text, 24, PhoneTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
		subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
		subtitle.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		subtitle.offset_top = -76.0
		subtitle.offset_bottom = -34.0
		card.add_child(subtitle)

	return slot



var _card_drag_from: = -1.0

func _on_card_input(event: InputEvent, app_id: String, slot: Control) -> void :
	var button_event: = event as InputEventMouseButton
	if button_event != null:
		if button_event.button_index != MOUSE_BUTTON_LEFT:
			return
		if button_event.pressed:
			_card_drag_from = button_event.position.y
		else:
			if _card_drag_from >= 0.0 and slot.position.y < -24.0:


				accept_event()
				PhoneTheme.tween(slot).tween_property(slot, "position:y", 0.0, 0.2)
			_card_drag_from = -1.0
		return
	var motion: = event as InputEventMouseMotion
	if motion == null or _card_drag_from < 0.0:
		return
	var lift: = _card_drag_from - motion.position.y
	if lift <= 0.0:
		slot.position.y = 0.0
		return
	slot.position.y = - lift * 0.85
	if lift > FLICK_UP:
		_card_drag_from = -1.0
		var tween: = PhoneTheme.tween(slot)
		tween.tween_property(slot, "position:y", - CARD_HEIGHT * 0.7, 0.18)
		tween.tween_property(slot, "modulate:a", 0.0, 0.18)
		tween.chain().tween_callback( func() -> void : app_closed.emit(app_id))
