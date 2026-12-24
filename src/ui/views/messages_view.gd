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

func _build() -> void:
	_built = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_constant_override("separation", 0)
	add_theme_stylebox_override("panel", _box(BG, 0))
	resized.connect(_queue_responsive_refresh)
	_build_sidebar()
	_build_conversation()
	_advance_timer = Timer.new()
	_advance_timer.one_shot = true
	_advance_timer.timeout.connect(_advance_story)
	add_child(_advance_timer)
	_autosend_timer = Timer.new()
	_autosend_timer.one_shot = true
	_autosend_timer.timeout.connect(_auto_send_held)
	add_child(_autosend_timer)
	_hold_timer = Timer.new()
	_hold_timer.one_shot = true
	_hold_timer.wait_time = UNSEND_HOLD_TIME
	_hold_timer.timeout.connect(_on_hold_timeout)
	add_child(_hold_timer)
	_apply_responsive_layout(true)

func _build_sidebar() -> void:
	_sidebar_panel = PanelContainer.new()
	_sidebar_panel.clip_contents = true
	var sidebar_box:= _box(SIDEBAR, 0)
	sidebar_box.border_width_right = 1
	sidebar_box.border_color = Color("000000", 0.5)
	_sidebar_panel.add_theme_stylebox_override("panel", sidebar_box)
	add_child(_sidebar_panel)

	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	_sidebar_panel.add_child(column)

	_sidebar_head = MarginContainer.new()
	column.add_child(_sidebar_head)
	_sidebar_head_column = VBoxContainer.new()
	_sidebar_head.add_child(_sidebar_head_column)
	_sidebar_heading = Label.new()
	_sidebar_heading.text = _t("messages.title", "Messages")
	_sidebar_heading.add_theme_color_override("font_color", INK)
	_sidebar_head_column.add_child(_sidebar_heading)

	_search_edit = LineEdit.new()
	_search_edit.placeholder_text = _t("messages.search", "Search a conversation")
	_search_edit.clear_button_enabled = true
	_search_edit.add_theme_color_override("font_color", INK)
	_search_edit.add_theme_color_override("font_placeholder_color", MUTED)
	_search_edit.add_theme_color_override("caret_color", ACCENT_BRIGHT)
	_search_edit.text_changed.connect(_on_query_changed)
	_sidebar_head_column.add_child(_search_edit)

	_account_button = Button.new()
	_account_button.focus_mode = Control.FOCUS_NONE
	_account_button.visible = false
	_account_button.pressed.connect(_toggle_account_menu)
	_sidebar_head_column.add_child(_account_button)

	var account_row:= HBoxContainer.new()
	account_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	account_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_account_button.add_child(account_row)

	_account_badge = Panel.new()
	_account_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account_row.add_child(_account_badge)
	_account_initial = Label.new()
	_account_initial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_account_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_account_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_account_initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_account_badge.add_child(_account_initial)

	var account_text:= VBoxContainer.new()
	account_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	account_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account_text.add_theme_constant_override("separation", 0)
	account_row.add_child(account_text)
	_account_name = Label.new()
	_account_name.clip_text = true
	_account_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_account_name.add_theme_color_override("font_color", INK)
	account_text.add_child(_account_name)
	_account_detail = Label.new()
	_account_detail.clip_text = true
	_account_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_account_detail.add_theme_color_override("font_color", MUTED)
	account_text.add_child(_account_detail)

	_account_alert = Panel.new()
	_account_alert.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_account_alert.visible = false
	account_row.add_child(_account_alert)
	_account_alert_count = Label.new()
	_account_alert_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_account_alert_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_account_alert_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_account_alert_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_account_alert.add_child(_account_alert_count)

	_account_caret = ChatGlyphScript.new()
	_account_caret.kind = "caret"
	_account_caret.color = MUTED
	_account_caret.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account_row.add_child(_account_caret)

	var list_scroll:= ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	DragScrollScript.attach(list_scroll)
	column.add_child(list_scroll)
	_style_scrollbar(list_scroll.get_v_scroll_bar())
	_sidebar_list_margin = MarginContainer.new()
	_sidebar_list_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(_sidebar_list_margin)
	thread_list = VBoxContainer.new()
	thread_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sidebar_list_margin.add_child(thread_list)

func _build_conversation() -> void:
	_conversation = VBoxContainer.new()
	_conversation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_conversation.add_theme_constant_override("separation", 0)
	add_child(_conversation)
	_build_header()

	_chat_area = Control.new()
	_chat_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_area.clip_contents = true
	_conversation.add_child(_chat_area)
	_wallpaper = ChatWallpaperScript.new()
	_wallpaper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_chat_area.add_child(_wallpaper)

	scroll = ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll.gui_input.connect(_on_scroll_input)

	DragScrollScript.attach(scroll, _update_follow_state)
	_chat_area.add_child(scroll)
	_style_scrollbar(scroll.get_v_scroll_bar())

	_mounted_thread = ""
	_threads_built_for = ""
	_mounted_from = 0
	_mounted_settled = 0
	_mounted_rows.clear()
	_mounted_head.clear()
	_typing_nodes.clear()
	scroll.get_v_scroll_bar().value_changed.connect(_on_scroll_moved)

	_timeline_margin = MarginContainer.new()
	_timeline_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_timeline_margin)
	timeline = VBoxContainer.new()

	timeline.resized.connect(_on_timeline_resized)
	timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	timeline.add_theme_constant_override("separation", _i(3))
	_timeline_margin.add_child(timeline)

	_build_jump_button()

	_actions_panel = PanelContainer.new()
	var actions_box:= _box(HEADER, 0)
	actions_box.border_width_top = 1
	actions_box.border_color = Color("000000", 0.45)
	actions_box.content_margin_top = _s(12)
	actions_box.content_margin_bottom = _s(14)
	_actions_panel.add_theme_stylebox_override("panel", actions_box)
	_conversation.add_child(_actions_panel)
	_actions_margin = MarginContainer.new()
	_actions_panel.add_child(_actions_margin)
	action_area = VBoxContainer.new()
	action_area.add_theme_constant_override("separation", _i(8))
	_actions_margin.add_child(action_area)

func _build_header() -> void:
	_header = PanelContainer.new()
	var header_box:= _box(HEADER, 0)
	header_box.border_width_bottom = 1
	header_box.border_color = Color("000000", 0.45)
	header_box.content_margin_left = _s(16)
	header_box.content_margin_right = _s(14)
	header_box.content_margin_top = _s(10)
	header_box.content_margin_bottom = _s(10)
	_header.add_theme_stylebox_override("panel", header_box)
	_conversation.add_child(_header)

	_header_row = HBoxContainer.new()
	_header.add_child(_header_row)

	back_button = _make_tool_button("back", _t("messages.back_to_threads", "Back to conversations"))
	back_button.pressed.connect(_show_thread_list)
	_header_row.add_child(back_button)

	_header_avatar = ChatAvatarScript.new()
	_header_avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header_avatar.surface = HEADER
	_header_row.add_child(_header_avatar)

	_identity = VBoxContainer.new()
	_identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_identity.add_theme_constant_override("separation", _i(3))
	_header_row.add_child(_identity)

	_identity.mouse_filter = Control.MOUSE_FILTER_STOP
	_identity.tooltip_text = _t("messages.open_profile", "View contact")
	_identity.gui_input.connect(_on_identity_input)
	_header_avatar.mouse_filter = Control.MOUSE_FILTER_STOP
	_header_avatar.tooltip_text = _t("messages.open_profile", "View contact")
	_header_avatar.gui_input.connect(_on_identity_input)

	_title_row = HBoxContainer.new()
	_title_row.add_theme_constant_override("separation", _i(10))
	_identity.add_child(_title_row)
	title_label = Label.new()
	title_label.clip_text = true
	title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_label.add_theme_color_override("font_color", INK)
	_title_row.add_child(title_label)

	_status_row = HBoxContainer.new()
	_identity.add_child(_status_row)
	var status_row:= _status_row
	_presence_pill = PanelContainer.new()
	_presence_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_presence_pill.add_theme_stylebox_override("panel", _box(Color(BG, 0.5), _i(11), _s(9), _s(3)))
	status_row.add_child(_presence_pill)
	var presence_row:= HBoxContainer.new()
	presence_row.add_theme_constant_override("separation", _i(6))
	_presence_pill.add_child(presence_row)
	_presence_dot = ChatGlyphScript.new()
	_presence_dot.kind = "dot"
	_presence_dot.color = ACCENT_BRIGHT
	_presence_dot.custom_minimum_size = Vector2(_s(9), _s(9))
	_presence_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	presence_row.add_child(_presence_dot)
	_presence_label = Label.new()
	_presence_label.add_theme_color_override("font_color", INK)
	presence_row.add_child(_presence_label)

	subtitle_label = Label.new()
	subtitle_label.visible = false
	status_row.add_child(subtitle_label)

	for child in _identity.get_children(): _ignore_mouse(child)

	var tools:= HBoxContainer.new()
	_tools_row = tools
	tools.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header_row.add_child(tools)
	rewind_button = _make_tool_button("rewind", _t("messages.rewind_hint", "Back to the last choice"))
	rewind_button.pressed.connect(_rewind_to_last_choice)
	tools.add_child(rewind_button)
	speed_button = _make_tool_button("fast", _t("messages.speed_help", "Make messages arrive faster"))
	speed_button.pressed.connect(_toggle_speed)
	tools.add_child(speed_button)
	autosend_button = _make_tool_button("send", _t("messages.autosend_help", "Send my messages on their own"))
	autosend_button.pressed.connect(_toggle_auto_send)
	tools.add_child(autosend_button)

