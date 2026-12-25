class_name MessagesView
extends HBoxContainer

signal site_requested(url: String)

signal payment_requested(item: Dictionary)

signal cinematic_requested

const SecondLineProfile = preload("res://src/domain/second_line_profile.gd")

const UiPreferences = preload("res://src/services/ui_preferences.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const ChatAvatarScript = preload("res://src/ui/chat/chat_avatar.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")
const ChatPhotoScript = preload("res://src/ui/chat/chat_photo.gd")
const ChatTailScript = preload("res://src/ui/chat/chat_tail.gd")
const ChatTypingDotsScript = preload("res://src/ui/chat/chat_typing_dots.gd")
const ChatWallpaperScript = preload("res://src/ui/chat/chat_wallpaper.gd")
const ChatMotionScript = preload("res://src/ui/chat/chat_motion.gd")
const MediaViewerScript = preload("res://src/ui/overlays/media_viewer.gd")

const URGENT_RED:= Color(0.92, 0.08, 0.16)
const SceneOverlayScript = preload("res://src/ui/overlays/scene_overlay.gd")
const CallOverlayScript = preload("res://src/ui/overlays/call_overlay.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const DragScrollScript = preload("res://src/ui/drag_scroll.gd")

const BG:= Color("0e0a17")
const SIDEBAR:= Color("140e21")
const HEADER:= Color("1d1531")
const INCOMING:= Color("241b3b")
const OUTGOING:= Color("5b34c7")
const SEPARATOR:= Color("322551")
const SURFACE:= Color("2c2149")
const ELEVATED:= Color("181128")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const TICK:= Color("b9a4ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")

const ON_ACCENT:= Color("f7f4ff")

const ALERT:= Color("ff3b30")
const NAME_TINTS:= [
	Color("53bdeb"), Color("ff8a80"), Color("a0e57e"), Color("ffb86c"),
	Color("c9a7ff"), Color("7ce0d3"), Color("f5a3c7"), Color("9ec1ff"),
]
const CONTENT_WIDTH:= 980.0
const REWIND_DEPTH:= 12

const MESSAGE_DELAY:= 1.0
const StoryContextScript = preload("res://src/services/story_context.gd")

const SPEED_STEPS:= [1.0, 2.0, 4.0, 6.0]

const PHONE_UI_SCALE:= 2.2

var engine: StoryEngine
var selected_thread:= ""
var thread_list: VBoxContainer
var title_label: Label
var subtitle_label: Label

var _profile_card: Control
var _account_button: Button
var _account_alert: Panel
var _account_alert_count: Label
var _account_menu: PopupMenu
var _account_badge: Panel
var _account_initial: Label
var _account_name: Label
var _account_detail: Label
var _account_caret: Control
var timeline: VBoxContainer
var scroll: ScrollContainer
var action_area: VBoxContainer

var _call_overlay: Control
var speed_button: Button
var autosend_button: Button
var rewind_button: Button
var back_button: Button
var _sidebar_panel: PanelContainer
var _sidebar_head: MarginContainer
var _sidebar_head_column: VBoxContainer
var _sidebar_heading: Label
var _sidebar_list_margin: MarginContainer
var _search_edit: LineEdit
var _conversation: VBoxContainer
var _header: PanelContainer
var _header_row: HBoxContainer
var _header_avatar
var _identity: VBoxContainer
var _title_row: HBoxContainer
var _status_row: HBoxContainer
var _tools_row: HBoxContainer
var _presence_pill: PanelContainer
var _presence_dot
var _presence_label: Label
var _chat_area: Control
var _wallpaper: Control
var _timeline_margin: MarginContainer
var _actions_panel: PanelContainer
var _actions_margin: MarginContainer
var compact_layout:= false
var _built:= false

var _speed_step:= 0
var _advance_timer: Timer

var _was_silent:= false

var _was_held:= false
var _autosend_timer: Timer
var _follow_latest:= true
var _force_bottom:= false

const WINDOW_SIZE:= 100
const WINDOW_PAGE:= 50

const WINDOW_TRIGGER:= 320.0

var _mounted_thread:= ""
var _mounted_narrow:= false
var _mounted_compact:= false

var _mounted_from:= 0

var _mounted_settled:= 0

var _mounted_rows: Array = []
var _mounted_head: Array = []
var _typing_nodes: Array = []

var _mounted_tail: Dictionary = {}

var _threads_built_for:= ""
var _desktop_thread_rows: Dictionary = {}
var _desktop_thread_keys: Dictionary = {}
var _loading_older:= false
var _jump_button: Button
var _programmatic_scroll:= false
var _last_history_size:= 0
var _last_responsive_width:= -1
var _responsive_compact:= false
var _responsive_narrow:= false
var _tight_header:= false
var _resize_refresh_pending:= false

var _showing_conversation:= false
var _ui_scale:= 1.0
var _chat_width:= 720.0
var _query:= ""
var _seen_counts: Dictionary = {}

var _line_selection: Dictionary = {}
var _rewind_stack: Array = []

const UNSEND_HOLD_TIME:= 0.45
var _unsent_revealed: Dictionary = {}
var _hold_timer: Timer
var _hold_item: Dictionary = {}
var _hold_thread:= ""
var _hold_pos:= Vector2.ZERO
var _hold_origin:= Vector2.ZERO
var _suppress_photo_click_until:= 0

var _capture_game: Callable = Callable()
var _restore_game: Callable = Callable()
var _avatar_cache: Dictionary = {}

var _released_upto: Dictionary = {}

var _sounded_count:= -1

const LIVE_BATCH:= 3
const NO_MOTION:= 1 << 30

var _animate_from:= NO_MOTION

var _was_reading:= false

var _was_listing:= false

var _typing_up:= false

var motion_count:= 0

var _badge_seen: Dictionary = {}

var _histories_seen: Dictionary = {}

const GLIDE_TIME:= 0.22
var _glide_active:= false
var _glide_from:= 0.0
var _glide_elapsed:= 0.0
var _glide_duration:= GLIDE_TIME
var _glide_last:= -1

const ChromeParts = preload("res://src/ui/views/messages_view_parts/chrome.gd")
const ThreadParts = preload("res://src/ui/views/messages_view_parts/threads.gd")
const RowParts = preload("res://src/ui/views/messages_view_parts/rows.gd")
const ViewportParts = preload("res://src/ui/views/messages_view_parts/viewport.gd")
const AccountParts = preload("res://src/ui/views/messages_view_parts/account.gd")
const ActionParts = preload("res://src/ui/views/messages_view_parts/actions.gd")

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func set_compact_layout(enabled: bool) -> void:
	compact_layout = enabled
	_ui_scale = PHONE_UI_SCALE if enabled else 1.0
	if _built: _apply_responsive_layout(true)

func setup(value: StoryEngine) -> void:
	engine = value
	if not _built: _build()
	var mine: Array = _threads_for_device()
	if selected_thread.is_empty() and not mine.is_empty():
		var recent:= _threads_by_recency()
		selected_thread = str(recent[0]) if not recent.is_empty() else str(mine[0])
	_seen_counts = engine.view_seen_counts
	_released_upto = engine.view_released_upto
	for thread_id in engine.unlocked_threads:
		if not _seen_counts.has(thread_id):
			_seen_counts[thread_id] = engine.get_history(thread_id).size()
		if not _released_upto.has(thread_id):
			_released_upto[thread_id] = engine.get_history(thread_id).size()
	if not engine.changed.is_connected(refresh): engine.changed.connect(refresh)

	if not engine.continuity_broken.is_connected(clear_rewind):
		engine.continuity_broken.connect(clear_rewind)
	refresh()

func attach_rewind(capture: Callable, restore: Callable) -> void:
	_capture_game = capture
	_restore_game = restore

func clear_rewind() -> void:
	_rewind_stack.clear()
	_unsent_revealed.clear()
	_cancel_hold()

	_was_reading = false
	_was_listing = false
	if engine != null: _trim_counts()
	_refresh_rewind_button()

func _build() -> void: ChromeParts._build(self)

func _build_sidebar() -> void: ChromeParts._build_sidebar(self)

func _build_conversation() -> void: ChromeParts._build_conversation(self)

func _build_header() -> void: ChromeParts._build_header(self)

func _make_tool_button(kind: String, hint: String) -> Button: return ChromeParts._make_tool_button(self, kind, hint)

func _style_chrome() -> void: ChromeParts._style_chrome(self)

func _style_sidebar() -> void: ChromeParts._style_sidebar(self)

func _style_tool_button(button: Button, fill: Color, tint: Color, caption_text: String) -> void: ChromeParts._style_tool_button(self, button, fill, tint, caption_text)

func reload_texts() -> void:
	_mounted_thread = ""
	_threads_built_for = ""
	refresh()

func refresh() -> void:
	if engine == null or not _built: return
	if not is_same(engine.histories, _histories_seen):
		_histories_seen = engine.histories
		_was_reading = false
		_was_listing = false
	_apply_responsive_layout()

	var mine: Array = _threads_for_device()
	if not mine.has(selected_thread):
		selected_thread = str(mine[0]) if not mine.is_empty() else ""
	var old_scroll:= scroll.scroll_vertical
	var old_max:= scroll.get_v_scroll_bar().max_value
	var was_at_bottom:= old_scroll >= old_max - scroll.size.y - _s(56)
	var history:= engine.get_history(selected_thread)
	var known:= _last_history_size
	var received_new:= history.size() > known
	var live:= _was_reading and _watching() and UiPreferences.message_motion_enabled()
	_refresh_threads()
	_was_listing = _shown()
	_last_history_size = history.size()
	_refresh_rewind_button()
	if not _conversation.visible:

		_was_reading = false
		_schedule_next()
		_schedule_autosend()
		return
	_refresh_header()

	var held:= _held_index_for(selected_thread)
	var visible_history: Array = history.slice(0, held) if held >= 0 else history
	_ring_new_messages(visible_history.size())
	var motions_before:= motion_count
	_sync_timeline(visible_history, known, live and (_follow_latest or _force_bottom))
	_was_reading = _watching()
	_rebuild_actions()
	_seen_counts[selected_thread] = history.size()
	if _force_bottom or (_follow_latest and (received_new or was_at_bottom)):
		_force_bottom = false

		if motion_count > motions_before: _start_glide()
		else: call_deferred("_scroll_to_bottom")

	elif not _loading_older: call_deferred("_restore_scroll", old_scroll)
	_schedule_next()
	_schedule_autosend()

func _refresh_threads() -> void: ThreadParts._refresh_threads(self)

func _refresh_desktop_threads() -> void: ThreadParts._refresh_desktop_threads(self)

func _threads_signature() -> String: return ThreadParts._threads_signature(self)

func _pending_on_line(device_id: String) -> int: return ThreadParts._pending_on_line(self, device_id)

func _pending_elsewhere() -> int: return ThreadParts._pending_elsewhere(self)

func _threads_for_device() -> Array: return ThreadParts._threads_for_device(self)

func _threads_by_recency() -> Array: return ThreadParts._threads_by_recency(self)

func _make_thread_row(thread_id: String) -> Button: return ThreadParts._make_thread_row(self, thread_id)

func _refresh_header() -> void:

	if _profile_card != null and is_instance_valid(_profile_card) and _profile_card.get_meta("thread", selected_thread) != selected_thread:
		_close_profile_card()
	var partner:= _primary_partner(selected_thread)
	title_label.text = engine.get_thread_title(selected_thread)
	_header_avatar.configure(_avatar_texture(partner), _initials(partner), _tint(partner), _presence_state(selected_thread))
	subtitle_label.text = _thread_bio(selected_thread)

	match _presence_state(selected_thread):
		"typing":
			_presence_label.text = _t("messages.typing_short", "typing…") if _tight_header else _t("messages.typing", "typing…")
			_presence_dot.set_color(Color("ff9f0a"))
			_presence_label.add_theme_color_override("font_color", Color("ffd28a"))
		"online":
			_presence_label.text = _t("messages.online", "online")
			_presence_dot.set_color(ACCENT_BRIGHT)
			_presence_label.add_theme_color_override("font_color", INK)
		_:
			var last:= _thread_time(selected_thread)
			if last.is_empty(): _presence_label.text = _t("messages.offline", "offline")
			else: _presence_label.text = last if _tight_header else _t("messages.seen_at", "seen at %s") % last
			_presence_dot.set_color(Color(MUTED, 0.8))
			_presence_label.add_theme_color_override("font_color", MUTED)

func _sync_timeline(history: Array, known: int, live:= false) -> void:
	var typing_was:= _typing_up
	_drop_typing()
	var mounted_to:= _mounted_from + _mounted_rows.size()
	var same_shape:= _mounted_thread == selected_thread\
	and _mounted_narrow == _responsive_narrow and _mounted_compact == _responsive_compact
	if not same_shape or _mounted_rows.is_empty() or _mounted_from > history.size():
		_mount_window(history, known)
		live = false
	elif _settled_mark(history) != _mounted_settled:

		_mount_window(history, known)
		live = false
	elif history.size() < mounted_to:

		_trim_rows(history, history.size() - _mounted_from)
	elif history.size() > mounted_to:

		_animate_from = mounted_to if live and history.size() - mounted_to <= LIVE_BATCH else NO_MOTION
		_append_rows(history, mounted_to, history.size(), known)
		_animate_from = NO_MOTION
	_mounted_settled = _settled_mark(history)
	_mount_typing(live and not typing_was)
	_refresh_jump_button()

func _settled_mark(history: Array) -> int:
	var mark:= 0
	var last:= mini(_mounted_from + _mounted_rows.size(), history.size())
	for index in range(_mounted_from, last):
		var item: Dictionary = history[index]
		if str(item.get("kind", "")) != "money_request": continue
		mark = mark * 4 + (2 if bool(item.get("settled", false)) else 0) + (1 if bool(item.get("paid", false)) else 0)
	return mark

func _mount_window(history: Array, known: int) -> void:
	_cancel_hold()
	_clear(timeline)
	_mounted_rows.clear()
	_mounted_head.clear()
	_typing_nodes.clear()
	_mounted_thread = selected_thread
	_mounted_narrow = _responsive_narrow
	_mounted_compact = _responsive_compact
	_mounted_from = maxi(history.size() - WINDOW_SIZE, 0)
	if history.is_empty():
		_mounted_from = 0
		timeline.add_child(_make_divider(_t("messages.empty", "No messages yet"), "lock"))
		_mounted_head.append(timeline.get_child(timeline.get_child_count() - 1))
		return
	_mount_head()
	var context:= _context_at(history, _mounted_from)
	for index in range(_mounted_from, history.size()):
		_mounted_rows.append(_render_entry(history, index, context, known))
	_mounted_tail = context

func _mount_head() -> void:
	if _mounted_from != 0 or not _mounted_head.is_empty(): return
	var head:= _make_divider(_t("messages.encrypted", "Messages in this chat are encrypted"), "lock")
	timeline.add_child(head)
	timeline.move_child(head, 0)
	_mounted_head.append(head)

func _append_rows(history: Array, from: int, to: int, known: int) -> void:

	var context: Dictionary = _mounted_tail if not _mounted_tail.is_empty() else _context_at(history, from)
	for index in range(from, to):
		_mounted_rows.append(_render_entry(history, index, context, known))
	_mounted_tail = context

func _trim_rows(history: Array, keep: int) -> void:
	while _mounted_rows.size() > maxi(keep, 0):
		for node in _mounted_rows.pop_back():
			if is_instance_valid(node):
				timeline.remove_child(node)
				node.queue_free()

	_mounted_tail = _context_at(history, _mounted_from + _mounted_rows.size())

func _load_older() -> void:
	if _loading_older or engine == null or _mounted_from <= 0: return
	var history:= _visible_history()
	if _mounted_thread != selected_thread or _mounted_from > history.size(): return
	_loading_older = true
	var before:= scroll.get_v_scroll_bar().max_value
	var target:= maxi(_mounted_from - WINDOW_PAGE, 0)
	var context:= _context_at(history, target)
	var older: Array = []
	for index in range(target, _mounted_from):

		older.append(_render_entry(history, index, context, _mounted_from))

	var position:= _mounted_head.size()
	for nodes: Array in older:
		for node: Node in nodes:
			timeline.move_child(node, position)
			position += 1
	_mounted_rows = older + _mounted_rows
	_mounted_from = target
	_mount_head()
	await get_tree().process_frame
	if is_inside_tree():
		var grown:= scroll.get_v_scroll_bar().max_value - before
		_programmatic_scroll = true
		scroll.scroll_vertical = int(scroll.scroll_vertical + grown)
		_programmatic_scroll = false
	_loading_older = false

func _visible_history() -> Array:
	var history:= engine.get_history(selected_thread)
	var held:= _held_index_for(selected_thread)
	return history.slice(0, held) if held >= 0 else history

func _drop_typing() -> void:
	for node in _typing_nodes:
		if is_instance_valid(node):
			timeline.remove_child(node)
			node.queue_free()
	_typing_nodes.clear()

func _mount_typing(animate:= false) -> void:
	_typing_up = _is_incoming_pending()
	if not _typing_up: return
	var spacer:= _make_spacer(7)
	timeline.add_child(spacer)
	var row:= _make_typing_row()
	timeline.add_child(row)
	_typing_nodes = [spacer, row]

	if animate:
		motion_count += 1
		ChatMotionScript.arrive(row, 0.16 * _pace(), Vector2( - _s(6), _s(4)), 0.9, Vector2.ZERO, 1.2, 0.1 * _pace())

func _entry_plan(item: Dictionary, context: Dictionary, index: int) -> Dictionary:
	var plan:= {
		"notice": false, "date": "", "hour": "", "gap": false, "grouped": false,
		"sender": str(context.get("sender", "")),
		"hour_state": str(context.get("hour", "")),
		"day_state": int(context.get("day", 0)),
	}
	if str(item.get("kind", "")) in ["day_card", "day_end", "notice", "call_log"]:
		plan["notice"] = true
		plan["sender"] = ""
		return plan

	var day_index:= int(item.get("day", 1))
	if day_index != int(plan["day_state"]):
		plan["date"] = engine.date_label(day_index)
		plan["day_state"] = day_index
		plan["hour_state"] = ""
		plan["sender"] = ""
	var hour:= str(item.get("time", "")).substr(0, 2)
	if hour != str(plan["hour_state"]) and not hour.is_empty():
		plan["hour"] = str(item.get("time", ""))
		plan["hour_state"] = hour
		plan["sender"] = ""
	var sender:= str(item.get("sender", ""))
	plan["grouped"] = sender == str(plan["sender"])
	plan["gap"] = not bool(plan["grouped"]) and index > 0
	plan["sender"] = sender
	return plan

func _fresh_context() -> Dictionary:

	return {"sender": "", "hour": "", "day": 0}

func _apply_plan(context: Dictionary, plan: Dictionary) -> void:
	context["sender"] = str(plan["sender"])
	context["hour"] = str(plan["hour_state"])
	context["day"] = int(plan["day_state"])

func _context_at(history: Array, upto: int) -> Dictionary:
	var context:= _fresh_context()
	for index in range(mini(upto, history.size())):
		_apply_plan(context, _entry_plan(history[index], context, index))
	return context

const KNOWN_MESSAGE_KINDS:= ["message", "image", "link", "notice", "day_card", "day_end", "money_request", "call_log", "choice", "monologue"]

func _render_entry(history: Array, index: int, context: Dictionary, _known: int) -> Array:
	var first:= timeline.get_child_count()
	var item: Dictionary = history[index]
	var kind:= str(item.get("kind", ""))
	if not kind.is_empty() and not KNOWN_MESSAGE_KINDS.has(kind):
		push_warning("MessagesView: unknown message kind '%s' in thread %s" % [kind, selected_thread])
	var plan:= _entry_plan(item, context, index)
	var animate:= index >= _animate_from
	if bool(plan["notice"]):
		timeline.add_child(_make_spacer(10))
		if str(item.get("kind", "")) == "call_log": _add_call_log(item)
		else: _add_notice(item)
		if animate: _arrive_notice(timeline.get_child(timeline.get_child_count() - 1))
	else:
		if not str(plan["date"]).is_empty():
			timeline.add_child(_make_spacer(10))
			timeline.add_child(_make_divider(str(plan["date"]), ""))
		if not str(plan["hour"]).is_empty():
			timeline.add_child(_make_spacer(8))
			timeline.add_child(_make_divider(str(plan["hour"]), ""))
		if bool(plan["gap"]): timeline.add_child(_make_spacer(7))
		_add_message(item, str(item.get("sender", "")), not bool(plan["grouped"]), animate)
	_apply_plan(context, plan)
	var made: Array = []
	for child_index in range(first, timeline.get_child_count()):
		made.append(timeline.get_child(child_index))
	return made

func _add_message(item: Dictionary, sender: String, show_tail: bool, animate: bool) -> void: RowParts._add_message(self, item, sender, show_tail, animate)

func _populate_message(content: VBoxContainer, item: Dictionary, is_player: bool, stamp: HBoxContainer, is_photo: bool, kind: String) -> Control: return RowParts._populate_message(self, content, item, is_player, stamp, is_photo, kind)

func _add_unsent_content(content: VBoxContainer, item: Dictionary, is_player: bool, is_photo: bool, kind: String) -> Dictionary:
	var thread_id:= selected_thread
	var key:= _unsend_key(thread_id, item)
	var placeholder:= VBoxContainer.new()
	placeholder.add_theme_constant_override("separation", _i(3))
	var label:= Label.new()
	label.text = _t("messages.unsent", "This message was unsent")
	label.add_theme_font_size_override("font_size", _i(15))
	label.add_theme_color_override("font_color", Color(INK, 0.62))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var measured:= _text_width(label.text, _i(15))
	label.custom_minimum_size.x = minf(ceilf(measured) + 1.0, _bubble_max_width())
	placeholder.add_child(label)
	var placeholder_stamp:= _make_stamp(item, false)
	placeholder_stamp.size_flags_horizontal = Control.SIZE_SHRINK_END
	placeholder.add_child(placeholder_stamp)

	var original:= VBoxContainer.new()
	original.add_theme_constant_override("separation", _i(3))
	var original_stamp:= _make_stamp(item, is_player)
	_populate_message(original, item, is_player, original_stamp, is_photo, kind)
	var hide_hint:= Label.new()
	hide_hint.text = _t("messages.unsent_hide", "Unsent · tap to hide")
	hide_hint.add_theme_font_size_override("font_size", _i(11))
	hide_hint.add_theme_color_override("font_color", Color(INK, 0.5))
	hide_hint.mouse_filter = Control.MOUSE_FILTER_STOP
	hide_hint.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hide_hint.tooltip_text = _t("messages.unsent_hide_hint", "Tap to hide it again")
	original.add_child(hide_hint)

	content.add_child(placeholder)
	content.add_child(original)

	var bubble:= content.get_parent() as Control
	var apply:= func() -> void:
		var shown:= bool(_unsent_revealed.get(key, false))
		placeholder.visible = not shown
		original.visible = shown
		if bubble != null:
			bubble.tooltip_text = _t("messages.unsent_hide_hint", "Tap to hide it again") if shown\
			else _t("messages.unsent_show_hint", "Tap to view the original message")
	apply.call()

	var toggle:= func() -> void:
		if bool(_unsent_revealed.get(key, false)):
			_unsent_revealed.erase(key)
		else:
			_unsent_revealed[key] = true
		apply.call()

	if bubble != null:
		bubble.gui_input.connect(func(event: InputEvent) -> void:
			if not (event is InputEventMouseButton): return
			var click:= event as InputEventMouseButton
			if click.button_index != MOUSE_BUTTON_LEFT: return
			if click.pressed:
				bubble.set_meta("unsent_tap", true)
				return
			if not bool(bubble.get_meta("unsent_tap", false)): return
			bubble.set_meta("unsent_tap", false)
			toggle.call()
			bubble.accept_event()
		)
	hide_hint.gui_input.connect(func(event: InputEvent) -> void:
		if not (event is InputEventMouseButton): return
		var click:= event as InputEventMouseButton
		if click.button_index != MOUSE_BUTTON_LEFT or click.pressed: return
		toggle.call()
		hide_hint.accept_event()
	)
	return {"stamp": placeholder_stamp}

func _unsend_key(thread_id: String, item: Dictionary) -> String:
	return "%s\u001f%s" % [thread_id, str(item.get("id", ""))]

func _wire_unsend_gesture(control: Control, item: Dictionary) -> void:
	if control == null: return
	if not (str(item.get("kind", "")) in ["message", "image"]): return
	var thread_id:= selected_thread
	control.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var click:= event as InputEventMouseButton
			if click.button_index == MOUSE_BUTTON_RIGHT:
				if click.pressed:
					_open_unsend_menu(thread_id, item, control.get_global_mouse_position())
					control.accept_event()
				return
			if click.button_index == MOUSE_BUTTON_LEFT:
				if click.pressed:
					_begin_hold(thread_id, item, control.get_global_mouse_position())
				else:
					_cancel_hold()
			return
		if event is InputEventMouseMotion:
			_track_hold_motion(control.get_global_mouse_position())
	)

func _begin_hold(thread_id: String, item: Dictionary, at: Vector2) -> void:
	_hold_item = item
	_hold_thread = thread_id
	_hold_pos = at
	_hold_origin = at
	if _hold_timer != null: _hold_timer.start(UNSEND_HOLD_TIME)

func _cancel_hold() -> void:
	if _hold_timer != null: _hold_timer.stop()
	_hold_item = {}
	_hold_thread = ""

func _track_hold_motion(at: Vector2) -> void:
	if _hold_timer == null or _hold_timer.is_stopped(): return
	if at.distance_to(_hold_origin) > _s(12): _cancel_hold()

func _on_hold_timeout() -> void:
	var item:= _hold_item
	var thread_id:= _hold_thread
	var at:= _hold_pos
	_cancel_hold()
	if item.is_empty() or thread_id.is_empty(): return
	var drag:= scroll.get_node_or_null("DragScroll") if scroll != null else null
	if drag != null and drag.has_method("is_dragging") and bool(drag.call("is_dragging")): return
	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): return
	_suppress_photo_click_until = Time.get_ticks_msec() + 350
	_open_unsend_menu(thread_id, item, at)

