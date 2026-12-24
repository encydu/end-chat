class_name NovaCasinoScreen
extends Control

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const NovaCoinBadgeScript = preload("res://src/ui/nova_coin_badge.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")

const RouletteWheelScript = preload("res://src/ui/roulette_wheel.gd")
const BlackjackTableScript = preload("res://src/apps/blackjack_table.gd")
const CasinoBannerScript = preload("res://src/ui/casino_banner.gd")

const BANNER_ROOT:= "res://assets/ui/casino/"

const GAMES:= [
	{"id": "roulette", "key": "casino.game_roulette", "fallback": "Roulette",
		"sub": "casino.sub_roulette", "sub_fallback": "37 pockets, one zero",
		"banner": "banner_roulette.png", "tint": "ff3f9a"},
	{"id": "blackjack", "key": "casino.game_blackjack", "fallback": "Blackjack",
		"sub": "casino.sub_blackjack", "sub_fallback": "Le blackjack paie 3 pour 2",
		"banner": "banner_blackjack.png", "tint": "b661ff"},
]

const FADE_OUT:= 0.15
const FADE_IN:= 0.22

const BANNER_RATIO:= 1.62

const PHONE_UI_SCALE:= 1.9
const DESIGN_HEIGHT:= 900.0

const BG:= Color("0b1a12")
const FELT:= Color("13432c")
const INK:= Color("f2f7f3")
const DIM:= Color("9db4a6")
const FAINT:= Color("6a8375")
const CARD:= Color("102a1d")
const GOLD:= Color("ffc45a")
const RED:= Color("d32b48")
const BLACK:= Color("1a1520")
const GREEN:= Color("2fae6a")
const GOOD:= Color("7de2b0")
const BAD:= Color("ff7390")

const CHIPS:= [10, 20, 50, 100]

const OUTSIDE:= [
	{"type": "low", "key": "casino.bet_low", "fallback": "1–18"},
	{"type": "even", "key": "casino.bet_even", "fallback": "Pair"},
	{"type": "red", "key": "casino.bet_red", "fallback": "Rouge"},
	{"type": "black", "key": "casino.bet_black", "fallback": "Noir"},
	{"type": "odd", "key": "casino.bet_odd", "fallback": "Impair"},
	{"type": "high", "key": "casino.bet_high", "fallback": "19–36"},
]

var engine: StoryEngine
var casino: NovaCasino
var blackjack: NovaBlackjack
var coin: NovaCoin
var phone_layout:= false

var _built:= false
var _chip:= 10

var _bets: Dictionary = {}
var _balance_label: Label
var _link_button: Button
var _status: Label
var _stake_label: Label
var _spin_button: Button
var _clear_button: Button
var _wheel: Control
var _result: Label
var _history_row: Control
var _cells: Dictionary = {}
var _chip_buttons: Dictionary = {}
var _overlay: Control
var _spin_tween: Tween
var _shown_number:= -1
var _presenting:= false
var _pending_message:= ""
var _pending_color:= DIM
var _scroll: ScrollContainer
var _scale_step:= 0
var _stacked:= false
var _layout_queued:= false

var _game:= "menu"
var _switching:= false
var _lobby_view: Control
var _roulette_view: Control
var _blackjack_view: BlackjackTable
var _blackjack_scroll: ScrollContainer
var _games_box: Control
var _lobby_column: Control
var _banner_cards: Array[Control] = []
var _title_label: Label
var _back_button: Button
var _switch_tween: Tween

func _init() -> void:
	set_meta("desktop_native_layout", true)

func setup(value: StoryEngine) -> void:
	engine = value
	if casino == null and Engine.has_meta("ec_novacasino"):
		casino = Engine.get_meta("ec_novacasino")
	if blackjack == null and Engine.has_meta("ec_novablackjack"):
		blackjack = Engine.get_meta("ec_novablackjack")
	if coin == null and Engine.has_meta("ec_novacoin"):
		coin = Engine.get_meta("ec_novacoin")
	_build()
	if casino != null:
		if not casino.state_changed.is_connected(_on_state):
			casino.state_changed.connect(_on_state)
			casino.spin_finished.connect(_on_spin_finished)
		casino.load_state()

		casino.claim_pending()
	if blackjack != null:
		blackjack.load_state()

		blackjack.claim_pending()
	if coin != null and not coin.changed.is_connected(_refresh_balance):
		coin.changed.connect(_refresh_balance)