func _make_tool_button(kind: String, hint: String) -> Button:
	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = hint
	var row:= HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", _i(7))
	button.add_child(row)
	var glyph:= ChatGlyphScript.new()
	glyph.kind = kind
	glyph.color = INK
	glyph.custom_minimum_size = Vector2(_s(17), _s(17))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var caption:= Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(caption)
	button.set_meta("glyph", glyph)
	button.set_meta("caption", caption)
	return button

func _style_chrome() -> void:
	var header_box:= _box(HEADER, 0, _s(16), _s(10))
	header_box.content_margin_right = _s(14)
	header_box.border_width_bottom = 1
	header_box.border_color = Color("000000", 0.45)
	_header.add_theme_stylebox_override("panel", header_box)
	var actions_box:= _box(HEADER, 0)
	actions_box.content_margin_top = _s(12)
	actions_box.content_margin_bottom = _s(14)
	actions_box.border_width_top = 1
	actions_box.border_color = Color("000000", 0.45)
	_actions_panel.add_theme_stylebox_override("panel", actions_box)
	_identity.add_theme_constant_override("separation", _i(3))
	_title_row.add_theme_constant_override("separation", _i(10))
	_status_row.add_theme_constant_override("separation", _i(9))
	_tools_row.add_theme_constant_override("separation", _i(8))
	_presence_pill.add_theme_stylebox_override("panel", _box(Color(BG, 0.5), _i(11), _s(9), _s(3)))
	_presence_dot.custom_minimum_size = Vector2(_s(9), _s(9))
	for button in [back_button, rewind_button, speed_button, autosend_button]:
		button.get_meta("glyph").custom_minimum_size = Vector2(_s(17), _s(17))
		button.get_child(0).add_theme_constant_override("separation", _i(7))

func _style_sidebar() -> void:

	_sidebar_head.add_theme_constant_override("margin_left", _i(16))
	_sidebar_head.add_theme_constant_override("margin_right", _i(16))
	_sidebar_head.add_theme_constant_override("margin_top", _i(18))
	_sidebar_head.add_theme_constant_override("margin_bottom", _i(10))
	_sidebar_head_column.add_theme_constant_override("separation", _i(12) if compact_layout else 16)
	_sidebar_heading.add_theme_font_size_override("font_size", _i(22) if compact_layout else 26)
	_search_edit.custom_minimum_size.y = _s(38) if compact_layout else 42
	_search_edit.add_theme_font_size_override("font_size", _i(13))
	_search_edit.add_theme_stylebox_override("normal", _box(ELEVATED, _i(19), _s(14), _s(8)))
	var search_focus:= _box(ELEVATED, _i(19), _s(14), _s(8))
	search_focus.set_border_width_all(1)
	search_focus.border_color = ACCENT
	_search_edit.add_theme_stylebox_override("focus", search_focus)
	_sidebar_list_margin.add_theme_constant_override("margin_left", _i(8))
	_sidebar_list_margin.add_theme_constant_override("margin_right", _i(8))
	_sidebar_list_margin.add_theme_constant_override("margin_bottom", _i(14))
	thread_list.add_theme_constant_override("separation", _i(2) if compact_layout else 6)

func _style_tool_button(button: Button, fill: Color, tint: Color, caption_text: String) -> void:
	var radius:= _i(21) if compact_layout else 10
	var glyph = button.get_meta("glyph")
	var caption: Label = button.get_meta("caption")
	glyph.set_color(tint)
	caption.text = caption_text
	caption.visible = not caption_text.is_empty() and not _responsive_narrow
	caption.add_theme_color_override("font_color", tint)
	caption.add_theme_font_size_override("font_size", _i(13))
	button.add_theme_stylebox_override("normal", _box(fill, radius))
	button.add_theme_stylebox_override("hover", _box(fill.lightened(0.12), radius))
	button.add_theme_stylebox_override("pressed", _box(fill.darkened(0.12), radius))

	button.add_theme_stylebox_override("disabled", _box(Color(fill, fill.a * 0.55), radius))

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

func _refresh_threads() -> void:
	_refresh_account_button()
	if not _sidebar_panel.visible: return
	if not compact_layout:
		_refresh_desktop_threads()
		return

	var signature:= _threads_signature()
	if signature == _threads_built_for: return
	_threads_built_for = signature
	_clear(thread_list)
	var needle:= _query.strip_edges().to_lower()
	var shown:= 0
	for thread_id in _threads_by_recency():
		if not needle.is_empty() and not engine.get_thread_title(thread_id).to_lower().contains(needle): continue
		thread_list.add_child(_make_thread_row(thread_id))
		shown += 1
	if shown > 0: return
	var empty:= Label.new()
	empty.text = _t("messages.no_thread", "No conversation")
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.add_theme_font_size_override("font_size", _i(13))
	empty.add_theme_color_override("font_color", MUTED)
	empty.custom_minimum_size.y = _s(60)
	thread_list.add_child(empty)

