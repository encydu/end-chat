class_name JumpOverlay
extends Control












const TextCatalog = preload("res://src/services/text_catalog.gd")

const BACKDROP: = Color("0b0d14")
const CARD: = Color("161927")
const LINE: = Color("2a2e40")
const INK: = Color("f4f0f7")
const MUTED: = Color("a9adc4")
const ACCENT: = Color("7de2b0")
const FADE: = 0.18




const PHONE_FACTOR: = 1.9

var _compact: bool = bool(Engine.get_meta("ec_phone_mode", false))
var _target: = ""
var _title: Label
var _body: Label
var _step: Label
var _count: Label
var _bar: ProgressBar
var _spinner: Control
var _angle: = 0.0
var _closing: = false
signal prior_choice_answered(index: int)
var _choices: VBoxContainer
var _choices_scroll: ScrollContainer
var _waiting_choice: = false
var _hint: Label





const CANCEL_AFTER: = 8.0
var _cancel: Button
var _cancel_wait: = 0.0
var _cancel_shown: = false
var _cancel_locked: = false
var _cancel_asked: = false

func _m(value: float) -> float:
	if not _compact: return value
	var available: = get_viewport_rect().size
	var factor: = minf(PHONE_FACTOR, maxf(0.75, minf(available.x / 480.0, available.y / 900.0)))
	return value * factor

func _mf(value: int) -> int:
	return int(round(_m(float(value))))


func configure(target: String) -> void :
	_target = target

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 900
	modulate.a = 0.0
	_build()
	create_tween().tween_property(self, "modulate:a", 1.0, FADE)
	set_process(true)

func _build() -> void :
	var backdrop: = ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.color = Color(BACKDROP, 0.94)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var centre: = CenterContainer.new()
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centre)

	var card: = PanelContainer.new()
	card.name = "Card"
	var card_width: = minf(_m(460.0), get_viewport_rect().size.x - _m(24.0))
	var content_width: = maxf(180.0, card_width - _m(60.0))
	card.custom_minimum_size = Vector2(card_width, 0.0)
	card.add_theme_stylebox_override("panel", UiKit.card_style(CARD, _mf(22)))
	centre.add_child(card)
	var pad: = UiKit.pad_all(card, _mf(30))
	var column: = UiKit.column(pad, _mf(14))
	column.alignment = BoxContainer.ALIGNMENT_CENTER

	_spinner = Control.new()
	_spinner.name = "Spinner"
	_spinner.custom_minimum_size = Vector2(_m(52.0), _m(52.0))
	_spinner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_spinner.draw.connect(_draw_spinner)
	column.add_child(_spinner)

	_title = Label.new()
	_title.name = "Title"
	_title.text = TextCatalog.ui_text("playtest.loading_title", "Setting up your game…")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size = Vector2(content_width, 0.0)
	_title.add_theme_font_size_override("font_size", _mf(24))
	_title.add_theme_color_override("font_color", INK)
	column.add_child(_title)

	_body = Label.new()
	_body.name = "Body"
	_body.text = TextCatalog.ui_text("playtest.loading_body", "Taking you to “%s”") % _target
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size = Vector2(content_width, 0.0)
	_body.add_theme_font_size_override("font_size", _mf(16))
	_body.add_theme_color_override("font_color", MUTED)
	column.add_child(_body)

	_bar = ProgressBar.new()
	_bar.name = "Bar"
	_bar.show_percentage = false
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.value = 0.0
	_bar.custom_minimum_size = Vector2(_m(320.0), _m(8.0))
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_bar.add_theme_stylebox_override("background", UiKit.card_style(LINE, _mf(4)))
	_bar.add_theme_stylebox_override("fill", UiKit.card_style(ACCENT, _mf(4)))
	column.add_child(_bar)

	_count = Label.new()
	_count.name = "Count"
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.add_theme_font_size_override("font_size", _mf(14))
	_count.add_theme_color_override("font_color", ACCENT)
	column.add_child(_count)

	_step = Label.new()
	_step.name = "Step"
	_step.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_step.custom_minimum_size = Vector2(content_width, 0.0)
	_step.add_theme_font_size_override("font_size", _mf(14))
	_step.add_theme_color_override("font_color", MUTED)
	column.add_child(_step)

	var hint: = Label.new()
	hint.name = "Hint"
	hint.text = TextCatalog.ui_text("playtest.loading_hint", "Everything before it is played for real: flags, photos and conversations.")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(content_width, 0.0)
	hint.add_theme_font_size_override("font_size", _mf(12))
	hint.add_theme_color_override("font_color", Color(MUTED, 0.7))
	column.add_child(hint)
	_hint = hint
	_choices_scroll = ScrollContainer.new()
	_choices_scroll.name = "PriorChoicesScroll"
	_choices_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choices_scroll.visible = false
	column.add_child(_choices_scroll)
	_choices = VBoxContainer.new()
	_choices.name = "PriorChoices"
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices.add_theme_constant_override("separation", _mf(10))
	_choices_scroll.add_child(_choices)
	_cancel = Button.new()
	_cancel.name = "CancelJump"
	_cancel.text = TextCatalog.ui_text("playtest.prior_cancel", "Cancel jump")
	_cancel.flat = true
	_cancel.focus_mode = Control.FOCUS_NONE
	_cancel.custom_minimum_size = Vector2(0, _m(42))
	_cancel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cancel.add_theme_font_size_override("font_size", _mf(14))
	_cancel.add_theme_color_override("font_color", MUTED)
	_cancel.add_theme_color_override("font_hover_color", INK)
	_cancel.add_theme_color_override("font_pressed_color", INK)
	_cancel.add_theme_color_override("font_focus_color", MUTED)
	_cancel.pressed.connect(_on_cancel_pressed)
	column.add_child(_cancel)
	_set_cancel_live(false)
	set_progress(0, 0, "")



