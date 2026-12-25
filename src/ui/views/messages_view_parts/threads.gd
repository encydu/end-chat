extends RefCounted
## Thread list builder + thread row presentation - split out of messages_view.gd (R3 refactor, behaviour unchanged).
## Static builders take the MessagesView host as their first parameter (`host`).

const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const URGENT_RED:= Color(0.92, 0.08, 0.16)
const TextCatalog = preload("res://src/services/text_catalog.gd")
const SIDEBAR:= Color("140e21")
const SURFACE:= Color("2c2149")
const ELEVATED:= Color("181128")
const ACCENT_BRIGHT:= Color("a882ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const ON_ACCENT:= Color("f7f4ff")

static func _refresh_threads(host) -> void:
	host._refresh_account_button()
	if not host._sidebar_panel.visible: return
	if not host.compact_layout:
		host._refresh_desktop_threads()
		return

	var signature = host._threads_signature()
	if signature == host._threads_built_for: return
	host._threads_built_for = signature
	host._clear(host.thread_list)
	var needle = host._query.strip_edges().to_lower()
	var shown:= 0
	for thread_id in host._threads_by_recency():
		if not needle.is_empty() and not host.engine.get_thread_title(thread_id).to_lower().contains(needle): continue
		host.thread_list.add_child(host._make_thread_row(thread_id))
		shown += 1
	if shown > 0: return
	var empty:= Label.new()
	empty.text = host._t("messages.no_thread", "No conversation")
	empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty.add_theme_font_size_override("font_size", host._i(13))
	empty.add_theme_color_override("font_color", MUTED)
	empty.custom_minimum_size.y = host._s(60)
	host.thread_list.add_child(empty)

static func _refresh_desktop_threads(host) -> void:
	var needle = host._query.strip_edges().to_lower()
	var ids = host._threads_by_recency().filter( func(id): return needle.is_empty() or host.engine.get_thread_title(id).to_lower().contains(needle))
	for id in host._desktop_thread_rows.keys():
		var row = host._desktop_thread_rows[id]
		if not is_instance_valid(row) or row.is_queued_for_deletion() or row.get_parent() != host.thread_list:
			host._desktop_thread_rows.erase(id)
			host._desktop_thread_keys.erase(id)
		elif not ids.has(id):
			host.thread_list.remove_child(row)
			row.queue_free()
			host._desktop_thread_rows.erase(id)
			host._desktop_thread_keys.erase(id)
	for child in host.thread_list.get_children():
		if not host._desktop_thread_rows.values().has(child):
			host.thread_list.remove_child(child)
			child.queue_free()
	for index in ids.size():
		var id: String = ids[index]
		var partner = host._primary_partner(id)
		var key = str([id == host.selected_thread, host.engine.get_thread_title(id), host._thread_preview(id), host._thread_time(id), host._thread_badge(id), host._thread_waits_on_player(id), host._presence_state(id), host._ui_scale, host.engine.repository.get_profile(partner), UiPreferences.get_language_id()])
		if host._desktop_thread_keys.get(id, "") != key:
			if host._desktop_thread_rows.has(id):
				var old: Control = host._desktop_thread_rows[id]
				host.thread_list.remove_child(old)
				old.queue_free()
			var row = host._make_thread_row(id)
			host.thread_list.add_child(row)
			host._desktop_thread_rows[id] = row
			host._desktop_thread_keys[id] = key
		host.thread_list.move_child(host._desktop_thread_rows[id], index)
	if ids.is_empty():
		var empty = OsTheme.label(host._t("messages.no_thread", "No conversation"), 14, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		empty.custom_minimum_size.y = 60
		host.thread_list.add_child(empty)

static func _threads_signature(host) -> String:
	var parts: Array = [host.selected_thread, host._query.strip_edges().to_lower()]
	for thread_id in host._threads_by_recency():
		var id:= str(thread_id)
		parts.append("%s|%s|%s|%s|%s|%s" % [id, host.engine.get_thread_title(id), host._thread_preview(id),
			host._thread_time(id), host._thread_badge(id), host._presence_state(id)])
	return "\n".join(parts)

static func _pending_on_line(host, device_id: String) -> int:
	if host.engine == null: return 0
	var waiting:= 0
	for thread_id in host.engine.unlocked_threads:
		var thread:= str(thread_id)
		var participants: Array = host.engine.repository.get_thread(thread).get("participants", [])
		if not participants.is_empty() and not participants.has(device_id): continue
		if not host.engine.get_pending_choice(thread).is_empty()\
		or not host.engine.get_pending_payment(thread).is_empty()\
		or host.engine.can_advance(thread):
			waiting += 1
	return waiting

static func _pending_elsewhere(host) -> int:
	var waiting:= 0
	for line in host._player_lines():
		if str(line) == host._current_line(): continue
		waiting += host._pending_on_line(str(line))
	return waiting

static func _threads_for_device(host) -> Array:
	var device: String = host._current_line()
	var kept: Array = []
	for thread_id in host.engine.unlocked_threads:
		var participants: Array = host.engine.repository.get_thread(str(thread_id)).get("participants", [])
		if participants.is_empty() or participants.has(device):
			kept.append(thread_id)
	return kept

static func _threads_by_recency(host) -> Array:
	var ids: Array = host._threads_for_device()
	ids.sort_custom( func(a, b) -> bool:
		return host.engine.get_activity_rank(str(a)) > host.engine.get_activity_rank(str(b))
	)
	return ids

static func _make_thread_row(host, thread_id: String) -> Button:
	var selected = thread_id == host.selected_thread
	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = host._s(68) if host.compact_layout else 82
	button.add_theme_stylebox_override("normal", host._box(SURFACE if selected else Color.TRANSPARENT, host._i(12)))
	button.add_theme_stylebox_override("hover", host._box(SURFACE if selected else ELEVATED, host._i(12)))
	button.add_theme_stylebox_override("pressed", host._box(SURFACE, host._i(12)))
	if not host.compact_layout:
		var tile = host._box(Color("352047") if selected else Color.TRANSPARENT, 14)
		tile.set_border_width_all(1 if selected else 0)
		tile.border_color = Color("8055b8")
		button.add_theme_stylebox_override("normal", tile)
		if selected:
			var marker:= ColorRect.new()
			marker.color = ACCENT_BRIGHT
			marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
			OsTheme.anchor_to(marker, Control.PRESET_CENTER_LEFT, 0, -15, 3, 15)
			button.add_child(marker)
	button.pressed.connect(host._select_thread.bind(thread_id))

	var row:= HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = host._s(10)
	row.offset_right = - host._s(12)
	row.add_theme_constant_override("separation", host._i(11))
	button.add_child(row)

	var partner = host._primary_partner(thread_id)
	var avatar = host._make_avatar(partner, host._s(46), SIDEBAR, host._presence_state(thread_id))
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(avatar)

	var text_column:= VBoxContainer.new()
	text_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_column.add_theme_constant_override("separation", host._i(3))
	row.add_child(text_column)
	var name_label:= Label.new()
	name_label.text = host.engine.get_thread_title(thread_id)
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_label.add_theme_font_size_override("font_size", host._i(15))
	name_label.add_theme_color_override("font_color", INK)
	text_column.add_child(name_label)
	var preview:= Label.new()
	preview.text = host._thread_preview(thread_id)
	preview.clip_text = true
	preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview.add_theme_font_size_override("font_size", host._i(13))
	preview.add_theme_color_override("font_color", MUTED)
	text_column.add_child(preview)

	var meta_column:= VBoxContainer.new()
	meta_column.alignment = BoxContainer.ALIGNMENT_CENTER
	meta_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta_column.add_theme_constant_override("separation", host._i(5))
	row.add_child(meta_column)
	var badge_text = host._thread_badge(thread_id)
	var urgent = badge_text == "!" or badge_text == "●" or host._thread_waits_on_player(thread_id)
	var stamp:= Label.new()
	stamp.text = host._thread_time(thread_id)
	stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stamp.add_theme_font_size_override("font_size", host._i(11))
	stamp.add_theme_color_override("font_color", ACCENT_BRIGHT if not badge_text.is_empty() else MUTED)
	meta_column.add_child(stamp)
	if not badge_text.is_empty():
		var badge:= PanelContainer.new()
		badge.size_flags_horizontal = Control.SIZE_SHRINK_END
		badge.add_theme_stylebox_override("panel", host._box(URGENT_RED if urgent else ACCENT_BRIGHT, host._i(10), host._s(7), host._s(1)))
		var badge_label:= Label.new()
		badge_label.text = badge_text
		badge_label.add_theme_font_size_override("font_size", host._i(11))
		badge_label.add_theme_color_override("font_color", ON_ACCENT)
		badge.add_child(badge_label)
		meta_column.add_child(badge)

		if host._was_listing and host._shown() and not selected and host._badge_seen.has(thread_id)\
		and str(host._badge_seen[thread_id]) != badge_text and UiPreferences.message_motion_enabled():
			host._pop_badge(badge)
	host._badge_seen[thread_id] = badge_text
	host._ignore_mouse(row)
	return button

static func _thread_bio(host, thread_id: String) -> String:
	var partners = host._partners(thread_id)
	if partners.size() > 1:
		var names: Array[String] = []
		for partner in partners: names.append(host.engine.get_profile_name(str(partner)))
		names.append(host._t("messages.you", "you"))
		return ", ".join(names)
	if partners.is_empty(): return ""
	var profile = host.engine.repository.get_profile(str(partners[0]))
	return TextCatalog.content_field(profile, "bio")

static func _thread_preview(host, thread_id: String) -> String:
	var history = host.engine.get_history(thread_id)

	var held = host._held_index_for(thread_id)
	var end = held if held >= 0 else history.size()
	if end == 0: return host._t("messages.new_thread", "New conversation")
	var item: Dictionary = history[end - 1]
	var kind:= str(item.get("kind", ""))
	if kind in ["day_card", "day_end", "notice"]:
		return host._notice_title(item)
	if kind == "call_log":
		return host._call_log_text(item)
	var prefix = host._t("messages.you_prefix", "You: ") if host._is_player(str(item.get("sender", ""))) else ""
	if bool(item.get("unsent", false)):
		return prefix + host._t("messages.unsent", "This message was unsent")
	if kind == "image":
		if TextureProvider.is_video(host.engine.repository.get_media(str(item.get("media_id", "")))):
			return prefix + host._t("messages.video", "Video")
		return prefix + host._t("messages.photo", "Photo")
	return prefix + host._localized_body(item).replace("\n", " ")

static func _thread_time(host, thread_id: String) -> String:
	var history = host.engine.get_history(thread_id)
	return str(history[-1].get("time", "")) if not history.is_empty() else ""

static func _thread_badge(host, thread_id: String) -> String:
	if not host.engine.get_pending_choice(thread_id).is_empty(): return "!"
	var unread = host.engine.get_history(thread_id).size() - int(host._seen_counts.get(thread_id, 0))
	if unread > 0: return str(unread)

	return "●" if host._thread_waits_on_player(thread_id) else ""

static func _thread_waits_on_player(host, thread_id: String) -> bool:
	if not host.engine.get_pending_choice(thread_id).is_empty(): return true
	if not host.engine.get_pending_payment(thread_id).is_empty(): return true
	if not host.engine.get_pending_link(thread_id).is_empty(): return true
	if not host.engine.get_pending_input(thread_id).is_empty(): return true
	if host._held_index_for(thread_id) >= 0: return true
	return host.engine.can_advance(thread_id)