func _refresh_desktop_threads() -> void:
	var needle:= _query.strip_edges().to_lower()
	var ids:= _threads_by_recency().filter( func(id): return needle.is_empty() or engine.get_thread_title(id).to_lower().contains(needle))
	for id in _desktop_thread_rows.keys():
		var row = _desktop_thread_rows[id]
		if not is_instance_valid(row) or row.is_queued_for_deletion() or row.get_parent() != thread_list:
			_desktop_thread_rows.erase(id)
			_desktop_thread_keys.erase(id)
		elif not ids.has(id):
			thread_list.remove_child(row)
			row.queue_free()
			_desktop_thread_rows.erase(id)
			_desktop_thread_keys.erase(id)
	for child in thread_list.get_children():
		if not _desktop_thread_rows.values().has(child):
			thread_list.remove_child(child)
			child.queue_free()
	for index in ids.size():
		var id: String = ids[index]
		var partner:= _primary_partner(id)
		var key:= str([id == selected_thread, engine.get_thread_title(id), _thread_preview(id), _thread_time(id), _thread_badge(id), _thread_waits_on_player(id), _presence_state(id), _ui_scale, engine.repository.get_profile(partner), UiPreferences.get_language_id()])
		if _desktop_thread_keys.get(id, "") != key:
			if _desktop_thread_rows.has(id):
				var old: Control = _desktop_thread_rows[id]
				thread_list.remove_child(old)
				old.queue_free()
			var row:= _make_thread_row(id)
			thread_list.add_child(row)
			_desktop_thread_rows[id] = row
			_desktop_thread_keys[id] = key
		thread_list.move_child(_desktop_thread_rows[id], index)
	if ids.is_empty():
		var empty:= OsTheme.label(_t("messages.no_thread", "No conversation"), 14, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		empty.custom_minimum_size.y = 60
		thread_list.add_child(empty)

func _threads_signature() -> String:
	var parts: Array = [selected_thread, _query.strip_edges().to_lower()]
	for thread_id in _threads_by_recency():
		var id:= str(thread_id)
		parts.append("%s|%s|%s|%s|%s|%s" % [id, engine.get_thread_title(id), _thread_preview(id),
			_thread_time(id), _thread_badge(id), _presence_state(id)])
	return "\n".join(parts)

func _pending_on_line(device_id: String) -> int:
	if engine == null: return 0
	var waiting:= 0
	for thread_id in engine.unlocked_threads:
		var thread:= str(thread_id)
		var participants: Array = engine.repository.get_thread(thread).get("participants", [])
		if not participants.is_empty() and not participants.has(device_id): continue
		if not engine.get_pending_choice(thread).is_empty()\
		or not engine.get_pending_payment(thread).is_empty()\
		or engine.can_advance(thread):
			waiting += 1
	return waiting

func _pending_elsewhere() -> int:
	var waiting:= 0
	for line in _player_lines():
		if str(line) == _current_line(): continue
		waiting += _pending_on_line(str(line))
	return waiting

func _threads_for_device() -> Array:
	var device: String = _current_line()
	var kept: Array = []
	for thread_id in engine.unlocked_threads:
		var participants: Array = engine.repository.get_thread(str(thread_id)).get("participants", [])
		if participants.is_empty() or participants.has(device):
			kept.append(thread_id)
	return kept

func _threads_by_recency() -> Array:
	var ids: Array = _threads_for_device()
	ids.sort_custom( func(a, b) -> bool:
		return engine.get_activity_rank(str(a)) > engine.get_activity_rank(str(b))
	)
	return ids

func _make_thread_row(thread_id: String) -> Button:
	var selected:= thread_id == selected_thread
	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = _s(68) if compact_layout else 82
	button.add_theme_stylebox_override("normal", _box(SURFACE if selected else Color.TRANSPARENT, _i(12)))
	button.add_theme_stylebox_override("hover", _box(SURFACE if selected else ELEVATED, _i(12)))
	button.add_theme_stylebox_override("pressed", _box(SURFACE, _i(12)))
	if not compact_layout:
		var tile:= _box(Color("352047") if selected else Color.TRANSPARENT, 14)
		tile.set_border_width_all(1 if selected else 0)
		tile.border_color = Color("8055b8")
		button.add_theme_stylebox_override("normal", tile)
		if selected:
			var marker:= ColorRect.new()
			marker.color = ACCENT_BRIGHT
			marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
			OsTheme.anchor_to(marker, Control.PRESET_CENTER_LEFT, 0, -15, 3, 15)
			button.add_child(marker)
	button.pressed.connect(_select_thread.bind(thread_id))

	var row:= HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = _s(10)
	row.offset_right = - _s(12)
	row.add_theme_constant_override("separation", _i(11))
	button.add_child(row)

	var partner:= _primary_partner(thread_id)
	var avatar:= _make_avatar(partner, _s(46), SIDEBAR, _presence_state(thread_id))
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(avatar)

	var text_column:= VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_column.add_theme_constant_override("separation", _i(3))
	row.add_child(text_column)
	var name_label:= Label.new()
	name_label.text = engine.get_thread_title(thread_id)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", _i(15))
	name_label.add_theme_color_override("font_color", INK)
	text_column.add_child(name_label)
	var preview:= Label.new()
	preview.text = _thread_preview(thread_id)
	preview.clip_text = true
	preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview.add_theme_font_size_override("font_size", _i(13))
	preview.add_theme_color_override("font_color", MUTED)
	text_column.add_child(preview)

	var meta_column:= VBoxContainer.new()
	meta_column.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta_column.add_theme_constant_override("separation", _i(5))
	row.add_child(meta_column)
	var badge_text:= _thread_badge(thread_id)
	var urgent:= badge_text == "!" or badge_text == "●" or _thread_waits_on_player(thread_id)
	var stamp:= Label.new()
	stamp.text = _thread_time(thread_id)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stamp.add_theme_font_size_override("font_size", _i(11))
	stamp.add_theme_color_override("font_color", ACCENT_BRIGHT if not badge_text.is_empty() else MUTED)
	meta_column.add_child(stamp)
	if not badge_text.is_empty():
		var badge:= PanelContainer.new()
		badge.size_flags_horizontal = Control.SIZE_SHRINK_END
		badge.add_theme_stylebox_override("panel", _box(URGENT_RED if urgent else ACCENT_BRIGHT, _i(10), _s(7), _s(1)))
		var badge_label:= Label.new()
		badge_label.text = badge_text
		badge_label.add_theme_font_size_override("font_size", _i(11))
		badge_label.add_theme_color_override("font_color", ON_ACCENT)
		badge.add_child(badge_label)
		meta_column.add_child(badge)

		if _was_listing and _shown() and not selected and _badge_seen.has(thread_id)\
		and str(_badge_seen[thread_id]) != badge_text and UiPreferences.message_motion_enabled():
			_pop_badge(badge)
	_badge_seen[thread_id] = badge_text
	_ignore_mouse(row)
	return button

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

func _add_message(item: Dictionary, sender: String, show_tail: bool, animate: bool) -> void:
	var is_player:= _is_player(sender)
	var group_chat:= _is_group(selected_thread)
	var kind:= str(item.get("kind", ""))
	var is_photo:= kind == "image"
	var row:= HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)

	if is_player:
		var spring:= Control.new()
		spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(spring)
	elif group_chat and not _responsive_narrow:
		var slot:= VBoxContainer.new()
		slot.custom_minimum_size.x = _s(38)
		slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if show_tail: slot.add_child(_make_avatar(sender, _s(30), BG))
		row.add_child(slot)

	var bubble_color:= OUTGOING if is_player else INCOMING
	var tail:= ChatTailScript.new()
	tail.color = bubble_color
	tail.drawn = show_tail
	tail.mirrored = is_player
	tail.custom_minimum_size = Vector2(_s(9), _s(15))
	tail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var bubble:= PanelContainer.new()
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if is_player else Control.SIZE_SHRINK_BEGIN
	var style:= _box(bubble_color, _i(14), _s(5) if is_photo else _s(11), _s(5) if is_photo else _s(7))
	if show_tail:
		if is_player: style.corner_radius_top_right = _i(3)
		else: style.corner_radius_top_left = _i(3)
	bubble.add_theme_stylebox_override("panel", style)

	if not is_player: row.add_child(tail)
	row.add_child(bubble)
	if is_player: row.add_child(tail)

	var content:= VBoxContainer.new()
	content.add_theme_constant_override("separation", _i(3))
	bubble.add_child(content)
	if group_chat and not is_player and show_tail:
		var author:= Label.new()
		author.text = engine.get_profile_name(sender)
		author.add_theme_font_size_override("font_size", _i(13))
		author.add_theme_color_override("font_color", _tint(sender))
		content.add_child(author)

	var unsent:= bool(item.get("unsent", false)) and is_player and (kind in ["message", "image"])
	var stamp: HBoxContainer = null
	var photo: Control = null
	if unsent:
		var refs:= _add_unsent_content(content, item, is_player, is_photo, kind)
		stamp = refs.get("stamp") as HBoxContainer
		bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		stamp = _make_stamp(item, is_player)
		photo = _populate_message(content, item, is_player, stamp, is_photo, kind)
		if is_player:
			_wire_unsend_gesture(bubble, item)
			if photo != null: _wire_unsend_gesture(photo, item)
	timeline.add_child(row)
	if animate: _arrive_message(row, style, stamp, photo, is_player, kind)

func _populate_message(content: VBoxContainer, item: Dictionary, is_player: bool, stamp: HBoxContainer, is_photo: bool, kind: String) -> Control:
	if is_photo:
		var photo:= _add_photo(content, str(item.get("media_id", "")))
		stamp.size_flags_horizontal = Control.SIZE_SHRINK_END
		content.add_child(stamp)
		return photo
	_add_body(content, _localized_body(item), stamp)
	if kind == "link":
		_add_link_button(content, str(item.get("url", "")))
	if kind == "money_request":
		_add_payment_button(content, item)
	return null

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

func _add_link_button(content: VBoxContainer, url: String) -> void:
	if url.strip_edges().is_empty(): return
	var button:= Button.new()
	button.text = url
	if url.begins_with("package://shift/"):
		button.text = _t("packages.shift.start", "Mulai shift")
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", _i(14))
	button.add_theme_color_override("font_color", ACCENT_BRIGHT)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_stylebox_override("normal", _box(Color(ACCENT, 0.22), _i(9), _s(11), _s(6)))
	button.add_theme_stylebox_override("hover", _box(Color(ACCENT, 0.38), _i(9), _s(11), _s(6)))
	button.add_theme_stylebox_override("pressed", _box(Color(ACCENT, 0.5), _i(9), _s(11), _s(6)))
	button.pressed.connect( func() -> void: site_requested.emit(url))
	content.add_child(button)

var _payment_button: Button
var _payment_item: Dictionary = {}

