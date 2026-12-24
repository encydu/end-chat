extends SceneTree

# Windowed preview / screenshot tool for the NovaCasino (roulette + blackjack) and
# Playtest quest selector screens. Mirrors tools/preview_package_inspector.gd (PR #29)
# and the desktop shell geometry from src/shell/desktop/os_window.gd.
#
# Usage (windowed, GLES3):
#   godot --path . --resolution 1004x747 --position 0,0 \
#       --script res://tools/preview_casino_playtest.gd -- \
#       --mode=blackjack_result --locale=fr --shell=desktop --host=1004x747 --shot=out_name
#
#   --mode: roulette | roulette_bets | blackjack_idle | blackjack_playing |
#           blackjack_split | blackjack_result | playtest
#   --shell: desktop (root stretch disabled, native screens at scale 1.0) | phone (1080x2144)

const RepositoryScript = preload("res://src/domain/story_repository.gd")
const EngineScript = preload("res://src/domain/story_engine.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")
const NovaCasinoScript = preload("res://src/services/nova_casino.gd")
const NovaBlackjackScript = preload("res://src/services/nova_blackjack.gd")
const NovaCasinoScreenScript = preload("res://src/apps/nova_casino_screen.gd")
const TesterJumpScreenScript = preload("res://src/apps/tester_jump_screen.gd")

const PHONE_SIZE:= Vector2i(1080, 2144)
const PHONE_PREVIEW:= Vector2i(500, 1000)
const OUT_DIR:= "user://casino-playtest-previews"

var mode:= "blackjack_result"
var locale:= "id"
var shell:= "desktop"
const window_size_default:= Vector2(1004.0, 747.0)
var host:= window_size_default
var shot:= ""
var phone:= false
var _coin: NovaCoin
var _casino: NovaCasino
var _blackjack: NovaBlackjack
var _coin_holder: Node
var _casino_holder: Node
var _blackjack_holder: Node

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		for key in ["mode", "locale", "shot", "host", "shell"]:
			if arg.begins_with("--%s=" % key):
				var value:= arg.get_slice("=", 1)
				match key:
					"mode": mode = value
					"locale": locale = value
					"shot": shot = value
					"host": host = _parse_size(value)
					"shell": shell = value
	phone = shell == "phone"
	if phone:
		root.content_scale_size = PHONE_SIZE
		root.size = PHONE_PREVIEW
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.title = "NovaCasino — Preview (phone 1080x2144)"
	else:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.size = host
		root.title = "NovaCasino — Preview (desktop %dx%d)" % [host.x, host.y]
	call_deferred("_run")

func _parse_size(value: String) -> Vector2:
	var parts:= value.to_lower().split("x")
	if parts.size() != 2:
		return window_size_default
	return Vector2(maxf(1.0, float(parts[0])), maxf(1.0, float(parts[1])))

func _service(parent: Node) -> Node:
	var holder:= Node.new()
	parent.add_child(holder)
	return holder

func _run() -> void:
	UiPreferences.set_language_id(locale)
	var is_playtest:= mode == "playtest"
	var screen: Control
	if is_playtest:
		var repo: StoryRepository = RepositoryScript.new()
		repo.load_story("lucia_pilihan_sendiri")
		var built: StoryEngine = EngineScript.new(repo)
		Engine.set_meta("ec_story_engine", built)
		screen = TesterJumpScreenScript.new()
		screen.name = "PreviewScreen"
	else:
		_coin_holder = _service(root)
		_coin = NovaCoinScript.new()
		_coin.name = "PreviewCoin"
		_coin_holder.add_child(_coin)
		_coin.balance = 12500
		_coin.linked = true
		_coin.holder = "preview"
		_casino_holder = _service(root)
		_casino = NovaCasinoScript.new()
		_casino.name = "PreviewCasino"
		_casino.coin = _coin
		_casino_holder.add_child(_casino)
		_casino.balance = _coin.balance
		_blackjack_holder = _service(root)
		_blackjack = NovaBlackjackScript.new()
		_blackjack.name = "PreviewBlackjack"
		_blackjack.coin = _coin
		_blackjack_holder.add_child(_blackjack)
		_blackjack.balance = _coin.balance
		screen = NovaCasinoScreenScript.new()
		screen.name = "PreviewScreen"
	if phone:
		screen.size = Vector2(PHONE_SIZE)
		root.add_child(screen)
	else:
		_mount_desktop(screen)
	screen.set_compact_layout(phone)
	if not is_playtest:
		screen.casino = _casino
		screen.blackjack = _blackjack
		screen.coin = _coin
		screen.setup(null)
		screen.refresh()
	else:
		screen.setup(Engine.get_meta("ec_story_engine") as StoryEngine)
	if not phone and not DisplayServer.get_name().begins_with("headless"):
		DisplayServer.window_set_size(Vector2i(host))
		root.size = Vector2i(host)
	await frames(3)
	if not is_playtest:
		await _prepare(screen)
	await frames(3)
	await create_timer(0.45).timeout
	if not shot.is_empty():
		DirAccess.make_dir_recursive_absolute(OUT_DIR)
		var path:= OUT_DIR + "/" + shot + ".png"
		var image: Image = root.get_texture().get_image() if root.get_texture() != null else null
		if image != null and not phone:
			var crop:= Vector2i(mini(int(host.x), image.get_width()), mini(int(host.y), image.get_height()))
			image = image.get_region(Rect2i(Vector2i.ZERO, crop))
		var result:= ERR_UNAVAILABLE if image == null else image.save_png(path)
		print("PREVIEW ", ProjectSettings.globalize_path(path), " result=", result, " size=", image.get_size() if image != null else Vector2i.ZERO)
	quit()

