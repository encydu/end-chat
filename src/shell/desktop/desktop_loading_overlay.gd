class_name DesktopLoadingOverlay
extends CanvasLayer

const TextCatalog = preload("res://src/services/text_catalog.gd")


var _surface: Control
var _spinner: Control
var _angle: = 0.0
var _started: = 0

func _ready() -> void :
	layer = 200
	_started = Time.get_ticks_msec()
	_surface = Control.new()
	_surface.name = "RouteChoiceLoading"
	_surface.mouse_filter = Control.MOUSE_FILTER_STOP
	OsTheme.full_rect(_surface)
	add_child(_surface)
	var shade: = ColorRect.new()
	shade.color = Color(0.055, 0.025, 0.1, 0.96)
	OsTheme.full_rect(shade)
	_surface.add_child(shade)
	var center: = CenterContainer.new()
	OsTheme.full_rect(center)
	_surface.add_child(center)
	var card: = PanelContainer.new()
	card.custom_minimum_size.x = minf(460, get_viewport().get_visible_rect().size.x - 40)
	card.add_theme_stylebox_override("panel", OsTheme.elevated(OsTheme.FLYOUT, 24, 36))
	center.add_child(card)
	var stack: = UiKit.column(UiKit.pad_all(card, 32), 18)
	_spinner = Control.new()
	_spinner.custom_minimum_size = Vector2(54, 54)
	_spinner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_spinner.draw.connect( func() -> void :
		_spinner.draw_arc(Vector2(27, 27), 22, 0, TAU, 48, OsTheme.STROKE_STRONG, 3, true)
		_spinner.draw_arc(Vector2(27, 27), 22, _angle, _angle + TAU * 0.27, 24, OsTheme.ACCENT_TEXT, 3, true))
	stack.add_child(_spinner)
	var title: = OsTheme.label(TextCatalog.ui_text("settings.route_loading", "Preparing NieR's conversation…"), 21, OsTheme.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(title)
	var hint: = OsTheme.label(TextCatalog.ui_text("settings.route_loading_hint", "Getting your story ready. Just a moment."), 14, OsTheme.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(hint)
	_surface.modulate.a = 0
	create_tween().tween_property(_surface, "modulate:a", 1.0, 0.12)

func _process(delta: float) -> void :
	_angle += delta * 3.5
	if is_instance_valid(_spinner): _spinner.queue_redraw()

func _input(event: InputEvent) -> void :
	if event is InputEventMouse or event is InputEventKey or event is InputEventJoypadButton:
		get_viewport().set_input_as_handled()

func finish() -> void :
	var remaining: = maxf(0, 0.5 - float(Time.get_ticks_msec() - _started) / 1000.0)
	if remaining > 0: await get_tree().create_timer(remaining).timeout
	var fade: = create_tween()
	fade.tween_property(_surface, "modulate:a", 0.0, 0.18)
	await fade.finished
	queue_free()
