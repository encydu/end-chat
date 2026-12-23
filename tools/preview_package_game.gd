extends SceneTree

## Jalankan dengan --script. Semua preferensi, save, dan achievement tes tetap
## memakai suffix UserPaths -script; tidak menyentuh save pemain sungguhan.

const PackageState = preload("res://src/domain/package_shift_state.gd")
const ProfileScript = preload("res://src/infrastructure/onboarding_state.gd")
const DisplayScript = preload("res://src/infrastructure/display_preferences.gd")
const UiPrefs = preload("res://src/services/ui_preferences.gd")

var game: Control
var failures: Array[String] = []
var phase:= "play"
var phone:= false
var verify_mode:= false
var _baseline:= 0.0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg == "--verify": verify_mode = true
		if arg == "--partial": phase = "partial"
		if arg == "--phone": phone = true
	_prepare_test_profile()
	PackageState.reset()
	await process_frame
	await process_frame
	game = load("res://src/main.tscn").instantiate()
	root.add_child(game)
	await frames(10)
	game._after_intro(false)
	if is_instance_valid(game._intro_overlay):
		game._intro_overlay.queue_free()
	game._intro_overlay = null
	await frames(6)
	if verify_mode:
		await verify()
	else:
		await play()
	await frames(2)
	if failures.is_empty():
		print("Shell %s: PASS" % phase)
		game._quit_cleanly()
	else:
		for failure in failures: print("FAIL: " + failure)
		quit(1)

func _prepare_test_profile() -> void:
	var prefs:= DisplayScript.new()
	prefs.set_display(Vector2i(1600, 1000), false)
	var profile:= ProfileScript.new()
	profile.language = "id"
	profile.language_selected = true
	profile.age_confirmed = true
	profile.disclaimer_confirmed = true
	profile.first_name = "Inspector"
	profile.last_name = "Preview"
	profile.nova_seen = true
	profile.save_state()
	UiPrefs.set_language_id("id")
	UiPrefs.set_changelog_seen(str(ProjectSettings.get_setting("application/config/version", "")))

func _open() -> void:
	_open_package()
	await frames(2)
	print("SHELL: opening package inspector")
	game._open_app("package_inspector")
	await frames(8)
	print("SHELL: opened, view exists=", game.app_views.has("package_inspector"))
	_check(game.app_views.has("package_inspector"), "the registered factory opens the real app")

func _open_package() -> void:
	if phone and not game.preferences.is_phone():
		game.preferences.set_mode("phone")
		await frames(12)
		if is_instance_valid(game._intro_overlay):
			game._intro_overlay.queue_free()
		game._intro_overlay = null

func play() -> void:
	_baseline = WalletState.get_balance("mc_main")
	await _open()
	if phase != "partial": await capture("shell-desktop")
	await press("StartShift_orientation_lobby")
	_check(PackageState.has_active_shift("mc_main"), "the first shift starts from the OS app")
	for tool in PackageState.TOOLS: await press("Tool_" + tool)
	await press("Room_412")
	await press("SendSafe")
	_check(PackageState.current_view("mc_main").resolved, "at least one parcel is inspected and decided")
	if phase == "partial":
		await capture("shell-partial")
		return
	while PackageState.has_active_shift("mc_main"):
		var view:= PackageState.current_view("mc_main")
		if not bool(view.resolved):
			var entry:= PackageState.current_package("mc_main")
			await press("Room_" + str(entry.expected.room))
			await press("SendSafe" if str(entry.expected.verdict) == PackageState.SAFE else "Report")
		await press("NextPackage")
	_check(PackageState.last_summary("mc_main").get("accuracy", 0) == 100, "the shift can be completed perfectly inside the game shell")
	_check(is_equal_approx(WalletState.get_balance("mc_main") - _baseline, 10.0), "the real Wallet receives the first perfect bonus once")
	await capture("shell-summary")

func verify() -> void:
	_baseline = WalletState.get_balance("mc_main")
	var previous:= PackageState.last_summary("mc_main")
	if phase == "partial":
		_check(PackageState.has_active_shift("mc_main"), "an unfinished shift exists after restart")
		var view:= PackageState.current_view("mc_main")
		_check(bool(view.get("resolved", false)), "the first resolved decision survives the restart")
		_baseline = WalletState.get_balance("mc_main")
		await _open()
		if not PackageState.has_active_shift("mc_main"):
			failures.append("no saved active shift to resume")
			return
		while PackageState.has_active_shift("mc_main"):
			var active:= PackageState.current_view("mc_main")
			if not bool(active.resolved):
				var entry:= PackageState.current_package("mc_main")
				await press("Room_" + str(entry.expected.room))
				await press("SendSafe" if str(entry.expected.verdict) == PackageState.SAFE else "Report")
			await press("NextPackage")
	_check(PackageState.completed_for("mc_main", "orientation_lobby"), "completed shift restored from disk")
	_check(PackageState.best_for("mc_main", "orientation_lobby").accuracy == 100, "best score restored")
	_check(PackageState.is_bonus_claimed("mc_main", "orientation_lobby"), "one-time bonus remains marked as claimed")
	var summary:= PackageState.last_summary("mc_main")
	game._on_package_shift_finished(summary)
	_check(is_zero_approx(WalletState.get_balance("mc_main") - _baseline), "restart does not pay the same bonus twice")
	_check(not previous.is_empty(), "prior summary is available for review")
	await _open()
	if not PackageState.has_active_shift("mc_main"):
		_check(not game._package_shift_holds_story(), "finished play does not hold story after restart")
	_check(game.app_views.get("package_inspector") != null, "saved progress restores correctly into the registered view")
	if phone: await capture("shell-phone-restored")

func press(tag: String) -> void:
	var node:= game.find_child(tag, true, false)
	if node == null:
		# Scene resources are queued for deletion during app/size changes.
		await frames(1)
		node = game.find_child(tag, true, false)
	_check(node != null and (not (node is Button) or not node.disabled), "enabled game button: " + tag)
	if node is Button and not node.disabled:
		print("SHELL: pressing ", tag)
		node.emit_signal("pressed")
	await frames(2)

func capture(filename: String) -> void:
	print("SHELL: capturing ", filename)
	await create_timer(0.5).timeout
	DirAccess.make_dir_recursive_absolute("user://package-inspector-previews")
	var path:= "user://package-inspector-previews/" + filename + ".png"
	var result:= root.get_texture().get_image().save_png(path)
	print("SHELL_PREVIEW: ", ProjectSettings.globalize_path(path), " (", result, ")")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		print("SHELL CHECK FAILED: ", message)

func frames(count: int) -> void:
	for _i in range(count): await process_frame