func refresh() -> void:
	if not _built:
		return
	_refresh_balance()
	_refresh_board()

func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or not _built:
		return
	if not is_visible_in_tree():
		return
	if casino != null:
		casino.load_state()
		casino.claim_pending()
	if blackjack != null:
		blackjack.load_state()
		blackjack.claim_pending()
	if coin != null and coin.linked:
		coin.refresh()

func set_compact_layout(enabled: bool) -> void:
	set_meta("desktop_native_layout", not enabled)
	if phone_layout == enabled:
		return
	phone_layout = enabled
	if _built:
		_rebuild_all()

func _rebuild_all() -> void:

	var face: Control = _wheel.get_node("Face") if is_instance_valid(_wheel) else null
	var message:= _result.text if is_instance_valid(_result) else ""
	var tint:= _result.get_theme_color("font_color") if is_instance_valid(_result) else DIM
	if face != null: _wheel.remove_child(face)
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_built = false
	_cells.clear()
	_chip_buttons.clear()
	_overlay = null
	_wheel = null
	_build()
	if face != null:
		var unused:= _wheel.get_node("Face")
		_wheel.remove_child(unused)
		unused.queue_free()
		_wheel.add_child(face)
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_say(message, tint)
	_refresh_board()

func _relayout() -> void:
	if _layout_queued or not _built: return
	_layout_queued = true
	call_deferred("_apply_layout")

func _apply_layout() -> void:
	_layout_queued = false
	if not _built: return
	if roundi(_ui() * 10.0) != _scale_step or (phone_layout or size.x < _s(820.0)) != _stacked:
		_rebuild_all()
	elif _stacked:
		_wheel.custom_minimum_size.y = minf(size.x - _s(40.0), _s(460.0))

func get_max_logical_width() -> float:
	return 3600.0

func _ui() -> float:
	var by_height:= clampf(size.y / DESIGN_HEIGHT, 1.0, 2.1) if size.y > 0.0 else 1.0
	return maxf(by_height, PHONE_UI_SCALE) if phone_layout else by_height

func _s(value: float) -> float:
	return value * _ui()

func _i(value: int) -> int:
	return int(round(float(value) * _ui()))

func _t(key: String, fallback: String) -> String:
	return TextCatalogScript.ui_text(key, fallback)

func _is_linked() -> bool:
	return coin != null and coin.linked

func _balance() -> int:
	if coin != null and coin.linked:
		return coin.balance
	return casino.balance if casino != null else -1