func _open_unsend_menu(thread_id: String, item: Dictionary, at_global: Vector2) -> void:
	if engine == null: return
	var item_id:= str(item.get("id", ""))
	if item_id.is_empty(): return
	for child in get_children():
		if child is PopupMenu and bool(child.get_meta("ec_unsend_menu", false)):
			child.queue_free()
	var menu:= PopupMenu.new()
	menu.set_meta("ec_unsend_menu", true)
	add_child(menu)
	var sv:= get_global_transform().get_scale().x if is_inside_tree() else 1.0
	var font_px:= maxi(int(round(_i(14) * sv)), 1)
	var pad:= _s(6) * sv
	var radius:= maxi(int(round(_i(12) * sv)), 1)
	var panel:= _box(SURFACE, radius, pad, pad)
	panel.border_width_left = 1
	panel.border_width_right = 1
	panel.border_width_top = 1
	panel.border_width_bottom = 1
	panel.border_color = Color(ACCENT, 0.45)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = maxi(int(round(_i(14) * sv)), 0)
	menu.add_theme_stylebox_override("panel", panel)
	menu.add_theme_stylebox_override("hover", _box(Color(ACCENT, 0.3), maxi(int(round(_i(9) * sv)), 1), _s(8) * sv, pad))
	menu.add_theme_color_override("font_color", INK)
	menu.add_theme_color_override("font_hover_color", Color.WHITE)
	menu.add_theme_font_size_override("font_size", font_px)
	menu.add_theme_constant_override("v_separation", maxi(int(round(_s(4) * sv)), 0))
	menu.add_item(_t("messages.unsend", "Unsend"), 0)
	menu.id_pressed.connect(func(_id: int) -> void: _unsend_message(thread_id, item_id))
	menu.popup(Rect2i(Vector2i(at_global), Vector2i(maxi(int(round(_s(150.0) * sv)), 80), 0)))

