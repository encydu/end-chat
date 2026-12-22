class_name NotificationToastLayer
extends Control













signal activated(payload: Dictionary)

const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")



const DESKTOP_MARGIN: = Vector2(18.0, 14.0)
const DESKTOP_WIDTH: = 348.0
const PHONE_WIDTH_RATIO: = 0.92
const PHONE_MAX_WIDTH: = 520.0

const SPACING: = 10.0
const HOLD_SECONDS: = 4.2
const SLIDE: = 0.26
const FADE: = 0.2


const MAX_VISIBLE: = 3

const PANEL: = Color(0.086, 0.071, 0.145, 0.97)
const BORDER: = Color(0.486, 0.302, 1.0, 0.55)
const ACCENT: = Color(0.659, 0.51, 1.0, 1.0)
const INK: = Color(0.949, 0.953, 0.965, 1.0)
const MUTED: = Color(0.647, 0.663, 0.702, 1.0)



var top_inset: = 0.0
var phone_mode: = false



var bounds: = Rect2()




var ui_scale: = 1.0

var _toasts: Array[Control] = []













const AchievementsScript = preload("res://src/services/achievements.gd")
const ACHIEVEMENT_GOLD: = Color(1.0, 0.788, 0.302, 1.0)
const ACHIEVEMENT_BORDER: = Color(1.0, 0.788, 0.302, 0.6)
const ACHIEVEMENT_BATCH: = 2


const LAUNCH_CATCH_UP_DELAY: = 3.0

var _achievement_queue: Array = []
var _achievement_flush_queued: = false

func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 700
	AchievementsScript.bus.unlocked.connect(_on_achievement_unlocked)
	AchievementsScript.bus.caught_up.connect(_on_achievements_caught_up)
	if is_inside_tree():
		get_tree().create_timer(LAUNCH_CATCH_UP_DELAY).timeout.connect(_announce_launch_catch_up)



func _announce_launch_catch_up() -> void :
	_announce_achievements(AchievementsScript.take_pending_catch_up())

func _on_achievement_unlocked(achievement_id: String, source: String) -> void :

	if source == "catch_up": return
	_achievement_queue.append(achievement_id)
	if _achievement_flush_queued: return
	_achievement_flush_queued = true
	call_deferred("_flush_achievements")

func _flush_achievements() -> void :
	_achievement_flush_queued = false
	var ids: = _achievement_queue.duplicate()
	_achievement_queue.clear()
	_announce_achievements(ids)

func _on_achievements_caught_up(_ids: Array) -> void :
	_announce_achievements(AchievementsScript.take_pending_catch_up())




func _announce_achievements(ids: Array) -> void :
	if ids.is_empty() or not is_inside_tree(): return
	var count: = AchievementsScript.unlocked_count()
	var total: = AchievementsScript.total()
	var tally: = "%d / %d" % [count, total]
	if ids.size() <= ACHIEVEMENT_BATCH:
		for id in ids:
			_celebrate({"kind": "achievement", "app_id": "achievements", "achievement_id": str(id), 
				"title": TextCatalog.ui_text("achievements.toast_title", "Achievement unlocked"), 
				"body": AchievementsScript.name_of(str(id)), "tally": tally})
	else:
		var names: Array = []
		for id in ids.slice(0, 2): names.append(AchievementsScript.name_of(str(id)))
		_celebrate({"kind": "achievement", "app_id": "achievements", 
			"title": TextCatalog.ui_text("achievements.toast_many", "{n} achievements unlocked").replace("{n}", str(ids.size())), 
			"body": ", ".join(names) + "…", "tally": tally})



var _celebrations: Array = []
var _celebrating: AchievementCelebration = null

func _celebrate(entry: Dictionary) -> void :


	if not UiPreferences.achievement_pop_enabled():
		push(entry)
		return
	_celebrations.append(entry)
	if _celebrating == null or not is_instance_valid(_celebrating): _next_celebration()

