extends RefCounted
## Message bubble/row builders, payment/link/media rows, formatting - split out of messages_view.gd (R3 refactor, behaviour unchanged).
## Static builders take the MessagesView host as their first parameter (`host`).

const UiPreferences = preload("res://src/services/ui_preferences.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")
const ChatPhotoScript = preload("res://src/ui/chat/chat_photo.gd")
const ChatTailScript = preload("res://src/ui/chat/chat_tail.gd")
const ChatTypingDotsScript = preload("res://src/ui/chat/chat_typing_dots.gd")
const MediaViewerScript = preload("res://src/ui/overlays/media_viewer.gd")
const CallOverlayScript = preload("res://src/ui/overlays/call_overlay.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const BG:= Color("0e0a17")
const INCOMING:= Color("241b3b")
const OUTGOING:= Color("5b34c7")
const SURFACE:= Color("2c2149")
const ELEVATED:= Color("181128")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const TICK:= Color("b9a4ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const ON_ACCENT:= Color("f7f4ff")
const ALERT:= Color("ff3b30")

static func _add_message(host, item: Dictionary, sender: String, show_tail: bool, animate: bool) -> void:
	var is_player = host._is_player(sender)
	var group_chat = host._is_group(host.selected_thread)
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
	elif group_chat and not host._responsive_narrow:
		var slot:= VBoxContainer.new()
		slot.custom_minimum_size.x = host._s(38)
		slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		if show_tail: slot.add_child(host._make_avatar(sender, host._s(30), BG))
		row.add_child(slot)

	var bubble_color:= OUTGOING if is_player else INCOMING
	var tail:= ChatTailScript.new()
	tail.color = bubble_color
	tail.drawn = show_tail
	tail.mirrored = is_player
	tail.custom_minimum_size = Vector2(host._s(9), host._s(15))
	tail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN

	var bubble:= PanelContainer.new()
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_END if is_player else Control.SIZE_SHRINK_BEGIN
	var style = host._box(bubble_color, host._i(14), host._s(5) if is_photo else host._s(11), host._s(5) if is_photo else host._s(7))
	if show_tail:
		if is_player: style.corner_radius_top_right = host._i(3)
		else: style.corner_radius_top_left = host._i(3)
	bubble.add_theme_stylebox_override("panel", style)

	if not is_player: row.add_child(tail)
	row.add_child(bubble)
	if is_player: row.add_child(tail)

	var content:= VBoxContainer.new()
	content.add_theme_constant_override("separation", host._i(3))
	bubble.add_child(content)
	if group_chat and not is_player and show_tail:
		var author:= Label.new()
		author.text = host.engine.get_profile_name(sender)
		author.add_theme_font_size_override("font_size", host._i(13))
		author.add_theme_color_override("font_color", host._tint(sender))
		content.add_child(author)

	var unsent = bool(item.get("unsent", false)) and is_player and (kind in ["message", "image"])
	var stamp: HBoxContainer = null
	var photo: Control = null
	if unsent:
		var refs = host._add_unsent_content(content, item, is_player, is_photo, kind)
		stamp = refs.get("stamp") as HBoxContainer
		bubble.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		stamp = host._make_stamp(item, is_player)
		photo = host._populate_message(content, item, is_player, stamp, is_photo, kind)
		if is_player:
			host._wire_unsend_gesture(bubble, item)
			if photo != null: host._wire_unsend_gesture(photo, item)
	host.timeline.add_child(row)
	if animate: host._arrive_message(row, style, stamp, photo, is_player, kind)

static func _populate_message(host, content: VBoxContainer, item: Dictionary, is_player: bool, stamp: HBoxContainer, is_photo: bool, kind: String) -> Control:
	if is_photo:
		var photo = host._add_photo(content, str(item.get("media_id", "")))
		stamp.size_flags_horizontal = Control.SIZE_SHRINK_END
		content.add_child(stamp)
		return photo
	host._add_body(content, host._localized_body(item), stamp)
	if kind == "link":
		host._add_link_button(content, str(item.get("url", "")))
	if kind == "money_request":
		host._add_payment_button(content, item)
	return null

static func _add_link_button(host, content: VBoxContainer, url: String) -> void:
	if url.strip_edges().is_empty(): return
	var button:= Button.new()
	button.text = url
	if url.begins_with("package://shift/"):
		button.text = host._t("packages.shift.start", "Mulai shift")
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", host._i(14))
	button.add_theme_color_override("font_color", ACCENT_BRIGHT)
	button.add_theme_color_override("font_hover_color", INK)
	button.add_theme_stylebox_override("normal", host._box(Color(ACCENT, 0.22), host._i(9), host._s(11), host._s(6)))
	button.add_theme_stylebox_override("hover", host._box(Color(ACCENT, 0.38), host._i(9), host._s(11), host._s(6)))
	button.add_theme_stylebox_override("pressed", host._box(Color(ACCENT, 0.5), host._i(9), host._s(11), host._s(6)))
	button.pressed.connect( func() -> void: host.site_requested.emit(url))
	content.add_child(button)

static func _add_payment_button(host, content: VBoxContainer, item: Dictionary) -> void:
	var amount:= float(item.get("amount", 0.0))
	var currency:= str(item.get("currency", "€"))
	var settled:= bool(item.get("settled", false))
	var paid:= bool(item.get("paid", false))

	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", host._i(15))
	button.custom_minimum_size.y = host._s(40)

	if settled:
		button.disabled = true
		button.text = (host._t("messages.payment_paid", "Paid · %s %s") if paid\
		else host._t("messages.payment_declined", "Declined · %s %s")) % [host._amount_text(amount), currency]
		button.add_theme_color_override("font_disabled_color", MUTED)
		button.add_theme_stylebox_override("disabled", host._box(Color(SURFACE, 0.9), host._i(9), host._s(11), host._s(6)))
		if host._payment_item.get("id", "") == item.get("id", ""):
			host._payment_button = null
			host._payment_item = {}
	else:
		button.add_theme_color_override("font_color", Color.WHITE)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.add_theme_color_override("font_disabled_color", MUTED)
		button.add_theme_stylebox_override("normal", host._box(ACCENT, host._i(9), host._s(11), host._s(6)))
		button.add_theme_stylebox_override("hover", host._box(ACCENT_BRIGHT, host._i(9), host._s(11), host._s(6)))
		button.add_theme_stylebox_override("pressed", host._box(ACCENT.darkened(0.15), host._i(9), host._s(11), host._s(6)))
		button.add_theme_stylebox_override("disabled", host._box(Color(SURFACE, 0.9), host._i(9), host._s(11), host._s(6)))
		button.pressed.connect( func() -> void: host.payment_requested.emit(item))
		host._payment_button = button
		host._payment_item = item
		host._style_payment_button(button, item)
	content.add_child(button)

static func _payment_shortfall(host, item: Dictionary) -> float:
	var amount:= float(item.get("amount", 0.0))
	return maxf(amount - WalletStateScript.get_balance(host._current_line()), 0.0)

static func _style_payment_button(host, button: Button, item: Dictionary) -> void:
	if button == null or not is_instance_valid(button): return
	var currency:= str(item.get("currency", "€"))
	var missing = host._payment_shortfall(item)
	button.disabled = missing > 0.0
	if button.disabled:
		button.text = host._t("messages.choice_too_poor", "You’re %s %s short") % [
			host._amount_text(missing), currency]
		button.tooltip_text = host._t("messages.payment_wait", "Earn enough and the button opens again on its own.")
		return
	button.text = host._t("messages.payment_pay", "Pay %s %s") % [
		host._amount_text(float(item.get("amount", 0.0))), currency]
	button.tooltip_text = ""

static func _refresh_payment_button(host) -> void:
	if host._payment_button == null or not is_instance_valid(host._payment_button):
		host._payment_button = null
		return
	if host._payment_item.is_empty(): return
	host._style_payment_button(host._payment_button, host._payment_item)

static func _amount_text(host, amount: float) -> String:
	return "%d" % int(round(amount)) if is_equal_approx(amount, round(amount)) else "%.2f" % amount

static func _add_body(host, content: VBoxContainer, text: String, stamp: HBoxContainer) -> void:
	var font_size = host._i(15) if host._responsive_narrow else host._i(16)

	if _emoji_only(text): font_size = int(round(font_size * 2.0))
	var label:= Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	var measured = host._text_width(text, font_size)
	var limit = host._bubble_max_width()
	if not text.contains("\n") and measured + host._stamp_width(stamp) + host._s(14) <= limit:
		var line:= HBoxContainer.new()
		line.add_theme_constant_override("separation", host._i(10))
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

static func _add_photo(host, content: VBoxContainer, media_id: String) -> Control:
	var record = host.engine.repository.get_media(media_id)

	var texture:= TextureProvider.media_texture(record)
	var width = clampf(host._bubble_max_width() - host._s(8), host._s(150), host._s(420))
	var photo:= ChatPhotoScript.new()
	photo.texture = texture
	photo.radius = host._s(10)

	photo.custom_minimum_size = photo.fit_box(width, host._s(420))
	photo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	content.add_child(photo)
	if TextureProvider.is_video(record):
		var badge:= Label.new()
		badge.text = "▶ " + host._t("messages.video", "Video")
		badge.add_theme_font_size_override("font_size", host._i(11))
		badge.add_theme_color_override("font_color", Color.WHITE)
		badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		badge.add_theme_constant_override("outline_size", host._i(4))
		badge.position = Vector2(host._s(8), host._s(6))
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
			if Time.get_ticks_msec() < host._suppress_photo_click_until:
				photo.accept_event()
				return
			photo.accept_event()
			host._open_media(media_id)
		)
		return photo
	var missing:= Label.new()
	missing.text = host._t("messages.media_missing", "Media unavailable")
	missing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	missing.add_theme_font_size_override("font_size", host._i(12))
	missing.add_theme_color_override("font_color", MUTED)
	content.add_child(missing)
	return photo

static func _open_media(host, media_id: String) -> void:
	if not host.compact_layout and host.external_media_opener.is_valid() and bool(host.external_media_opener.call(media_id)):
		return
	var viewer: MediaViewer = MediaViewerScript.new()
	host.get_tree().root.add_child(viewer)
	viewer.open(host.engine, media_id, host.engine.unlocked_media.duplicate())

static func _make_stamp(host, item: Dictionary, is_player: bool) -> HBoxContainer:
	var stamp:= HBoxContainer.new()
	stamp.add_theme_constant_override("separation", host._i(4))
	stamp.size_flags_vertical = Control.SIZE_SHRINK_END
	var time_label:= Label.new()
	time_label.text = str(item.get("time", ""))
	time_label.add_theme_font_size_override("font_size", host._i(11))
	time_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	stamp.add_child(time_label)
	if not is_player: return stamp
	var ticks:= ChatGlyphScript.new()
	ticks.kind = "check_double"
	ticks.color = TICK
	ticks.weight = 0.14
	ticks.custom_minimum_size = Vector2(host._s(15), host._s(11))
	ticks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stamp.add_child(ticks)
	return stamp

static func _make_typing_row(host) -> HBoxContainer:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	if host._is_group(host.selected_thread) and not host._responsive_narrow:
		var slot:= Control.new()
		slot.custom_minimum_size.x = host._s(38)
		row.add_child(slot)
	var tail:= ChatTailScript.new()
	tail.color = INCOMING
	tail.custom_minimum_size = Vector2(host._s(9), host._s(15))
	tail.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(tail)
	var bubble:= PanelContainer.new()
	bubble.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var style = host._box(INCOMING, host._i(14), host._s(12), host._s(10))
	style.corner_radius_top_left = host._i(3)
	bubble.add_theme_stylebox_override("panel", style)
	row.add_child(bubble)
	var dots:= ChatTypingDotsScript.new()
	dots.wave = UiPreferences.message_motion_enabled()
	dots.custom_minimum_size = Vector2(host._s(40), host._s(18))
	bubble.add_child(dots)
	var spring:= Control.new()
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spring)
	return row

