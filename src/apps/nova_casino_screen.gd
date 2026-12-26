class_name NovaCasinoScreen
extends Control

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const NovaCoinBadgeScript = preload("res://src/ui/nova_coin_badge.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")

const RouletteWheelScript = preload("res://src/ui/roulette_wheel.gd")
const BlackjackTableScript = preload("res://src/apps/blackjack_table.gd")
const CasinoBannerScript = preload("res://src/ui/casino_banner.gd")
const NovaCasinoUi = preload("res://src/apps/nova_casino_screen_parts/nova_casino_ui.gd")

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

func _build() -> void: NovaCasinoUi.build(self)

func _make_lobby() -> Control: return NovaCasinoUi.make_lobby(self)

func _fit_banners() -> void: NovaCasinoUi.fit_banners(self)

func _view_of(id: String) -> Control: return NovaCasinoUi.view_of(self, id)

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
	NovaCasinoUi.refresh_header(self)

func _make_board() -> Control: return NovaCasinoUi.make_board(self)

func _make_cell(kind: String, value: int, text: String, tint: Color) -> Control: return NovaCasinoUi.make_cell(self, kind, value, text, tint)

func _red(n: int) -> bool: return NovaCasinoUi.is_red(self, n)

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

func _stake() -> int: return NovaCasinoUi.stake(self)

func _bet_list() -> Array: return NovaCasinoUi.bet_list(self)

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

func _refresh_history() -> void: NovaCasinoUi.refresh_history(self)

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
	NovaCasinoUi.open_link_panel(self)

func _style_pill(button: Button, tint: Color, filled: bool, radius: float) -> void: NovaCasinoUi.style_pill(self, button, tint, filled, radius)

func _style_cell(button: Button, tint: Color, posed: int) -> void: NovaCasinoUi.style_cell(self, button, tint, posed)
