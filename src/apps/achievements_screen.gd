class_name AchievementsScreen
extends PanelContainer

const AchievementsScript = preload("res://src/services/achievements.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")

const BG:= Color("140d21")
const INK:= Color("f5efff")
const DIM:= Color("bcb0d1")
const FAINT:= Color("8a7ba3")
const GOLD:= Color("ffc94d")
const GOLD_SOFT:= Color("ffe3a0")
const DISCORD:= Color("5865f2")
const LINKED:= Color("7de2b0")
const CARD:= Color(1.0, 1.0, 1.0, 0.04)
const CARD_DONE:= Color(1.0, 0.788, 0.302, 0.075)
const STROKE:= Color(1.0, 1.0, 1.0, 0.08)
const STROKE_DONE:= Color(1.0, 0.788, 0.302, 0.34)
const TRACK:= Color(1.0, 1.0, 1.0, 0.08)

const MONTHS_EN:= ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

const TEXTS:= {
	"caption": "YOUR ACHIEVEMENTS",
	"percent": "{p}% of the game",
	"secrets_left": "{n} secrets to find",
	"filter_all": "All",
	"filter_unlocked": "Unlocked",
	"filter_locked": "Locked",
	"unlocked_on": "Unlocked {date}",
	"secret_name": "???",
	"secret_desc": "Secret achievement. Keep playing to find out.",
	"needs_novacoin": "Reads on your NovaCoin balance",
	"tier_incoming": "Tier 2",
	"tier_omm": "Tier 3",
	"empty_unlocked": "Nothing yet. The first one comes fast.",
	"empty_locked": "Everything unlocked. Respect.",
	"latest": "Latest: {name}",
	"complete": "Complete",
	"new": "NEW",
}

var _engine: StoryEngine
var _scale:= 1.0
var _filter:= "all"
var _built:= false
var _scroll: ScrollContainer

var _signature:= ""

var _progress_rows: Dictionary = {}
var _sync_queued:= false
var _poll:= 0.0

var _intro: Array[Callable] = []
var _cascade: Array[Control] = []
var _pulses: Array[Control] = []
var _intro_tween: Tween
var _pulse_tween: Tween

const CASCADE_MAX:= 14

static var _seen: Dictionary = {}
const FRESH_SECONDS:= 24 * 3600
const FRESH_MAX:= 5
var _fresh_ids: Dictionary = {}

func setup(engine: StoryEngine = null) -> void:
	if engine != null: _engine = engine
	if not _built: _build()

func refresh() -> void:
	_rebuild()

func set_compact_layout(compact: bool) -> void:

	_scale = 2.0 if compact else 1.0
	if _built: _rebuild()

func _ready() -> void:
	name = "AchievementsScreen" if name.is_empty() else name
	if _engine == null and Engine.has_meta("ec_story_engine"):
		_engine = Engine.get_meta("ec_story_engine") as StoryEngine
	AchievementsScript.bus.changed.connect(_queue_sync)
	AchievementsScript.bus.unlocked.connect(_on_unlocked)
	visibility_changed.connect(_on_visibility_changed)
	var coin:= _coin()
	if coin != null: coin.changed.connect(_queue_sync)
	var sync:= _sync_service()
	if sync != null and sync.has_method("is_available") and sync.is_available() and sync.has_signal("synced"):
		sync.synced.connect( func(_ok: bool, _c: int, _t: int) -> void: _queue_sync())
	if not _built: _build()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	_poll += delta
	if _poll >= 2.0:
		_poll = 0.0
		_sync()

func _on_unlocked(_id: String, _source: String) -> void:
	_queue_sync()

func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		if _current_signature() != _signature: _rebuild()
		else: call_deferred("_play_intro")
	else:
		for id in AchievementsScript.unlocked_ids(): _seen[str(id)] = true
		_queue_sync()

func _compute_fresh() -> void:
	_fresh_ids = {}
	var now:= int(Time.get_unix_time_from_system())
	var ids:= AchievementsScript.unlocked_ids()
	ids.reverse()
	for id in ids:
		if _fresh_ids.size() >= FRESH_MAX: break
		if _seen.has(str(id)): continue
		if now - AchievementsScript.unlocked_at(str(id)) < FRESH_SECONDS: _fresh_ids[str(id)] = true

