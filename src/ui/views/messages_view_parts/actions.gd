extends RefCounted
## Actions area: money watch, choice buttons, call bar, composer, input row - split out of messages_view.gd (R3 refactor, behaviour unchanged).
## Static builders take the MessagesView host as their first parameter (`host`).

const ChatGlyphScript = preload("res://src/ui/chat/chat_glyph.gd")
const URGENT_RED:= Color(0.92, 0.08, 0.16)
const SceneOverlayScript = preload("res://src/ui/overlays/scene_overlay.gd")
const CallOverlayScript = preload("res://src/ui/overlays/call_overlay.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const OUTGOING:= Color("5b34c7")
const SEPARATOR:= Color("322551")
const SURFACE:= Color("2c2149")
const ELEVATED:= Color("181128")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const ON_ACCENT:= Color("f7f4ff")
const ALERT:= Color("ff3b30")

static func _actions_watch_money(host) -> bool:
	var pending = host.engine.get_pending_choice(host.selected_thread) if host.engine != null else {}
	for option in pending.get("options", []):
		if float(option.get("cost", 0.0)) > 0.0:
			return true
	return false

static func _rebuild_actions(host) -> void:
	host._wallet_revision = WalletStateScript.get_revision()
	host._clear(host.action_area)

	var ask = host.engine.get_pending_input(host.selected_thread)
	if not ask.is_empty():
		host._build_input_row(ask)
		return
	var pending = host.engine.get_pending_choice(host.selected_thread)

	if pending.is_empty() and host._held_message().is_empty() and not host.engine.get_pending_call(host.selected_thread).is_empty():
		host.action_area.add_child(host._make_call_bar(host.engine.get_pending_call(host.selected_thread)))
		return
	if pending.is_empty():
		host.action_area.add_child(host._make_composer())
		return
	var options: Array = pending.get("options", [])
	var head = UiKit.row(host.action_area, host._i(8))
	var prompt = UiKit.plain_label(host._t("messages.pick_reply", "Pick your reply"), host._i(12), MUTED)
	prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(prompt)
	head.add_child(UiKit.plain_label(host._t("messages.options", "%d options") % options.size(), host._i(12), MUTED))
	for index in range(options.size()):
		host.action_area.add_child(host._make_choice_button(options[index], index))

static func _choice_shortfall(host, option: Dictionary) -> float:
	var cost:= float(option.get("cost", 0.0))
	if cost <= 0.0:
		return 0.0
	var balance: float = WalletStateScript.get_balance(host._current_line())
	return maxf(cost - balance, 0.0)

static func _make_choice_button(host, option: Dictionary, index: int) -> Button:
	var button:= Button.new()
	button.text = host._expand(TextCatalog.content_field(option, "label"))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.focus_mode = Control.FOCUS_ALL
	button.custom_minimum_size.y = host._s(46)
	button.add_theme_font_size_override("font_size", host._i(14) if host._responsive_narrow else host._i(15))
	button.add_theme_color_override("font_color", INK)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var normal = host._box(ELEVATED, host._i(18), host._s(16), host._s(10))
	normal.content_margin_right = host._s(44)
	normal.set_border_width_all(1)
	normal.border_color = SEPARATOR
	var hover = host._box(OUTGOING, host._i(18), host._s(16), host._s(10))
	hover.content_margin_right = host._s(44)
	hover.set_border_width_all(1)
	hover.border_color = ACCENT_BRIGHT
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	var glyph:= ChatGlyphScript.new()
	glyph.kind = "send"
	glyph.color = MUTED
	glyph.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
	glyph.offset_left = - host._s(32)
	glyph.offset_right = - host._s(17)
	glyph.offset_top = - host._s(7.5)
	glyph.offset_bottom = host._s(7.5)
	button.add_child(glyph)

	var shortfall = host._choice_shortfall(option)
	if shortfall > 0.0:

		var currency:= str(option.get("currency", "€"))
		button.disabled = true
		button.tooltip_text = host._t("messages.choice_too_poor", "You’re %s %s short") % [
			host._amount_text(shortfall), currency]
		var closed = host._box(ELEVATED, host._i(18), host._s(16), host._s(10))
		closed.content_margin_right = host._s(44)
		closed.set_border_width_all(1)
		closed.border_color = SEPARATOR
		button.add_theme_stylebox_override("disabled", closed)
		button.add_theme_color_override("font_disabled_color", MUTED)
		glyph.set_color(SEPARATOR)
		return button

	button.mouse_entered.connect( func() -> void: glyph.set_color(ACCENT_BRIGHT))
	button.mouse_exited.connect( func() -> void: glyph.set_color(MUTED))
	button.pressed.connect(host._choose_reply.bind(index))
	return button

static func _cinematic_pending(host) -> bool:
	if host.engine == null or host.selected_thread.is_empty(): return false
	if not host.engine.get_pending_monologue(host.selected_thread).is_empty(): return true
	var scene: Dictionary = host.engine.get_pending_scene(host.selected_thread)

	if str(scene.get("kind", "")) == "live_scene": return true
	if str(scene.get("kind", "")) == "vn_scene": return true
	if scene.is_empty() or str(scene.get("kind", "")) != "scene": return false
	if host.compact_layout: return false

	var scene_path:= str(scene.get("path", ""))
	if not scene_path.is_empty(): return ResourceLoader.exists(scene_path)
	return SceneOverlayScript.has_scene(str(scene.get("scene", "")))

static func _make_call_bar(host, call: Dictionary) -> Control:
	var button:= Button.new()
	button.name = "CallButton"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, host._s(56))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_stylebox_override("normal", host._box(ELEVATED, host._i(28)))
	button.add_theme_stylebox_override("hover", host._box(SURFACE, host._i(28)))
	button.add_theme_stylebox_override("pressed", host._box(SURFACE.darkened(0.1), host._i(28)))
	var row:= HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", host._i(12))
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.add_child(row)
	var dot:= PanelContainer.new()
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.custom_minimum_size = Vector2(host._s(38), host._s(38))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.add_theme_stylebox_override("panel", host._box(ALERT, host._i(19), host._s(10), host._s(10)))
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
	var callee = TextCatalog.content_field(host.engine.repository.get_profile(str(call.get("with", ""))), "name", "?")
	var label:= Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = host._t("call.button", "Call %s") % callee
	label.add_theme_font_size_override("font_size", host._i(16))
	label.add_theme_color_override("font_color", INK)
	row.add_child(label)
	var thread = host.selected_thread
	button.pressed.connect( func() -> void: host._open_call(thread))
	return button

