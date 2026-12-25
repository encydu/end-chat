extends RefCounted
## Chrome/sidebar/conversation/header build + chrome styling - split out of messages_view.gd (R3 refactor, behaviour unchanged).
## Static builders take the MessagesView host as their first parameter (`host`).

const ChatAvatarScript = preload("res://src/ui/chat/chat_avatar.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")
const ChatWallpaperScript = preload("res://src/ui/chat/chat_wallpaper.gd")
const DragScrollScript = preload("res://src/ui/drag_scroll.gd")
const BG:= Color("0e0a17")
const SIDEBAR:= Color("140e21")
const HEADER:= Color("1d1531")
const ELEVATED:= Color("181128")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const UNSEND_HOLD_TIME:= 0.45

static func _build(host) -> void:
	host._built = true
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_theme_constant_override("separation", 0)
	host.add_theme_stylebox_override("panel", host._box(BG, 0))
	host.resized.connect(host._queue_responsive_refresh)
	host._build_sidebar()
	host._build_conversation()
	host._advance_timer = Timer.new()
	host._advance_timer.one_shot = true
	host._advance_timer.timeout.connect(host._advance_story)
	host.add_child(host._advance_timer)
	host._autosend_timer = Timer.new()
	host._autosend_timer.one_shot = true
	host._autosend_timer.timeout.connect(host._auto_send_held)
	host.add_child(host._autosend_timer)
	host._hold_timer = Timer.new()
	host._hold_timer.one_shot = true
	host._hold_timer.wait_time = UNSEND_HOLD_TIME
	host._hold_timer.timeout.connect(host._on_hold_timeout)
	host.add_child(host._hold_timer)
	host._apply_responsive_layout(true)

static func _build_sidebar(host) -> void:
	host._sidebar_panel = PanelContainer.new()
	host._sidebar_panel.clip_contents = true
	var sidebar_box = host._box(SIDEBAR, 0)
	sidebar_box.border_width_right = 1
	sidebar_box.border_color = Color("000000", 0.5)
	host._sidebar_panel.add_theme_stylebox_override("panel", sidebar_box)
	host.add_child(host._sidebar_panel)

	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	host._sidebar_panel.add_child(column)

	host._sidebar_head = MarginContainer.new()
	column.add_child(host._sidebar_head)
	host._sidebar_head_column = VBoxContainer.new()
	host._sidebar_head.add_child(host._sidebar_head_column)
	host._sidebar_heading = Label.new()
	host._sidebar_heading.text = host._t("messages.title", "Messages")
	host._sidebar_heading.add_theme_color_override("font_color", INK)
	host._sidebar_head_column.add_child(host._sidebar_heading)

	host._search_edit = LineEdit.new()
	host._search_edit.placeholder_text = host._t("messages.search", "Search a conversation")
	host._search_edit.clear_button_enabled = true
	host._search_edit.add_theme_color_override("font_color", INK)
	host._search_edit.add_theme_color_override("font_placeholder_color", MUTED)
	host._search_edit.add_theme_color_override("caret_color", ACCENT_BRIGHT)
	host._search_edit.text_changed.connect(host._on_query_changed)
	host._sidebar_head_column.add_child(host._search_edit)

	host._account_button = Button.new()
	host._account_button.focus_mode = Control.FOCUS_NONE
	host._account_button.visible = false
	host._account_button.pressed.connect(host._toggle_account_menu)
	host._sidebar_head_column.add_child(host._account_button)

	var account_row:= HBoxContainer.new()
	account_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	account_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._account_button.add_child(account_row)

	host._account_badge = Panel.new()
	host._account_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account_row.add_child(host._account_badge)
	host._account_initial = Label.new()
	host._account_initial.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._account_initial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._account_initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host._account_initial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._account_badge.add_child(host._account_initial)

	var account_text:= VBoxContainer.new()
	account_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	account_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account_text.add_theme_constant_override("separation", 0)
	account_row.add_child(account_text)
	host._account_name = Label.new()
	host._account_name.clip_text = true
	host._account_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._account_name.add_theme_color_override("font_color", INK)
	account_text.add_child(host._account_name)
	host._account_detail = Label.new()
	host._account_detail.clip_text = true
	host._account_detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host._account_detail.add_theme_color_override("font_color", MUTED)
	account_text.add_child(host._account_detail)

	host._account_alert = Panel.new()
	host._account_alert.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._account_alert.visible = false
	account_row.add_child(host._account_alert)
	host._account_alert_count = Label.new()
	host._account_alert_count.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._account_alert_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host._account_alert_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host._account_alert_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._account_alert.add_child(host._account_alert_count)

	host._account_caret = ChatGlyphScript.new()
	host._account_caret.kind = "caret"
	host._account_caret.color = MUTED
	host._account_caret.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	account_row.add_child(host._account_caret)

	var list_scroll:= ScrollContainer.new()
	list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	DragScrollScript.attach(list_scroll)
	column.add_child(list_scroll)
	host._style_scrollbar(list_scroll.get_v_scroll_bar())
	host._sidebar_list_margin = MarginContainer.new()
	host._sidebar_list_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(host._sidebar_list_margin)
	host.thread_list = VBoxContainer.new()
	host.thread_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._sidebar_list_margin.add_child(host.thread_list)