func _play_intro() -> void:
	if not is_inside_tree(): return
	if _intro_tween != null and _intro_tween.is_valid(): _intro_tween.kill()
	_intro_tween = create_tween().set_parallel(true)
	for step in _intro:
		if step.is_valid(): step.call(_intro_tween)
	var delay:= 0.08
	var shown:= 0
	for card in _cascade:
		if not is_instance_valid(card): continue
		if shown >= CASCADE_MAX:
			card.modulate.a = 1.0
			card.scale = Vector2.ONE
			continue
		card.modulate.a = 0.0
		card.pivot_offset = Vector2(card.size.x * 0.5, 0.0)
		card.scale = Vector2(0.97, 0.97)
		_intro_tween.tween_property(card, "modulate:a", 1.0, 0.28).set_delay(delay)
		_intro_tween.tween_property(card, "scale", Vector2.ONE, 0.32).set_delay(delay)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		delay += 0.035
		shown += 1
	_intro_tween.tween_interval(delay + 0.4)
	_start_pulses()

func _start_pulses() -> void:
	if _pulse_tween != null and _pulse_tween.is_valid(): _pulse_tween.kill()
	var alive:= _pulses.filter( func(n): return is_instance_valid(n))
	if alive.is_empty(): return
	_pulse_tween = create_tween().set_loops()
	_pulse_tween.set_parallel(true)
	for badge in alive:
		_pulse_tween.tween_property(badge, "modulate", Color(1.25, 1.2, 1.0, 1.0), 0.7).set_trans(Tween.TRANS_SINE)
	_pulse_tween.chain()
	for badge in alive:
		_pulse_tween.parallel().tween_property(badge, "modulate", Color(1, 1, 1, 1), 0.7).set_trans(Tween.TRANS_SINE)

func _queue_sync() -> void:
	if _sync_queued: return
	_sync_queued = true
	call_deferred("_sync")

func _sync() -> void:
	_sync_queued = false
	if not _built or not is_visible_in_tree(): return
	if _current_signature() != _signature:
		_rebuild()
		return
	for id in _progress_rows:
		var row: Dictionary = _progress_rows[id]
		var progress:= _progress_of(str(id))
		if progress.is_empty() or not is_instance_valid(row.bar): continue
		(row.bar as ProgressBar).value = clampf(float(progress.value) / maxf(float(progress.target), 1.0), 0.0, 1.0)
		(row.value as Label).text = str(progress.text)

func _current_signature() -> String:
	var sync:= _sync_service()
	var coin:= _coin()
	return "%s|%d|%s|%d|%s|%d" % [UiPreferencesScript.get_language_id(), AchievementsScript.unlocked_count(),
		_filter, int(sync.get("server_count")) if sync != null else -1,
		str(_is_linked()), (coin.balance >= 0) as int if coin != null else 0]

func _rebuild() -> void:
	var keep:= _scroll.scroll_vertical if _scroll != null and is_instance_valid(_scroll) else 0
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_built = false
	_build()
	if _scroll != null:
		_scroll.set_deferred("scroll_vertical", keep)

func _build() -> void:
	_built = true
	_progress_rows = {}
	_intro = []
	_cascade = []
	_pulses = []
	_compute_fresh()
	_signature = _current_signature()
	add_theme_stylebox_override("panel", _flat(BG))
	clip_contents = true

	_scroll = ScrollContainer.new()
	_scroll.name = "Scroll"
	DragScroll.attach(_scroll)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	OsTheme.style_scroll(_scroll)
	add_child(_scroll)

	var margin:= UiKit.pad(_scroll, _px(22), _px(20), _px(22), _px(30))
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column:= UiKit.column(margin, _px(14))

	_add_hero(column)
	_add_filters(column)

	var shown:= 0
	for category in AchievementsScript.categories():
		var category_id:= str((category as Dictionary).get("id", ""))
		var ids: Array = AchievementsScript.ids_of_category(category_id).filter(_passes_filter)
		if ids.is_empty(): continue
		shown += ids.size()
		_add_category(column, category_id, ids)
	if shown == 0:
		var empty:= UiKit.wrapped_label(_t("empty_unlocked" if _filter == "unlocked" else "empty_locked"), _px(14), FAINT)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size.y = _px(80)
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		column.add_child(empty)
	if is_visible_in_tree(): call_deferred("_play_intro")