func _unsend_message(thread_id: String, message_id: String) -> void:
	if engine == null: return
	if not engine.unsend_message(thread_id, message_id): return
	_unsent_revealed.erase(_unsend_key(thread_id, {"id": message_id}))
	if thread_id == selected_thread: _force_remount()

func _force_remount() -> void:
	if timeline == null or scroll == null: return
	var history:= _visible_history()
	var keep:= scroll.scroll_vertical
	_drop_typing()
	_animate_from = NO_MOTION
	_programmatic_scroll = true
	_mount_window(history, _last_history_size)
	_mounted_settled = _settled_mark(history)
	_mount_typing(false)
	call_deferred("_restore_scroll", keep)

func _add_link_button(content: VBoxContainer, url: String) -> void: RowParts._add_link_button(self, content, url)

var _payment_button: Button
var _payment_item: Dictionary = {}

func _add_payment_button(content: VBoxContainer, item: Dictionary) -> void: RowParts._add_payment_button(self, content, item)

func _payment_shortfall(item: Dictionary) -> float: return RowParts._payment_shortfall(self, item)

func _style_payment_button(button: Button, item: Dictionary) -> void: RowParts._style_payment_button(self, button, item)

func _refresh_payment_button() -> void: RowParts._refresh_payment_button(self)

