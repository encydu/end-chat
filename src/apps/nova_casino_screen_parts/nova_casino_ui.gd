extends RefCounted
## View builders and pure helpers split out of nova_casino_screen.gd.
##
## Static functions receive the screen as `host` and mirror the original
## methods one-to-one: same node names, text keys, styles and call order.
## The screen keeps one-line delegates so every entry point stays callable.

const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const NovaCoinBadgeScript = preload("res://src/ui/nova_coin_badge.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")
const RouletteWheelScript = preload("res://src/ui/roulette_wheel.gd")
const BlackjackTableScript = preload("res://src/apps/blackjack_table.gd")
const CasinoBannerScript = preload("res://src/ui/casino_banner.gd")

static func build(host) -> void:
	if host._built:
		return
	host._built = true
	host._scale_step = roundi(host._ui() * 10.0)
	host._stacked = host.phone_layout or host.size.x < host._s(820.0)
	if not host.resized.is_connected(host._relayout): host.resized.connect(host._relayout)
	var background:= ColorRect.new()
	background.color = host.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(background)

	var page:= UiKit.pad_all(host, host._i(16))
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:= UiKit.column(page, host._i(12), true)

	var header:= UiKit.row(column, host._i(10))

	host._back_button = UiKit.sized_button("‹", Vector2(host._s(38.0), host._s(38.0)), host._i(24))
	host._back_button.name = "BackToLobby"
	host._back_button.focus_mode = Control.FOCUS_NONE
	host._back_button.tooltip_text = host._t("casino.back", "Back to game selection")
	host._back_button.pressed.connect(host._select_game.bind("menu"))
	host._back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(host._back_button)
	host._title_label = UiKit.plain_label(host._t("casino.title", "NovaCasino"), host._i(22), host.INK)
	host._title_label.name = "CasinoTitle"
	host._title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(host._title_label)
	header.add_child(NovaCoinGlyphScript.create(host._s(22.0)))
	host._balance_label = Label.new()
	host._balance_label.name = "Amount"
	NovaCoinBadgeScript.style_gold(host._balance_label, host._i(18), host._i(2))
	host._balance_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(host._balance_label)
	host._link_button = UiKit.sized_button(host._t("casino.link", "Link my NovaCoins"), Vector2(0.0, host._s(34.0)), host._i(14))
	host._link_button.name = "LinkButton"
	host._link_button.pressed.connect(host._open_link_panel)
	header.add_child(host._link_button)

	host._status = UiKit.wrapped_label("", host._i(14), host.FAINT)
	host._status.name = "Status"
	host._status.visible = false
	column.add_child(host._status)

	var games:= Control.new()
	games.name = "Games"
	games.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	games.size_flags_vertical = Control.SIZE_EXPAND_FILL
	games.clip_contents = true
	column.add_child(games)
	host._games_box = games

	host._lobby_view = host._make_lobby()
	games.add_child(host._lobby_view)

	host._roulette_view = VBoxContainer.new()
	host._roulette_view.name = "RouletteView"
	host._roulette_view.add_theme_constant_override("separation", host._i(12))
	host._roulette_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	games.add_child(host._roulette_view)

	var scroll:= UiKit.scroll(host._roulette_view)
	host._scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body:= UiKit.column(scroll, host._i(14), true)

	var layout: BoxContainer = VBoxContainer.new() if host._stacked else HBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", host._i(24))
	body.add_child(layout)
	var stage:= UiKit.column(layout, host._i(14), true)
	stage.size_flags_stretch_ratio = 1.05

	if not host._stacked:
		stage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var table:= UiKit.column(null, host._i(14), true)

	host._wheel = Control.new()
	host._wheel.name = "Wheel"
	host._wheel.custom_minimum_size = Vector2(0.0, minf(host.size.x - host._s(40.0), host._s(460.0)) if host._stacked else host._s(400.0))
	host._wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(host._wheel)
	var face:= RouletteWheelScript.new()
	face.name = "Face"
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.shown_number = host._shown_number
	if host._shown_number >= 0:
		face.angle = - float(face.POCKETS.find(host._shown_number)) * TAU / face.POCKETS.size()
		face.ball_radius = 0.72
	host._wheel.add_child(face)

	host._result = UiKit.wrapped_label(host._t("casino.idle", "Place your chips, then spin the wheel."), host._i(15), host.DIM)
	host._result.name = "Result"
	host._result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(host._result)

	host._history_row = UiKit.flow(stage, host._i(6), host._i(6))
	host._history_row.name = "History"

	layout.add_child(table)
	var chips_row:= UiKit.row(table, host._i(8))
	chips_row.name = "Chips"
	chips_row.add_child(UiKit.plain_label(host._t("casino.chip", "Chip"), host._i(13), host.FAINT))
	for value in host.CHIPS:
		var chip:= UiKit.sized_button(NovaCoinServiceScript.format_amount(value), Vector2(host._s(66.0), host._s(44.0)), host._i(15))
		chip.name = "Chip_%d" % value
		chip.pressed.connect( func() -> void:
			host._chip = value
			host._refresh_board())
		host._chip_buttons[value] = chip
		chips_row.add_child(chip)

	table.add_child(host._make_board())

	var footer: BoxContainer = VBoxContainer.new() if host._stacked else HBoxContainer.new()
	footer.add_theme_constant_override("separation", host._i(10))
	host._roulette_view.add_child(footer)
	host._stake_label = UiKit.plain_label("", host._i(15), host.GOLD)
	host._stake_label.name = "Stake"
	host._stake_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._stake_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(host._stake_label)
	host._clear_button = UiKit.sized_button(host._t("casino.clear", "Clear"), Vector2(host._s(110.0), host._s(40.0)), host._i(14))
	host._clear_button.name = "ClearButton"
	host._clear_button.pressed.connect( func() -> void:
		host._bets.clear()
		host._refresh_board())
	var actions:= UiKit.row(footer, host._i(10))
	host._clear_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(host._clear_button)
	host._spin_button = UiKit.sized_button(host._t("casino.spin", "Spin the wheel"), Vector2(host._s(190.0), host._s(40.0)), host._i(15))
	host._spin_button.name = "SpinButton"
	host._spin_button.pressed.connect(host._on_spin_pressed)
	host._spin_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(host._spin_button)

	host._blackjack_scroll = UiKit.scroll(games)
	host._blackjack_scroll.name = "BlackjackScroll"
	host._blackjack_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._blackjack_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host._blackjack_view = BlackjackTableScript.new()
	host._blackjack_view.name = "BlackjackView"
	host._blackjack_view.ui_scale = host._ui()
	host._blackjack_view.stacked = host._stacked
	host._blackjack_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host._blackjack_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host._blackjack_scroll.add_child(host._blackjack_view)
	host._blackjack_view.setup(host.blackjack, host.coin)

	host._show_view(host._game, false)
	host._refresh_board()

