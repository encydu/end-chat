extends SceneTree

## Playtest profil uji. --script mengaktifkan suffix -script pada UserPaths.
## Reset hanya dilakukan terhadap file-file terisolasi tersebut, bukan save pemain.

const PackageScript = preload("res://src/domain/package_shift_state.gd")
const PrefsScript = preload("res://src/services/ui_preferences.gd")
const ProfileScript = preload("res://src/infrastructure/onboarding_state.gd")
const DisplayScript = preload("res://src/infrastructure/display_preferences.gd")
const LocaleScript = preload("res://src/services/text_catalog.gd")
const UserPathsScript = preload("res://src/core/user_paths.gd")
const LobbyScript = preload("res://src/services/lobby_narrative.gd")
const THREAD:= "mc_lobby_guard"
const DEVICE:= "mc_main"

var game: Control
var phone:= false
var verify_mode:= false
var checks:= 0
var failures: Array[String] = []

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--phone": phone = true
		if arg == "--verify": verify_mode = true
	_prepare_profile()
	await process_frame
	await process_frame
	game = load("res://src/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game._after_intro(false)
	_clear_intro()
	if game.preferences.is_phone() != phone:
		game.preferences.set_mode("phone" if phone else "desktop")
		await frames(12)
		_clear_intro()
	PrefsScript.set_language_id("id")
	await frames(6)
	if verify_mode:
		await _verify_restart()
	else:
		await _play_from_chat()
	var exit_code:= 0 if failures.is_empty() else 1
	print("Lobby shell %s: %s (%d checks)" % ["phone" if phone else "desktop", "PASS" if failures.is_empty() else "FAIL", checks])
	if failures.is_empty():
		game._quit_cleanly()
		await frames(2)
	for failure in failures: print("FAIL: ", failure)
	quit(exit_code)

func _play_from_chat() -> void:
	var baseline: float = WalletState.get_balance(DEVICE)
	var transaction_count: int = WalletState.get_transactions(DEVICE).size()
	_check(not game.app_views.has("package_inspector"), "the package app is not forced open on arrival")
	game._on_day_completed(game.repository.first_day_id())
	await frames(5)
	_check(game.engine.unlocked_threads.has(THREAD), "the day-one event opens the real guard thread")
	if game.engine.unlocked_threads.has(THREAD):
		await _open_guard_thread()
		if await _wait_for_choice():
			await capture("lobby-offer-")
			await _choose_answer(0)
			await capture("lobby-ready-")
			await _press_work_action()
			_check(PackageScript.active_shift_id(DEVICE) == "orientation_lobby", "link opens the actual first shift")
			_check(game.engine.get_pending_link(THREAD).is_empty(), "the successful link action is consumed once")
			_check(game.app_views.has("package_inspector"), "the actual registered Package Inspector view is mounted")
			if game.app_views.has("package_inspector"):
				await _finish_shift()
			_check(is_equal_approx(WalletState.get_balance(DEVICE) - baseline, 10.0), "the real Wallet gets the perfect-shift 10 euro bonus once")
			_check(WalletState.get_transactions(DEVICE).size() == transaction_count + 1, "the Wallet gets exactly one transaction for the shift")
			_check(bool(game.engine.flags.get("lobby_paid_orientation_lobby", false)), "only a valid credited payment creates the narrative marker")
			await _open_guard_thread()
			if await _wait_for_history("lobby_paid_perfect_message"):
				await capture("lobby-paid-chat-")
			game._open_app("wallet")
			await frames(5)
			await capture("lobby-wallet-")
			_write_checkpoint(baseline + 10.0, transaction_count + 1, game.engine.get_history(THREAD).size())
			var saved: Dictionary = game.engine.snapshot()
			_check(bool(saved.flags.get("lobby_offer_seen", false)), "the invitation flag is part of the real game snapshot")
			_check(not PackageScript.has_active_shift(DEVICE), "the completed job does not hold the story or keep a phantom active shift")
	else:
		_check(false, "the guard must exist as an unlocked message thread")

func _verify_restart() -> void:
	var record:= _read_checkpoint()
	if record.is_empty():
		_check(false, "a completed first-session checkpoint is required before verification")
		return
	await frames(10)
	_check(game.engine.unlocked_threads.has(THREAD), "the guard thread restores from the saved game")
	_check(bool(game.engine.flags.get("lobby_offer_seen", false)), "the restored invitation remains seen")
	_check(not LobbyScript.reconcile_after_restore(game.engine), "the same completion cannot send a second invitation")
	_check(is_equal_approx(WalletState.get_balance(DEVICE), float(record.get("balance", -1.0))), "the exact credited Wallet balance survives restart")
	_check(WalletState.get_transactions(DEVICE).size() == int(record.get("transactions", -1)), "restart preserves the one real transaction")
	_check(PackageScript.completed_for(DEVICE, "orientation_lobby"), "the completed shift restores")
	_check(PackageScript.is_bonus_claimed(DEVICE, "orientation_lobby"), "the claimed reward is still claimed after restart")
	var before: float = WalletState.get_balance(DEVICE)
	var old_history: int = game.engine.get_history(THREAD).size()
	game._on_package_shift_finished(PackageScript.last_summary(DEVICE))
	_check(is_equal_approx(WalletState.get_balance(DEVICE), before), "a repeated finish callback after restart pays nothing twice")
	_check(game.engine.get_history(THREAD).size() == old_history, "the repeated callback does not enqueue another satpam message")
	await _open_guard_thread()
	if await _wait_for_history("lobby_paid_perfect_message"):
		_check(_paid_message_count() == 1, "exactly one payment conversation exists after restore and replay")
		await capture("lobby-restored-")
	game._open_app("wallet")
	await frames(5)
	await capture("lobby-wallet-")
	_check(int(record.get("history", -1)) == int(game.engine.get_history(THREAD).size()), "complete satpam history is preserved without duplicates")

func _prepare_profile() -> void:
	if not UserPathsScript.is_script_run():
		failures.append("--script is required for isolated test saves")
		quit(1)
		return
	if not verify_mode: UserPathsScript.wipe()
	var prefs = DisplayScript.new()
	prefs.set_display(Vector2i(1600, 1000), false)
	var profile = ProfileScript.new()
	profile.language = "id"
	profile.language_selected = true
	profile.age_confirmed = true
	profile.disclaimer_confirmed = true
	profile.first_name = "Inspector"
	profile.last_name = "Preview"
	profile.nova_seen = true
	profile.save_state()
	PrefsScript.set_language_id("id")
	PrefsScript.set_changelog_seen(str(ProjectSettings.get_setting("application/config/version", "")))

func _clear_intro() -> void:
	if is_instance_valid(game._intro_overlay): game._intro_overlay.queue_free()
	game._intro_overlay = null

func _open_guard_thread() -> void:
	game._open_app("messages")
	await frames(3)
	var messages = game.app_views.get("messages")
	_check(messages != null and messages.has_method("open_thread"), "the actual Messages view is mounted")
	if messages != null and messages.has_method("open_thread"):
		messages.open_thread(THREAD)
		await frames(5)

func _wait_for_choice() -> bool:
	var deadline: int = Time.get_ticks_msec() + 20000
	while game.engine.get_pending_choice(THREAD).is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	var found: bool = not game.engine.get_pending_choice(THREAD).is_empty()
	_check(found, "the invitation and its choices become visible")
	return found

func _choose_answer(index: int) -> void:
	var pending: Dictionary = game.engine.get_pending_choice(THREAD)
	var options: Array = pending.get("options", [])
	if index < 0 or index >= options.size():
		_check(false, "a valid reply choice must exist")
		return
	var label: String = LocaleScript.content_field(options[index], "label", "")
	var clicked: bool = await _press_text(label)
	_check(clicked, "the player clicks Bantu in the real chat")
	await frames(6)

func _press_work_action() -> void:
	var deadline: int = Time.get_ticks_msec() + 20000
	while game.engine.get_pending_link(THREAD).is_empty() and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(not game.engine.get_pending_link(THREAD).is_empty(), "the action appears after Bantu, not automatically before it")
	_check(str(game.engine.get_pending_link(THREAD).get("url", "")) == "package://shift/orientation_lobby", "the visible chat action targets the correct shift")
	var caption: String = LocaleScript.ui_text("packages.shift.start", "Start shift")
	var clicked: bool = await _press_text(caption)
	_check(clicked, "the player can click Mulai Shift rather than a raw URL")
	await frames(6)

func _finish_shift() -> void:
	for _step in range(16):
		if not PackageScript.has_active_shift(DEVICE): return
		var view: Dictionary = PackageScript.current_view(DEVICE)
		if bool(view.get("resolved", false)):
			if not await _press_named("NextPackage"):
				_check(false, "NextPackage must be reachable: " + JSON.stringify(view))
				return
			continue
		var full: Dictionary = PackageScript.find_package(str(view.package.id))
		var expected: Dictionary = full.get("expected", {})
		if str(expected.get("verdict", "")) == PackageScript.SAFE:
			if not await _press_named("Room_" + str(expected.get("room", ""))): return
			if not await _press_named("SendSafe"): return
		else:
			if not await _press_named("Report"): return
		await frames(2)
	if not PackageScript.has_active_shift(DEVICE):
		var expected_bonus: int = PackageScript.last_summary(DEVICE).get("package_count", 0)
		_check(expected_bonus == 6, "one complete six-case shift is played through real controls")
	else:
		_check(false, "the real shift reaches its final summary")

func _press_named(tag: String) -> bool:
	var node: Node = game.find_child(tag, true, false)
	if node == null:
		await frames(2)
		node = game.find_child(tag, true, false)
	var valid: bool = node != null and node.is_visible_in_tree() and (not (node is Button) or not node.disabled)
	_check(valid, "enabled real UI control: " + tag)
	if valid and node is Button:
		node.emit_signal("pressed")
		await frames(3)
		return true
	return false

func _press_text(label: String) -> bool:
	for button in game.find_children("*", "Button", true, false):
		if button.text == label and button.is_visible_in_tree() and not button.disabled:
			button.emit_signal("pressed")
			await frames(3)
			return true
	return false

func _wait_for_history(step_id: String) -> bool:
	var deadline: int = Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < deadline:
		for message in game.engine.get_history(THREAD):
			if str(message.get("id", "")) == step_id:
				await frames(6)
				return true
		await process_frame
	_check(false, "the expected satpam message reaches the actual thread: " + step_id)
	return false

func _paid_message_count() -> int:
	var result:= 0
	for message in game.engine.get_history(THREAD):
		if str(message.get("id", "")) == "lobby_paid_perfect_message": result += 1
	return result

func _checkpoint_path() -> String:
	return UserPathsScript.file("lobby-shell-checkpoint.json")

func _write_checkpoint(balance: float, transactions: int, history: int) -> void:
	var file := FileAccess.open(_checkpoint_path(), FileAccess.WRITE)
	if file == null:
		_check(false, "the isolated UI checkpoint must be writable")
		return
	file.store_string(JSON.stringify({"balance": balance, "transactions": transactions, "history": history, "offer_seen": game.engine.flags.get("lobby_offer_seen", false), "shift_completed": PackageScript.completed_for(DEVICE, "orientation_lobby")}))

func _read_checkpoint() -> Dictionary:
	if not FileAccess.file_exists(_checkpoint_path()): return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(_checkpoint_path()))
	var result: Dictionary = parsed if parsed is Dictionary else {}
	return result

func capture(prefix: String) -> void:
	await create_timer(0.5).timeout
	var directory:= UserPathsScript.directory("package-inspector-previews")
	DirAccess.make_dir_recursive_absolute(directory)
	var path:= directory.path_join(prefix + ("phone" if phone else "desktop") + ".png")
	var result: Error = root.get_texture().get_image().save_png(path)
	_check(result == OK, "real shell screenshot saved: " + prefix)
	print("LOBBY_PREVIEW: ", ProjectSettings.globalize_path(path))

func _check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures.append(description)
		print("FAIL: ", description)

func frames(count: int) -> void:
	for _i in range(count): await process_frame