func _amount_text(amount: float) -> String: return RowParts._amount_text(self, amount)

func _add_body(content: VBoxContainer, text: String, stamp: HBoxContainer) -> void: RowParts._add_body(self, content, text, stamp)

static func _emoji_only(text: String) -> bool: return RowParts._emoji_only(text)

func _add_photo(content: VBoxContainer, media_id: String) -> Control: return RowParts._add_photo(self, content, media_id)

var external_media_opener: Callable = Callable()

func _open_media(media_id: String) -> void: RowParts._open_media(self, media_id)

func _make_stamp(item: Dictionary, is_player: bool) -> HBoxContainer: return RowParts._make_stamp(self, item, is_player)

func _make_typing_row() -> HBoxContainer: return RowParts._make_typing_row(self)

func _add_call_log(item: Dictionary) -> void: RowParts._add_call_log(self, item)

func _call_log_text(item: Dictionary) -> String: return RowParts._call_log_text(self, item)

func _add_notice(item: Dictionary) -> void: RowParts._add_notice(self, item)

func _notice_title(item: Dictionary) -> String: return RowParts._notice_title(self, item)

func _make_divider(text: String, glyph_kind: String) -> Control: return RowParts._make_divider(self, text, glyph_kind)

func _make_spacer(height: int) -> Control: return RowParts._make_spacer(self, height)