static func _build_conversation(host) -> void:
	host._conversation = VBoxContainer.new()
	host._conversation.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._conversation.add_theme_constant_override("separation", 0)
	host.add_child(host._conversation)
	host._build_header()

	host._chat_area = Control.new()
	host._chat_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._chat_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._chat_area.clip_contents = true
	host._conversation.add_child(host._chat_area)
	host._wallpaper = ChatWallpaperScript.new()
	host._wallpaper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._chat_area.add_child(host._wallpaper)

	host.scroll = ScrollContainer.new()
	host.scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	host.scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	host.scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	host.scroll.gui_input.connect(host._on_scroll_input)

	DragScrollScript.attach(host.scroll, host._update_follow_state)
	host._chat_area.add_child(host.scroll)
	host._style_scrollbar(host.scroll.get_v_scroll_bar())

	host._mounted_thread = ""
	host._threads_built_for = ""
	host._mounted_from = 0
	host._mounted_settled = 0
	host._mounted_rows.clear()
	host._mounted_head.clear()
	host._typing_nodes.clear()
	host.scroll.get_v_scroll_bar().value_changed.connect(host._on_scroll_moved)

	host._timeline_margin = MarginContainer.new()
	host._timeline_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.scroll.add_child(host._timeline_margin)
	host.timeline = VBoxContainer.new()

	host.timeline.resized.connect(host._on_timeline_resized)
	host.timeline.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.timeline.add_theme_constant_override("separation", host._i(3))
	host._timeline_margin.add_child(host.timeline)

	host._build_jump_button()

	host._actions_panel = PanelContainer.new()
	var actions_box = host._box(HEADER, 0)
	actions_box.border_width_top = 1
	actions_box.border_color = Color("000000", 0.45)
	actions_box.content_margin_top = host._s(12)
	actions_box.content_margin_bottom = host._s(14)
	host._actions_panel.add_theme_stylebox_override("panel", actions_box)
	host._conversation.add_child(host._actions_panel)
	host._actions_margin = MarginContainer.new()
	host._actions_panel.add_child(host._actions_margin)
	host.action_area = VBoxContainer.new()
	host.action_area.add_theme_constant_override("separation", host._i(8))
	host._actions_margin.add_child(host.action_area)