static func make_lobby(host) -> Control:

	var view:= MarginContainer.new()
	view.name = "LobbyView"
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		view.add_theme_constant_override(side, host._i(24))
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:= VBoxContainer.new()

	column.add_theme_constant_override("separation", host._i(26))

	column.alignment = BoxContainer.ALIGNMENT_CENTER
	view.add_child(column)
	host._lobby_column = column
	host._banner_cards.clear()
	column.resized.connect(host._fit_banners)

	var pitch:= UiKit.wrapped_label(host._t("casino.pick", "Pick your table. The NovaCoins are the same on both."), host._i(14), host.DIM)
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(pitch)

	for raw in host.GAMES:
		var entry: Dictionary = raw
		var id:= str(entry["id"])
		var card: CasinoBanner = CasinoBannerScript.new()
		card.name = "Banner_" + id
		card.banner = load(host.BANNER_ROOT + str(entry["banner"]))
		card.title = host._t(str(entry["key"]), str(entry["fallback"]))
		card.subtitle = host._t(str(entry["sub"]), str(entry["sub_fallback"]))
		card.accent = Color(str(entry["tint"]))
		card.page = host.BG
		card.ui_scale = host._ui()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.y = host._s(140.0)
		card.pressed.connect(host._select_game.bind(id))

		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		column.add_child(card)
		card.build()
		host._banner_cards.append(card)
	return view