func _watching() -> bool: return ViewportParts._watching(self)

func _shown() -> bool: return ViewportParts._shown(self)

func _pace() -> float: return ViewportParts._pace(self)

func _arrive_message(row: Control, style: StyleBoxFlat, stamp: HBoxContainer, photo: Control, is_player: bool, kind: String) -> void: ViewportParts._arrive_message(self, row, style, stamp, photo, is_player, kind)

func _arrive_notice(card: Control) -> void: ViewportParts._arrive_notice(self, card)

func _play_read_receipt(stamp: HBoxContainer, pace: float) -> void: ViewportParts._play_read_receipt(self, stamp, pace)

func _pop_badge(badge: Control) -> void: ViewportParts._pop_badge(self, badge)

func _start_glide() -> void: ViewportParts._start_glide(self)

func _step_glide(delta: float) -> void: ViewportParts._step_glide(self, delta)

func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or not _built: return
	if not is_visible_in_tree():

		_was_reading = false
		_was_listing = false
		if _glide_active:
			_glide_active = false
			call_deferred("_scroll_to_bottom", false)
		return

	call_deferred("_resume_watch")

func _resume_watch() -> void:
	if engine == null or not _watching(): return
	_was_listing = _shown()
	if _mounted_thread != selected_thread: return
	if _mounted_from + _mounted_rows.size() != _visible_history().size(): return
	_was_reading = true

var _wallet_revision:= -1

func _process(delta: float) -> void:
	if _glide_active: _step_glide(delta)

	if engine != null:
		var silent:= engine.is_pausing(selected_thread)
		if _was_silent and not silent:
			_schedule_next()
		_was_silent = silent

		var held:= StoryContextScript.is_story_held()
		if _was_held and not held:
			_schedule_next()
			_schedule_autosend()
		_was_held = held

	var revision: int = WalletStateScript.get_revision()
	if revision == _wallet_revision:
		return
	_wallet_revision = revision

	_refresh_payment_button()

	if not _actions_watch_money():
		return
	_rebuild_actions()

func _actions_watch_money() -> bool: return ActionParts._actions_watch_money(self)

func _rebuild_actions() -> void: ActionParts._rebuild_actions(self)

func _choice_shortfall(option: Dictionary) -> float: return ActionParts._choice_shortfall(self, option)

func _make_choice_button(option: Dictionary, index: int) -> Button: return ActionParts._make_choice_button(self, option, index)

func _cinematic_pending() -> bool: return ActionParts._cinematic_pending(self)

func _make_call_bar(call: Dictionary) -> Control: return ActionParts._make_call_bar(self, call)