static func _build_header(host) -> void:
	host._header = PanelContainer.new()
	var header_box = host._box(HEADER, 0)
	header_box.border_width_bottom = 1
	header_box.border_color = Color("000000", 0.45)
	header_box.content_margin_left = host._s(16)
	header_box.content_margin_right = host._s(14)
	header_box.content_margin_top = host._s(10)
	header_box.content_margin_bottom = host._s(10)
	host._header.add_theme_stylebox_override("panel", header_box)
	host._conversation.add_child(host._header)

	host._header_row = HBoxContainer.new()
	host._header.add_child(host._header_row)

	host.back_button = host._make_tool_button("back", host._t("messages.back_to_threads", "Back to conversations"))
	host.back_button.pressed.connect(host._show_thread_list)
	host._header_row.add_child(host.back_button)

	host._header_avatar = ChatAvatarScript.new()
	host._header_avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._header_avatar.surface = HEADER
	host._header_row.add_child(host._header_avatar)

	host._identity = VBoxContainer.new()
	host._identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._identity.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._identity.add_theme_constant_override("separation", host._i(3))
	host._header_row.add_child(host._identity)

	host._identity.mouse_filter = Control.MOUSE_FILTER_STOP
	host._identity.tooltip_text = host._t("messages.open_profile", "View contact")
	host._identity.gui_input.connect(host._on_identity_input)
	host._header_avatar.mouse_filter = Control.MOUSE_FILTER_STOP
	host._header_avatar.tooltip_text = host._t("messages.open_profile", "View contact")
	host._header_avatar.gui_input.connect(host._on_identity_input)

	host._title_row = HBoxContainer.new()
	host._title_row.add_theme_constant_override("separation", host._i(10))
	host._identity.add_child(host._title_row)
	host.title_label = Label.new()
	host.title_label.clip_text = true
	host.title_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	host.title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.title_label.add_theme_color_override("font_color", INK)
	host._title_row.add_child(host.title_label)

	host._status_row = HBoxContainer.new()
	host._identity.add_child(host._status_row)
	var status_row = host._status_row
	host._presence_pill = PanelContainer.new()
	host._presence_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._presence_pill.add_theme_stylebox_override("panel", host._box(Color(BG, 0.5), host._i(11), host._s(9), host._s(3)))
	status_row.add_child(host._presence_pill)
	var presence_row:= HBoxContainer.new()
	presence_row.add_theme_constant_override("separation", host._i(6))
	host._presence_pill.add_child(presence_row)
	host._presence_dot = ChatGlyphScript.new()
	host._presence_dot.kind = "dot"
	host._presence_dot.color = ACCENT_BRIGHT
	host._presence_dot.custom_minimum_size = Vector2(host._s(9), host._s(9))
	host._presence_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	presence_row.add_child(host._presence_dot)
	host._presence_label = Label.new()
	host._presence_label.add_theme_color_override("font_color", INK)
	presence_row.add_child(host._presence_label)

	host.subtitle_label = Label.new()
	host.subtitle_label.visible = false
	status_row.add_child(host.subtitle_label)

	for child in host._identity.get_children(): host._ignore_mouse(child)

	var tools:= HBoxContainer.new()
	host._tools_row = tools
	tools.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host._header_row.add_child(tools)
	host.rewind_button = host._make_tool_button("rewind", host._t("messages.rewind_hint", "Back to the last choice"))
	host.rewind_button.pressed.connect(host._rewind_to_last_choice)
	tools.add_child(host.rewind_button)
	host.speed_button = host._make_tool_button("fast", host._t("messages.speed_help", "Make messages arrive faster"))
	host.speed_button.pressed.connect(host._toggle_speed)
	tools.add_child(host.speed_button)
	host.autosend_button = host._make_tool_button("send", host._t("messages.autosend_help", "Send my messages on their own"))
	host.autosend_button.pressed.connect(host._toggle_auto_send)
	tools.add_child(host.autosend_button)

static func _make_tool_button(host, kind: String, hint: String) -> Button:
	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.tooltip_text = hint
	var row:= HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", host._i(7))
	button.add_child(row)
	var glyph:= ChatGlyphScript.new()
	glyph.kind = kind
	glyph.color = INK
	glyph.custom_minimum_size = Vector2(host._s(17), host._s(17))
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glyph)
	var caption:= Label.new()
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(caption)
	button.set_meta("glyph", glyph)
	button.set_meta("caption", caption)
	return button