func _add_payment_button(content: VBoxContainer, item: Dictionary) -> void:
	var amount:= float(item.get("amount", 0.0))
	var currency:= str(item.get("currency", "€"))
	var settled:= bool(item.get("settled", false))
	var paid:= bool(item.get("paid", false))

	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", _i(15))
	button.custom_minimum_size.y = _s(40)

	if settled:
		button.disabled = true
		button.text = (_t("messages.payment_paid", "Paid · %s %s") if paid\
		else _t("messages.payment_declined", "Declined · %s %s")) % [_amount_text(amount), currency]
		button.add_theme_color_override("font_disabled_color", MUTED)
		button.add_theme_stylebox_override("disabled", _box(Color(SURFACE, 0.9), _i(9), _s(11), _s(6)))
		if _payment_item.get("id", "") == item.get("id", ""):
			_payment_button = null
			_payment_item = {}
	else:
		button.add_theme_color_override("font_color", Color.WHITE)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_disabled_color", MUTED)
		button.add_theme_stylebox_override("normal", _box(ACCENT, _i(9), _s(11), _s(6)))
		button.add_theme_stylebox_override("hover", _box(ACCENT_BRIGHT, _i(9), _s(11), _s(6)))
		button.add_theme_stylebox_override("pressed", _box(ACCENT.darkened(0.15), _i(9), _s(11), _s(6)))
		button.add_theme_stylebox_override("disabled", _box(Color(SURFACE, 0.9), _i(9), _s(11), _s(6)))
		button.pressed.connect( func() -> void: payment_requested.emit(item))
		_payment_button = button
		_payment_item = item
		_style_payment_button(button, item)
	content.add_child(button)

func _payment_shortfall(item: Dictionary) -> float:
	var amount:= float(item.get("amount", 0.0))
	return maxf(amount - WalletStateScript.get_balance(_current_line()), 0.0)

func _style_payment_button(button: Button, item: Dictionary) -> void:
	if button == null or not is_instance_valid(button): return
	var currency:= str(item.get("currency", "€"))
	var missing:= _payment_shortfall(item)
	button.disabled = missing > 0.0
	if button.disabled:
		button.text = _t("messages.choice_too_poor", "You’re %s %s short") % [
			_amount_text(missing), currency]
		button.tooltip_text = _t("messages.payment_wait", "Earn enough and the button opens again on its own.")
		return
	button.text = _t("messages.payment_pay", "Pay %s %s") % [
		_amount_text(float(item.get("amount", 0.0))), currency]
	button.tooltip_text = ""

func _refresh_payment_button() -> void:
	if _payment_button == null or not is_instance_valid(_payment_button):
		_payment_button = null
		return
	if _payment_item.is_empty(): return
	_style_payment_button(_payment_button, _payment_item)

func _amount_text(amount: float) -> String:
	return "%d" % int(round(amount)) if is_equal_approx(amount, round(amount)) else "%.2f" % amount

func _add_body(content: VBoxContainer, text: String, stamp: HBoxContainer) -> void:
	var font_size:= _i(15) if _responsive_narrow else _i(16)

	if _emoji_only(text): font_size = int(round(font_size * 2.0))
	var label:= Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	var measured:= _text_width(text, font_size)
	var limit:= _bubble_max_width()
	if not text.contains("\n") and measured + _stamp_width(stamp) + _s(14) <= limit:
		var line:= HBoxContainer.new()
		line.add_theme_constant_override("separation", _i(10))
		label.custom_minimum_size.x = ceilf(measured) + 1.0
		line.add_child(label)
		stamp.size_flags_vertical = Control.SIZE_SHRINK_END
		line.add_child(stamp)
		content.add_child(line)
		return
	label.custom_minimum_size.x = minf(ceilf(measured) + 1.0, limit)
	content.add_child(label)
	stamp.size_flags_horizontal = Control.SIZE_SHRINK_END
	content.add_child(stamp)

static func _emoji_only(text: String) -> bool:
	var body:= text.strip_edges()
	if body.is_empty(): return false
	var count:= 0
	var joined:= false
	for i in body.length():
		var code:= body.unicode_at(i)
		if code == 8205:
			joined = true
			continue
		if code == 65039 or code == 65038 or code == 8419 or (code >= 127995 and code <= 127999) or (code >= 917536 and code <= 917631):
			continue
		var emoji:= code >= 126976 or (code >= 8592 and code <= 8703) or (code >= 8960 and code <= 10175)\
		or (code >= 11008 and code <= 11263) or code == 12336 or code == 12349 or code == 169 or code == 174
		if not emoji: return false
		if not joined: count += 1
		joined = false
	return count >= 1 and count <= 3

func _add_photo(content: VBoxContainer, media_id: String) -> Control:
	var record:= engine.repository.get_media(media_id)

	var texture:= TextureProvider.media_texture(record)
	var width:= clampf(_bubble_max_width() - _s(8), _s(150), _s(420))
	var photo:= ChatPhotoScript.new()
	photo.texture = texture
	photo.radius = _s(10)

	photo.custom_minimum_size = photo.fit_box(width, _s(420))
	photo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(photo)
	if TextureProvider.is_video(record):
		var badge:= Label.new()
		badge.text = "▶ " + _t("messages.video", "Video")
		badge.add_theme_font_size_override("font_size", _i(11))
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		badge.add_theme_constant_override("outline_size", _i(4))
		badge.position = Vector2(_s(8), _s(6))
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo.add_child(badge)
	if texture != null:

		photo.mouse_filter = Control.MOUSE_FILTER_STOP
		photo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		photo.tooltip_text = TextCatalog.content_field(record, "title", str(media_id))
		photo.gui_input.connect( func(event: InputEvent) -> void:
			var click:= event as InputEventMouseButton

			if click == null or click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
				return
			if Time.get_ticks_msec() < _suppress_photo_click_until:
				photo.accept_event()
				return
			photo.accept_event()
			_open_media(media_id)
		)
		return photo
	var missing:= Label.new()
	missing.text = _t("messages.media_missing", "Media unavailable")
	missing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	missing.add_theme_font_size_override("font_size", _i(12))
	missing.add_theme_color_override("font_color", MUTED)
	content.add_child(missing)
	return photo

var external_media_opener: Callable = Callable()

func _open_media(media_id: String) -> void:
	if not compact_layout and external_media_opener.is_valid() and bool(external_media_opener.call(media_id)):
		return
	var viewer: MediaViewer = MediaViewerScript.new()
	get_tree().root.add_child(viewer)
	viewer.open(engine, media_id, engine.unlocked_media.duplicate())

func _make_stamp(item: Dictionary, is_player: bool) -> HBoxContainer:
	var stamp:= HBoxContainer.new()
	stamp.add_theme_constant_override("separation", _i(4))
	stamp.size_flags_vertical = Control.SIZE_SHRINK_END
	var time_label:= Label.new()
	time_label.text = str(item.get("time", ""))
	time_label.add_theme_font_size_override("font_size", _i(11))
	time_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	stamp.add_child(time_label)
	if not is_player: return stamp
	var ticks:= ChatGlyphScript.new()
	ticks.kind = "check_double"
	ticks.color = TICK
	ticks.weight = 0.14
	ticks.custom_minimum_size = Vector2(_s(15), _s(11))
	ticks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamp.add_child(ticks)
	return stamp

func _make_typing_row() -> HBoxContainer:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	if _is_group(selected_thread) and not _responsive_narrow:
		var slot:= Control.new()
		slot.custom_minimum_size.x = _s(38)
		row.add_child(slot)
	var tail:= ChatTailScript.new()
	tail.color = INCOMING
	tail.custom_minimum_size = Vector2(_s(9), _s(15))
	tail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(tail)
	var bubble:= PanelContainer.new()
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var style:= _box(INCOMING, _i(14), _s(12), _s(10))
	style.corner_radius_top_left = _i(3)
	bubble.add_theme_stylebox_override("panel", style)
	row.add_child(bubble)
	var dots:= ChatTypingDotsScript.new()
	dots.wave = UiPreferences.message_motion_enabled()
	dots.custom_minimum_size = Vector2(_s(40), _s(18))
	bubble.add_child(dots)
	var spring:= Control.new()
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spring)
	return row