func _passes_filter(id: Variant) -> bool:
	match _filter:
		"unlocked": return AchievementsScript.is_unlocked(str(id))
		"locked": return not AchievementsScript.is_unlocked(str(id))
	return true

func _add_hero(column: VBoxContainer) -> void:
	var count:= AchievementsScript.unlocked_count()
	var total:= AchievementsScript.total()
	var ratio:= float(count) / maxf(total, 1)
	var card:= PanelContainer.new()
	card.name = "Hero"
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	column.add_child(card)

	var backdrop:= HeroBackdrop.new()
	backdrop.radius = _px(18)
	backdrop.glow = GOLD
	backdrop.unit = _scale
	card.add_child(backdrop)
	var inner:= UiKit.pad_all(card, _px(20))

	var row:= UiKit.row(inner, _px(20), true, true)
	var ring:= Ring.new()
	ring.name = "Ring"
	ring.custom_minimum_size = Vector2.ONE * _px(96)
	ring.thickness = _px(6)
	ring.gold = GOLD
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ring)
	var trophy:= TextureRect.new()
	trophy.texture = OsAppCatalog.icon("achievements")
	trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	trophy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	trophy.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var inset:= _px(20)
	trophy.offset_left = inset
	trophy.offset_top = inset
	trophy.offset_right = - inset
	trophy.offset_bottom = - inset
	ring.add_child(trophy)

	var text:= UiKit.column(row, _px(5), true, true)
	var caption:= UiKit.plain_label(_t("caption"), _px(11), GOLD)
	text.add_child(caption)

	var numbers:= UiKit.row(text, _px(8))
	var got:= UiKit.plain_label(str(count), _px(40), GOLD_SOFT)
	got.name = "Count"
	numbers.add_child(got)
	var of:= UiKit.plain_label("/ %d" % total, _px(20), DIM)
	of.name = "Total"
	of.size_flags_vertical = Control.SIZE_SHRINK_END
	of.custom_minimum_size.y = _px(40)
	of.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	numbers.add_child(of)

	var bar:= _bar(ratio, GOLD, _px(8))
	bar.name = "HeroBar"
	text.add_child(bar)

	var secrets:= 0
	for entry in AchievementsScript.catalogue():
		if bool((entry as Dictionary).get("secret", false)) and not AchievementsScript.is_unlocked(str(entry.id)): secrets += 1
	var percent:= int(floor(100.0 * ratio))
	var line:= _t("percent").replace("{p}", str(percent))
	if secrets > 0: line += "  ·  " + _t("secrets_left").replace("{n}", str(secrets))
	text.add_child(UiKit.wrapped_label(line, _px(13), DIM))

	var recent:= AchievementsScript.unlocked_ids()
	if not recent.is_empty():
		var last:= UiKit.wrapped_label(_t("latest").replace("{name}", AchievementsScript.name_of(str(recent.back()))), _px(13), GOLD_SOFT)
		last.name = "Latest"
		last.max_lines_visible = 2
		last.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.add_child(last)

	_intro.append( func(tween: Tween) -> void:
		ring.ratio = 0.0
		bar.value = 0.0
		got.text = "0"
		tween.tween_property(ring, "ratio", ratio, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(bar, "value", ratio, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.tween_method( func(v: float) -> void: got.text = str(int(round(v))), 0.0, float(count), 0.8)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
	ring.ratio = ratio

class HeroBackdrop:
	extends Control
	var radius:= 18
	var glow:= Color("ffc94d")
	var unit:= 1.0
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var box:= StyleBoxFlat.new()
		box.bg_color = Color("1f1131")
		box.set_corner_radius_all(radius)
		box.anti_aliasing = true
		draw_style_box(box, Rect2(Vector2.ZERO, size))

		var center:= Vector2(minf(size.y * 0.5, size.x * 0.2) + 20.0 * unit, size.y * 0.5)
		var reach:= size.y * 0.5 - 2.0
		for i in 10:
			var k:= 1.0 - i / 10.0
			draw_circle(center, reach * k, Color(glow, 0.022))
		var border:= StyleBoxFlat.new()
		border.bg_color = Color(0, 0, 0, 0)
		border.set_corner_radius_all(radius)
		border.set_border_width_all(maxi(int(round(unit)), 1))
		border.border_color = Color(glow, 0.32)
		border.anti_aliasing = true
		draw_style_box(border, Rect2(Vector2.ZERO, size))

class Ring:
	extends Control
	var thickness:= 6.0
	var gold:= Color("ffc94d")
	var ratio:= 0.0:
		set(value):
			ratio = clampf(value, 0.0, 1.0)
			queue_redraw()
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var c:= size * 0.5
		var r:= minf(size.x, size.y) * 0.5 - thickness
		draw_circle(c, r + thickness * 0.5, Color(0, 0, 0, 0.25))
		draw_arc(c, r, 0.0, TAU, 72, Color(1, 1, 1, 0.08), thickness, true)
		if ratio <= 0.001: return
		var start:= - PI / 2.0
		var end:= start + TAU * ratio
		draw_arc(c, r, start, end, maxi(int(72 * ratio), 4), gold, thickness, true)
		var tip:= c + Vector2(cos(end), sin(end)) * r
		draw_circle(tip, thickness * 0.85, Color("fff1c4"))
		draw_circle(c + Vector2(cos(start), sin(start)) * r, thickness * 0.5, gold)

func _add_filters(column: VBoxContainer) -> void:
	var count:= AchievementsScript.unlocked_count()
	var total:= AchievementsScript.total()
	var flow:= UiKit.flow(column, _px(8), _px(8))
	flow.name = "Filters"
	for spec in [["all", _t("filter_all"), total], ["unlocked", _t("filter_unlocked"), count], ["locked", _t("filter_locked"), total - count]]:
		var button:= Button.new()
		button.name = "Filter_" + str(spec[0])
		button.text = "%s  %d" % [spec[1], spec[2]]
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size = Vector2(0, _px(48))
		button.add_theme_font_size_override("font_size", _px(13))
		var active: bool = _filter == str(spec[0])
		_style_button(button, OsTheme.ACCENT if active else Color(1, 1, 1, 0.06), INK if active else DIM, active)
		button.pressed.connect(_set_filter.bind(str(spec[0])))
		flow.add_child(button)

func _set_filter(filter: String) -> void:
	if _filter == filter: return
	_filter = filter
	_rebuild()
	if _scroll != null: _scroll.set_deferred("scroll_vertical", 0)

func _add_category(column: VBoxContainer, category_id: String, ids: Array) -> void:
	var all_ids:= AchievementsScript.ids_of_category(category_id)
	var done:= 0
	for id in all_ids:
		if AchievementsScript.is_unlocked(str(id)): done += 1
	var complete:= done == all_ids.size()
	var section:= UiKit.column(column, _px(6), true)
	section.name = "Category_" + category_id
	var spacer:= Control.new()
	spacer.custom_minimum_size.y = _px(10)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	section.add_child(spacer)
	var head:= UiKit.row(section, _px(10), true, true)
	var title:= UiKit.plain_label(AchievementsScript.category_name(category_id), _px(17), GOLD_SOFT if complete else INK)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	head.add_child(title)
	if complete: head.add_child(_tag(_t("complete"), GOLD))
	var tally:= UiKit.plain_label("%d / %d" % [done, all_ids.size()], _px(13), GOLD if complete else FAINT)
	head.add_child(tally)
	var bar:= _bar(float(done) / maxf(all_ids.size(), 1), GOLD if complete else Color(GOLD, 0.6), _px(3))
	bar.name = "CategoryBar"
	section.add_child(bar)
	for id in ids:
		var card:= _achievement_card(str(id), category_id)
		column.add_child(card)
		_cascade.append(card)

func _achievement_card(id: String, category_id: String) -> Control:
	var unlocked:= AchievementsScript.is_unlocked(id)
	var hidden:= not unlocked and AchievementsScript.is_secret(id)
	var card:= PanelContainer.new()
	card.name = "Achievement_" + id
	card.set_meta("achievement_id", id)
	card.set_meta("state", "unlocked" if unlocked else ("secret" if hidden else "locked"))
	var style:= _flat(CARD_DONE if unlocked else CARD, _px(12))
	style.set_border_width_all(1)
	style.border_color = STROKE_DONE if unlocked else STROKE
	style.content_margin_left = _px(14)
	style.content_margin_right = _px(14)
	style.content_margin_top = _px(12)
	style.content_margin_bottom = _px(12)
	card.add_theme_stylebox_override("panel", style)

	var row:= UiKit.row(card, _px(14), true, false)
	row.add_child(_medal(category_id, unlocked, hidden))
	var fresh:= unlocked and _fresh_ids.has(id)
	if fresh:
		card.set_meta("fresh", true)
		style.border_color = Color(GOLD, 0.85)
		style.set_border_width_all(maxi(_px(1.5), 1))

	var text:= UiKit.column(row, _px(4), true)
	var name_label:= UiKit.wrapped_label(_t("secret_name") if hidden else AchievementsScript.name_of(id), _px(15), INK if unlocked else DIM)
	name_label.name = "Name"
	if fresh:
		var name_row:= UiKit.row(text, _px(8), true, true)
		name_row.add_child(name_label)
		var badge:= _tag(_t("new"), GOLD, true)
		badge.name = "New"
		name_row.add_child(badge)
		_pulses.append(badge)
	else:
		text.add_child(name_label)
	var description:= UiKit.wrapped_label(_t("secret_desc") if hidden else AchievementsScript.description_of(id), _px(13), DIM if unlocked else FAINT)
	description.name = "Description"
	text.add_child(description)

	if unlocked:
		var stamp:= AchievementsScript.unlocked_at(id)
		if stamp > 0:
			var date:= UiKit.plain_label(_t("unlocked_on").replace("{date}", _format_date(stamp)), _px(11), GOLD)
			date.name = "Date"
			text.add_child(date)
		return card
	if hidden: return card

	var measure: Dictionary = AchievementsScript.get_achievement(id).get("measure", {})
	var meta:= UiKit.row(text, _px(10), true, true)
	var progress:= _progress_of(id)
	if not progress.is_empty():
		var bar:= _bar(clampf(float(progress.value) / maxf(float(progress.target), 1.0), 0.0, 1.0), Color(GOLD, 0.75), _px(6))
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.name = "Progress"
		meta.add_child(bar)
		var value:= UiKit.plain_label(str(progress.text), _px(11), DIM)
		value.name = "ProgressValue"
		meta.add_child(value)
		_progress_rows[id] = {"bar": bar, "value": value}
		var target_value:= bar.value
		_intro.append( func(tween: Tween) -> void:
			bar.value = 0.0
			tween.tween_property(bar, "value", target_value, 0.8).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
	elif str(measure.get("kind", "")) == "novacoin_balance":
		meta.add_child(UiKit.plain_label(_t("needs_novacoin"), _px(11), Color(DISCORD, 1.0).lightened(0.35)))
	var tier:= AchievementsScript.tier_of(id)
	if tier == "incoming" or tier == "supporter":
		if meta.get_child_count() == 0:
			var spacer:= Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			meta.add_child(spacer)
		meta.add_child(_tag(_t("tier_" + tier), OsTheme.ACCENT_TEXT if tier == "incoming" else GOLD))
	if meta.get_child_count() == 0: meta.queue_free()
	return card

class Medal:
	extends Control
	var state:= "locked"
	var gold:= Color("ffc94d")
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r:= minf(size.x, size.y) * 0.5
		var c:= size * 0.5
		match state:
			"unlocked":
				draw_circle(c, r, Color(gold, 0.18))
				draw_arc(c, r - maxf(r * 0.06, 1.0), 0.0, TAU, 48, gold, maxf(r * 0.1, 1.5), true)
				var points:= PackedVector2Array()
				for i in 10:
					var radius:= r * (0.5 if i % 2 == 0 else 0.21)
					var angle:= - PI / 2.0 + i * PI / 5.0
					points.append(c + Vector2(cos(angle), sin(angle)) * radius + Vector2(0, r * 0.03))
				draw_colored_polygon(points, gold)
			"secret":
				draw_circle(c, r, Color(1, 1, 1, 0.04))
				draw_arc(c, r - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.12), maxf(r * 0.05, 1.0), true)
			_:
				var ink:= Color(1, 1, 1, 0.22)
				draw_circle(c, r, Color(1, 1, 1, 0.04))
				draw_arc(c, r - 1.0, 0.0, TAU, 48, Color(1, 1, 1, 0.09), maxf(r * 0.05, 1.0), true)
				var body:= Rect2(c + Vector2( - r * 0.3, - r * 0.05), Vector2(r * 0.6, r * 0.45))
				draw_rect(body, ink)
				draw_arc(c + Vector2(0, - r * 0.05), r * 0.2, PI, TAU, 16, ink, maxf(r * 0.09, 1.5), true)

func _medal(_category_id: String, unlocked: bool, hidden: bool) -> Control:
	var medal:= Medal.new()
	medal.name = "Medal"
	medal.state = "unlocked" if unlocked else ("secret" if hidden else "locked")
	medal.gold = GOLD
	var side:= _px(42)
	medal.custom_minimum_size = Vector2(side, side)
	medal.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if hidden:
		var mark:= UiKit.centered_label("?", _px(18), FAINT)
		mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		medal.add_child(mark)
	return medal

func _tag(text: String, tint: Color, solid: bool = false) -> Control:
	var tag:= PanelContainer.new()
	tag.name = "Tier"
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tag.size_flags_horizontal = Control.SIZE_SHRINK_END
	var style:= _flat(Color(tint, 0.9 if solid else 0.12), _px(8))
	style.set_border_width_all(1)
	style.border_color = Color(tint, 0.4)
	style.content_margin_left = _px(7)
	style.content_margin_right = _px(7)
	style.content_margin_top = _px(1)
	style.content_margin_bottom = _px(1)
	tag.add_theme_stylebox_override("panel", style)
	var label:= UiKit.plain_label(text, _px(11), Color("2a1600") if solid else tint)
	tag.add_child(label)
	return tag

func _progress_of(id: String) -> Dictionary:
	if AchievementsScript.is_unlocked(id) or AchievementsScript.is_secret(id): return {}
	var measure: Dictionary = AchievementsScript.get_achievement(id).get("measure", {})
	var value:= 0.0
	var target:= 0.0
	var kind:= "count"
	match str(measure.get("kind", "")):
		"counter":
			value = AchievementsScript.counter(str(measure.get("counter", "")))
			target = float(measure.get("min", 0))
		"playtime":
			value = AchievementsScript.playtime()
			target = float(measure.get("seconds", 0))
			kind = "time"
		"wallet_balance":
			if measure.has("below"): return {}
			value = WalletState.get_balance(AchievementsScript.DEVICE) + WalletState.get_pots_total(AchievementsScript.DEVICE)
			if bool(measure.get("without_cheat", false)): value -= WalletState.get_cheat_total(AchievementsScript.DEVICE)
			target = float(measure.get("min", 0))
			kind = "money"
		"novacoin_balance":
			var coin:= _coin()
			if coin == null or not _is_linked() or coin.balance < 0: return {}
			value = coin.balance
			target = float(measure.get("min", 0))
		"story_day":
			value = _engine.day if _engine != null else 0
			target = float(measure.get("min", 0))
		"flag_number":
			value = float(_engine.flags.get(str(measure.get("flag", "")), 0)) if _engine != null else 0.0
			target = float(measure.get("min", 0))
		"achievement_count":
			value = AchievementsScript.unlocked_count()
			target = float(measure.get("min", 0)) if str(measure.get("count", "")) != "all" else float(AchievementsScript.total() - 1)
		"gallery_unlocked":
			if _engine == null: return {}
			var collection:= str(measure.get("collection", ""))
			if str(measure.get("count", "")) == "all":
				var ids:= AchievementsScript.gallery_ids(_engine, str(measure.get("scope", "game")), collection)
				var opened:= {}
				for media_id in _engine.unlocked_media: opened[str(media_id)] = true
				for media_id in ids:
					if opened.has(str(media_id)): value += 1
				target = ids.size()
			else:
				for media_id in _engine.unlocked_media:
					var record: Dictionary = _engine.repository.media.get(str(media_id), {}) if _engine.repository != null else {}
					if record.is_empty() or bool(record.get("playtest", false)): continue
					if not collection.is_empty() and str(record.get("collection", "")) != collection: continue
					value += 1
				target = float(measure.get("min", 0))
		"apps_opened", "browser_sites":
			var wanted: Array = measure.get("ids", [])
			if wanted.size() < 2: return {}
			var seen: Array = AchievementsScript.seen_apps() if str(measure.kind) == "apps_opened" else AchievementsScript.seen_sites()
			for item in wanted:
				if seen.has(str(item)): value += 1
			target = wanted.size()
		_:
			return {}

	if target < 2.0: return {}
	value = clampf(value, 0.0, target)
	return {"value": value, "target": target, "text": _format_progress(value, target, kind)}

func _format_progress(value: float, target: float, kind: String) -> String:
	match kind:
		"time": return "%s / %s" % [_format_duration(value), _format_duration(target)]
		"money": return "%s / %s" % [_format_money(value), _format_money(target)]
	return "%s / %s" % [NovaCoinScript.format_amount(int(floor(value))), NovaCoinScript.format_amount(int(round(target)))]

func _format_duration(seconds: float) -> String:
	var minutes:= int(floor(seconds / 60.0))
	var hours:= minutes / 60
	if hours <= 0: return "%d min" % minutes
	if minutes % 60 == 0 or hours >= 10: return "%d h" % hours
	return "%d h %02d" % [hours, minutes % 60]

func _format_money(amount: float) -> String:
	return _trim_zero_decimals(WalletState.format_amount(floor(amount)))

func _trim_zero_decimals(text: String) -> String:
	for suffix in [",00", ".00"]:
		if text.ends_with(suffix): return text.substr(0, text.length() - suffix.length())
	return text

func _format_date(unix: int) -> String:
	var bias:= int(Time.get_time_zone_from_system().get("bias", 0)) * 60
	var date:= Time.get_date_dict_from_unix_time(unix + bias)
	if UiPreferencesScript.get_language_id() == "en":
		return "%s %d, %d" % [MONTHS_EN[clampi(int(date.month) - 1, 0, 11)], int(date.day), int(date.year)]
	return "%02d/%02d/%d" % [int(date.day), int(date.month), int(date.year)]

func _coin() -> NovaCoin:
	if Engine.has_meta("ec_novacoin"):
		var coin: Variant = Engine.get_meta("ec_novacoin")
		if coin is NovaCoin and is_instance_valid(coin): return coin
	return null

func _sync_service() -> Node:
	if Engine.has_meta("ec_achievement_sync"):
		var sync: Variant = Engine.get_meta("ec_achievement_sync")
		if sync is Node and is_instance_valid(sync): return sync
	return null

func _is_linked() -> bool:
	return NovaCoinScript.server_available() and not NovaCoinScript.stored_token().is_empty()

func _t(key: String) -> String:
	return TextCatalogScript.ui_text("achievements." + key, str(TEXTS.get(key, key)))

func _px(value: float) -> int:
	return int(round(value * _scale))

func _flat(fill: Color, radius: int = 0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	style.anti_aliasing = true
	return style

func _bar(ratio: float, tint: Color, height: int) -> ProgressBar:
	var bar:= ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = clampf(ratio, 0.0, 1.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", _flat(TRACK, int(height / 2.0)))
	bar.add_theme_stylebox_override("fill", _flat(tint, int(height / 2.0)))
	return bar

func _style_button(button: Button, fill: Color, ink: Color, strong: bool = true) -> void:
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var tone:= fill
		if state == "hover": tone = fill.lightened(0.12) if strong else Color(1, 1, 1, 0.1)
		elif state == "pressed": tone = fill.darkened(0.15)
		var style:= _flat(tone, _px(10))
		style.content_margin_left = _px(14)
		style.content_margin_right = _px(14)
		style.content_margin_top = _px(4)
		style.content_margin_bottom = _px(4)
		if state == "focus":
			style = _flat(Color(0, 0, 0, 0), _px(10))
			style.set_border_width_all(maxi(_px(1.5), 1))
			style.border_color = ink
		button.add_theme_stylebox_override(state, style)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, ink)