func _open_call(thread_id: String) -> void:
	if _call_overlay != null and is_instance_valid(_call_overlay): return
	var call:= engine.get_pending_call(thread_id)
	if call.is_empty(): return
	var overlay = CallOverlayScript.new()
	overlay.configure(call, engine.repository, _localized_body, _s(1.0))
	overlay.finished.connect( func() -> void:
		_call_overlay = null
		engine.acknowledge_scene(thread_id))
	_call_overlay = overlay

	overlay.follow = self
	var host:= get_parent()
	if host is Control and not host is Container:
		host.add_child(overlay)
	else:
		overlay.top_level = true
		add_child(overlay)
	overlay.move_to_front()

func call_overlay() -> Control:
	return _call_overlay if _call_overlay != null and is_instance_valid(_call_overlay) else null

func _make_composer() -> HBoxContainer: return ActionParts._make_composer(self)

func _held_index_for(thread_id: String) -> int:
	var history:= engine.get_history(thread_id)
	var last:= history.size() - 1
	if last < 0: return -1
	if last < int(_released_upto.get(thread_id, 0)): return -1
	var item: Dictionary = history[last]
	if str(item.get("kind", "")) != "message": return -1
	if bool(item.get("chosen_reply", false)): return -1
	if not _is_player(str(item.get("sender", ""))): return -1
	return last

func _held_message() -> Dictionary:
	var index:= _held_index_for(selected_thread)
	return engine.get_history(selected_thread)[index] if index >= 0 else {}

func _release_held() -> void:
	var index:= _held_index_for(selected_thread)
	if index < 0: return
	_released_upto[selected_thread] = index + 1
	_follow_latest = true
	_force_bottom = true
	refresh()

func _build_input_row(ask: Dictionary) -> void: ActionParts._build_input_row(self, ask)

func _choose_reply(index: int) -> void:
	var pending:= engine.get_pending_choice(selected_thread)
	if pending.is_empty(): return
	var options: Array = pending.get("options", [])
	if index < 0 or index >= options.size(): return
	_rewind_stack.append({
		"thread": selected_thread,
		"label": str(options[index].get("label", "")),
		"state": _capture_state(),
	})
	while _rewind_stack.size() > REWIND_DEPTH: _rewind_stack.remove_at(0)
	_follow_latest = true

	AchievementsScript.bump("story_choices")
	engine.choose(selected_thread, index)

func _rewind_to_last_choice() -> void:
	if _rewind_stack.is_empty(): return
	var entry: Dictionary = _rewind_stack.pop_back()
	selected_thread = str(entry.get("thread", selected_thread))
	_follow_latest = true
	_force_bottom = true
	_last_history_size = 0
	if not _restore_state(entry.get("state", {})): refresh()
	_trim_counts()

func _capture_state() -> Dictionary:
	if _capture_game.is_valid():
		return (_capture_game.call() as Dictionary).duplicate(true)
	return engine.snapshot().duplicate(true)

func _restore_state(state: Dictionary) -> bool:
	if state.is_empty(): return false
	if _restore_game.is_valid(): return bool(_restore_game.call(state))
	return engine.restore(state)

func _trim_counts() -> void:
	for thread_id in _released_upto.keys():
		var size:= engine.get_history(str(thread_id)).size()
		if int(_released_upto[thread_id]) > size: _released_upto[thread_id] = size
	for thread_id in _seen_counts.keys():
		var size:= engine.get_history(str(thread_id)).size()
		if int(_seen_counts[thread_id]) > size: _seen_counts[thread_id] = size

func _refresh_rewind_button() -> void:
	if rewind_button == null: return
	var available:= not _rewind_stack.is_empty()
	rewind_button.disabled = not available
	_style_tool_button(rewind_button, SURFACE, INK if available else Color(MUTED, 0.55), _t("messages.rewind", "Rewind"))
	rewind_button.tooltip_text = _t("messages.rewind_help", "Back to the choice: %s") % str(_rewind_stack[-1].get("label", "")) if available else _t("messages.rewind_none", "No choice to undo")

func _toggle_speed() -> void:
	_speed_step = (_speed_step + 1) % SPEED_STEPS.size()
	_refresh_speed_button()
	_schedule_next(true)

func _speed_factor() -> float:
	return float(SPEED_STEPS[clampi(_speed_step, 0, SPEED_STEPS.size() - 1)])

func _refresh_speed_button() -> void:
	if speed_button == null: return
	var fast:= _speed_step > 0
	var label:= "×%d" % int(_speed_factor()) if fast else _t("messages.speed", "Speed up")
	_style_tool_button(speed_button, ACCENT if fast else SURFACE, ON_ACCENT if fast else INK, label)

	if not fast:
		speed_button.tooltip_text = _t("messages.speed_help", "Make messages arrive faster")
	elif _speed_step < SPEED_STEPS.size() - 1:
		speed_button.tooltip_text = _t("messages.speed_more", "Even faster (×%d)") % int(SPEED_STEPS[_speed_step + 1])
	else:
		speed_button.tooltip_text = _t("messages.speed_off_help", "Back to the normal pace")

const AUTOSEND_DELAY:= 0.65

func _toggle_auto_send() -> void:
	UiPreferences.set_auto_send( not UiPreferences.get_auto_send())
	_refresh_autosend_button()
	_schedule_autosend()

func _refresh_autosend_button() -> void:
	if autosend_button == null: return
	var on:= UiPreferences.get_auto_send()
	_style_tool_button(autosend_button, ACCENT if on else SURFACE, ON_ACCENT if on else INK,
		_t("messages.autosend", "Auto-send"))
	autosend_button.tooltip_text = _t("messages.autosend_off_help", "Back to sending them myself") if on\
	else _t("messages.autosend_help", "Send my messages on their own")

func _schedule_autosend() -> void:
	if _autosend_timer == null or not _autosend_timer.is_inside_tree() or engine == null: return
	if not UiPreferences.get_auto_send():
		_autosend_timer.stop()
		return
	if not _autosend_timer.is_stopped(): return
	if _held_index_for(selected_thread) < 0: return

	if StoryContextScript.is_story_held(): return

	_autosend_timer.start(AUTOSEND_DELAY / _speed_factor())

func _auto_send_held() -> void:
	if engine == null or not UiPreferences.get_auto_send(): return
	if _held_index_for(selected_thread) < 0: return
	if StoryContextScript.is_story_held(): return
	_release_held()

func _schedule_next(restart:= false) -> void:
	if _advance_timer == null or not _advance_timer.is_inside_tree() or engine == null: return
	if restart: _advance_timer.stop()
	if not _advance_timer.is_stopped(): return
	if not engine.can_advance(selected_thread) or not engine.get_pending_choice(selected_thread).is_empty(): return

	if engine.is_pausing(selected_thread): return

	if _held_index_for(selected_thread) >= 0: return

	if StoryContextScript.is_story_held(): return
	_advance_timer.start(MESSAGE_DELAY / _speed_factor())