func _next_celebration() -> void :
	_celebrating = null
	if _celebrations.is_empty() or not is_inside_tree(): return
	var entry: Dictionary = _celebrations.pop_front()
	var pop: = AchievementCelebration.new()
	pop.frame = bounds if bounds.size.x > 1.0 else Rect2(Vector2.ZERO, size)
	pop.unit = ui_scale * 2.0 if phone_mode else 1.0
	pop.title = str(entry.get("title", ""))
	pop.body = str(entry.get("body", ""))
	pop.tally = str(entry.get("tally", ""))
	add_child(pop)
	pop.finished.connect( func() -> void :
		push(entry)
		_next_celebration())
	_celebrating = pop
	pop.play()

func configure(is_phone: bool, inset: float, frame: = Rect2(), device_scale: = 1.0) -> void :
	phone_mode = is_phone
	top_inset = inset
	bounds = frame
	ui_scale = maxf(device_scale, 0.05)
	_relayout()



func _pick(phone_value: float, desktop_value: float) -> float:
	return phone_value * ui_scale if phone_mode else desktop_value

func push(entry: Dictionary) -> void :
	var card: = _build_card(entry)
	add_child(card)
	_toasts.append(card)


	while _toasts.size() > MAX_VISIBLE:
		_dismiss(_toasts[0])

	_relayout()


	card.modulate.a = 0.0
	var target: = card.position
	card.position = target - Vector2(0.0, _pick(26.0, 18.0))
	var tween: = create_tween()
	tween.set_parallel(true)
	tween.tween_property(card, "modulate:a", 1.0, FADE)
	tween.tween_property(card, "position", target, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

	var timer: = get_tree().create_timer(HOLD_SECONDS)
	timer.timeout.connect( func() -> void :
		if is_instance_valid(card): _dismiss(card)
	)

func _dismiss(card: Control) -> void :
	if not is_instance_valid(card) or card.get_meta("closing", false): return
	card.set_meta("closing", true)
	_toasts.erase(card)
	var tween: = create_tween()
	tween.set_parallel(true)
	tween.tween_property(card, "modulate:a", 0.0, FADE)
	tween.tween_property(card, "position:x", card.position.x + (0.0 if phone_mode else 26.0), FADE)
	tween.chain().tween_callback( func() -> void :
		if is_instance_valid(card): card.queue_free()
		_relayout()
	)


func _relayout() -> void :
	var area: = bounds if bounds.size.x > 1.0 else Rect2(Vector2.ZERO, size)
	var width: = _card_width()
	var y: = area.position.y + top_inset + _pick(16.0, DESKTOP_MARGIN.y)
	for card in _toasts:
		if not is_instance_valid(card): continue
		card.custom_minimum_size.x = width
		card.size.x = width
		var x: = area.position.x + ((area.size.x - width) * 0.5 if phone_mode else area.size.x - width - DESKTOP_MARGIN.x)
		var destination: = Vector2(x, y)
		if card.get_meta("placed", false):
			create_tween().tween_property(card, "position", destination, SLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			card.position = destination
			card.set_meta("placed", true)
		y += card.size.y + _pick(14.0, SPACING)

func _card_width() -> float:
	var area: = bounds if bounds.size.x > 1.0 else Rect2(Vector2.ZERO, size)
	if phone_mode:

		return minf(area.size.x - 48.0 * ui_scale, 1000.0 * ui_scale)
	return minf(DESKTOP_WIDTH, area.size.x - DESKTOP_MARGIN.x * 2.0)

func _notification(what: int) -> void :
	if what == NOTIFICATION_RESIZED:
		_relayout()



func _build_card(entry: Dictionary) -> Control:
	if str(entry.get("kind", "")) == "achievement": return _build_achievement_card(entry)
	var card: = PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.custom_minimum_size.x = _card_width()

	var style: = StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(int(round(_pick(30.0, 12.0))))
	style.set_border_width_all(1)
	style.border_color = BORDER
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = int(round(_pick(20.0, 14.0)))
	style.shadow_offset = Vector2(0.0, _pick(6.0, 4.0))
	style.set_content_margin_all(_pick(26.0, 13.0))
	card.add_theme_stylebox_override("panel", style)

	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", int(round(_pick(20.0, 11.0))))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var app_id: = str(entry.get("app_id", "messages"))
	var icon: = TextureRect.new()
	icon.texture = OsAppCatalog.icon(app_id)
	icon.custom_minimum_size = Vector2.ONE * _pick(76.0, 34.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var column: = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", int(round(_pick(4.0, 2.0))))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)

	var title: = Label.new()
	title.text = str(entry.get("title", OsAppCatalog.title(app_id)))
	title.add_theme_font_size_override("font_size", int(round(_pick(30.0, 14.0))))
	title.add_theme_color_override("font_color", INK)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(title)

	var body_text: = str(entry.get("body", ""))
	if not body_text.is_empty():
		var body: = Label.new()
		body.text = body_text
		body.add_theme_font_size_override("font_size", int(round(_pick(28.0, 13.0))))
		body.add_theme_color_override("font_color", MUTED)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.max_lines_visible = 2
		body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_child(body)

	var source: = Label.new()
	source.text = OsAppCatalog.title(app_id)
	source.add_theme_font_size_override("font_size", int(round(_pick(23.0, 11.0))))
	source.add_theme_color_override("font_color", ACCENT)
	source.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(source)


	card.gui_input.connect( func(event: InputEvent) -> void :
		if not UiKit.is_tap(event): return
		card.accept_event()
		activated.emit(entry)
		_dismiss(card)
	)
	return card




func _build_achievement_card(entry: Dictionary) -> Control:
	var card: = PanelContainer.new()
	card.name = "AchievementToast"
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.custom_minimum_size.x = _card_width()
	card.set_meta("kind", "achievement")

	var style: = StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(int(round(_pick(30.0, 12.0))))
	style.set_border_width_all(maxi(int(round(_pick(2.0, 1.0))), 1))
	style.border_color = ACHIEVEMENT_BORDER
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = int(round(_pick(20.0, 14.0)))
	style.shadow_offset = Vector2(0.0, _pick(6.0, 4.0))
	style.content_margin_left = _pick(24.0, 12.0)
	style.content_margin_right = _pick(26.0, 13.0)
	style.content_margin_top = _pick(18.0, 10.0)
	style.content_margin_bottom = _pick(18.0, 10.0)
	style.anti_aliasing = true
	card.add_theme_stylebox_override("panel", style)

	var row: = HBoxContainer.new()
	row.add_theme_constant_override("separation", int(round(_pick(20.0, 11.0))))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)

	var icon: = TextureRect.new()
	icon.texture = OsAppCatalog.icon("achievements")
	icon.custom_minimum_size = Vector2.ONE * _pick(68.0, 32.0)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon)

	var column: = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	column.add_theme_constant_override("separation", int(round(_pick(2.0, 1.0))))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(column)

	var head: = Label.new()
	head.name = "Head"
	var tally: = str(entry.get("tally", ""))
	head.text = str(entry.get("title", "")).to_upper() + ("  ·  " + tally if not tally.is_empty() else "")
	head.add_theme_font_size_override("font_size", int(round(_pick(22.0, 10.0))))
	head.add_theme_color_override("font_color", ACHIEVEMENT_GOLD)
	head.clip_text = true
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)

	var body: = Label.new()
	body.name = "Body"
	body.text = str(entry.get("body", ""))
	body.add_theme_font_size_override("font_size", int(round(_pick(30.0, 14.0))))
	body.add_theme_color_override("font_color", INK)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.max_lines_visible = 2
	body.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)

	card.gui_input.connect( func(event: InputEvent) -> void :
		if not UiKit.is_tap(event): return
		card.accept_event()
		activated.emit(entry)
		_dismiss(card)
	)
	return card
