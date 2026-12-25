extends RefCounted
## Account button/menu, second line switching, profile card, avatar veil - split out of messages_view.gd (R3 refactor, behaviour unchanged).
## Static builders take the MessagesView host as their first parameter (`host`).

const SecondLineProfile = preload("res://src/domain/second_line_profile.gd")
const ChatAvatarScript = preload("res://src/ui/chat/chat_avatar.gd")
const SURFACE:= Color("2c2149")
const ELEVATED:= Color("181128")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const INK:= Color("ede9f7")
const MUTED:= Color("9c93b8")
const ALERT:= Color("ff3b30")

static func _directory(host) -> Node:

	if not host.is_inside_tree(): return null
	var tree = host.get_tree()
	return tree.root.get_node_or_null("DeviceDirectory") if tree != null and tree.root != null else null

static func _current_line(host) -> String:
	var directory = host._directory()
	return str(directory.current_device_id()) if directory != null else "mc_main"

static func _player_lines(host) -> Array:
	var lines: Array = ["mc_main"]
	if SecondLineProfile.is_configured("mc_main"):
		lines.append("mc_second")
	return lines

static func _line_name(host, device_id: String) -> String:
	if device_id == "mc_second":
		var shown:= SecondLineProfile.get_display_name("mc_main").strip_edges()
		return shown if not shown.is_empty() else host._t("messages.second_line", "Second line")
	return host.engine.get_profile_name("mc_main")

static func _line_detail(host, device_id: String) -> String:
	if device_id == "mc_second":
		var number:= SecondLineProfile.get_number("mc_main").strip_edges()
		return number if not number.is_empty() else host._t("messages.second_line_hint", "quiet line")
	return host._t("messages.main_line", "main line")

static func _line_label(host, device_id: String) -> String:
	return "%s · %s" % [host._line_name(device_id), host._line_detail(device_id)]

static func _refresh_account_button(host) -> void:
	if host._account_button == null: return
	var lines = host._player_lines()
	host._account_button.visible = lines.size() > 1
	if not host._account_button.visible: return

	var active = host._current_line()
	var second = active == "mc_second"

	var tint:= Color("3ddc84") if second else ACCENT_BRIGHT

	host._account_button.tooltip_text = host._t("messages.switch_account", "Switch account")
	var pad = host._s(9)

	host._account_button.custom_minimum_size.y = host._s(30) + pad * 2.0
	host._account_button.add_theme_stylebox_override("normal", host._box(ELEVATED, host._i(13), host._s(11), pad))
	var hover = host._box(Color(tint, 0.16), host._i(13), host._s(11), pad)
	hover.border_width_left = 1
	hover.border_width_right = 1
	hover.border_width_top = 1
	hover.border_width_bottom = 1
	hover.border_color = Color(tint, 0.5)
	host._account_button.add_theme_stylebox_override("hover", hover)
	host._account_button.add_theme_stylebox_override("pressed", host._box(Color(tint, 0.26), host._i(13), host._s(11), pad))

	var side = host._s(30)
	host._account_badge.custom_minimum_size = Vector2(side, side)
	host._account_badge.add_theme_stylebox_override("panel", host._box(Color(tint, 0.24), int(side * 0.5)))
	host._account_initial.text = "2" if second else host.engine.get_profile_name("mc_main").substr(0, 1).to_upper()
	host._account_initial.add_theme_font_size_override("font_size", host._i(14))
	host._account_initial.add_theme_color_override("font_color", tint)

	host._account_name.text = host._line_name(active)
	host._account_name.add_theme_font_size_override("font_size", host._i(14))
	host._account_detail.text = host._line_detail(active)
	host._account_detail.add_theme_font_size_override("font_size", host._i(11))
	host._account_caret.color = MUTED
	host._account_caret.custom_minimum_size = Vector2(host._s(13), host._s(13))

	var elsewhere = host._pending_elsewhere()
	if host._account_alert != null:
		host._account_alert.visible = elsewhere > 0
		var dot = host._s(20)
		host._account_alert.custom_minimum_size = Vector2(dot, dot)
		host._account_alert.add_theme_stylebox_override("panel", host._box(ALERT, int(dot * 0.5)))
		host._account_alert_count.text = str(elsewhere)
		host._account_alert_count.add_theme_font_size_override("font_size", host._i(11))
		host._account_alert_count.add_theme_color_override("font_color", Color.WHITE)
		host._account_button.tooltip_text = host._t("messages.switch_alert", "Something is happening on your other number") if elsewhere > 0\
			else host._t("messages.switch_account", "Switch account")

	var row = host._account_button.get_child(0)
	if row is HBoxContainer:
		(row as HBoxContainer).add_theme_constant_override("separation", host._s(10))
		var margin = host._s(11)
		(row as HBoxContainer).offset_left = margin
		(row as HBoxContainer).offset_right = - margin
		(row as HBoxContainer).offset_top = pad
		(row as HBoxContainer).offset_bottom = - pad

static func _toggle_account_menu(host) -> void:
	if host._account_menu != null and is_instance_valid(host._account_menu):
		host._account_menu.queue_free()
	host._account_menu = PopupMenu.new()
	host.add_child(host._account_menu)

	# PopupMenu is its own embedded window: it ignores the phone shell's scale.
	# Shrink its metrics by the view's scale so it matches the surrounding UI.
	var sv = host.get_global_transform().get_scale().x if host.is_inside_tree() else 1.0
	var font_px = maxi(int(round(host._i(14) * sv)), 1)
	var pad = host._s(6) * sv
	var radius = maxi(int(round(host._i(12) * sv)), 1)

	var panel = host._box(SURFACE, radius, pad, pad)
	panel.border_width_left = 1
	panel.border_width_right = 1
	panel.border_width_top = 1
	panel.border_width_bottom = 1
	panel.border_color = Color(ACCENT, 0.45)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	panel.shadow_size = maxi(int(round(host._i(14) * sv)), 0)
	host._account_menu.add_theme_stylebox_override("panel", panel)
	host._account_menu.add_theme_stylebox_override("hover", host._box(Color(ACCENT, 0.3), maxi(int(round(host._i(9) * sv)), 1), host._s(8) * sv, pad))
	host._account_menu.add_theme_color_override("font_color", INK)
	host._account_menu.add_theme_color_override("font_hover_color", Color.WHITE)
	host._account_menu.add_theme_color_override("font_accelerator_color", MUTED)
	host._account_menu.add_theme_font_size_override("font_size", font_px)
	host._account_menu.add_theme_constant_override("v_separation", maxi(int(round(host._s(4) * sv)), 0))

	var lines = host._player_lines()
	for index in lines.size():
		var id:= str(lines[index])

		var waiting = host._pending_on_line(id)
		var label = host._line_label(id)
		if waiting > 0 and id != host._current_line():
			label = "%s  ● %d" % [label, waiting]
		host._account_menu.add_item(label, index)
		host._account_menu.set_item_as_checkable(index, true)
		host._account_menu.set_item_checked(index, id == host._current_line())
	host._account_menu.id_pressed.connect( func(id: int) -> void:
		host._switch_line(str(lines[id]))
	)
	host._account_menu.popup(Rect2i(
		Vector2i(host._account_button.get_global_rect().position) + Vector2i(0, maxi(int(round(host._account_button.size.y * sv)), 0)),
		Vector2i(maxi(int(round(maxf(host._account_button.size.x, 220.0) * sv)), 60), 0)
	))

static func _switch_line(host, device_id: String) -> void:
	if device_id == host._current_line(): return
	var directory = host._directory()
	if directory == null: return
	host._line_selection[host._current_line()] = host.selected_thread
	directory.select_device(device_id)

	var remembered = str(host._line_selection.get(device_id, ""))
	var mine: Array = host._threads_for_device()
	if mine.has(remembered):
		host.selected_thread = remembered
	else:
		var recent = host._threads_by_recency()
		host.selected_thread = str(recent[0]) if not recent.is_empty() else ""
	host.refresh()

static func _on_identity_input(host, event: InputEvent) -> void:

	if not UiKit.is_tap(event): return
	host._toggle_profile_card()

static func _toggle_profile_card(host) -> void:
	if host._profile_card != null and is_instance_valid(host._profile_card):
		host._close_profile_card()
		return
	host._open_profile_card()

