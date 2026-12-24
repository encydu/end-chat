extends SceneTree
## Small API truth probe (headless, isolated user data).
##
## Run with Godot 4.7.2 and a temporary APPDATA / user data directory:
##   godot --headless --path <worktree> --script tools/probe_small_api_truth.gd
##
## Checks:
##   (1) BrowserState.install validates the result app_id against OsAppCatalog
##       before touching DeviceDirectory, browser state, downloads or
##       notifications. Unknown / hidden / empty app ids are refused with
##       not_an_app and no side effects; visible catalog apps install as before.
##   (2) NovaCoin.account_linked() is false on the local build while
##       NovaCoin.linked stays true for NovaShop/casino/blackjack, and the
##       novacoin_linked achievement measure no longer auto-unlocks.

const StoryRepositoryScript = preload("res://src/domain/story_repository.gd")
const StoryEngineScript = preload("res://src/domain/story_engine.gd")
const CoinScript = preload("res://src/services/nova_coin.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const BrowserStateScript = preload("res://src/domain/browser_state.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const BROWSER_SOURCE_PATH:= "res://src/domain/browser_state.gd"
const DEVICE_ID:= "mc_main"
const STORY_ID:= "lucia_pilihan_sendiri"

const FIXTURE_RESULTS:= [
	{"id": "probe_twerch", "kind": "app", "app_id": "twerch", "title": "Twerch"},
	{"id": "probe_path", "kind": "app", "app_id": "path", "title": "Path"},
	{"id": "probe_hidden", "kind": "app", "app_id": "story_tree", "title": "Story tree"},
	{"id": "probe_nonexistent", "kind": "app", "app_id": "nonexistent_app", "title": "Ghost app"},
	{"id": "probe_empty_app", "kind": "app", "app_id": "", "title": "Empty app"},
	{"id": "probe_link", "kind": "link", "app_id": "twerch", "title": "Link result"},
]

var _checks:= 0
var _failures: Array[String] = []
var _notifications: Array = []
var _engine: StoryEngine
var _fixture: GDScript

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	await process_frame
	UiPreferences.set_language_id("en")
	print("API_TRUTH user_dir=%s" % ProjectSettings.globalize_path("user://"))

	var directory: Node = root.get_node_or_null("DeviceDirectory")
	_check(directory != null, "DeviceDirectory autoload present")
	if directory == null:
		_finish()
		return

	var original: Dictionary = directory.create_snapshot()
	Engine.set_meta("ec_notification_sink", Callable(self, "_on_notification"))
	_setup_engine()

	_run_nova_coin_checks()

	_fixture = _fixture_browser_script()
	_check(_fixture != null, "fixture BrowserState script loaded")
	if _fixture != null:
		_run_install_checks(directory)

	directory.restore_snapshot(original)
	Engine.remove_meta("ec_notification_sink")
	if Engine.has_meta("ec_story_engine"):
		Engine.remove_meta("ec_story_engine")
	_finish()

func _finish() -> void:
	print("API_TRUTH checks=%d failures=%d" % [_checks, _failures.size()])
	if not _failures.is_empty():
		for failure in _failures:
			print("API_TRUTH FAIL: " + failure)
		print("API truth probe: FAIL (%d failures/%d checks)" % [_failures.size(), _checks])
	else:
		print("API truth probe: PASS (%d checks)" % _checks)
	quit(0 if _failures.is_empty() else 1)

func _setup_engine() -> void:
	var repository := StoryRepositoryScript.new()
	if repository.has_method("load_story"):
		repository.load_story(STORY_ID)
	if repository.profiles.is_empty():
		repository.profiles = {
			"mc_main": {"id": "mc_main", "name": "Me", "player": true},
		}
	elif not repository.profiles.has("mc_main"):
		repository.profiles["mc_main"] = {"id": "mc_main", "name": "Me", "player": true}
	_engine = StoryEngineScript.new(repository)
	Engine.set_meta("ec_story_engine", _engine)

func _run_nova_coin_checks() -> void:
	print("== NOVA_LINKED ==")
	_check(CoinScript.server_available() == false, "local build: NovaCoin.server_available() is false")
	_check(CoinScript.stored_token() == "local", "local build: NovaCoin.stored_token() stays \"local\" (got %s)" % CoinScript.stored_token())

	var coin = CoinScript.new()
	coin.name = "ProbeCoin"
	root.add_child(coin)
	_check(coin.linked == true, "NovaCoin.linked stays true so NovaShop/casino/blackjack stay playable")
	root.remove_child(coin)
	coin.queue_free()

	var coin_script: Script = load("res://src/services/nova_coin.gd")
	var method_names: Array = []
	for method in coin_script.get_script_method_list():
		method_names.append(str(method.get("name", "")))
	var has_helper:= method_names.has("account_linked")
	print("NOVA_LINKED account_linked_exists=%s" % str(has_helper))
	_check(has_helper, "NovaCoin exposes account_linked()")
	var helper_value:= true
	if has_helper:
		helper_value = bool(coin_script.call("account_linked"))
	_check(helper_value == false, "NovaCoin.account_linked() is false on the local build (got %s)" % str(helper_value))

	var context:= {"engine": _engine, "live": true, "flags": _engine.flags, "day": _engine.day, "wallet": {}}
	var measured:= bool(AchievementsScript._met({"kind": "novacoin_linked"}, context, "nova_linked"))
	_check(measured == false, "measure novacoin_linked is false on the local build (got %s)" % str(measured))

	AchievementsScript.reset_for_tests()
	AchievementsScript.evaluate(_engine)
	AchievementsScript.flush()
	_check(not AchievementsScript.is_unlocked("nova_linked"), "evaluate() does not unlock achievement nova_linked")
	print("NOVA_LINKED unlocked_after_evaluate=%s" % str(AchievementsScript.is_unlocked("nova_linked")))

func _fixture_browser_script() -> GDScript:
	var source:= FileAccess.get_file_as_string(BROWSER_SOURCE_PATH)
	if source.is_empty():
		_check(false, "read %s" % BROWSER_SOURCE_PATH)
		return null
	source = source.replace("class_name BrowserState", "")
	var marker:= "const GOGOLE_APPS:= []"
	if not source.contains(marker):
		_check(false, "browser_state.gd still exposes the GOGOLE_APPS fixture anchor")
		return null
	source = source.replace(marker, "const GOGOLE_APPS:= %s" % JSON.stringify(FIXTURE_RESULTS))
	var script:= GDScript.new()
	script.source_code = source
	var err:= script.reload()
	_check(err == OK, "fixture BrowserState script compiles (err=%d)" % err)
	return script if err == OK else null

func _run_install_checks(directory: Node) -> void:
	print("== INSTALL ==")
	_reset_directory(directory)
	_check(not bool(_apps(directory).get("twerch", false)), "baseline: twerch disabled")
	_check(not bool(_apps(directory).get("story_tree", false)), "baseline: story_tree disabled")

	# Invalid results: refused before any directory/state/download/notification change.
	_check_rejected(directory, "hidden app id (story_tree)", "probe_hidden", "story_tree")
	_check_rejected(directory, "nonexistent app id", "probe_nonexistent", "nonexistent_app")
	_check_rejected(directory, "empty app id", "probe_empty_app", "")
	_check_rejected(directory, "non-app result kind", "probe_link", "twerch")
	_check_rejected(directory, "real catalogue link result", "gogole_help", "gogole_help")

	# Visible catalog apps still install with the same side effects.
	_reset_directory(directory)
	_check_valid(directory, "probe_twerch", "twerch", "Twerch")
	_reset_directory(directory)
	_check_valid(directory, "probe_path", "path", "Path")

	# Real BrowserState on main has no app results yet: every real result is
	# refused as not_an_app and leaves state untouched.
	var real_app_results:= 0
	for result in BrowserStateScript.get_all_results():
		if str(result.get("kind", "")) == "app":
			real_app_results += 1
	print("INSTALL real_catalog_app_results=%d" % real_app_results)
	var real_before: Dictionary = BrowserStateScript.get_save_data()
	var real_outcome: Dictionary = BrowserStateScript.install(DEVICE_ID, "gogole_help")
	_check(not bool(real_outcome.get("ok", true)) and str(real_outcome.get("reason", "")) == "not_an_app",
		"real BrowserState rejects link result with not_an_app (got %s)" % JSON.stringify(real_outcome))
	_check(BrowserStateScript.get_save_data() == real_before, "real BrowserState leaves browser state untouched on refusal")

func _reset_directory(directory: Node) -> void:
	directory.restore_snapshot({
		"active_device_id": DEVICE_ID,
		"enabled_apps": {DEVICE_ID: {"twerch": false, "path": false, "story_tree": false}},
	})

func _apps(directory: Node) -> Dictionary:
	return directory.applications_for_current_device()

func _downloads_from_save(browser: GDScript) -> Array:
	var data: Dictionary = browser.get_save_data()
	var state: Variant = data.get(DEVICE_ID, {})
	if state is Dictionary:
		var downloads: Variant = (state as Dictionary).get("downloads", [])
		if downloads is Array:
			return downloads
	return []

func _check_rejected(directory: Node, label: String, result_id: String, app_id: String) -> void:
	var before_snapshot: Dictionary = directory.create_snapshot()
	var before_state: Dictionary = _fixture.get_save_data()
	var before_downloads: Array = _downloads_from_save(_fixture)
	var before_notifications:= _notifications.size()
	var outcome: Dictionary = _fixture.install(DEVICE_ID, result_id)
	_check(not bool(outcome.get("ok", true)) and str(outcome.get("reason", "")) == "not_an_app",
		"%s: refused with not_an_app (got %s)" % [label, JSON.stringify(outcome)])
	_check(directory.create_snapshot() == before_snapshot, "%s: DeviceDirectory unchanged" % label)
	if not app_id.is_empty():
		_check(not bool(_apps(directory).get(app_id, false)), "%s: app stays disabled (%s)" % [label, app_id])
	_check(_fixture.get_save_data() == before_state, "%s: browser state unchanged (no state created, no download record)" % label)
	_check(_downloads_from_save(_fixture) == before_downloads, "%s: downloads count unchanged (%d)" % [label, before_downloads.size()])
	_check(_notifications.size() == before_notifications, "%s: no notification pushed" % label)

func _check_valid(directory: Node, result_id: String, app_id: String, title: String) -> void:
	var before_state: Dictionary = _fixture.get_save_data()
	var before_downloads: Array = _downloads_from_save(_fixture)
	var before_notifications:= _notifications.size()
	var outcome: Dictionary = _fixture.install(DEVICE_ID, result_id)
	_check(bool(outcome.get("ok", false)) and str(outcome.get("reason", "")) == "",
		"valid app %s: accepted (got %s)" % [app_id, JSON.stringify(outcome)])
	_check(bool(_apps(directory).get(app_id, false)), "valid app %s: DeviceDirectory enables it" % app_id)
	var after_downloads: Array = _downloads_from_save(_fixture)
	_check(_fixture.get_save_data() != before_state, "valid app %s: browser state written" % app_id)
	_check(after_downloads.size() == before_downloads.size() + 1,
		"valid app %s: one download record added (%d -> %d)" % [app_id, before_downloads.size(), after_downloads.size()])
	if not after_downloads.is_empty():
		var record: Dictionary = after_downloads[0]
		_check(str(record.get("result_id", "")) == result_id and str(record.get("app_id", "")) == app_id and str(record.get("title", "")) == title,
			"valid app %s: download record keeps result/app/title (%s)" % [app_id, JSON.stringify(record)])
	_check(_notifications.size() == before_notifications + 1,
		"valid app %s: one notification pushed (%d -> %d)" % [app_id, before_notifications, _notifications.size()])
	if not _notifications.is_empty():
		var last: Dictionary = _notifications[_notifications.size() - 1]
		_check(str(last.get("app_id", "")) == "browser", "valid app %s: notification targets browser app" % app_id)

func _on_notification(notification: Dictionary) -> void:
	_notifications.append(notification.duplicate(true))

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("API_TRUTH ok   %s" % label)
	else:
		_failures.append(label)
		print("API_TRUTH FAIL %s" % label)