static func _add_call_log(host, item: Dictionary) -> void:
	var pill:= PanelContainer.new()
	pill.name = "CallLog"
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", host._box(ELEVATED, host._i(18), host._s(16), host._s(9)))
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", host._i(10))
	pill.add_child(row)
	var dot:= PanelContainer.new()
	dot.custom_minimum_size = Vector2(host._s(26), host._s(26))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", host._box(ALERT, host._i(13)))
	var glyph:= CallOverlayScript.CallGlyph.new()
	glyph.kind = "cam"
	glyph.color = ON_ACCENT
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glyph.custom_minimum_size = Vector2(host._s(14), host._s(14))
	dot.add_child(glyph)
	row.add_child(dot)
	var label:= Label.new()
	label.text = host._call_log_text(item)
	label.add_theme_font_size_override("font_size", host._i(13))
	label.add_theme_color_override("font_color", INK)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	host.timeline.add_child(pill)

static func _call_log_text(host, item: Dictionary) -> String:
	var minutes:= int(item.get("minutes", 0))
	var title = host._t("call.video", "Video call")
	return host._t("messages.age_minutes", "%s · %d min") % [title, minutes] if minutes > 0 else title

static func _add_notice(host, item: Dictionary) -> void:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", host._box(ELEVATED, host._i(12), host._s(18), host._s(12)))
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", host._i(4))
	card.add_child(column)
	var title:= Label.new()
	title.text = host._notice_title(item).to_upper()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", host._i(12))
	title.add_theme_color_override("font_color", ACCENT_BRIGHT)
	column.add_child(title)

	var body_text = host._expand(TextCatalog.content_field(item, "body"))
	if not body_text.is_empty():
		var body:= Label.new()
		body.text = body_text
		body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size.x = minf(host._bubble_max_width(), host._s(420))
		body.add_theme_font_size_override("font_size", host._i(13))
		body.add_theme_color_override("font_color", INK)
		column.add_child(body)
	host.timeline.add_child(card)

static func _notice_title(host, item: Dictionary) -> String:
	var written:= TextCatalog.content_field(item, "title", str(item.get("label", ""))).strip_edges()
	if not written.is_empty():
		return written
	var title = host.engine.repository.day_title(str(item.get("day_id", "")))
	if title.is_empty():
		return host._t("messages.new_day", "New day")
	return host._t("messages.day_end", "End of %s") % title if str(item.get("kind", "")) == "day_end" else title

static func _make_divider(host, text: String, glyph_kind: String) -> Control:
	var pill:= PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", host._box(Color(ELEVATED, 0.92), host._i(10), host._s(12), host._s(5)))
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", host._i(7))
	pill.add_child(row)
	if not glyph_kind.is_empty():
		var glyph:= ChatGlyphScript.new()
		glyph.kind = glyph_kind
		glyph.color = MUTED
		glyph.custom_minimum_size = Vector2(host._s(11), host._s(11))
		glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(glyph)
	var label:= Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", host._i(11))
	label.add_theme_color_override("font_color", MUTED)
	row.add_child(label)
	return pill

static func _make_spacer(host, height: int) -> Control:
	var spacer:= Control.new()
	spacer.custom_minimum_size.y = host._s(height)
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer
