extends RefCounted
## Scroll tracking, jump pill, arrival/glide motion - split out of messages_view.gd (R3 refactor, behaviour unchanged).
## Static builders take the MessagesView host as their first parameter (`host`).

const ChatMotionScript = preload("res://src/ui/chat/chat_motion.gd")
const SEPARATOR:= Color("322551")
const SURFACE:= Color("2c2149")
const ELEVATED:= Color("181128")
const ACCENT:= Color("7c4dff")
const ACCENT_BRIGHT:= Color("a882ff")
const TICK:= Color("b9a4ff")
const INK:= Color("ede9f7")
const ON_ACCENT:= Color("f7f4ff")
const WINDOW_TRIGGER:= 320.0
const GLIDE_TIME:= 0.22

static func _watching(host) -> bool:
	return host._shown() and host._conversation != null and host._conversation.visible

static func _shown(host) -> bool:
	return host.is_inside_tree() and host.is_visible_in_tree() and host.can_process()

static func _pace(host) -> float:
	return 1.0 / sqrt(maxf(host._speed_factor(), 1.0))

static func _arrive_message(host, row: Control, style: StyleBoxFlat, stamp: HBoxContainer, photo: Control, is_player: bool, kind: String) -> void:
	host.motion_count += 1
	var pace = host._pace()
	if is_player:

		ChatMotionScript.arrive(row, 0.24 * pace, Vector2(host._s(6), host._s(36)), 0.9, Vector2.ONE, 1.1, 0.08 * pace)
		host._play_read_receipt(stamp, pace)
	else:

		var motion = ChatMotionScript.arrive(row, 0.28 * pace, Vector2( - host._s(14), host._s(6)), 0.92, Vector2.ZERO, 2.0, 0.12 * pace)
		if kind == "money_request" and motion != null:
			motion.glow(style, Color(ACCENT_BRIGHT, 0.95), maxi(host._i(1.5), 1))
	if photo != null and photo.has_method("play_reveal"):
		photo.play_reveal(0.38 * pace, 0.12 * pace)

static func _arrive_notice(host, card: Control) -> void:
	if card == null: return
	host.motion_count += 1
	var pace = host._pace()
	var motion = ChatMotionScript.arrive(card, 0.3 * pace, Vector2(0.0, host._s(6)), 0.96, Vector2(0.5, 0.5), 1.4, 0.14 * pace)
	var style:= card.get_theme_stylebox("panel") as StyleBoxFlat
	if motion != null and style != null:
		motion.glow(style, Color(ACCENT_BRIGHT, 0.95), maxi(host._i(1.5), 1))

static func _play_read_receipt(host, stamp: HBoxContainer, pace: float) -> void:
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

static func _pop_badge(host, badge: Control) -> void:
	host.motion_count += 1
	ChatMotionScript.arrive(badge, 0.2 * host._pace(), Vector2.ZERO, 0.2, Vector2(0.5, 0.5), 2.4, 0.08)

static func _start_glide(host) -> void:
	if host.scroll == null: return
	host._glide_active = true
	host._glide_from = float(host.scroll.scroll_vertical)
	host._glide_elapsed = 0.0
	host._glide_duration = GLIDE_TIME * host._pace()
	host._glide_last = host.scroll.scroll_vertical

static func _step_glide(host, delta: float) -> void:
	if host.scroll == null or not host.is_inside_tree():
		host._glide_active = false
		return
	if host.scroll.scroll_vertical != host._glide_last:

		host._glide_active = false
		return
	host._glide_elapsed += delta
	var t = clampf(host._glide_elapsed / host._glide_duration, 0.0, 1.0)
	var eased:= 1.0 - pow(1.0 - t, 3.0)
	var bottom = host.scroll.get_v_scroll_bar().max_value - host.scroll.size.y
	host._programmatic_scroll = true
	host.scroll.scroll_vertical = int(round(lerpf(host._glide_from, maxf(bottom, 0.0), eased)))
	host._programmatic_scroll = false
	host._glide_last = host.scroll.scroll_vertical
	if t >= 1.0:
		host._glide_active = false
		host._scroll_to_bottom(false)
		host._refresh_jump_button()

static func _build_jump_button(host) -> void:
	host._jump_button = Button.new()
	host._jump_button.name = "JumpToLatest"
	host._jump_button.text = host._t("messages.jump_latest", "Back to latest")
	host._jump_button.focus_mode = Control.FOCUS_NONE
	host._jump_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	host._jump_button.visible = false
	host._jump_button.pressed.connect( func() -> void:
		host._follow_latest = true
		host._scroll_to_bottom())
	host._chat_area.add_child(host._jump_button)

static func _refresh_jump_button(host) -> void:
	if host._jump_button == null or host.scroll == null: return
	if host._jump_styled_for != host._ui_scale:
		host._jump_styled_for = host._ui_scale
		host._jump_button.add_theme_font_size_override("font_size", host._i(13))
		host._jump_button.add_theme_color_override("font_color", INK)
		host._jump_button.add_theme_color_override("font_hover_color", Color.WHITE)
		host._jump_button.add_theme_stylebox_override("normal", host._pill(SURFACE))
		host._jump_button.add_theme_stylebox_override("hover", host._pill(ELEVATED))
		host._jump_button.add_theme_stylebox_override("pressed", host._pill(ELEVATED))
	var bar = host.scroll.get_v_scroll_bar()
	var away = bar.max_value - host.scroll.scroll_vertical - host.scroll.size.y

	host._jump_button.visible = away > host._s(120) and not host._glide_active
	if not host._jump_button.visible: return
	host._jump_button.reset_size()
	host._jump_button.position = Vector2(
		host._chat_area.size.x - host._jump_button.size.x - host._s(18),
		host._chat_area.size.y - host._jump_button.size.y - host._s(14))

static func _pill(host, color: Color) -> StyleBoxFlat:
	var box = host._box(color, host._i(18), host._s(14), host._s(7))
	box.set_border_width_all(1)
	box.border_color = Color(SEPARATOR, 0.9)

	box.shadow_color = Color(0, 0, 0, 0.35)
	box.shadow_size = int(host._s(8))
	return box

static func _on_scroll_moved(host, _value: float) -> void:
	host._refresh_jump_button()
	if host._programmatic_scroll or host._loading_older or host._mounted_from <= 0: return
	if host.scroll.scroll_vertical <= WINDOW_TRIGGER: host._load_older()

static func _on_scroll_input(host, event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		host.call_deferred("_update_follow_state")

static func _update_follow_state(host) -> void:
	if host._programmatic_scroll: return
	var bar = host.scroll.get_v_scroll_bar()
	host._follow_latest = host.scroll.scroll_vertical >= bar.max_value - host.scroll.size.y - host._s(48)

static func _on_timeline_resized(host) -> void:

	if host._glide_active: return
	if not host._follow_latest or host._loading_older or host._programmatic_scroll: return
	if host.scroll == null or not host.is_inside_tree(): return
	host.call_deferred("_scroll_to_bottom", false)

static func _restore_scroll(host, value: int) -> void:
	host._programmatic_scroll = true
	host.scroll.scroll_vertical = value
	host._programmatic_scroll = false

static func _style_scrollbar(host, bar: VScrollBar) -> void:
	bar.add_theme_stylebox_override("scroll", StyleBoxEmpty.new())
	bar.add_theme_stylebox_override("grabber", host._box(Color("ffffff", 0.16), host._i(4)))
	bar.add_theme_stylebox_override("grabber_highlight", host._box(Color("ffffff", 0.28), host._i(4)))
	bar.add_theme_stylebox_override("grabber_pressed", host._box(ACCENT, host._i(4)))