static func fit_banners(host) -> void:
	if host._lobby_column == null or not is_instance_valid(host._lobby_column):
		return
	# Fit against the games area, never against the column's own rect: sizing the
	# banners from the column makes its minimum height feed back into the room.
	var room: Vector2 = host._lobby_column.size
	var pad: float = host._s(24.0)
	if host._games_box != null and is_instance_valid(host._games_box):
		room = host._games_box.size
		if host._lobby_view != null and is_instance_valid(host._lobby_view):
			pad = float(host._lobby_view.get_theme_constant("margin_left"))
	var width: float = room.x - pad * 2.0
	if width <= 1.0:
		return
	var gap:= float(host._lobby_column.get_theme_constant("separation"))
	var reserved:= gap * float(maxi(host._lobby_column.get_child_count() - 1, 0))
	for child in host._lobby_column.get_children():
		if child is CasinoBanner:
			continue
		reserved += child.get_combined_minimum_size().y
	var rows:= maxi(host._banner_cards.size(), 1)
	var usable:= maxf(room.y - pad * 2.0 - reserved, host._s(120.0) * float(rows))
	var height:= minf(width / host.BANNER_RATIO, usable / float(rows))
	for card in host._banner_cards:
		if is_instance_valid(card):
			card.custom_minimum_size.y = height

static func view_of(host, id: String) -> Control:
	match id:
		"roulette": return host._roulette_view
		"blackjack": return host._blackjack_scroll if host._blackjack_scroll != null and is_instance_valid(host._blackjack_scroll) else host._blackjack_view
	return host._lobby_view

static func make_board(host) -> Control:
	var holder:= UiKit.column(null, host._i(8), true)
	var columns:= 6

	var zero: Control = host._make_cell("straight", 0, "0", host.GREEN)
	zero.custom_minimum_size = Vector2(0.0, host._s(40.0))
	holder.add_child(zero)

	var numbers:= UiKit.grid(holder, columns, host._i(4), host._i(4))
	numbers.name = "Numbers"
	for n in range(1, 37):
		numbers.add_child(host._make_cell("straight", n, str(n), host.RED if host._red(n) else host.BLACK))

	var groups:= UiKit.grid(holder, 3, host._i(4), host._i(4))
	groups.name = "Groups"
	for v in [1, 2, 3]:
		groups.add_child(host._make_cell("dozen", v, host._t("casino.bet_dozen_%d" % v, ["1–12", "13–24", "25–36"][v - 1]), host.FELT))
	for v in [1, 2, 3]:
		groups.add_child(host._make_cell("column", v, host._t("casino.bet_column", "Column %d") % v, host.FELT))

	var outside:= UiKit.grid(holder, 3, host._i(4), host._i(4))
	outside.name = "Outside"
	for entry in host.OUTSIDE:
		var kind:= str(entry["type"])
		var tint: Color = host.FELT
		if kind == "red":
			tint = host.RED
		elif kind == "black":
			tint = host.BLACK
		outside.add_child(host._make_cell(kind, -1, host._t(str(entry["key"]), str(entry["fallback"])), tint))
	return holder

static func make_cell(host, kind: String, value: int, text: String, tint: Color) -> Control:
	var key:= kind if value < 0 else "%s:%d" % [kind, value]
	var button:= UiKit.sized_button(text, Vector2(0.0, host._s(46.0)), host._i(16), Control.SIZE_EXPAND_FILL)
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.name = "Cell_" + key.replace(":", "_")
	button.set_meta("key", key)
	button.set_meta("tint", tint)
	button.pressed.connect( func() -> void: host._place(kind, value))
	host._cells[key] = button
	return button

static func is_red(host, n: int) -> bool:
	if host.casino != null and not host.casino.red.is_empty():
		return host.casino.is_red(n)
	return [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36].has(n)

static func stake(host) -> int:
	var total:= 0
	for key in host._bets:
		total += int(host._bets[key])
	return total

static func bet_list(host) -> Array:
	var out: Array = []
	for key in host._bets:
		var parts:= str(key).split(":")
		var bet:= {"type": parts[0], "amount": int(host._bets[key])}
		if parts.size() > 1:
			bet["value"] = int(parts[1])
		out.append(bet)
	return out

static func refresh_history(host) -> void:
	if host._history_row == null or host.casino == null or host._presenting:
		return
	UiKit.clear(host._history_row)
	if host.casino.history.is_empty():
		return
	host._history_row.add_child(UiKit.plain_label(host._t("casino.last", "Recent numbers"), host._i(12), host.FAINT))
	for entry in host.casino.history:
		var n:= int((entry as Dictionary).get("number", -1))
		if n < 0:
			continue
		var pill:= UiKit.plain_label(" %d " % n, host._i(12), host.INK)
		var box:= PanelContainer.new()
		var style:= StyleBoxFlat.new()
		style.bg_color = host.GREEN if n == 0 else (host.RED if host._red(n) else host.BLACK)
		style.set_corner_radius_all(host._i(8))
		style.set_content_margin_all(host._s(3.0))
		box.add_theme_stylebox_override("panel", style)
		box.add_child(pill)
		host._history_row.add_child(box)

static func style_pill(host, button: Button, tint: Color, filled: bool, radius: float) -> void:
	var normal:= StyleBoxFlat.new()
	normal.bg_color = tint if filled else Color(tint, 0.16)
	normal.set_corner_radius_all(int(radius))
	normal.set_border_width_all(maxi(host._i(1), 1))
	normal.border_color = Color(tint, 0.75)
	normal.content_margin_left = host._s(12.0)
	normal.content_margin_right = host._s(12.0)
	normal.content_margin_top = host._s(6.0)
	normal.content_margin_bottom = host._s(6.0)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, normal)
	var ink: Color = host.BG if filled else tint
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", Color(ink, 0.55))

static func style_cell(host, button: Button, tint: Color, posed: int) -> void:
	var style:= StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(host._i(8))
	style.set_border_width_all(maxi(host._i(2), 1) if posed > 0 else 1)
	style.border_color = host.GOLD if posed > 0 else Color(1.0, 1.0, 1.0, 0.14)
	style.content_margin_left = host._s(4.0)
	style.content_margin_right = host._s(4.0)
	style.content_margin_top = host._s(4.0)
	style.content_margin_bottom = host._s(4.0)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, host.GOLD if posed > 0 else host.INK)

	var base:= str(button.get_meta("label", ""))
	if base.is_empty():
		base = button.text.split("\n")[0]
		button.set_meta("label", base)
	button.text = base if posed <= 0 else "%s\n%s" % [base, NovaCoinServiceScript.format_amount(posed)]

static func refresh_header(host) -> void:
	if host._title_label == null:
		return
	var name: String = host._t("casino.title", "NovaCasino")
	for raw in host.GAMES:
		var entry: Dictionary = raw
		if str(entry["id"]) == host._game:
			name = host._t(str(entry["key"]), str(entry["fallback"]))
	host._title_label.text = name
	if host._back_button != null:
		host._back_button.visible = host._game != "menu"
		host._style_pill(host._back_button, host.GOLD, false, host._s(12.0))

static func open_link_panel(host) -> void:
	host._say(host._t("casino.link_where", "Your NovaCoin balance is the same here and in the shop."), host.DIM)
