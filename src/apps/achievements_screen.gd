class_name AchievementsScreen
extends PanelContainer

const AchievementsScript = preload("res://src/services/achievements.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")
const AchievementsWidgets = preload("res://src/apps/achievements_screen_parts/achievements_widgets.gd")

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

func _add_hero(column: VBoxContainer) -> void: AchievementsWidgets.add_hero(self, column)

func _add_filters(column: VBoxContainer) -> void: AchievementsWidgets.add_filters(self, column)

func _set_filter(filter: String) -> void:
	if _filter == filter: return
	_filter = filter
	_rebuild()
	if _scroll != null: _scroll.set_deferred("scroll_vertical", 0)

func _add_category(column: VBoxContainer, category_id: String, ids: Array) -> void: AchievementsWidgets.add_category(self, column, category_id, ids)

func _achievement_card(id: String, category_id: String) -> Control: return AchievementsWidgets.achievement_card(self, id, category_id)

func _medal(_category_id: String, unlocked: bool, hidden: bool) -> Control: return AchievementsWidgets.medal(self, _category_id, unlocked, hidden)

func _tag(text: String, tint: Color, solid: bool = false) -> Control: return AchievementsWidgets.tag(self, text, tint, solid)

func _progress_of(id: String) -> Dictionary: return AchievementsWidgets.progress_of(self, id)

func _format_progress(value: float, target: float, kind: String) -> String: return AchievementsWidgets.format_progress(self, value, target, kind)

func _format_duration(seconds: float) -> String: return AchievementsWidgets.format_duration(self, seconds)

func _format_money(amount: float) -> String: return AchievementsWidgets.format_money(self, amount)

func _trim_zero_decimals(text: String) -> String: return AchievementsWidgets.trim_zero_decimals(self, text)

func _format_date(unix: int) -> String: return AchievementsWidgets.format_date(self, unix)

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

func _flat(fill: Color, radius: int = 0) -> StyleBoxFlat: return AchievementsWidgets.flat(self, fill, radius)

func _bar(ratio: float, tint: Color, height: int) -> ProgressBar: return AchievementsWidgets.bar(self, ratio, tint, height)

func _style_button(button: Button, fill: Color, ink: Color, strong: bool = true) -> void: AchievementsWidgets.style_button(self, button, fill, ink, strong)
