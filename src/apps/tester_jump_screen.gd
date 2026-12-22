class_name TesterJumpScreen
extends PanelContainer



























const TesterJumpScript = preload("res://src/services/tester_jump.gd")
const QuestsScreenScript = preload("res://src/apps/quests_screen.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")

const BG: = Color("12141c")
const CARD: = Color("1b1e2a")
const ROW: = Color("232735")
const INK: = Color("f4f0f7")
const MUTED: = Color("a9adc4")
const FAINT: = Color("6f7390")
const ACCENT: = Color("7de2b0")


const AUDIENCE_TINTS: = {
	"public": Color("8b93ad"), 
	"incoming": Color("6aa9ff"), 
	"supporter": Color("ff5f9e"), 
	"playtest": Color("7de2b0"), 
}
const OK: = Color("7de2b0")
const WARN: = Color("ff8f6b")





const DESIGN_HEIGHT: = 900.0
const PHONE_UI_SCALE: = 1.9

var engine: StoryEngine
var phone_layout: = false



var license_scope_override: = ""
var open_url: Callable = Callable()
var _built: = false
var _notice: = ""
var _notice_ok: = true
var _scale_step: = 0


var _confirm_key: = ""

func setup(value: StoryEngine = null) -> void :
	if value != null:
		engine = value
	if not _built:
		_build()
	else:
		_render()

func refresh(_animate: = false) -> void :
	if not _built:
		_build()
	else:
		_render()

func set_compact_layout(compact: bool) -> void :
	if phone_layout == compact:
		return
	phone_layout = compact
	if _built:
		_render()

func get_max_logical_width() -> float:
	return 3600.0

func _ui() -> float:
	var by_height: = clampf(size.y / DESIGN_HEIGHT, 1.0, 2.1) if size.y > 0.0 else 1.0
	return maxf(by_height, PHONE_UI_SCALE) if phone_layout else by_height



func _on_resized() -> void :
	var step: = roundi(_ui() * 10.0)
	if _built and step != _scale_step:
		_scale_step = step
		call_deferred("_render")

func _ready() -> void :
	if engine == null:
		engine = Engine.get_meta("ec_story_engine", null) as StoryEngine
	if not _built:
		_build()

func _build() -> void :
	_built = true
	add_theme_stylebox_override("panel", UiKit.card_style(BG, 0))
	clip_contents = true
	if not resized.is_connected(_on_resized):
		resized.connect(_on_resized)
	_render()


func _scope() -> String:
	return license_scope_override if not license_scope_override.is_empty() else TesterJumpScript.player_scope()



func _render() -> void :
	_scale_step = roundi(_ui() * 10.0)
	UiKit.clear(self)
	var scroll: = UiKit.scroll(self)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var margin: = UiKit.pad(scroll, _px(26), _px(26), _px(26), _px(32))
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column: = UiKit.column(margin, _px(18))


	var head: = UiKit.row(column, _px(12))
	var bar: = ColorRect.new()
	bar.color = ACCENT
	bar.custom_minimum_size = Vector2(_px(5), _px(34))
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(bar)
	var titles: = UiKit.column(head, _px(2), true)
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_child(UiKit.plain_label(_t("playtest.title", "Quest selector"), _px(30), INK))
	var pitch: = UiKit.wrapped_label(_t("playtest.pitch", "Every appointment in the story, tier by tier — the ones you have and the ones waiting for you. Click the one you want to play: everything before it is played for you (flags, photos and conversations) and the one you pick is left to play."), 
		_px(15), MUTED)
	column.add_child(pitch)
	var back: = UiKit.wrapped_label(_t("playtest.rewind", "An appointment already behind you takes you back: the one you were on will never have happened. The other girls keep their progress, except those with an appointment that needs the one you undo: they move back too, and the screen warns you first."), 
		_px(14), FAINT)
	column.add_child(back)



	var scope: = _scope()
	var listed: Array = []
	var with_playtest: = scope == "playtest"
	var with_locked: = false
	var with_pending: = false
	var with_route: = false
	var muets: = 0
	if engine != null and engine.repository != null:
		for raw in QuestsScreenScript.CHARS:
			var char_data: Dictionary = raw
			var quest_id: = str(char_data.get("quest", ""))
			var rows: = TesterJumpScript.catalogue_of(engine, quest_id)
			if rows.is_empty():
				continue
			for row in rows:
				var audience: = str((row as Dictionary).get("audience", ""))
				if audience == "playtest":
					with_playtest = true


				if bool((row as Dictionary).get("mounted", false)) and audience.is_empty():
					muets += 1
				match TesterJumpScript.access_of(row, scope):
					"locked": with_locked = true
					"pending": with_pending = true
					"route": with_route = true
			listed.append([char_data, quest_id, rows])
	column.add_child(_legend(with_playtest, with_locked, with_pending, with_route))




	if muets > 0:
		column.add_child(UiKit.wrapped_label(_t("playtest.aud_stale", "%d appointments don't say who has access yet: their pack is older than these labels. Restart the game once the new content is downloaded.") % muets, 
			_px(13), WARN))

	if not _notice.is_empty():
		column.add_child(_banner(_notice, _notice_ok))

	if engine == null or engine.repository == null:
		column.add_child(UiKit.wrapped_label(_t("playtest.no_story", "The story isn't loaded."), _px(15), WARN))
		return

	for entry in listed:
		column.add_child(_character_card(entry[0], str(entry[1]), entry[2], scope))
	if listed.is_empty():
		column.add_child(UiKit.wrapped_label(_t("playtest.no_quests", "No quests in this build: the pack isn't mounted."), _px(15), WARN))