func _add_call_log(item: Dictionary) -> void:
	var pill:= PanelContainer.new()
	pill.name = "CallLog"
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", _box(ELEVATED, _i(18), _s(16), _s(9)))
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	pill.add_child(row)
	var dot:= PanelContainer.new()
	dot.custom_minimum_size = Vector2(_s(26), _s(26))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", _box(ALERT, _i(13)))
	var glyph:= CallOverlayScript.CallGlyph.new()
	glyph.kind = "cam"
	glyph.color = ON_ACCENT
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.custom_minimum_size = Vector2(_s(14), _s(14))
	dot.add_child(glyph)
	row.add_child(dot)
	var label:= Label.new()
	label.text = _call_log_text(item)
	label.add_theme_font_size_override("font_size", _i(13))
	label.add_theme_color_override("font_color", INK)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	timeline.add_child(pill)

func _call_log_text(item: Dictionary) -> String:
	var minutes:= int(item.get("minutes", 0))
	var title:= _t("call.video", "Video call")
	return _t("messages.age_minutes", "%s · %d min") % [title, minutes] if minutes > 0 else title

func _add_notice(item: Dictionary) -> void:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", _box(ELEVATED, _i(12), _s(18), _s(12)))
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", _i(4))
	card.add_child(column)
	var title:= Label.new()
	title.text = _notice_title(item).to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", _i(12))
	title.add_theme_color_override("font_color", ACCENT_BRIGHT)
	column.add_child(title)

	var body_text:= _expand(TextCatalog.content_field(item, "body"))
	if not body_text.is_empty():
		var body:= Label.new()
		body.text = body_text
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = minf(_bubble_max_width(), _s(420))
		body.add_theme_font_size_override("font_size", _i(13))
		body.add_theme_color_override("font_color", INK)
		column.add_child(body)
	timeline.add_child(card)

func _notice_title(item: Dictionary) -> String:
	var written:= TextCatalog.content_field(item, "title", str(item.get("label", ""))).strip_edges()
	if not written.is_empty():
		return written
	var title:= engine.repository.day_title(str(item.get("day_id", "")))
	if title.is_empty():
		return _t("messages.new_day", "New day")
	return _t("messages.day_end", "End of %s") % title if str(item.get("kind", "")) == "day_end" else title

func _make_divider(text: String, glyph_kind: String) -> Control:
	var pill:= PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", _box(Color(ELEVATED, 0.92), _i(10), _s(12), _s(5)))
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(7))
	pill.add_child(row)
	if not glyph_kind.is_empty():
		var glyph:= ChatGlyphScript.new()
		glyph.kind = glyph_kind
		glyph.color = MUTED
		glyph.custom_minimum_size = Vector2(_s(11), _s(11))
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(glyph)
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", _i(11))
	label.add_theme_color_override("font_color", MUTED)
	row.add_child(label)
	return pill