static func _make_composer(host) -> HBoxContainer:
	var held = host._held_message()
	var has_draft = not held.is_empty()
	var pending_cinematic = host._cinematic_pending()
	var waiting = host.engine.can_advance(host.selected_thread)
	var armed = has_draft or waiting or pending_cinematic

	var ghostlink_wait = str(host.engine.get_pending_wait(host.selected_thread).get("flag", "")).contains("ghostlink")

	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", host._i(10))
	var field:= PanelContainer.new()
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var field_box = host._box(ELEVATED, host._i(21), host._s(18), host._s(12))
	if has_draft:
		field_box.set_border_width_all(1)
		field_box.border_color = ACCENT
	field.add_theme_stylebox_override("panel", field_box)
	var status:= Label.new()
	if has_draft: status.text = host._localized_body(held)
	elif pending_cinematic: status.text = host._t("messages.continue_hint", "Take your time, then continue")
	elif waiting: status.text = host._t("messages.waiting", "Waiting for a new message…")
	elif ghostlink_wait: status.text = host._t("messages.ghostlink_hint", "Open GhostLink to continue")
	else: status.text = host._t("messages.finished", "End of the conversation")
	status.add_theme_font_size_override("font_size", host._i(14) if has_draft else host._i(13))
	status.add_theme_color_override("font_color", INK if has_draft else (ACCENT_BRIGHT if ghostlink_wait else MUTED))
	status.clip_text = true
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	field.add_child(status)
	row.add_child(field)
	var send:= Button.new()
	send.focus_mode = Control.FOCUS_ALL
	send.disabled = not armed
	if has_draft:
		send.tooltip_text = host._t("messages.send_help", "Send this message")
	elif pending_cinematic:
		send.tooltip_text = host._t("messages.continue_help", "Continue")
	else:
		send.tooltip_text = host._t("messages.receive_help", "Receive the next message")
	send.custom_minimum_size = Vector2(host._s(46), host._s(46))
	send.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	send.add_theme_stylebox_override("normal", host._box(ACCENT, host._i(23)))
	send.add_theme_stylebox_override("hover", host._box(ACCENT_BRIGHT, host._i(23)))
	send.add_theme_stylebox_override("pressed", host._box(ACCENT.darkened(0.15), host._i(23)))
	send.add_theme_stylebox_override("disabled", host._box(SURFACE, host._i(23)))
	var glyph:= ChatGlyphScript.new()
	glyph.kind = "send"
	glyph.color = ON_ACCENT if armed else MUTED
	glyph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glyph.offset_left = host._s(14)
	glyph.offset_top = host._s(14)
	glyph.offset_right = - host._s(14)
	glyph.offset_bottom = - host._s(14)
	send.add_child(glyph)
	if has_draft:
		send.pressed.connect(host._release_held)
	elif pending_cinematic:
		send.pressed.connect(host.cinematic_requested.emit)
	else:
		send.pressed.connect(host._advance_story)

	if armed:
		var dot:= Control.new()
		dot.name = "WaitingDot"
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		dot.position = Vector2(send.custom_minimum_size.x - host._s(10), host._s(2))
		dot.draw.connect( func() -> void: dot.draw_circle(Vector2.ZERO, host._s(5), URGENT_RED))
		send.add_child(dot)
		var blink:= dot.create_tween().set_loops()
		blink.tween_property(dot, "modulate:a", 0.15, 0.55).set_trans(Tween.TRANS_SINE)
		blink.tween_property(dot, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	row.add_child(send)
	return row

static func _build_input_row(host, ask: Dictionary) -> void:
	var head = UiKit.row(host.action_area, host._i(8))
	var prompt = UiKit.plain_label(TextCatalog.content_field(ask, "prompt"), host._i(12), MUTED)
	prompt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(prompt)
	var row = UiKit.row(host.action_area, host._i(8))
	var field:= LineEdit.new()
	field.placeholder_text = str(ask.get("default", ""))
	field.max_length = int(ask.get("max_length", 60))
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size.y = host._s(40.0)
	field.add_theme_font_size_override("font_size", host._i(14))
	field.add_theme_color_override("font_color", INK)
	field.add_theme_color_override("font_placeholder_color", MUTED)
	field.add_theme_stylebox_override("normal", host._box(Color(ACCENT, 0.12), host._i(9), host._s(11), host._s(6)))
	field.add_theme_stylebox_override("focus", host._box(Color(ACCENT, 0.24), host._i(9), host._s(11), host._s(6)))
	row.add_child(field)
	var send:= Button.new()
	send.text = host._t("messages.send_input", "Send")
	send.focus_mode = Control.FOCUS_ALL
	send.custom_minimum_size = Vector2(host._s(96.0), host._s(40.0))
	send.add_theme_font_size_override("font_size", host._i(14))
	send.add_theme_color_override("font_color", INK)
	send.add_theme_stylebox_override("normal", host._box(Color(ACCENT, 0.32), host._i(9), host._s(11), host._s(6)))
	send.add_theme_stylebox_override("hover", host._box(Color(ACCENT, 0.46), host._i(9), host._s(11), host._s(6)))
	send.add_theme_stylebox_override("pressed", host._box(Color(ACCENT, 0.58), host._i(9), host._s(11), host._s(6)))
	var submit:= func() -> void:
		var text:= field.text.strip_edges()
		if text.is_empty(): text = str(ask.get("default", ""))
		if text.is_empty(): return
		host._follow_latest = true
		host.engine.answer_input(host.selected_thread, text)
	send.pressed.connect(submit)
	field.text_submitted.connect( func(_typed: String) -> void: submit.call())
	row.add_child(send)
	field.call_deferred("grab_focus")