func _advance_story() -> void:
	if _advance_timer != null and not _advance_timer.is_stopped():
		_advance_timer.stop()
	if engine == null or _held_index_for(selected_thread) >= 0: return

	if StoryContextScript.is_story_held(): return
	if engine.is_pausing(selected_thread): return
	if engine.can_advance(selected_thread): engine.advance(selected_thread)

func _ring_new_messages(visible_count: int) -> void:
	if _sounded_count >= 0 and visible_count > _sounded_count:
		_play_sound("play_message")
	_sounded_count = visible_count

func _play_sound(method: String) -> void:
	var player:= get_tree().root.get_node_or_null("/root/SoundPlayer") if get_tree() != null else null
	if player != null and player.has_method(method):
		player.call(method)

func open_thread(thread_id: String) -> void:
	if engine == null or not engine.unlocked_threads.has(thread_id): return
	_select_thread(thread_id)
	refresh()

func reading_thread() -> String:
	if _responsive_compact and not _showing_conversation:
		return ""
	return selected_thread

func _select_thread(thread_id: String) -> void:
	selected_thread = thread_id

	_sounded_count = -1
	_last_history_size = engine.get_history(thread_id).size()
	_follow_latest = true
	_force_bottom = true
	_showing_conversation = true
	_apply_responsive_layout(true)
	refresh()

func _show_thread_list() -> void:
	_showing_conversation = false
	_apply_responsive_layout(true)
	refresh()

func handle_back() -> bool:
	if not _responsive_compact or not _showing_conversation: return false
	_show_thread_list()
	return true

func _on_query_changed(value: String) -> void:
	_query = value
	if engine != null: _refresh_threads()

func _is_player(profile_id: String) -> bool:
	return bool(engine.repository.get_profile(profile_id).get("player", false))

func _is_group(thread_id: String) -> bool:
	return _partners(thread_id).size() > 1

func _partners(thread_id: String) -> Array:
	var result: Array = []
	for participant in engine.repository.get_thread(thread_id).get("participants", []):
		if not _is_player(str(participant)): result.append(str(participant))
	return result

func _primary_partner(thread_id: String) -> String:
	var partners:= _partners(thread_id)
	return str(partners[0]) if not partners.is_empty() else ""

func _presence_state(thread_id: String) -> String:
	if not engine.get_pending_choice(thread_id).is_empty(): return "online"

	if engine.is_pausing(thread_id): return "online"
	if engine.can_advance(thread_id): return "online" if _next_is_from_player(thread_id) else "typing"
	return "offline"

func _is_incoming_pending() -> bool:
	if _held_index_for(selected_thread) >= 0: return false

	if engine.is_pausing(selected_thread): return false
	if not engine.can_advance(selected_thread): return false
	if not engine.get_pending_choice(selected_thread).is_empty(): return false
	return not _next_is_from_player(selected_thread)

func _next_is_from_player(thread_id: String) -> bool:
	var step: Dictionary = engine.peek_next(thread_id)
	if not str(step.get("kind", "")) in ["message", "image", "link"]: return false
	return _is_player(str(step.get("sender", "")))

func _directory() -> Node: return AccountParts._directory(self)

func _current_line() -> String: return AccountParts._current_line(self)

func _player_lines() -> Array: return AccountParts._player_lines(self)

func _line_name(device_id: String) -> String: return AccountParts._line_name(self, device_id)

func _line_detail(device_id: String) -> String: return AccountParts._line_detail(self, device_id)

func _line_label(device_id: String) -> String: return AccountParts._line_label(self, device_id)

func _refresh_account_button() -> void: AccountParts._refresh_account_button(self)

func _toggle_account_menu() -> void: AccountParts._toggle_account_menu(self)

func _switch_line(device_id: String) -> void: AccountParts._switch_line(self, device_id)

func _on_identity_input(event: InputEvent) -> void: AccountParts._on_identity_input(self, event)

func _toggle_profile_card() -> void: AccountParts._toggle_profile_card(self)

func _close_profile_card() -> void: AccountParts._close_profile_card(self)

func _open_profile_card() -> void: AccountParts._open_profile_card(self)

func _open_avatar_fullscreen(profile_id: String) -> void: AccountParts._open_avatar_fullscreen(self, profile_id)

func _thread_bio(thread_id: String) -> String: return ThreadParts._thread_bio(self, thread_id)

func _thread_preview(thread_id: String) -> String: return ThreadParts._thread_preview(self, thread_id)

func _thread_time(thread_id: String) -> String: return ThreadParts._thread_time(self, thread_id)

func _thread_badge(thread_id: String) -> String: return ThreadParts._thread_badge(self, thread_id)

func _thread_waits_on_player(thread_id: String) -> bool: return ThreadParts._thread_waits_on_player(self, thread_id)

func _localized_body(item: Dictionary) -> String:
	var raw:= TextCatalog.content_field(item, "body")
	return _expand(raw)

func _expand(text: String) -> String:

	if not text.contains("{"): return text
	var expanded:= text.replace("{player}", engine.player_first_name).replace("{mc_surname}", engine.player_last_name)

	if expanded.contains("{second_name}"):
		expanded = expanded.replace("{second_name}", _second_identity())

	for name in engine.variables:
		expanded = expanded.replace("{%s}" % str(name), str(engine.variables[name]))
	return expanded.replace("  ", " ").strip_edges() if engine.player_last_name.is_empty() else expanded

func _second_identity() -> String:
	var chosen:= SecondLineProfile.get_display_name("mc_main").strip_edges()
	return chosen if not chosen.is_empty() else _t("messages.second_line", "Second line")

func _initials(profile_id: String) -> String:

	if engine.is_profile_masked(profile_id): return "?"
	var display_name:= engine.get_profile_name(profile_id).strip_edges()
	if display_name.is_empty(): return "?"
	var parts:= display_name.split(" ", false)
	if parts.size() > 1: return (parts[0].substr(0, 1) + parts[1].substr(0, 1)).to_upper()
	return display_name.substr(0, 1).to_upper()

func _tint(profile_id: String) -> Color:
	return NAME_TINTS[absi(profile_id.hash()) % NAME_TINTS.size()]

func _avatar_texture(profile_id: String) -> Texture2D:

	var key:= profile_id + (":masked" if engine.is_profile_masked(profile_id) else "")
	if _avatar_cache.has(key): return _avatar_cache[key]
	var texture:= TextureProvider.load_texture(engine.get_profile_avatar(profile_id))
	_avatar_cache[key] = texture
	return texture

func _make_avatar(profile_id: String, side: float, surface: Color, presence:= "") -> Control:
	var avatar:= ChatAvatarScript.new()
	avatar.custom_minimum_size = Vector2(side, side)
	avatar.surface = surface
	avatar.configure(_avatar_texture(profile_id), _initials(profile_id), _tint(profile_id), presence)
	return avatar