func _make_spacer(height: int) -> Control:
	var spacer:= Control.new()
	spacer.custom_minimum_size.y = _s(height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer

func _watching() -> bool:
	return _shown() and _conversation != null and _conversation.visible

func _shown() -> bool:
	return is_inside_tree() and is_visible_in_tree() and can_process()

func _pace() -> float:
	return 1.0 / sqrt(maxf(_speed_factor(), 1.0))

func _arrive_message(row: Control, style: StyleBoxFlat, stamp: HBoxContainer, photo: Control, is_player: bool, kind: String) -> void:
	motion_count += 1
	var pace:= _pace()
	if is_player:

		ChatMotionScript.arrive(row, 0.24 * pace, Vector2(_s(6), _s(36)), 0.9, Vector2.ONE, 1.1, 0.08 * pace)
		_play_read_receipt(stamp, pace)
	else:

		var motion = ChatMotionScript.arrive(row, 0.28 * pace, Vector2( - _s(14), _s(6)), 0.92, Vector2.ZERO, 2.0, 0.12 * pace)
		if kind == "money_request" and motion != null:
			motion.glow(style, Color(ACCENT_BRIGHT, 0.95), maxi(_i(1.5), 1))
	if photo != null and photo.has_method("play_reveal"):
		photo.play_reveal(0.38 * pace, 0.12 * pace)

func _arrive_notice(card: Control) -> void:
	if card == null: return
	motion_count += 1
	var pace:= _pace()
	var motion = ChatMotionScript.arrive(card, 0.3 * pace, Vector2(0.0, _s(6)), 0.96, Vector2(0.5, 0.5), 1.4, 0.14 * pace)
	var style:= card.get_theme_stylebox("panel") as StyleBoxFlat
	if motion != null and style != null:
		motion.glow(style, Color(ACCENT_BRIGHT, 0.95), maxi(_i(1.5), 1))

func _play_read_receipt(stamp: HBoxContainer, pace: float) -> void:
	if stamp == null or stamp.get_child_count() < 2: return
	var ticks:= stamp.get_child(stamp.get_child_count() - 1) as ChatGlyph
	if ticks == null: return

	var sent:= Color(ON_ACCENT, 0.5)
	ticks.set_kind("check")
	ticks.set_color(sent)

	var tween:= ticks.create_tween()
	tween.tween_interval(0.6 * pace)
	tween.tween_callback(ticks.set_kind.bind("check_double"))
	tween.tween_method(ticks.set_color, sent, TICK, 0.25 * pace)

func _pop_badge(badge: Control) -> void:
	motion_count += 1
	ChatMotionScript.arrive(badge, 0.2 * _pace(), Vector2.ZERO, 0.2, Vector2(0.5, 0.5), 2.4, 0.08)

func _start_glide() -> void:
	if scroll == null: return
	_glide_active = true
	_glide_from = float(scroll.scroll_vertical)
	_glide_elapsed = 0.0
	_glide_duration = GLIDE_TIME * _pace()
	_glide_last = scroll.scroll_vertical

func _step_glide(delta: float) -> void:
	if scroll == null or not is_inside_tree():
		_glide_active = false
		return
	if scroll.scroll_vertical != _glide_last:

		_glide_active = false
		return
	_glide_elapsed += delta
	var t:= clampf(_glide_elapsed / _glide_duration, 0.0, 1.0)
	var eased:= 1.0 - pow(1.0 - t, 3.0)
	var bottom:= scroll.get_v_scroll_bar().max_value - scroll.size.y
	_programmatic_scroll = true
	scroll.scroll_vertical = int(round(lerpf(_glide_from, maxf(bottom, 0.0), eased)))
	_programmatic_scroll = false
	_glide_last = scroll.scroll_vertical
	if t >= 1.0:
		_glide_active = false
		_scroll_to_bottom(false)
		_refresh_jump_button()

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

func _actions_watch_money() -> bool:
	var pending:= engine.get_pending_choice(selected_thread) if engine != null else {}
	for option in pending.get("options", []):
		if float(option.get("cost", 0.0)) > 0.0:
			return true
	return false

func _rebuild_actions() -> void:
	_wallet_revision = WalletStateScript.get_revision()
	_clear(action_area)

	var ask:= engine.get_pending_input(selected_thread)
	if not ask.is_empty():
		_build_input_row(ask)
		return
	var pending:= engine.get_pending_choice(selected_thread)

	if pending.is_empty() and _held_message().is_empty() and not engine.get_pending_call(selected_thread).is_empty():
		action_area.add_child(_make_call_bar(engine.get_pending_call(selected_thread)))
		return
	if pending.is_empty():
		action_area.add_child(_make_composer())
		return
	var options: Array = pending.get("options", [])
	var head:= UiKit.row(action_area, _i(8))
	var prompt:= UiKit.plain_label(_t("messages.pick_reply", "Pick your reply"), _i(12), MUTED)
	prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(prompt)
	head.add_child(UiKit.plain_label(_t("messages.options", "%d options") % options.size(), _i(12), MUTED))
	for index in range(options.size()):
		action_area.add_child(_make_choice_button(options[index], index))

func _choice_shortfall(option: Dictionary) -> float:
	var cost:= float(option.get("cost", 0.0))
	if cost <= 0.0:
		return 0.0
	var balance: float = WalletStateScript.get_balance(_current_line())
	return maxf(cost - balance, 0.0)

func _make_choice_button(option: Dictionary, index: int) -> Button:
	var button:= Button.new()
	button.text = _expand(TextCatalog.content_field(option, "label"))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size.y = _s(46)
	button.add_theme_font_size_override("font_size", _i(14) if _responsive_narrow else _i(15))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal:= _box(ELEVATED, _i(18), _s(16), _s(10))
	normal.content_margin_right = _s(44)
	normal.set_border_width_all(1)
	normal.border_color = SEPARATOR
	var hover:= _box(OUTGOING, _i(18), _s(16), _s(10))
	hover.content_margin_right = _s(44)
	hover.set_border_width_all(1)
	hover.border_color = ACCENT_BRIGHT
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var glyph:= ChatGlyphScript.new()
	glyph.kind = "send"
	glyph.color = MUTED
	glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
	glyph.offset_left = - _s(32)
	glyph.offset_right = - _s(17)
	glyph.offset_top = - _s(7.5)
	glyph.offset_bottom = _s(7.5)
	button.add_child(glyph)

	var shortfall:= _choice_shortfall(option)
	if shortfall > 0.0:

		var currency:= str(option.get("currency", "€"))
		button.disabled = true
		button.tooltip_text = _t("messages.choice_too_poor", "You’re %s %s short") % [
			_amount_text(shortfall), currency]
		var closed:= _box(ELEVATED, _i(18), _s(16), _s(10))
		closed.content_margin_right = _s(44)
		closed.set_border_width_all(1)
		closed.border_color = SEPARATOR
		button.add_theme_stylebox_override("disabled", closed)
		button.add_theme_color_override("font_disabled_color", MUTED)
		glyph.set_color(SEPARATOR)
		return button

	button.mouse_entered.connect( func() -> void: glyph.set_color(ACCENT_BRIGHT))
	button.mouse_exited.connect( func() -> void: glyph.set_color(MUTED))
	button.pressed.connect(_choose_reply.bind(index))
	return button

func _cinematic_pending() -> bool:
	if engine == null or selected_thread.is_empty(): return false
	if not engine.get_pending_monologue(selected_thread).is_empty(): return true
	var scene: Dictionary = engine.get_pending_scene(selected_thread)

	if str(scene.get("kind", "")) == "live_scene": return true
	if str(scene.get("kind", "")) == "vn_scene": return true
	if scene.is_empty() or str(scene.get("kind", "")) != "scene": return false
	if compact_layout: return false

	var scene_path:= str(scene.get("path", ""))
	if not scene_path.is_empty(): return ResourceLoader.exists(scene_path)
	return SceneOverlayScript.has_scene(str(scene.get("scene", "")))

func _make_call_bar(call: Dictionary) -> Control:
	var button:= Button.new()
	button.name = "CallButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, _s(56))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_stylebox_override("normal", _box(ELEVATED, _i(28)))
	button.add_theme_stylebox_override("hover", _box(SURFACE, _i(28)))
	button.add_theme_stylebox_override("pressed", _box(SURFACE.darkened(0.1), _i(28)))
	var row:= HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", _i(12))
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(row)
	var dot:= PanelContainer.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.custom_minimum_size = Vector2(_s(38), _s(38))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", _box(ALERT, _i(19), _s(10), _s(10)))
	var glyph:= CallOverlayScript.CallGlyph.new()
	glyph.kind = "cam"
	glyph.color = ON_ACCENT
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_child(glyph)
	row.add_child(dot)
	dot.pivot_offset = dot.custom_minimum_size * 0.5
	var beat:= dot.create_tween().set_loops()
	beat.tween_property(dot, "scale", Vector2.ONE * 1.12, 0.55).set_trans(Tween.TRANS_SINE)
	beat.tween_property(dot, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_SINE)
	var callee:= TextCatalog.content_field(engine.repository.get_profile(str(call.get("with", ""))), "name", "?")
	var label:= Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = _t("call.button", "Call %s") % callee
	label.add_theme_font_size_override("font_size", _i(16))
	label.add_theme_color_override("font_color", INK)
	row.add_child(label)
	var thread:= selected_thread
	button.pressed.connect( func() -> void: _open_call(thread))
	return button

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

func _make_composer() -> HBoxContainer:
	var held:= _held_message()
	var has_draft:= not held.is_empty()
	var pending_cinematic:= _cinematic_pending()
	var waiting:= engine.can_advance(selected_thread)
	var armed:= has_draft or waiting or pending_cinematic

	var ghostlink_wait:= str(engine.get_pending_wait(selected_thread).get("flag", "")).contains("ghostlink")

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	var field:= PanelContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var field_box:= _box(ELEVATED, _i(21), _s(18), _s(12))
	if has_draft:
		field_box.set_border_width_all(1)
		field_box.border_color = ACCENT
	field.add_theme_stylebox_override("panel", field_box)
	var status:= Label.new()
	if has_draft: status.text = _localized_body(held)
	elif pending_cinematic: status.text = _t("messages.continue_hint", "Take your time, then continue")
	elif waiting: status.text = _t("messages.waiting", "Waiting for a new message…")
	elif ghostlink_wait: status.text = _t("messages.ghostlink_hint", "Open GhostLink to continue")
	else: status.text = _t("messages.finished", "End of the conversation")
	status.add_theme_font_size_override("font_size", _i(14) if has_draft else _i(13))
	status.add_theme_color_override("font_color", INK if has_draft else (ACCENT_BRIGHT if ghostlink_wait else MUTED))
	status.clip_text = true
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	field.add_child(status)
	row.add_child(field)
	var send:= Button.new()
	send.focus_mode = Control.FOCUS_ALL
	send.disabled = not armed
	if has_draft:
		send.tooltip_text = _t("messages.send_help", "Send this message")
	elif pending_cinematic:
		send.tooltip_text = _t("messages.continue_help", "Continue")
	else:
		send.tooltip_text = _t("messages.receive_help", "Receive the next message")
	send.custom_minimum_size = Vector2(_s(46), _s(46))
	send.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	send.add_theme_stylebox_override("normal", _box(ACCENT, _i(23)))
	send.add_theme_stylebox_override("hover", _box(ACCENT_BRIGHT, _i(23)))
	send.add_theme_stylebox_override("pressed", _box(ACCENT.darkened(0.15), _i(23)))
	send.add_theme_stylebox_override("disabled", _box(SURFACE, _i(23)))
	var glyph:= ChatGlyphScript.new()
	glyph.kind = "send"
	glyph.color = ON_ACCENT if armed else MUTED
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph.offset_left = _s(14)
	glyph.offset_top = _s(14)
	glyph.offset_right = - _s(14)
	glyph.offset_bottom = - _s(14)
	send.add_child(glyph)
	if has_draft:
		send.pressed.connect(_release_held)
	elif pending_cinematic:
		send.pressed.connect(cinematic_requested.emit)
	else:
		send.pressed.connect(_advance_story)

	if armed:
		var dot:= Control.new()
		dot.name = "WaitingDot"
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		dot.position = Vector2(send.custom_minimum_size.x - _s(10), _s(2))
		dot.draw.connect( func() -> void: dot.draw_circle(Vector2.ZERO, _s(5), URGENT_RED))
		send.add_child(dot)
		var blink:= dot.create_tween().set_loops()
		blink.tween_property(dot, "modulate:a", 0.15, 0.55).set_trans(Tween.TRANS_SINE)
		blink.tween_property(dot, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	row.add_child(send)
	return row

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

func _build_input_row(ask: Dictionary) -> void:
	var head:= UiKit.row(action_area, _i(8))
	var prompt:= UiKit.plain_label(TextCatalog.content_field(ask, "prompt"), _i(12), MUTED)
	prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(prompt)
	var row:= UiKit.row(action_area, _i(8))
	var field:= LineEdit.new()
	field.placeholder_text = str(ask.get("default", ""))
	field.max_length = int(ask.get("max_length", 60))
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = _s(40.0)
	field.add_theme_font_size_override("font_size", _i(14))
	field.add_theme_color_override("font_color", INK)
	field.add_theme_color_override("font_placeholder_color", MUTED)
	field.add_theme_stylebox_override("normal", _box(Color(ACCENT, 0.12), _i(9), _s(11), _s(6)))
	field.add_theme_stylebox_override("focus", _box(Color(ACCENT, 0.24), _i(9), _s(11), _s(6)))
	row.add_child(field)
	var send:= Button.new()
	send.text = _t("messages.send_input", "Send")
	send.focus_mode = Control.FOCUS_ALL
	send.custom_minimum_size = Vector2(_s(96.0), _s(40.0))
	send.add_theme_font_size_override("font_size", _i(14))
	send.add_theme_color_override("font_color", INK)
	send.add_theme_stylebox_override("normal", _box(Color(ACCENT, 0.32), _i(9), _s(11), _s(6)))
	send.add_theme_stylebox_override("hover", _box(Color(ACCENT, 0.46), _i(9), _s(11), _s(6)))
	send.add_theme_stylebox_override("pressed", _box(Color(ACCENT, 0.58), _i(9), _s(11), _s(6)))
	var submit:= func() -> void:
		var text:= field.text.strip_edges()
		if text.is_empty(): text = str(ask.get("default", ""))
		if text.is_empty(): return
		_follow_latest = true
		engine.answer_input(selected_thread, text)
	send.pressed.connect(submit)
	field.text_submitted.connect( func(_typed: String) -> void: submit.call())
	row.add_child(send)
	field.call_deferred("grab_focus")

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

func _directory() -> Node:

	if not is_inside_tree(): return null
	var tree:= get_tree()
	return tree.root.get_node_or_null("DeviceDirectory") if tree != null and tree.root != null else null

func _current_line() -> String:
	var directory:= _directory()
	return str(directory.current_device_id()) if directory != null else "mc_main"

func _player_lines() -> Array:
	var lines: Array = ["mc_main"]
	if SecondLineProfile.is_configured("mc_main"):
		lines.append("mc_second")
	return lines

func _line_name(device_id: String) -> String:
	if device_id == "mc_second":
		var shown:= SecondLineProfile.get_display_name("mc_main").strip_edges()
		return shown if not shown.is_empty() else _t("messages.second_line", "Second line")
	return engine.get_profile_name("mc_main")

func _line_detail(device_id: String) -> String:
	if device_id == "mc_second":
		var number:= SecondLineProfile.get_number("mc_main").strip_edges()
		return number if not number.is_empty() else _t("messages.second_line_hint", "quiet line")
	return _t("messages.main_line", "main line")

func _line_label(device_id: String) -> String:
	return "%s · %s" % [_line_name(device_id), _line_detail(device_id)]

func _refresh_account_button() -> void:
	if _account_button == null: return
	var lines:= _player_lines()
	_account_button.visible = lines.size() > 1
	if not _account_button.visible: return

	var active:= _current_line()
	var second:= active == "mc_second"

	var tint:= Color("3ddc84") if second else ACCENT_BRIGHT

	_account_button.tooltip_text = _t("messages.switch_account", "Switch account")
	var pad:= _s(9)

	_account_button.custom_minimum_size.y = _s(30) + pad * 2.0
	_account_button.add_theme_stylebox_override("normal", _box(ELEVATED, _i(13), _s(11), pad))
	var hover:= _box(Color(tint, 0.16), _i(13), _s(11), pad)
	hover.border_width_left = 1
	hover.border_width_right = 1
	hover.border_width_top = 1
	hover.border_width_bottom = 1
	hover.border_color = Color(tint, 0.5)
	_account_button.add_theme_stylebox_override("hover", hover)
	_account_button.add_theme_stylebox_override("pressed", _box(Color(tint, 0.26), _i(13), _s(11), pad))

	var side:= _s(30)
	_account_badge.custom_minimum_size = Vector2(side, side)
	_account_badge.add_theme_stylebox_override("panel", _box(Color(tint, 0.24), int(side * 0.5)))
	_account_initial.text = "2" if second else engine.get_profile_name("mc_main").substr(0, 1).to_upper()
	_account_initial.add_theme_font_size_override("font_size", _i(14))
	_account_initial.add_theme_color_override("font_color", tint)

	_account_name.text = _line_name(active)
	_account_name.add_theme_font_size_override("font_size", _i(14))
	_account_detail.text = _line_detail(active)
	_account_detail.add_theme_font_size_override("font_size", _i(11))
	_account_caret.color = MUTED
	_account_caret.custom_minimum_size = Vector2(_s(13), _s(13))

	var elsewhere:= _pending_elsewhere()
	if _account_alert != null:
		_account_alert.visible = elsewhere > 0
		var dot:= _s(20)
		_account_alert.custom_minimum_size = Vector2(dot, dot)
		_account_alert.add_theme_stylebox_override("panel", _box(ALERT, int(dot * 0.5)))
		_account_alert_count.text = str(elsewhere)
		_account_alert_count.add_theme_font_size_override("font_size", _i(11))
		_account_alert_count.add_theme_color_override("font_color", Color.WHITE)
		_account_button.tooltip_text = _t("messages.switch_alert", "Something is happening on your other number") if elsewhere > 0\
			else _t("messages.switch_account", "Switch account")

	var row:= _account_button.get_child(0)
	if row is HBoxContainer:
		(row as HBoxContainer).add_theme_constant_override("separation", _s(10))
		var margin:= _s(11)
		(row as HBoxContainer).offset_left = margin
		(row as HBoxContainer).offset_right = - margin
		(row as HBoxContainer).offset_top = pad
		(row as HBoxContainer).offset_bottom = - pad

func _toggle_account_menu() -> void:
	if _account_menu != null and is_instance_valid(_account_menu):
		_account_menu.queue_free()
	_account_menu = PopupMenu.new()
	add_child(_account_menu)

	# PopupMenu is its own embedded window: it ignores the phone shell's scale.
	# Shrink its metrics by the view's scale so it matches the surrounding UI.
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
	_account_menu.add_theme_stylebox_override("panel", panel)
	_account_menu.add_theme_stylebox_override("hover", _box(Color(ACCENT, 0.3), maxi(int(round(_i(9) * sv)), 1), _s(8) * sv, pad))
	_account_menu.add_theme_color_override("font_color", INK)
	_account_menu.add_theme_color_override("font_hover_color", Color.WHITE)
	_account_menu.add_theme_color_override("font_accelerator_color", MUTED)
	_account_menu.add_theme_font_size_override("font_size", font_px)
	_account_menu.add_theme_constant_override("v_separation", maxi(int(round(_s(4) * sv)), 0))

	var lines:= _player_lines()
	for index in lines.size():
		var id:= str(lines[index])

		var waiting:= _pending_on_line(id)
		var label:= _line_label(id)
		if waiting > 0 and id != _current_line():
			label = "%s  ● %d" % [label, waiting]
		_account_menu.add_item(label, index)
		_account_menu.set_item_as_checkable(index, true)
		_account_menu.set_item_checked(index, id == _current_line())
	_account_menu.id_pressed.connect( func(id: int) -> void:
		_switch_line(str(lines[id]))
	)
	_account_menu.popup(Rect2i(
		Vector2i(_account_button.get_global_rect().position) + Vector2i(0, maxi(int(round(_account_button.size.y * sv)), 0)),
		Vector2i(maxi(int(round(maxf(_account_button.size.x, 220.0) * sv)), 60), 0)
	))

func _switch_line(device_id: String) -> void:
	if device_id == _current_line(): return
	var directory:= _directory()
	if directory == null: return
	_line_selection[_current_line()] = selected_thread
	directory.select_device(device_id)

	var remembered:= str(_line_selection.get(device_id, ""))
	var mine: Array = _threads_for_device()
	if mine.has(remembered):
		selected_thread = remembered
	else:
		var recent:= _threads_by_recency()
		selected_thread = str(recent[0]) if not recent.is_empty() else ""
	refresh()

func _on_identity_input(event: InputEvent) -> void:

	if not UiKit.is_tap(event): return
	_toggle_profile_card()

func _toggle_profile_card() -> void:
	if _profile_card != null and is_instance_valid(_profile_card):
		_close_profile_card()
		return
	_open_profile_card()

func _close_profile_card() -> void:
	if _profile_card == null or not is_instance_valid(_profile_card): return
	var card:= _profile_card
	_profile_card = null
	var tween:= create_tween()
	tween.tween_property(card, "modulate:a", 0.0, 0.14)
	tween.tween_callback(card.queue_free)

func _open_profile_card() -> void:
	if _chat_area == null or selected_thread.is_empty(): return
	var partner:= _primary_partner(selected_thread)
	if partner.is_empty(): return

	_profile_card = Control.new()
	_profile_card.name = "ProfileCard"
	_profile_card.set_meta("thread", selected_thread)
	_profile_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_profile_card.mouse_filter = Control.MOUSE_FILTER_STOP
	_chat_area.add_child(_profile_card)

	var scrim:= ColorRect.new()
	scrim.color = Color(0.02, 0.015, 0.05, 0.68)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect( func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			_close_profile_card()
	)
	_profile_card.add_child(scrim)

	var centre:= CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_profile_card.add_child(centre)

	var panel:= PanelContainer.new()
	panel.custom_minimum_size.x = minf(_s(340), maxf(size.x - _s(60), _s(240)))
	var style:= _box(SURFACE, _i(20))
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(ACCENT, 0.45)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = _i(22)
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)

	var margin:= MarginContainer.new()
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, _s(26))
	margin.add_theme_constant_override("margin_top", _s(28))
	margin.add_theme_constant_override("margin_bottom", _s(22))
	panel.add_child(margin)

	var column:= VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", _s(12))
	margin.add_child(column)

	var portrait:= ChatAvatarScript.new()
	portrait.custom_minimum_size = Vector2(_s(108), _s(108))
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.configure(_avatar_texture(partner), _initials(partner), _tint(partner), _presence_state(selected_thread))

	portrait.mouse_filter = Control.MOUSE_FILTER_STOP
	portrait.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var partner_id:= partner
	portrait.gui_input.connect( func(event: InputEvent) -> void:
		if UiKit.is_tap(event): _open_avatar_fullscreen(partner_id))
	column.add_child(portrait)

	var name_label:= Label.new()
	name_label.text = engine.get_profile_name(partner)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", _i(21))
	name_label.add_theme_color_override("font_color", INK)
	column.add_child(name_label)

	var bio:= _expand(_thread_bio(selected_thread))
	if not bio.is_empty():
		var bio_label:= Label.new()
		bio_label.text = bio
		bio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bio_label.add_theme_font_size_override("font_size", _i(14))
		bio_label.add_theme_color_override("font_color", MUTED)
		column.add_child(bio_label)

	var close:= Button.new()
	close.text = _t("messages.close_profile", "Close")
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size.y = _s(38)
	close.add_theme_font_size_override("font_size", _i(13))

	close.add_theme_stylebox_override("normal", _box(ELEVATED, _i(12)))
	close.add_theme_stylebox_override("hover", _box(ELEVATED.lightened(0.08), _i(12)))
	close.add_theme_stylebox_override("pressed", _box(ELEVATED.darkened(0.2), _i(12)))
	close.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		close.add_theme_color_override(state, INK)
	close.pressed.connect(_close_profile_card)
	column.add_child(close)

	_profile_card.modulate.a = 0.0
	create_tween().tween_property(_profile_card, "modulate:a", 1.0, 0.16)