static func _close_profile_card(host) -> void:
	if host._profile_card == null or not is_instance_valid(host._profile_card): return
	var card = host._profile_card
	host._profile_card = null
	var tween = host.create_tween()
	tween.tween_property(card, "modulate:a", 0.0, 0.14)
	tween.tween_callback(card.queue_free)

static func _open_profile_card(host) -> void:
	if host._chat_area == null or host.selected_thread.is_empty(): return
	var partner = host._primary_partner(host.selected_thread)
	if partner.is_empty(): return

	host._profile_card = Control.new()
	host._profile_card.name = "ProfileCard"
	host._profile_card.set_meta("thread", host.selected_thread)
	host._profile_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._profile_card.mouse_filter = Control.MOUSE_FILTER_STOP
	host._chat_area.add_child(host._profile_card)

	var scrim:= ColorRect.new()
	scrim.color = Color(0.02, 0.015, 0.05, 0.68)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	scrim.gui_input.connect( func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
			host._close_profile_card()
	)
	host._profile_card.add_child(scrim)

	var centre:= CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host._profile_card.add_child(centre)

	var panel:= PanelContainer.new()
	panel.custom_minimum_size.x = minf(host._s(340), maxf(host.size.x - host._s(60), host._s(240)))
	var style = host._box(SURFACE, host._i(20))
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(ACCENT, 0.45)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = host._i(22)
	panel.add_theme_stylebox_override("panel", style)
	centre.add_child(panel)

	var margin:= MarginContainer.new()
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, host._s(26))
	margin.add_theme_constant_override("margin_top", host._s(28))
	margin.add_theme_constant_override("margin_bottom", host._s(22))
	panel.add_child(margin)

	var column:= VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", host._s(12))
	margin.add_child(column)

	var portrait:= ChatAvatarScript.new()
	portrait.custom_minimum_size = Vector2(host._s(108), host._s(108))
	portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	portrait.configure(host._avatar_texture(partner), host._initials(partner), host._tint(partner), host._presence_state(host.selected_thread))

	portrait.mouse_filter = Control.MOUSE_FILTER_STOP
	portrait.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var partner_id = partner
	portrait.gui_input.connect( func(event: InputEvent) -> void:
		if UiKit.is_tap(event): host._open_avatar_fullscreen(partner_id))
	column.add_child(portrait)

	var name_label:= Label.new()
	name_label.text = host.engine.get_profile_name(partner)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", host._i(21))
	name_label.add_theme_color_override("font_color", INK)
	column.add_child(name_label)

	var bio = host._expand(host._thread_bio(host.selected_thread))
	if not bio.is_empty():
		var bio_label:= Label.new()
		bio_label.text = bio
		bio_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bio_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bio_label.add_theme_font_size_override("font_size", host._i(14))
		bio_label.add_theme_color_override("font_color", MUTED)
		column.add_child(bio_label)

	var close:= Button.new()
	close.text = host._t("messages.close_profile", "Close")
	close.focus_mode = Control.FOCUS_NONE
	close.custom_minimum_size.y = host._s(38)
	close.add_theme_font_size_override("font_size", host._i(13))

	close.add_theme_stylebox_override("normal", host._box(ELEVATED, host._i(12)))
	close.add_theme_stylebox_override("hover", host._box(ELEVATED.lightened(0.08), host._i(12)))
	close.add_theme_stylebox_override("pressed", host._box(ELEVATED.darkened(0.2), host._i(12)))
	close.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		close.add_theme_color_override(state, INK)
	close.pressed.connect(host._close_profile_card)
	column.add_child(close)

	host._profile_card.modulate.a = 0.0
	host.create_tween().tween_property(host._profile_card, "modulate:a", 1.0, 0.16)

static func _open_avatar_fullscreen(host, profile_id: String) -> void:
	var texture = host._avatar_texture(profile_id)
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
	picture.offset_left = host._s(24)
	picture.offset_top = host._s(24)
	picture.offset_right = - host._s(24)
	picture.offset_bottom = - host._s(24)
	veil.add_child(picture)

	veil.gui_input.connect( func(event: InputEvent) -> void:
		if UiKit.is_tap(event):
			veil.accept_event()
			veil.queue_free())
	host.get_tree().root.add_child(veil)