func _build() -> void:
	if _built:
		return
	_built = true
	_scale_step = roundi(_ui() * 10.0)
	_stacked = phone_layout or size.x < _s(820.0)
	if not resized.is_connected(_relayout): resized.connect(_relayout)
	var background:= ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var page:= UiKit.pad_all(self, _i(16))
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:= UiKit.column(page, _i(12), true)

	var header:= UiKit.row(column, _i(10))

	_back_button = UiKit.sized_button("‹", Vector2(_s(38.0), _s(38.0)), _i(24))
	_back_button.name = "BackToLobby"
	_back_button.focus_mode = Control.FOCUS_NONE
	_back_button.tooltip_text = _t("casino.back", "Back to game selection")
	_back_button.pressed.connect(_select_game.bind("menu"))
	_back_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_back_button)
	_title_label = UiKit.plain_label(_t("casino.title", "NovaCasino"), _i(22), INK)
	_title_label.name = "CasinoTitle"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_title_label)
	header.add_child(NovaCoinGlyphScript.create(_s(22.0)))
	_balance_label = Label.new()
	_balance_label.name = "Amount"
	NovaCoinBadgeScript.style_gold(_balance_label, _i(18), _i(2))
	_balance_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_balance_label)
	_link_button = UiKit.sized_button(_t("casino.link", "Link my NovaCoins"), Vector2(0.0, _s(34.0)), _i(14))
	_link_button.name = "LinkButton"
	_link_button.pressed.connect(_open_link_panel)
	header.add_child(_link_button)

	_status = UiKit.wrapped_label("", _i(14), FAINT)
	_status.name = "Status"
	_status.visible = false
	column.add_child(_status)

	var games:= Control.new()
	games.name = "Games"
	games.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	games.size_flags_vertical = Control.SIZE_EXPAND_FILL
	games.clip_contents = true
	column.add_child(games)
	_games_box = games

	_lobby_view = _make_lobby()
	games.add_child(_lobby_view)

	_roulette_view = VBoxContainer.new()
	_roulette_view.name = "RouletteView"
	_roulette_view.add_theme_constant_override("separation", _i(12))
	_roulette_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	games.add_child(_roulette_view)

	var scroll:= UiKit.scroll(_roulette_view)
	_scroll = scroll
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var body:= UiKit.column(scroll, _i(14), true)

	var layout: BoxContainer = VBoxContainer.new() if _stacked else HBoxContainer.new()
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_theme_constant_override("separation", _i(24))
	body.add_child(layout)
	var stage:= UiKit.column(layout, _i(14), true)
	stage.size_flags_stretch_ratio = 1.05

	if not _stacked:
		stage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var table:= UiKit.column(null, _i(14), true)

	_wheel = Control.new()
	_wheel.name = "Wheel"
	_wheel.custom_minimum_size = Vector2(0.0, minf(size.x - _s(40.0), _s(460.0)) if _stacked else _s(400.0))
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(_wheel)
	var face:= RouletteWheelScript.new()
	face.name = "Face"
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.shown_number = _shown_number
	if _shown_number >= 0:
		face.angle = - float(face.POCKETS.find(_shown_number)) * TAU / face.POCKETS.size()
		face.ball_radius = 0.72
	_wheel.add_child(face)

	_result = UiKit.wrapped_label(_t("casino.idle", "Place your chips, then spin the wheel."), _i(15), DIM)
	_result.name = "Result"
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage.add_child(_result)

	_history_row = UiKit.flow(stage, _i(6), _i(6))
	_history_row.name = "History"

	layout.add_child(table)
	var chips_row:= UiKit.row(table, _i(8))
	chips_row.name = "Chips"
	chips_row.add_child(UiKit.plain_label(_t("casino.chip", "Chip"), _i(13), FAINT))
	for value in CHIPS:
		var chip:= UiKit.sized_button(NovaCoinServiceScript.format_amount(value), Vector2(_s(66.0), _s(44.0)), _i(15))
		chip.name = "Chip_%d" % value
		chip.pressed.connect( func() -> void:
			_chip = value
			_refresh_board())
		_chip_buttons[value] = chip
		chips_row.add_child(chip)

	table.add_child(_make_board())

	var footer: BoxContainer = VBoxContainer.new() if _stacked else HBoxContainer.new()
	footer.add_theme_constant_override("separation", _i(10))
	_roulette_view.add_child(footer)
	_stake_label = UiKit.plain_label("", _i(15), GOLD)
	_stake_label.name = "Stake"
	_stake_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stake_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(_stake_label)
	_clear_button = UiKit.sized_button(_t("casino.clear", "Clear"), Vector2(_s(110.0), _s(40.0)), _i(14))
	_clear_button.name = "ClearButton"
	_clear_button.pressed.connect( func() -> void:
		_bets.clear()
		_refresh_board())
	var actions:= UiKit.row(footer, _i(10))
	_clear_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_clear_button)
	_spin_button = UiKit.sized_button(_t("casino.spin", "Spin the wheel"), Vector2(_s(190.0), _s(40.0)), _i(15))
	_spin_button.name = "SpinButton"
	_spin_button.pressed.connect(_on_spin_pressed)
	_spin_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_spin_button)

	_blackjack_scroll = UiKit.scroll(games)
	_blackjack_scroll.name = "BlackjackScroll"
	_blackjack_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blackjack_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_blackjack_view = BlackjackTableScript.new()
	_blackjack_view.name = "BlackjackView"
	_blackjack_view.ui_scale = _ui()
	_blackjack_view.stacked = _stacked
	_blackjack_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_blackjack_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_blackjack_scroll.add_child(_blackjack_view)
	_blackjack_view.setup(blackjack, coin)

	_show_view(_game, false)
	_refresh_board()