static func _style_chrome(host) -> void:
	var header_box = host._box(HEADER, 0, host._s(16), host._s(10))
	header_box.content_margin_right = host._s(14)
	header_box.border_width_bottom = 1
	header_box.border_color = Color("000000", 0.45)
	host._header.add_theme_stylebox_override("panel", header_box)
	var actions_box = host._box(HEADER, 0)
	actions_box.content_margin_top = host._s(12)
	actions_box.content_margin_bottom = host._s(14)
	actions_box.border_width_top = 1
	actions_box.border_color = Color("000000", 0.45)
	host._actions_panel.add_theme_stylebox_override("panel", actions_box)
	host._identity.add_theme_constant_override("separation", host._i(3))
	host._title_row.add_theme_constant_override("separation", host._i(10))
	host._status_row.add_theme_constant_override("separation", host._i(9))
	host._tools_row.add_theme_constant_override("separation", host._i(8))
	host._presence_pill.add_theme_stylebox_override("panel", host._box(Color(BG, 0.5), host._i(11), host._s(9), host._s(3)))
	host._presence_dot.custom_minimum_size = Vector2(host._s(9), host._s(9))
	for button in [host.back_button, host.rewind_button, host.speed_button, host.autosend_button]:
		button.get_meta("glyph").custom_minimum_size = Vector2(host._s(17), host._s(17))
		button.get_child(0).add_theme_constant_override("separation", host._i(7))

static func _style_sidebar(host) -> void:

	host._sidebar_head.add_theme_constant_override("margin_left", host._i(16))
	host._sidebar_head.add_theme_constant_override("margin_right", host._i(16))
	host._sidebar_head.add_theme_constant_override("margin_top", host._i(18))
	host._sidebar_head.add_theme_constant_override("margin_bottom", host._i(10))
	host._sidebar_head_column.add_theme_constant_override("separation", host._i(12) if host.compact_layout else 16)
	host._sidebar_heading.add_theme_font_size_override("font_size", host._i(22) if host.compact_layout else 26)
	host._search_edit.custom_minimum_size.y = host._s(38) if host.compact_layout else 42
	host._search_edit.add_theme_font_size_override("font_size", host._i(13))
	host._search_edit.add_theme_stylebox_override("normal", host._box(ELEVATED, host._i(19), host._s(14), host._s(8)))
	var search_focus = host._box(ELEVATED, host._i(19), host._s(14), host._s(8))
	search_focus.set_border_width_all(1)
	search_focus.border_color = ACCENT
	host._search_edit.add_theme_stylebox_override("focus", search_focus)
	host._sidebar_list_margin.add_theme_constant_override("margin_left", host._i(8))
	host._sidebar_list_margin.add_theme_constant_override("margin_right", host._i(8))
	host._sidebar_list_margin.add_theme_constant_override("margin_bottom", host._i(14))
	host.thread_list.add_theme_constant_override("separation", host._i(2) if host.compact_layout else 6)

static func _style_tool_button(host, button: Button, fill: Color, tint: Color, caption_text: String) -> void:
	var radius = host._i(21) if host.compact_layout else 10
	var glyph = button.get_meta("glyph")
	var caption: Label = button.get_meta("caption")
	glyph.set_color(tint)
	caption.text = caption_text
	caption.visible = not caption_text.is_empty() and not host._responsive_narrow
	caption.add_theme_color_override("font_color", tint)
	caption.add_theme_font_size_override("font_size", host._i(13))
	button.add_theme_stylebox_override("normal", host._box(fill, radius))
	button.add_theme_stylebox_override("hover", host._box(fill.lightened(0.12), radius))
	button.add_theme_stylebox_override("pressed", host._box(fill.darkened(0.12), radius))

	button.add_theme_stylebox_override("disabled", host._box(Color(fill, fill.a * 0.55), radius))