func _open_avatar_fullscreen(profile_id: String) -> void:
	var texture:= _avatar_texture(profile_id)
	if texture == null: return
	var veil:= Button.new()
	veil.name = "AvatarViewer"
	veil.flat = true
	veil.focus_mode = Control.FOCUS_NONE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(0.01, 0.008, 0.03, 0.9)
	for state in ["normal", "hover", "pressed", "focus"]:
		veil.add_theme_stylebox_override(state, style)
	var picture:= TextureRect.new()
	picture.texture = texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = _s(24)
	picture.offset_top = _s(24)
	picture.offset_right = - _s(24)
	picture.offset_bottom = - _s(24)
	veil.add_child(picture)

	veil.gui_input.connect( func(event: InputEvent) -> void:
		if UiKit.is_tap(event):
			veil.accept_event()
			veil.queue_free())
	get_tree().root.add_child(veil)

func _thread_bio(thread_id: String) -> String:
	var partners:= _partners(thread_id)
	if partners.size() > 1:
		var names: Array[String] = []
		for partner in partners: names.append(engine.get_profile_name(str(partner)))
		names.append(_t("messages.you", "you"))
		return ", ".join(names)
	if partners.is_empty(): return ""
	var profile:= engine.repository.get_profile(str(partners[0]))
	return TextCatalog.content_field(profile, "bio")