func _make_lobby() -> Control:

	var view:= MarginContainer.new()
	view.name = "LobbyView"
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		view.add_theme_constant_override(side, _i(24))
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column:= VBoxContainer.new()

	column.add_theme_constant_override("separation", _i(26))

	column.alignment = BoxContainer.ALIGNMENT_CENTER
	view.add_child(column)
	_lobby_column = column
	_banner_cards.clear()
	column.resized.connect(_fit_banners)

	var pitch:= UiKit.wrapped_label(_t("casino.pick", "Pick your table. The NovaCoins are the same on both."), _i(14), DIM)
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(pitch)

	for raw in GAMES:
		var entry: Dictionary = raw
		var id:= str(entry["id"])
		var card: CasinoBanner = CasinoBannerScript.new()
		card.name = "Banner_" + id
		card.banner = load(BANNER_ROOT + str(entry["banner"]))
		card.title = _t(str(entry["key"]), str(entry["fallback"]))
		card.subtitle = _t(str(entry["sub"]), str(entry["sub_fallback"]))
		card.accent = Color(str(entry["tint"]))
		card.page = BG
		card.ui_scale = _ui()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size.y = _s(140.0)
		card.pressed.connect(_select_game.bind(id))

		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		column.add_child(card)
		card.build()
		_banner_cards.append(card)
	return view

func _fit_banners() -> void:
	if _lobby_column == null or not is_instance_valid(_lobby_column):
		return
	# Fit against the games area, never against the column's own rect: sizing the
	# banners from the column makes its minimum height feed back into the room.
	var room:= _lobby_column.size
	var pad:= _s(24.0)
	if _games_box != null and is_instance_valid(_games_box):
		room = _games_box.size
		if _lobby_view != null and is_instance_valid(_lobby_view):
			pad = float(_lobby_view.get_theme_constant("margin_left"))
	var width:= room.x - pad * 2.0
	if width <= 1.0:
		return
	var gap:= float(_lobby_column.get_theme_constant("separation"))
	var reserved:= gap * float(maxi(_lobby_column.get_child_count() - 1, 0))
	for child in _lobby_column.get_children():
		if child is CasinoBanner:
			continue
		reserved += child.get_combined_minimum_size().y
	var rows:= maxi(_banner_cards.size(), 1)
	var usable:= maxf(room.y - pad * 2.0 - reserved, _s(120.0) * float(rows))
	var height:= minf(width / BANNER_RATIO, usable / float(rows))
	for card in _banner_cards:
		if is_instance_valid(card):
			card.custom_minimum_size.y = height

func _view_of(id: String) -> Control:
	match id:
		"roulette": return _roulette_view
		"blackjack": return _blackjack_scroll if _blackjack_scroll != null and is_instance_valid(_blackjack_scroll) else _blackjack_view
	return _lobby_view

func _select_game(id: String) -> void:
	if _game == id or _switching or not _built:
		return
	_show_view(id, true)