func _mount_desktop(screen: Control) -> void:
	# Same geometry as os_window._apply_content_scale(): a screen with the
	# desktop_native_layout meta renders at content scale 1.0 (design px == physical px).
	var slot:= Control.new()
	slot.name = "DesktopShellSlot"
	root.add_child(slot)
	slot.add_child(screen)
	screen.position = Vector2.ZERO
	var native_layout:= bool(screen.get_meta("desktop_native_layout", false))
	var content_scale:= 1.0 if native_layout else clampf(host.y / 1920.0, 0.3, 0.62)
	var maxw:= 3600.0 if screen.has_method("get_max_logical_width") else 2200.0
	var logical:= Vector2(minf(host.x / content_scale, maxw), host.y / content_scale)
	slot.scale = Vector2(content_scale, content_scale)
	slot.size = logical
	screen.size = logical

func _prepare(screen: Control) -> void:
	if mode == "roulette" or mode == "roulette_bets":
		screen.call("_show_view", "roulette", false)
		if mode == "roulette_bets":
			screen.set("_bets", {"straight:17": 50, "red": 100})
			screen.call("_refresh_board")
		await frames(3)
		return
	if not mode.begins_with("blackjack"):
		return
	screen.call("_show_view", "blackjack", false)
	await frames(3)
	var table: BlackjackTable = screen.get("_blackjack_view")
	if table == null:
		return
	var hv:= _hand(mode)
	_blackjack.hand = hv
	if not hv.is_empty():
		_blackjack._refresh_hand()
	table.set("_state_loaded", true)
	table.set("_presenting", false)
	table.set("_bet", 65 if mode == "blackjack_idle" else int(hv.get("stake", 0)))
	table.set("_notice", "")
	table.call("_sync_hands")
	if mode == "blackjack_result":
		table.call("_announce", _blackjack.hand)
	table.set("_presenting", false)
	table.call("_refresh_all")
	await frames(3)
	table.call("_refresh_all")

func _hand(kind: String) -> Dictionary:
	match kind:
		"blackjack_playing":
			return {"round": "preview1", "state": "playing", "active": 0, "stake": 50, "payout": 0, "balance": 12500,
				"hands": [{"cards": ["AS", "KH"], "bet": 50, "doubled": false, "split": false, "locked": false, "can": ["hit", "stand"]}],
				"dealer": {"cards": ["9S", "7H"], "hidden": 1}}
		"blackjack_split":
			return {"round": "preview2", "state": "playing", "active": 0, "stake": 100, "payout": 0, "balance": 12500,
				"hands": [
					{"cards": ["8S", "8H", "3D"], "bet": 50, "doubled": false, "split": true, "locked": false, "can": ["hit", "stand"]},
					{"cards": ["8C", "KH", "5S"], "bet": 50, "doubled": false, "split": true, "locked": true, "can": []}],
				"dealer": {"cards": ["9S", "7H"], "hidden": 1}}
		"blackjack_result":
			return {"round": "preview3", "state": "done", "active": 0, "stake": 100, "payout": 200, "balance": 12600,
				"hands": [
					{"cards": ["TS", "KH"], "bet": 50, "doubled": false, "split": true, "locked": false, "can": [], "outcome": "win", "bust": false},
					{"cards": ["8C", "7H", "9D"], "bet": 50, "doubled": false, "split": true, "locked": false, "can": [], "outcome": "win", "bust": false}],
				"dealer": {"cards": ["9S", "7H", "2D"], "hidden": 0}}
	return {}

func frames(count: int) -> void:
	for _i in range(count):
		await process_frame