func _thread_preview(thread_id: String) -> String:
	var history:= engine.get_history(thread_id)

	var held:= _held_index_for(thread_id)
	var end:= held if held >= 0 else history.size()
	if end == 0: return _t("messages.new_thread", "New conversation")
	var item: Dictionary = history[end - 1]
	var kind:= str(item.get("kind", ""))
	if kind in ["day_card", "day_end", "notice"]:
		return _notice_title(item)
	if kind == "call_log":
		return _call_log_text(item)
	var prefix:= _t("messages.you_prefix", "You: ") if _is_player(str(item.get("sender", ""))) else ""
	if bool(item.get("unsent", false)):
		return prefix + _t("messages.unsent", "This message was unsent")
	if kind == "image":
		if TextureProvider.is_video(engine.repository.get_media(str(item.get("media_id", "")))):
			return prefix + _t("messages.video", "Video")
		return prefix + _t("messages.photo", "Photo")
	return prefix + _localized_body(item).replace("\n", " ")

func _thread_time(thread_id: String) -> String:
	var history:= engine.get_history(thread_id)
	return str(history[-1].get("time", "")) if not history.is_empty() else ""

func _thread_badge(thread_id: String) -> String:
	if not engine.get_pending_choice(thread_id).is_empty(): return "!"
	var unread:= engine.get_history(thread_id).size() - int(_seen_counts.get(thread_id, 0))
	if unread > 0: return str(unread)

	return "●" if _thread_waits_on_player(thread_id) else ""

func _thread_waits_on_player(thread_id: String) -> bool:
	if not engine.get_pending_choice(thread_id).is_empty(): return true
	if not engine.get_pending_payment(thread_id).is_empty(): return true
	if not engine.get_pending_link(thread_id).is_empty(): return true
	if not engine.get_pending_input(thread_id).is_empty(): return true
	if _held_index_for(thread_id) >= 0: return true
	return engine.can_advance(thread_id)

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

func _build_jump_button() -> void:
	_jump_button = Button.new()
	_jump_button.name = "JumpToLatest"
	_jump_button.text = _t("messages.jump_latest", "Back to latest")
	_jump_button.focus_mode = Control.FOCUS_NONE
	_jump_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_jump_button.visible = false
	_jump_button.pressed.connect( func() -> void:
		_follow_latest = true
		_scroll_to_bottom())
	_chat_area.add_child(_jump_button)

var _jump_styled_for:= -1.0

func _refresh_jump_button() -> void:
	if _jump_button == null or scroll == null: return
	if _jump_styled_for != _ui_scale:
		_jump_styled_for = _ui_scale
		_jump_button.add_theme_font_size_override("font_size", _i(13))
		_jump_button.add_theme_color_override("font_color", INK)
		_jump_button.add_theme_color_override("font_hover_color", Color.WHITE)
		_jump_button.add_theme_stylebox_override("normal", _pill(SURFACE))
		_jump_button.add_theme_stylebox_override("hover", _pill(ELEVATED))
		_jump_button.add_theme_stylebox_override("pressed", _pill(ELEVATED))
	var bar:= scroll.get_v_scroll_bar()
	var away:= bar.max_value - scroll.scroll_vertical - scroll.size.y

	_jump_button.visible = away > _s(120) and not _glide_active
	if not _jump_button.visible: return
	_jump_button.reset_size()
	_jump_button.position = Vector2(
		_chat_area.size.x - _jump_button.size.x - _s(18),
		_chat_area.size.y - _jump_button.size.y - _s(14))

func _pill(color: Color) -> StyleBoxFlat:
	var box:= _box(color, _i(18), _s(14), _s(7))
	box.set_border_width_all(1)
	box.border_color = Color(SEPARATOR, 0.9)

	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = int(_s(8))
	return box

func _on_scroll_moved(_value: float) -> void:
	_refresh_jump_button()
	if _programmatic_scroll or _loading_older or _mounted_from <= 0: return
	if scroll.scroll_vertical <= WINDOW_TRIGGER: _load_older()

func _on_scroll_input(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		call_deferred("_update_follow_state")

func _update_follow_state() -> void:
	if _programmatic_scroll: return
	var bar:= scroll.get_v_scroll_bar()
	_follow_latest = scroll.scroll_vertical >= bar.max_value - scroll.size.y - _s(48)

func _on_timeline_resized() -> void:

	if _glide_active: return
	if not _follow_latest or _loading_older or _programmatic_scroll: return
	if scroll == null or not is_inside_tree(): return
	call_deferred("_scroll_to_bottom", false)

func _scroll_to_bottom(retry:= true) -> void:
	_glide_active = false
	_programmatic_scroll = true
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)
	_programmatic_scroll = false
	_follow_latest = true

	if not retry or not is_inside_tree(): return
	await get_tree().process_frame
	if is_inside_tree(): _scroll_to_bottom(false)

func _restore_scroll(value: int) -> void:
	_programmatic_scroll = true
	scroll.scroll_vertical = value
	_programmatic_scroll = false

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

func _style_scrollbar(bar: VScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	bar.add_theme_stylebox_override("grabber", _box(Color("ffffff", 0.16), _i(4)))
	bar.add_theme_stylebox_override("grabber_highlight", _box(Color("ffffff", 0.28), _i(4)))
	bar.add_theme_stylebox_override("grabber_pressed", _box(ACCENT, _i(4)))

func _ignore_mouse(node: Node) -> void:
	if node is Control: node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children(): _ignore_mouse(child)

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()