func _show_view(id: String, animate: bool) -> void:
	var previous:= _view_of(_game)
	var forward:= _game == "menu"
	_game = id
	var next:= _view_of(id)
	for view in [_lobby_view, _roulette_view, _blackjack_scroll]:
		if view == null:
			continue
		view.pivot_offset = view.size * 0.5
		if view != previous and view != next:
			view.visible = false
	_refresh_header()
	if _blackjack_view != null and id == "blackjack":
		_blackjack_view.refresh()

	if not animate or previous == null or next == null or previous == next:
		if previous != null: previous.visible = false
		next.visible = true
		next.modulate.a = 1.0
		next.scale = Vector2.ONE
		_refresh_actions()
		return

	_switching = true
	if _switch_tween != null and _switch_tween.is_valid():
		_switch_tween.kill()
	next.visible = true
	next.modulate.a = 0.0
	next.scale = Vector2.ONE * (0.965 if forward else 1.035)
	_switch_tween = create_tween().set_parallel(true)
	_switch_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_switch_tween.tween_property(previous, "modulate:a", 0.0, FADE_OUT)
	_switch_tween.tween_property(previous, "scale",
		Vector2.ONE * (1.045 if forward else 0.96), FADE_OUT)
	_switch_tween.chain().tween_callback( func() -> void:
		previous.visible = false
		previous.modulate.a = 1.0
		previous.scale = Vector2.ONE)
	_switch_tween.chain().set_parallel(true)
	_switch_tween.tween_property(next, "modulate:a", 1.0, FADE_IN)
	_switch_tween.tween_property(next, "scale", Vector2.ONE, FADE_IN)
	_switch_tween.chain().tween_callback( func() -> void:
		_switching = false
		_refresh_actions())

func _refresh_header() -> void:
	if _title_label == null:
		return
	var name:= _t("casino.title", "NovaCasino")
	for raw in GAMES:
		var entry: Dictionary = raw
		if str(entry["id"]) == _game:
			name = _t(str(entry["key"]), str(entry["fallback"]))
	_title_label.text = name
	if _back_button != null:
		_back_button.visible = _game != "menu"
		_style_pill(_back_button, GOLD, false, _s(12.0))

func _make_board() -> Control:
	var holder:= UiKit.column(null, _i(8), true)
	var columns:= 6

	var zero:= _make_cell("straight", 0, "0", GREEN)
	zero.custom_minimum_size = Vector2(0.0, _s(40.0))
	holder.add_child(zero)

	var numbers:= UiKit.grid(holder, columns, _i(4), _i(4))
	numbers.name = "Numbers"
	for n in range(1, 37):
		numbers.add_child(_make_cell("straight", n, str(n), RED if _red(n) else BLACK))

	var groups:= UiKit.grid(holder, 3, _i(4), _i(4))
	groups.name = "Groups"
	for v in [1, 2, 3]:
		groups.add_child(_make_cell("dozen", v, _t("casino.bet_dozen_%d" % v, ["1–12", "13–24", "25–36"][v - 1]), FELT))
	for v in [1, 2, 3]:
		groups.add_child(_make_cell("column", v, _t("casino.bet_column", "Column %d") % v, FELT))

	var outside:= UiKit.grid(holder, 3, _i(4), _i(4))
	outside.name = "Outside"
	for entry in OUTSIDE:
		var kind:= str(entry["type"])
		var tint:= FELT
		if kind == "red":
			tint = RED
		elif kind == "black":
			tint = BLACK
		outside.add_child(_make_cell(kind, -1, _t(str(entry["key"]), str(entry["fallback"])), tint))
	return holder

func _make_cell(kind: String, value: int, text: String, tint: Color) -> Control:
	var key:= kind if value < 0 else "%s:%d" % [kind, value]
	var button:= UiKit.sized_button(text, Vector2(0.0, _s(46.0)), _i(16), Control.SIZE_EXPAND_FILL)
	button.clip_text = true
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.name = "Cell_" + key.replace(":", "_")
	button.set_meta("key", key)
	button.set_meta("tint", tint)
	button.pressed.connect( func() -> void: _place(kind, value))
	_cells[key] = button
	return button

func _red(n: int) -> bool:
	if casino != null and not casino.red.is_empty():
		return casino.is_red(n)
	return [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36].has(n)