func _bubble_max_width() -> float:

	var share:= 0.82 if _responsive_narrow else (0.74 if _chat_width < _s(720) else 0.66)
	return clampf((_chat_width - _s(46)) * share, _s(190), _s(620))

func _text_width(text: String, font_size: int) -> float:
	var font:= get_theme_default_font()
	if font == null: return float(text.length()) * font_size * 0.55
	var widest:= 0.0
	for line in text.split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
	return widest

func _stamp_width(stamp: HBoxContainer) -> float:
	var width:= 0.0
	for child in stamp.get_children():
		if child is Label: width += _text_width(child.text, _i(11)) + _s(4)
		elif child is Control: width += child.custom_minimum_size.x + _s(4)
	return width

func _build_jump_button() -> void: ViewportParts._build_jump_button(self)

var _jump_styled_for:= -1.0

func _refresh_jump_button() -> void: ViewportParts._refresh_jump_button(self)

func _pill(color: Color) -> StyleBoxFlat: return ViewportParts._pill(self, color)

func _on_scroll_moved(_value: float) -> void: ViewportParts._on_scroll_moved(self, _value)

func _on_scroll_input(event: InputEvent) -> void: ViewportParts._on_scroll_input(self, event)

func _update_follow_state() -> void: ViewportParts._update_follow_state(self)

func _on_timeline_resized() -> void: ViewportParts._on_timeline_resized(self)

func _scroll_to_bottom(retry:= true) -> void:
	_glide_active = false
	_programmatic_scroll = true
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	_programmatic_scroll = false
	_follow_latest = true

	if not retry or not is_inside_tree(): return
	await get_tree().process_frame
	if is_inside_tree(): _scroll_to_bottom(false)

func _restore_scroll(value: int) -> void: ViewportParts._restore_scroll(self, value)

func _queue_responsive_refresh() -> void:
	if not _built or _resize_refresh_pending: return
	_resize_refresh_pending = true
	call_deferred("_responsive_refresh")

func _responsive_refresh() -> void:
	_resize_refresh_pending = false
	var previous_width:= _last_responsive_width
	_apply_responsive_layout()
	if engine != null and absi(_last_responsive_width - previous_width) >= 16: refresh()

func _apply_responsive_layout(force:= false) -> void:
	if not _built or _conversation == null: return
	var width:= maxi(int(size.x), 1)
	if not force and width == _last_responsive_width: return
	_last_responsive_width = width

	var reference:= float(width) / _ui_scale
	_responsive_compact = compact_layout or reference < 900.0
	_responsive_narrow = reference < 680.0

	_tight_header = float(width) < _s(430.0)
	if _responsive_compact:

		_sidebar_panel.visible = not _showing_conversation
		_sidebar_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_sidebar_panel.custom_minimum_size.x = 0.0
		_conversation.visible = _showing_conversation
	else:
		_sidebar_panel.visible = true
		_sidebar_panel.size_flags_horizontal = Control.SIZE_FILL
		_sidebar_panel.custom_minimum_size.x = clampf(float(width) * 0.27, _s(260), _s(360))
		_conversation.visible = true
	back_button.visible = _responsive_compact
	title_label.visible = true
	_header.custom_minimum_size.y = _s(72) if _responsive_narrow else _s(82)
	_header_row.add_theme_constant_override("separation", _i(8) if _responsive_narrow else _i(12))
	_header_avatar.custom_minimum_size = Vector2(_s(40), _s(40)) if _responsive_narrow else Vector2(_s(46), _s(46))
	title_label.add_theme_font_size_override("font_size", _i(17) if _responsive_narrow else _i(19))
	subtitle_label.add_theme_font_size_override("font_size", _i(11) if _responsive_narrow else _i(12))
	_presence_label.add_theme_font_size_override("font_size", _i(11))
	var tool_height:= _s(40) if _responsive_narrow else _s(42)
	var tool_width:= _s(44) if _responsive_narrow else _s(96)

	rewind_button.custom_minimum_size = Vector2(tool_width, tool_height)
	speed_button.custom_minimum_size = Vector2(tool_width, tool_height)
	autosend_button.custom_minimum_size = Vector2(tool_width, tool_height)
	back_button.custom_minimum_size = Vector2(_s(44), tool_height)
	_style_tool_button(back_button, SURFACE, INK, "")
	var available:= float(width) - (_sidebar_panel.custom_minimum_size.x if not _responsive_compact else 0.0)
	var base_margin:= _s(10) if _responsive_narrow else (_s(16) if _responsive_compact else _s(22))
	var side_margin:= maxf(base_margin, (available - _s(CONTENT_WIDTH)) * 0.5)
	_timeline_margin.add_theme_constant_override("margin_left", int(side_margin))
	_timeline_margin.add_theme_constant_override("margin_right", int(side_margin))
	_timeline_margin.add_theme_constant_override("margin_top", _i(12) if _responsive_narrow else _i(18))
	_timeline_margin.add_theme_constant_override("margin_bottom", _i(14) if _responsive_narrow else _i(20))
	_actions_margin.add_theme_constant_override("margin_left", int(side_margin))
	_actions_margin.add_theme_constant_override("margin_right", int(side_margin))
	_chat_width = maxf(available - side_margin * 2.0, _s(180))
	action_area.add_theme_constant_override("separation", _i(6) if _responsive_narrow else _i(8))
	timeline.add_theme_constant_override("separation", _i(3))
	_style_chrome()
	_style_sidebar()
	_refresh_speed_button()
	_refresh_rewind_button()
	_refresh_autosend_button()
	# Captions differ per locale (id "Kirim otomatis" needs ~93 px at 13 px): size each
	# tool button to its own caption so the label is never wider than the button.
	for button in [rewind_button, speed_button, autosend_button]:
		button.custom_minimum_size = Vector2(_tool_button_width(button, tool_width), tool_height)

func _tool_button_width(button: Button, base_width: float) -> float:
	if not button.has_meta("caption"): return base_width
	var caption: Label = button.get_meta("caption")
	if caption == null or not caption.visible or caption.text.is_empty(): return base_width
	var needed:= _s(17.0) + _i(7) + _text_width(caption.text, _i(13)) + _s(12.0)
	return maxf(base_width, ceilf(needed))

func _s(value: float) -> float:
	return value * _ui_scale

func _i(value: float) -> int:
	return maxi(int(round(value * _ui_scale)), 1)

func _box(color: Color, radius: int, margin_x:= 0.0, margin_y:= 0.0) -> StyleBoxFlat:
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = margin_x
	box.content_margin_right = margin_x
	box.content_margin_top = margin_y
	box.content_margin_bottom = margin_y
	return box

func _style_scrollbar(bar: VScrollBar) -> void: ViewportParts._style_scrollbar(self, bar)

func _ignore_mouse(node: Node) -> void:
	if node is Control: node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children(): _ignore_mouse(child)

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