func _legend(with_playtest: bool, with_locked: bool, with_pending: bool, with_route: bool = false) -> Control:
	var box: = UiKit.column(null, _px(6))
	box.name = "Legend"
	var row: = UiKit.flow(box, _px(8), _px(6))
	var lead: = UiKit.plain_label(_t("playtest.legend_from", "Open from:"), _px(12), FAINT)
	lead.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(lead)
	for audience in ["public", "incoming", "supporter"]:
		row.add_child(_audience_pill(str(audience), true))
	if with_playtest:
		row.add_child(_audience_pill("playtest", true))
	if with_locked:
		box.add_child(_glyph_line("lock", AUDIENCE_TINTS["incoming"], 
			_t("playtest.legend_lock", "Padlock: not yours yet.")))
	if with_pending:
		box.add_child(_glyph_line("download", ACCENT, 
			_t("playtest.legend_pending", "Arrow: included in your tier — install it from Premium Content, then restart the game.")))
	if with_route:
		box.add_child(_glyph_line("branch", FAINT, 
			_t("playtest.legend_route", "Greyed out: an appointment on the other route — your game took a different path in the prologue. Click one to switch routes (the beginning replays).")))
	return box

func _glyph_line(kind: String, tint: Color, text: String) -> Control:
	var row: = UiKit.row(null, _px(8), true)
	row.add_child(_glyph(kind, tint, _px(14)))
	var label: = UiKit.wrapped_label(text, _px(13), FAINT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row


func _glyph(kind: String, tint: Color, side: int) -> Control:
	var glyph: = ChatGlyphScript.new()
	glyph.kind = kind
	glyph.color = tint
	glyph.custom_minimum_size = Vector2(side, side)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return glyph


func _audience_pill(audience: String, legend: bool = false) -> Control:
	var tint: Color = AUDIENCE_TINTS.get(audience, FAINT)
	var pill: = PanelContainer.new()
	pill.name = "Audience_" + audience
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var face: = UiKit.card_style(Color(tint, 0.16), _px(9))
	face.set_border_width_all(maxi(_px(1), 1))
	face.border_color = Color(tint, 0.75)
	face.content_margin_left = _px(9)
	face.content_margin_right = _px(9)
	face.content_margin_top = _px(3)
	face.content_margin_bottom = _px(3)
	pill.add_theme_stylebox_override("panel", face)
	var label: = UiKit.plain_label(_audience_label(audience), _px(12 if legend else 11), tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(label)
	return pill

func _audience_label(audience: String) -> String:
	match audience:
		"public": return _t("playtest.aud_public", "Public")
		"incoming": return _t("playtest.aud_incoming", "Tier 2")
		"supporter": return _t("playtest.aud_supporter", "Tier 3")
		_: return _t("playtest.aud_playtest", "Testers")

func _tint_of(audience: String) -> Color:
	return AUDIENCE_TINTS.get(audience, FAINT)

func _character_card(char_data: Dictionary, quest_id: String, rows: Array, scope: String) -> Control:
	var tint: Color = char_data.get("tint", ACCENT)
	var card: = PanelContainer.new()
	card.name = "Card_" + quest_id
	var face: = UiKit.card_style(CARD, _px(18))
	face.set_border_width_all(1)
	face.border_color = Color(tint, 0.35)
	card.add_theme_stylebox_override("panel", face)
	var inner: = UiKit.pad_all(card, _px(16))
	var column: = UiKit.column(inner, _px(10))




	var position: = TesterJumpScript.position(engine, quest_id)
	var done: = TesterJumpScript.played_count(engine, quest_id)
	var total: = 0
	var locked: = 0
	var pending: = 0
	var lock_tint: = AUDIENCE_TINTS["incoming"] as Color
	for row in rows:
		var access: = TesterJumpScript.access_of(row, scope)
		if access != "route": total += 1
		match access:
			"locked":
				if locked == 0: lock_tint = _tint_of(str((row as Dictionary).get("audience", "")))
				locked += 1
			"pending": pending += 1
	var head: = UiKit.row(column, _px(10))

	var dot: = ColorRect.new()
	dot.color = tint
	dot.custom_minimum_size = Vector2(_px(12), _px(12))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(dot)
	head.add_child(UiKit.plain_label(str(char_data.get("name", quest_id)), _px(22), tint))
	if locked > 0:
		head.add_child(_count_chip("lock", lock_tint, _t("playtest.locked_count", "%d to unlock") % locked))
	if pending > 0:
		head.add_child(_count_chip("download", ACCENT, _t("playtest.pending_count", "%d to install") % pending))
	var counter: = UiKit.plain_label(_t("playtest.progress", "%d / %d") % [done, total], _px(15), MUTED)
	counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(counter)


	var track: = PanelContainer.new()
	track.custom_minimum_size = Vector2(0.0, _px(6))
	track.add_theme_stylebox_override("panel", UiKit.card_style(Color(1.0, 1.0, 1.0, 0.08), _px(3)))
	var fill: = ColorRect.new()
	fill.color = tint
	fill.size_flags_horizontal = Control.SIZE_FILL
	fill.size_flags_stretch_ratio = float(done)
	var rest: = Control.new()
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rest.size_flags_stretch_ratio = float(maxi(total - done, 0))
	var gauge: = HBoxContainer.new()
	gauge.add_theme_constant_override("separation", 0)
	if done > 0:
		fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gauge.add_child(fill)
	if total - done > 0:
		gauge.add_child(rest)
	track.add_child(gauge)
	column.add_child(track)

	for index in rows.size():
		var row: Dictionary = rows[index]
		var line: = UiKit.row(column, _px(8))
		var button: Control
		match TesterJumpScript.access_of(row, scope):
			"open": button = _step_row(quest_id, row, index, position, tint)
			"pending": button = _closed_row(quest_id, row, index, "download", ACCENT, true)
			"route": button = _route_row(quest_id, row, index, tint)
			_: button = _closed_row(quest_id, row, index, "lock", _tint_of(str(row.get("audience", ""))), false)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(button)


		var audience: = str(row.get("audience", ""))
		if not audience.is_empty():
			var pills: = UiKit.flow(null, _px(4), _px(4))
			pills.name = "Audiences_%d" % index
			pills.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			pills.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			pills.add_child(_audience_pill(audience))
			line.add_child(pills)
	return card


func _count_chip(kind: String, tint: Color, text: String) -> Control:
	var row: = UiKit.row(null, _px(5), false, true)
	row.add_child(_glyph(kind, tint, _px(13)))
	var label: = UiKit.plain_label(text, _px(13), tint)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	return row






func _step_row(quest_id: String, row: Dictionary, index: int, done: int, tint: Color) -> Control:
	var step: Dictionary = row.get("step", {})
	var at: = int(row.get("index", index))
	var played: = at < done
	var here: = at == done
	var button: = Button.new()
	button.name = "Step_%d" % index
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = _px(48)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", _px(16))


	var mark: = "✓" if played else ("▸" if here else "·")
	button.text = "%s  %d. %s" % [mark, index + 1, _titled(quest_id, step)]
	var ink: = MUTED if played else INK
	button.add_theme_color_override("font_color", tint if here else ink)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal: = UiKit.card_style(ROW if not here else Color(tint, 0.14), _px(12))
	normal.content_margin_left = _px(14)
	normal.content_margin_right = _px(14)
	if here:
		normal.set_border_width_all(maxi(_px(1), 1))
		normal.border_color = tint
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("disabled", normal)
	button.add_theme_color_override("font_disabled_color", tint if here else MUTED)
	var hover: = UiKit.card_style(Color(tint.r, tint.g, tint.b, 0.22), _px(12))
	hover.content_margin_left = _px(14)
	hover.content_margin_right = _px(14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)


	button.disabled = here
	if not here:
		button.pressed.connect(_jump.bind(quest_id, at))
	return button





func _closed_row(quest_id: String, row: Dictionary, index: int, kind: String, tint: Color, pending: bool) -> Control:
	var button: = Button.new()
	button.name = ("Pending_%d" if pending else "Locked_%d") % index
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = _px(48)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", _px(16))
	button.text = "%d. %s" % [index + 1, _titled(quest_id, row.get("step", {}))]
	button.add_theme_color_override("font_color", MUTED if pending else FAINT)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal: = UiKit.card_style(Color(ROW, 0.6), _px(12))
	normal.content_margin_left = _px(14 + 16 + 10)
	normal.content_margin_right = _px(14)
	normal.set_border_width_all(maxi(_px(1), 1))
	normal.border_color = Color(tint, 0.45 if pending else 0.3)
	button.add_theme_stylebox_override("normal", normal)
	var hover: = UiKit.card_style(Color(tint, 0.18), _px(12))
	hover.content_margin_left = normal.content_margin_left
	hover.content_margin_right = _px(14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)

	var glyph: = ChatGlyphScript.new()
	glyph.kind = kind
	glyph.color = tint
	glyph.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	glyph.offset_left = _px(14)
	glyph.offset_right = _px(30)
	glyph.offset_top = - _px(8)
	glyph.offset_bottom = _px(8)
	button.add_child(glyph)
	if pending:
		button.pressed.connect(_install.bind(row))
	else:
		button.pressed.connect(_want.bind(row))
	return button







func _route_row(quest_id: String, row: Dictionary, index: int, tint: Color) -> Control:
	var step: Dictionary = row.get("step", {})
	var mounted: = bool(row.get("mounted", false))
	var button: = Button.new()
	button.name = "Route_%d" % index
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = _px(48)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.add_theme_font_size_override("font_size", _px(16))
	button.text = "%d. %s  —  %s" % [index + 1, _titled(quest_id, step), _t("playtest.other_route", "other route")]
	button.add_theme_color_override("font_color", Color(FAINT, 0.8))
	button.add_theme_color_override("font_hover_color", MUTED)
	button.add_theme_color_override("font_pressed_color", MUTED)
	var normal: = UiKit.card_style(Color(ROW, 0.35), _px(12))
	normal.content_margin_left = _px(14 + 16 + 10)
	normal.content_margin_right = _px(14)
	button.add_theme_stylebox_override("normal", normal)
	var hover: = UiKit.card_style(Color(tint, 0.1), _px(12))
	hover.content_margin_left = normal.content_margin_left
	hover.content_margin_right = _px(14)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var glyph: = ChatGlyphScript.new()
	glyph.kind = "branch"
	glyph.color = Color(FAINT, 0.7)
	glyph.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	glyph.offset_left = _px(14)
	glyph.offset_right = _px(30)
	glyph.offset_top = - _px(8)
	glyph.offset_bottom = _px(8)
	button.add_child(glyph)
	if mounted:
		button.pressed.connect(_jump.bind(quest_id, int(row.get("index", index))))
	else:
		var scope: = _scope()
		var audience: = str(row.get("audience", ""))
		if TesterJumpScript.scope_rank(scope) >= TesterJumpScript.scope_rank(audience):
			button.pressed.connect(_install.bind(row))
		else:
			button.pressed.connect(_want.bind(row))
	return button

func _banner(text: String, good: bool) -> Control:
	var panel: = PanelContainer.new()
	var tint: = OK if good else WARN
	panel.add_theme_stylebox_override("panel", UiKit.card_style(Color(tint.r, tint.g, tint.b, 0.16), _px(12)))
	var inner: = UiKit.pad_all(panel, _px(12))
	inner.add_child(UiKit.wrapped_label(text, _px(15), tint))
	return panel






func _want(row: Dictionary) -> void :
	var title: = TesterJumpScript.step_title(row.get("step", {}))
	_notice = _t("playtest.locked_notice", "“%s” isn't available in this version.") % title
	_notice_ok = false
	_render()



func _install(row: Dictionary) -> void :
	var title: = TesterJumpScript.step_title(row.get("step", {}))
	_notice = _t("playtest.pending_notice", "“%s” is included in your tier but not installed yet: open Premium Content to download the new content, then restart the game.") % title
	_notice_ok = true
	_render()

func _open_url(url: String) -> void :
	if open_url.is_valid():
		open_url.call(url)
	else:
		OS.shell_open(url)






func _jump(quest_id: String, index: int) -> void :
	var runner: Variant = Engine.get_meta("ec_tester_jump") if Engine.has_meta("ec_tester_jump") else null
	if not (runner is Callable):
		_notice = _t("playtest.no_shell", "The jump isn't available here.")
		_notice_ok = false
		_render()
		return
	var steps: = TesterJumpScript.steps_of(engine, quest_id)
	var title: = TesterJumpScript.step_title(steps[index]) if index < steps.size() else ""


	var key: = "%s:%d" % [quest_id, index]
	var pulled: = TesterJumpScript.pulled_back_by(engine, quest_id, index)
	if not pulled.is_empty() and _confirm_key != key:
		_confirm_key = key
		var first: Dictionary = pulled[pulled.keys()[0]]
		_notice = _t("playtest.pulled_warn", "Going back before “%s” also moves %s back, because those appointments need “%s”. Click once more to confirm.") % [
				title, _pulled_list(pulled), _step_title_of(str(first.get("needs_quest", "")), str(first.get("needs", "")))]
		_notice_ok = false
		_render()
		return
	_confirm_key = ""



	var report: Variant = await (runner as Callable).call(quest_id, index)
	var ok: = report is Dictionary and bool((report as Dictionary).get("ok", false))
	if report is Dictionary and bool(report.get("cancelled", false)):
		_notice = _t("playtest.prior_cancelled", "Jump cancelled. Your progress has been kept.")
		_notice_ok = true
	elif report is Dictionary and bool(report.get("too_long", false)):
		_notice = _t("playtest.too_long", "The jump was taking too long, so we stopped it. Your game hasn't changed.")
		_notice_ok = false
	elif ok:
		_notice = _t("playtest.landed", "Here you are, right before “%s”. Open Quests to set it going.") % title
		var moved: Dictionary = (report as Dictionary).get("pulled_back", {})
		if not moved.is_empty():
			_notice += " " + _t("playtest.pulled_done", "Also moved back: %s.") % _pulled_list(moved)
		_notice_ok = true
	else:
		_notice = _t("playtest.failed", "The jump to “%s” could not be made — see the game journal.") % title
		_notice_ok = false
	_render()


func _pulled_list(pulled: Dictionary) -> String:
	var items: Array = []
	for quest_id in pulled:
		var entry: Dictionary = pulled[quest_id]
		items.append(_t("playtest.pulled_item", "%s (before “%s”)") % [_girl_name(str(quest_id)), _step_title_of(str(quest_id), str(entry.get("step", "")))])
	if items.size() <= 1:
		return "" if items.is_empty() else str(items[0])
	return ", ".join(items.slice(0, items.size() - 1)) + " %s " % _t("playtest.and", "and") + str(items[-1])

func _girl_name(quest_id: String) -> String:
	for raw in QuestsScreenScript.CHARS:
		if str((raw as Dictionary).get("quest", "")) == quest_id: return str((raw as Dictionary).get("name", quest_id))
	return quest_id.capitalize()

func _step_title_of(quest_id: String, step_id: String) -> String:
	for step in TesterJumpScript.steps_of(engine, quest_id):
		if str((step as Dictionary).get("id", "")) == step_id: return TesterJumpScript.step_title(step)
	return step_id



func _titled(quest_id: String, step: Dictionary) -> String:
	var steps: Array = []
	for row in TesterJumpScript.catalogue_of(engine, quest_id): steps.append((row as Dictionary).get("step", {}))
	return TesterJumpScript.step_title_with_route(steps, step)

func _t(key: String, fallback: String) -> String:
	return TextCatalogScript.ui_text(key, fallback)

func _px(value: int) -> int:
	return int(round(value * _ui()))