func _place(kind: String, value: int) -> void:
	if casino == null or casino.spinning or _presenting:
		return
	if not _is_linked():
		_open_link_panel()
		return
	var key:= kind if value < 0 else "%s:%d" % [kind, value]
	var already: int = int(_bets.get(key, 0))
	var stake:= _stake()

	if already == 0 and _bets.size() >= casino.max_bets:
		_say(_t("casino.err_too_many", "You can't cover more than %d spots in one spin.") % casino.max_bets, BAD)
		return
	if stake + _chip > casino.max_stake:
		_say(_t("casino.err_max", "One spin can't go above %s NovaCoins in total.") % NovaCoinServiceScript.format_amount(casino.max_stake), BAD)
		return
	_bets[key] = already + _chip
	_refresh_board()

func _stake() -> int:
	var total:= 0
	for key in _bets:
		total += int(_bets[key])
	return total

func _bet_list() -> Array:
	var out: Array = []
	for key in _bets:
		var parts:= str(key).split(":")
		var bet:= {"type": parts[0], "amount": int(_bets[key])}
		if parts.size() > 1:
			bet["value"] = int(parts[1])
		out.append(bet)
	return out

func _refresh_balance() -> void:
	if _balance_label == null:
		return
	var linked:= _is_linked()
	_balance_label.text = NovaCoinServiceScript.format_amount(maxi(_balance(), 0)) if linked else "—"
	_balance_label.visible = true
	if _link_button != null:
		_link_button.visible = not linked
	_refresh_actions()

func _refresh_board() -> void:
	if not _built:
		return
	_refresh_balance()
	for value in _chip_buttons:
		_chip_buttons[value].disabled = _presenting or (casino != null and casino.spinning)
		_style_pill(_chip_buttons[value], GOLD, value == _chip, _s(14.0))
	for key in _cells:
		var cell: Button = _cells[key]
		if not is_instance_valid(cell):
			continue
		var posed:= int(_bets.get(key, 0))
		var tint: Color = cell.get_meta("tint")
		cell.disabled = _presenting or (casino != null and casino.spinning)
		_style_cell(cell, tint, posed)
	_refresh_history()
	_refresh_actions()

func _refresh_actions() -> void:
	if _stake_label == null or casino == null:
		return
	var stake:= _stake()
	_stake_label.text = _t("casino.staked", "Staked: %s NC across %d spot(s)") % [NovaCoinServiceScript.format_amount(stake), _bets.size()] if stake > 0\
	else _t("casino.nothing_staked", "No chips placed.")
	if _clear_button != null:
		_clear_button.disabled = stake <= 0 or casino.spinning or _presenting
		_style_pill(_clear_button, DIM, false, _s(16.0))
	if _spin_button == null:
		return
	var linked:= _is_linked()
	var affordable:= linked and _balance() >= stake
	var ready: bool = stake > 0 and affordable and not casino.spinning and not _presenting
	if casino.spinning or _presenting:
		_spin_button.text = _t("casino.spinning", "The wheel is spinning…")
	elif linked and stake > 0 and not affordable:
		_spin_button.text = _t("casino.err_short_short", "Not enough coins")
	else:
		_spin_button.text = _t("casino.spin", "Spin the wheel")

	_spin_button.disabled = not ready
	_style_pill(_spin_button, GOLD if ready else Color(GOLD, 0.45), ready, _s(16.0))
	if _status != null:

		var offline:= false
		match _game:
			"roulette": offline = casino != null and not casino.reachable
			"blackjack": offline = blackjack != null and not blackjack.reachable
			_: offline = (casino != null and not casino.reachable)\
			or (blackjack != null and not blackjack.reachable)
		_status.visible = offline or not linked
		if offline:
			_status.text = _t("casino.offline", "Offline: the casino will reopen when the server answers.")
		elif not linked:
			_status.text = _t("casino.link_hint", "Link your NovaCoins to play.")

