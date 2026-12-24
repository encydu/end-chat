class_name LivestreamScreen
extends Control

signal close_requested

const Store = preload("res://src/domain/livestream_state.gd")
const Session = preload("res://src/domain/livestream_session.gd")
const Wallet = preload("res://src/domain/wallet_state.gd")
const ViewScript = preload("res://src/apps/livestream_view.gd")
const Context = preload("res://src/services/story_context.gd")
const Preferences = preload("res://src/services/ui_preferences.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const JournalScript = preload("res://src/services/game_journal.gd")

const PACK_ROOT:= "res://content/live"
const DEV_ROOT:= "res://tools/playtest/livestream"
const WATCHED_FLAG:= "livestream_watched"

const HEART_FLAG:= "livestream_heart"
const HEART_AT:= 60

const LIVE2_OPEN_FLAG:= "livestream2_open"
const LIVE_FILES:= ["livestream.json", "livestream_2.json"]

const REACTION_SECONDS:= 6.0
const QUEUE_MAX:= 3
const FIRST_REQUEST_AT:= 50.0
const REQUEST_EVERY:= 40.0

const MOMENTS:= {"intro": Vector2(2, 29), "buzz": Vector2(31, 60), "cosplay": Vector2(55, 95), "fin": Vector2(325, 359)}
const MOMENT_GAP:= 6.0

var _engine: StoryEngine
var _content: Dictionary = {}
var _definition: Dictionary = {}
var _root:= ""
var _view
var _textures: Dictionary = {}
var _reaction_until:= -1.0
var _reaction: Dictionary = {}
var _queue: Array = []
var _line_shown:= ""
var _donation_cycle: Dictionary = {}
var _suppress_donation:= 0
var _next_moment:= 0.0
var _moment_bags: Dictionary = {}
var _mc_buttons: Array[Button] = []
var _built:= false
var _generation:= -1
var _missing: Label
var _file:= ""
var _watched_flag:= WATCHED_FLAG
var _heart_flag:= HEART_FLAG
var _heart_at:= HEART_AT
var _moments: Dictionary = MOMENTS

var _heart_said:= false

func setup(engine: StoryEngine = null) -> void:
	_engine = engine
	if _built and _wanted_file() != _file: _rebuild()
	if not _built: _build()
	else: _restart_if_rewound()

var _zoom:= 1.0
func set_compact_layout(compact: bool) -> void:
	_zoom = 2.0 if compact else 1.0
	_fit()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED: _fit()

func _fit() -> void:
	for child in get_children():
		if child is Control:
			(child as Control).position = Vector2.ZERO
			(child as Control).scale = Vector2(_zoom, _zoom)
			(child as Control).size = size / _zoom

func refresh() -> void:
	if _built and _wanted_file() != _file: _rebuild()
	if not _built: _build()
	_restart_if_rewound()
	if _view != null: _view.show()

func _restart_if_rewound() -> void:
	if _view == null or _engine == null or _view.session() == null: return
	if not bool(_view.session().state.ended) or bool(_engine.flags.get(_watched_flag, false)): return
	Store.discard(str(_definition.get("id", "")))
	_view.setup(_definition)
	_reset_controller()

func _reset_controller() -> void:
	_generation = Store.generation
	_queue.clear()
	_reaction = {}
	_reaction_until = -1.0
	_line_shown = ""
	_donation_cycle = {}
	_suppress_donation = 0
	_next_moment = 0.0
	_moment_bags = {}
	_heart_said = false
	_show_line(_current_line())

func _ready() -> void:
	if not _built: _build()

func has_content() -> bool:
	return not _content.is_empty()

func view():
	return _view

func current_sprite() -> String:
	return str(_current_line().get("sprite", ""))

func _wanted_file() -> String:
	if _engine != null and bool(_engine.flags.get(LIVE2_OPEN_FLAG, false)): return LIVE_FILES[1]
	return LIVE_FILES[0]

func _rebuild() -> void:
	for child in get_children(): child.queue_free()
	_built = false
	_view = null
	_missing = null
	_textures.clear()
	_mc_buttons.clear()
	_content = {}
	_definition = {}
	_queue.clear()
	_reaction = {}
	_reaction_until = -1.0
	_line_shown = ""
	_donation_cycle = {}
	_suppress_donation = 0
	_next_moment = 0.0
	_moment_bags = {}
	_heart_said = false

func _build() -> void:
	_built = true
	clip_contents = true
	_content = _load_content()

	JournalScript.write("live", "load %s" % _file, {"found": not _content.is_empty(), "root": _root,
		"2e live ouvert": _engine != null and bool(_engine.flags.get(LIVE2_OPEN_FLAG, false))})
	if _content.is_empty():
		# The notice wraps, so it must live inside a container: a Label parented to this
		# plain Control keeps the minimum height it measured at width 0 (one character
		# per line), so the whole notice got clipped by clip_contents. A container
		# re-fits the label to the real width, and the label only takes its text height.
		var holder:= MarginContainer.new()
		holder.name = "LiveMissing"
		for side in ["left", "top", "right", "bottom"]:
			holder.add_theme_constant_override("margin_" + side, 24)
		add_child(holder)
		var column:= VBoxContainer.new()
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_vertical = Control.SIZE_EXPAND_FILL
		holder.add_child(column)
		_missing = Label.new()
		_missing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_missing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_missing.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_missing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_missing.text = _ui("livestream.missing", "This stream is for testers only. Launch the game with your tester key to download the content.")
		column.add_child(_missing)
		# The wrapped label first measures at width 0 (one character per line); once the
		# container gives it the real width its minimum height shrinks, so refit the holder
		# at that moment or it keeps the stale height.
		holder.minimum_size_changed.connect(func() -> void: _fit())
		_fit()
		return
	_definition = _engine_definition(_content)
	_watched_flag = str(_content.get("watched_flag", WATCHED_FLAG))
	_heart_flag = str(_content.get("heart_flag", HEART_FLAG))
	_heart_at = int(_content.get("heart_at", HEART_AT))
	_moments = MOMENTS
	if _content.get("moments") is Dictionary:
		_moments = {}
		for phase in _content.moments:
			var w: Array = _content.moments[phase]
			_moments[phase] = Vector2(float(w[0]), float(w[1]))
	_view = ViewScript.new()
	_view.name = "LiveView"
	_view.viewer_alerts = false
	add_child(_view)
	_view.set_screen_light(bool(_content.get("screen_light", false)))
	_view.closed.connect( func() -> void:
		_view.show()
		close_requested.emit())
	_view.event_occurred.connect(_on_event)
	_view.add_controls(_build_requests_bar())
	_fit()
	if not _view.setup(_definition):

		Store.discard(str(_definition.get("id", "")))
		if not _view.setup(_definition): return
	_generation = Store.generation
	_restart_if_rewound()
	_show_line(_current_line())

func _build_requests_bar() -> Control:
	var box:= VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var title:= Label.new()
	title.text = "⭐ " + _ui("livestream.requests", "Special request (with a donation)")
	title.add_theme_font_size_override("font_size", 13)
	title.add_theme_color_override("font_color", Color("f5c542"))
	box.add_child(title)
	var flow:= HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	box.add_child(flow)
	for i in (_content.get("mc_requests", []) as Array).size():
		var request: Dictionary = _content.mc_requests[i]
		var button:= Button.new()
		button.name = "McRequest_%s" % str(request.get("action", i))
		button.text = "%s — %d €" % [_text(request.get("label", {})), int(request.get("amount", 0))]
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size.y = 44
		_view._style_button(button, Color("2a2233"), Color("f5c542"))
		button.pressed.connect(_ask.bind(i))
		flow.add_child(button)
		_mc_buttons.append(button)
	return box

func _process(_delta: float) -> void:

	if _built and is_visible_in_tree() and _wanted_file() != _file:
		_rebuild()
		_build()
		return
	if _view == null or not is_visible_in_tree(): return
	if _generation != Store.generation:

		_view.setup(_definition)
		_reset_controller()
		_restart_if_rewound()
	var session = _view.session()
	if session == null: return
	var state: Dictionary = session.state
	var now:= float(state.elapsed)
	if bool(state.ended):
		_mark_watched()
	for i in _mc_buttons.size():
		var amount:= int(_content.mc_requests[i].get("amount", 0))
		_mc_buttons[i].disabled = not session.donation_reason(amount).is_empty()
	if bool(state.ended): return
	if not _heart_said and _content.has("heart_reaction") and int(state.confidence) >= _heart_at:
		_heart_said = true
		_react(_content.heart_reaction)
	if now >= _reaction_until:
		if not _queue.is_empty():
			var next: Array = _queue.pop_front()
			_say(next[0], next[1], now)
		else:
			var line:= _current_line()
			var key:= str(line.get("at", ""))

			if key != _line_shown:
				_line_shown = key
				_show_line(line)
				_reaction_until = now + REACTION_SECONDS
	_maybe_viewer_request(session, now)
	_maybe_moment_chat(now)

func _current_line() -> Dictionary:
	var now:= 0.0
	if _view != null and _view.session() != null: now = float(_view.session().state.elapsed)
	var line: Dictionary = {}
	for raw in _content.get("script", []):
		if float((raw as Dictionary).get("at", 0)) <= now: line = raw
	return line

func _show_line(line: Dictionary) -> void:
	if line.is_empty() or _view == null: return
	_view.set_visuals(_texture("room"), _texture(str(line.get("sprite", ""))))
	_view.set_dialogue(_fill(_text(line.get("text", {}))))

func _react(reaction: Dictionary, vars: Dictionary = {}, optional: bool = false) -> void:
	if reaction.is_empty() or _view == null or _view.session() == null: return
	var now:= float(_view.session().state.elapsed)
	if now < _reaction_until or not _queue.is_empty():
		if optional or _queue.size() >= QUEUE_MAX: return
		_queue.append([reaction, vars])
		return
	_say(reaction, vars, now)

func _say(reaction: Dictionary, vars: Dictionary, now: float) -> void:
	_reaction = reaction
	_reaction_until = now + REACTION_SECONDS
	_view.set_visuals(_texture("room"), _texture(str(reaction.get("sprite", ""))))
	_view.set_dialogue(_fill(_text(reaction.get("text", {})), vars))

func _on_event(event: Dictionary) -> void:
	match str(event.get("kind", "")):
		"choice":
			var option: Dictionary = _content.rounds[int(event.round)].options[int(event.option)]
			_react(option.get("reaction", {}))
		"donation":
			if _suppress_donation > 0:
				_suppress_donation -= 1
				return
			_moment_line("don")
			if not bool(_donation_cycle.get("first_done", false)):
				_donation_cycle["first_done"] = true
				_react(_content.get("first_donation", {}))
				return
			var key:= str(int(event.amount))
			var list: Array = (_content.get("donations", {}) as Dictionary).get(key, [])
			if list.is_empty(): return
			var n:= int(_donation_cycle.get(key, 0))
			_donation_cycle[key] = n + 1
			_react(list[n % list.size()])
		"viewer_donation":
			var author:= _random_author()
			var vars:= {"author": author, "amount": str(int(event.amount))}
			var alert:= _fill(_text(_content.get("viewer_donation_alert", {})), vars).replace("💸 ", "")
			_view.append_chat(author, alert.trim_prefix(author).strip_edges(), "alert")
			var thanks: Array = _content.get("viewer_donation_thanks", [])
			if not thanks.is_empty():
				_react(thanks[int(event.sequence) % thanks.size()], vars, true)
		"threshold":
			_react((_content.get("thresholds", {}) as Dictionary).get(str(int(event.value)), {}))
		"ended":
			_ending()

func _ending() -> void:
	var confidence:= int(_view.session().state.confidence)
	for raw in _content.get("endings", []):
		if confidence <= int((raw as Dictionary).get("max", 100)):
			_queue.clear()
			_reaction_until = INF
			_view.set_visuals(_texture("room"), _texture(str(raw.get("sprite", ""))))
			_view.set_dialogue(_fill(_text(raw.get("text", {}))))
			break
	_mark_watched()

func _mark_watched() -> void:
	if _engine == null or bool(_engine.flags.get(_watched_flag, false)): return

	var session = _view.session() if _view != null else null
	if session != null and int(session.state.confidence) >= _heart_at:
		_engine.raise_flag(_heart_flag)
	_engine.raise_flag(_watched_flag)

func _maybe_viewer_request(session, now: float) -> void:
	var requests: Array = _content.get("viewer_requests", [])
	var done:= 0
	for event in session.state.history:
		if str(event.kind) == "request": done += 1
	if done >= requests.size() or now < FIRST_REQUEST_AT + REQUEST_EVERY * done or now < _reaction_until or not _queue.is_empty(): return
	var request: Dictionary = requests[done]
	var action:= str(request.get("action", ""))
	var accepted:= action != "trop_loin" and int(session.state.confidence) >= int((_content.actions.get(action, {}) as Dictionary).get("jauge", 0))
	Store.bonus(str(_definition.id), "request", {"index": done, "accepted": accepted}, 1 if action != "trop_loin" else 0)
	_view.append_chat(str(request.get("author", "")), "(%d €) %s" % [int(request.get("amount", 0)), _text(request.get("text", {}))], "request")
	_moment_line("demande")
	if action == "trop_loin":
		var refusals: Array = _content.get("too_far_refusals", [])
		if not refusals.is_empty(): _react(refusals[done % refusals.size()])
	else:
		var a: Dictionary = _content.actions.get(action, {})
		_react(a.get("oui", {}) if accepted else a.get("timide", {}))

func _ask(index: int) -> void:
	var session = _view.session() if _view != null else null
	if session == null or Context.is_story_held(): return
	var requests: Array = _content.get("mc_requests", [])
	if index < 0 or index >= requests.size(): return
	var request: Dictionary = requests[index]
	var amount:= int(request.get("amount", 0))
	if not Session.DONATIONS.has(amount):
		_notify("invalid_amount", amount)
		return
	var reason: String = session.donation_reason(amount)
	if not reason.is_empty():
		_notify(reason, amount)
		return
	if Wallet.is_card_frozen("mc_main"):
		_notify("card_frozen", amount)
		return
	if not Wallet.can_afford("mc_main", amount):
		_notify("insufficient_funds", amount)
		return
	_suppress_donation += 1
	var result:= Store.donate(str(_definition.id), amount)
	if not bool(result.get("ok", false)):
		_suppress_donation -= 1
		_notify(str(result.get("reason", "unavailable")), amount)
		return
	var action:= str(request.get("action", ""))
	var accepted:= int(session.state.confidence) >= int((_content.actions.get(action, {}) as Dictionary).get("jauge", 0))
	Store.bonus(str(_definition.id), "mc_request", {"index": index, "accepted": accepted}, 0)
	_view.append_chat(Context.get_player_display_name(), "(%d €) %s" % [amount, _text(request.get("chat", {}))], "request")
	_notify("")
	_react(request.get("oui", {}) if accepted else _content.get("mc_request_too_early", {}))

func _notify(reason: String, amount: int = 0) -> void:
	if _view != null:
		_view.show_notice(reason, amount)

func _maybe_moment_chat(now: float) -> void:
	if now < _next_moment: return
	for phase in _moments:
		var window: Vector2 = _moments[phase]
		if now >= window.x and now <= window.y:
			_moment_line(phase)
			break
	_next_moment = now + MOMENT_GAP

func _moment_line(phase: String) -> void:
	var lines: Array = (_content.get("chatter", []) as Array).filter(
		func(c: Dictionary) -> bool: return str(c.get("phase", "")) == phase)
	if lines.is_empty() or _view == null: return
	var bag: Array = _moment_bags.get(phase, [])
	if bag.is_empty():
		bag = range(lines.size())
		bag.shuffle()
	var comment: Dictionary = lines[int(bag.pop_back())]
	_moment_bags[phase] = bag
	_view.append_chat(str(comment.get("author", "")), _text(comment.get("text", {})))

func _engine_definition(content: Dictionary) -> Dictionary:
	var rounds: Array = []
	for raw in content.get("rounds", []):
		var options: Array = []
		for option in (raw as Dictionary).get("options", []):
			options.append({"text": (option as Dictionary).get("text"), "score": (option as Dictionary).get("score")})
		rounds.append({"prompt": (raw as Dictionary).get("prompt"), "options": options})
	var chatter: Array = []
	for raw in content.get("chatter", []):
		if str((raw as Dictionary).get("phase", "any")) == "any":
			chatter.append({"author": (raw as Dictionary).get("author"), "text": (raw as Dictionary).get("text")})
	return {"id": content.get("id"), "channel": content.get("channel"), "rounds": rounds, "chatter": chatter}

func _load_content() -> Dictionary:
	_file = _wanted_file()
	for root in [PACK_ROOT, DEV_ROOT]:
		var path: String = root + "/" + _file
		if not FileAccess.file_exists(path): continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not parsed is Dictionary:
			JournalScript.write("live", "invalid %s" % path, {"reason": "not_object"})
			continue
		var reason: String = Session.validate(parsed)
		if reason.is_empty():
			_root = root
			return parsed
		JournalScript.write("live", "invalid %s" % path, {"reason": reason})
	return {}

func _texture(name: String) -> Texture2D:
	if name.is_empty(): return null
	if _textures.has(name): return _textures[name]
	var candidates:= [_root + "/" + name + ".png", _root + "/sprites/" + name + ".png",
		_root + "/assets/" + name + ".png", _root + "/assets/sprites/" + name + ".png"]
	var texture: Texture2D = null
	for path in candidates:
		if not FileAccess.file_exists(path): continue
		var image:= Image.new()
		if image.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK:
			texture = ImageTexture.create_from_image(image)
			break
	_textures[name] = texture
	return texture

func _random_author() -> String:
	var chatter: Array = _content.get("chatter", [])
	if chatter.is_empty(): return "?"
	return str((chatter[randi() % chatter.size()] as Dictionary).get("author", "?"))

func _text(data: Variant) -> String:
	if not (data is Dictionary): return str(data)
	return str((data as Dictionary).get(Preferences.get_language_id(), (data as Dictionary).get("en", (data as Dictionary).get("fr", ""))))

func _fill(text: String, vars: Dictionary = {}) -> String:
	var out:= text.replace("{player}", Context.get_player_display_name())
	for key in vars: out = out.replace("{%s}" % key, str(vars[key]))
	return out

func _ui(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