func ask_prior_choice(pending: Dictionary) -> int:
	_waiting_choice = true
	_title.text = TextCatalog.ui_text("playtest.prior_title", "A choice for what comes next")
	_hint.text = TextCatalog.ui_text("playtest.prior_hint", "This decision affects what comes next. Which answer would you like to keep?")
	_step.text = str(pending.get("step", ""))
	_spinner.hide()
	_bar.hide()
	_count.hide()

	_cancel.hide()
	var choice: Dictionary = pending.get("choice", {})
	var options: Array = choice.get("options", [])
	var previous: = str(pending.get("previous", ""))
	var context: = str(pending.get("context", ""))
	if not context.is_empty():
		var text: = UiKit.wrapped_label(context, _mf(15), INK)
		text.name = "PriorChoiceContext"
		_choices.add_child(text)
	for index in options.size():
		var option: Dictionary = options[index]
		var button: = Button.new()
		button.name = "PriorChoice_%d" % index
		button.text = TextCatalog.content_field(option, "label", str(option.get("label", "")))
		if str(option.get("key", index)) == previous:
			button.text += "  · " + TextCatalog.ui_text("playtest.prior_previous", "Your previous choice")
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size = Vector2(0, _m(46))
		button.add_theme_font_size_override("font_size", _mf(16))
		button.pressed.connect(_answer_prior.bind(index))
		_choices.add_child(button)
	var cancel: = Button.new()
	cancel.name = "CancelPriorChoice"
	cancel.text = TextCatalog.ui_text("playtest.prior_cancel", "Cancel jump")
	cancel.custom_minimum_size.y = _m(42)
	cancel.add_theme_font_size_override("font_size", _mf(15))
	cancel.pressed.connect(_answer_prior.bind(-1))
	_choices.add_child(cancel)
	_choices_scroll.custom_minimum_size = Vector2(_body.custom_minimum_size.x, minf(_m(260), get_viewport_rect().size.y * 0.38))
	_choices_scroll.show()
	_choices_scroll.scroll_vertical = 0
	var answer: int = await prior_choice_answered
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	_choices_scroll.hide()
	_spinner.show()
	_bar.show()
	_count.show()
	_cancel.show()
	_title.text = TextCatalog.ui_text("playtest.loading_title", "Setting up your game…")
	_hint.text = TextCatalog.ui_text("playtest.loading_hint", "Everything before it is played for real: flags, photos and conversations.")
	return answer

func _answer_prior(index: int) -> void :
	if not _waiting_choice: return
	_waiting_choice = false
	for child in _choices.get_children():
		if child is Button: child.disabled = true
	prior_choice_answered.emit(index)

func _draw_spinner() -> void :
	var c: = _spinner.size * 0.5
	var r: = minf(c.x, c.y) - _m(3.0)
	_spinner.draw_arc(c, r, 0.0, TAU, 48, Color(LINE, 0.9), _m(4.0), true)
	_spinner.draw_arc(c, r, _angle, _angle + TAU * 0.28, 24, ACCENT, _m(4.0), true)

func _process(delta: float) -> void :
	_angle = fmod(_angle + delta * 5.2, TAU)
	if _spinner != null: _spinner.queue_redraw()
	if _cancel_shown or _cancel_locked or _waiting_choice or _cancel == null: return
	_cancel_wait += delta
	if _cancel_wait >= CANCEL_AFTER:
		_cancel_shown = true
		_set_cancel_live(true)
		create_tween().tween_property(_cancel, "modulate:a", 1.0, FADE)



func cancel_requested() -> bool:
	return _cancel_asked


func lock_cancel() -> void :
	_cancel_locked = true
	if _cancel == null: return
	_set_cancel_live(false)
	var tween: = create_tween()
	tween.tween_property(_cancel, "modulate:a", 0.0, FADE)

func is_cancel_visible() -> bool:
	return _cancel != null and _cancel_shown and not _cancel_locked and _cancel.is_visible_in_tree()

func _set_cancel_live(live: bool) -> void :
	_cancel.disabled = not live
	_cancel.mouse_filter = Control.MOUSE_FILTER_STOP if live else Control.MOUSE_FILTER_IGNORE
	if not live and not _cancel_shown: _cancel.modulate.a = 0.0

func _on_cancel_pressed() -> void :
	if _cancel_locked or _cancel_asked: return
	_cancel_asked = true
	_set_cancel_live(false)
	_step.text = TextCatalog.ui_text("playtest.loading_restore", "Putting your game back the way it was…")




func set_progress(done: int, total: int, step: String) -> void :
	if _bar == null: return
	_bar.max_value = maxf(float(total), 1.0)
	_bar.value = float(done)
	_count.text = TextCatalog.ui_text("playtest.loading_count", "%d / %d appointments replayed") % [done, total] if total > 0 else ""
	_step.text = step


func set_phase(text: String) -> void :
	if _step == null: return
	_step.text = text
	_bar.value = _bar.max_value

func close() -> void :
	if _closing: return
	_closing = true
	set_process(false)
	var tween: = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)