func _refresh_history() -> void:
	if _history_row == null or casino == null or _presenting:
		return
	UiKit.clear(_history_row)
	if casino.history.is_empty():
		return
	_history_row.add_child(UiKit.plain_label(_t("casino.last", "Recent numbers"), _i(12), FAINT))
	for entry in casino.history:
		var n:= int((entry as Dictionary).get("number", -1))
		if n < 0:
			continue
		var pill:= UiKit.plain_label(" %d " % n, _i(12), INK)
		var box:= PanelContainer.new()
		var style:= StyleBoxFlat.new()
		style.bg_color = GREEN if n == 0 else (RED if _red(n) else BLACK)
		style.set_corner_radius_all(_i(8))
		style.set_content_margin_all(_s(3.0))
		box.add_theme_stylebox_override("panel", style)
		box.add_child(pill)
		_history_row.add_child(box)

func _say(message: String, color: Color) -> void:
	if _result == null:
		return
	_result.text = message
	_result.add_theme_color_override("font_color", color)

func _on_spin_pressed() -> void:
	if casino == null:
		return
	if not _is_linked():
		_open_link_panel()
		return
	if _stake() <= 0 or _presenting or casino.spinning:
		return
	_say(_t("casino.spinning", "The wheel is spinning…"), GOLD)
	_animate_spin()
	casino.spin(_bet_list())
	_refresh_actions()

func _on_state() -> void:
	if not _built:
		return
	_refresh_board()

func _on_spin_finished(ok: bool, message: String, number: int, payout: int) -> void:
	if not _built:
		return
	if ok:
		_bets.clear()
		_pending_message = message
		_pending_color = GOOD if payout > 0 else DIM
		_shown_number = number
		_presenting = true
		var face: Control = _wheel.get_node("Face")
		face.land(number)
		if _spin_tween != null: _spin_tween.kill()
		_spin_tween = create_tween()
		_spin_tween.tween_interval(4.25)
		_spin_tween.tween_callback(_reveal_result)
	else:
		if _spin_tween != null: _spin_tween.kill()
		_presenting = false
		_shown_number = -1
		_wheel.get_node("Face").cancel()

		if casino != null:
			casino.settle()
		_say(message, BAD)
	_refresh_board()

func _reveal_result() -> void:
	_presenting = false

	if casino != null:
		casino.settle()
	_say(_pending_message, _pending_color)
	_refresh_board()

func _animate_spin() -> void:
	if _wheel == null:
		return
	_shown_number = -1
	_presenting = true
	_scroll.scroll_vertical = 0
	_wheel.get_node("Face").start()
	_refresh_board()

func _open_link_panel() -> void:

	_say(_t("casino.link_where", "Your NovaCoin balance is the same here and in the shop."), DIM)

func _style_pill(button: Button, tint: Color, filled: bool, radius: float) -> void:
	var normal:= StyleBoxFlat.new()
	normal.bg_color = tint if filled else Color(tint, 0.16)
	normal.set_corner_radius_all(int(radius))
	normal.set_border_width_all(maxi(_i(1), 1))
	normal.border_color = Color(tint, 0.75)
	normal.content_margin_left = _s(12.0)
	normal.content_margin_right = _s(12.0)
	normal.content_margin_top = _s(6.0)
	normal.content_margin_bottom = _s(6.0)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, normal)
	var ink:= BG if filled else tint
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, ink)
	button.add_theme_color_override("font_disabled_color", Color(ink, 0.55))

func _style_cell(button: Button, tint: Color, posed: int) -> void:
	var style:= StyleBoxFlat.new()
	style.bg_color = tint
	style.set_corner_radius_all(_i(8))
	style.set_border_width_all(maxi(_i(2), 1) if posed > 0 else 1)
	style.border_color = GOLD if posed > 0 else Color(1.0, 1.0, 1.0, 0.14)
	style.content_margin_left = _s(4.0)
	style.content_margin_right = _s(4.0)
	style.content_margin_top = _s(4.0)
	style.content_margin_bottom = _s(4.0)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		button.add_theme_stylebox_override(state, style)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, GOLD if posed > 0 else INK)

	var base:= str(button.get_meta("label", ""))
	if base.is_empty():
		base = button.text.split("\n")[0]
		button.set_meta("label", base)
	button.text = base if posed <= 0 else "%s\n%s" % [base, NovaCoinServiceScript.format_amount(posed)]
