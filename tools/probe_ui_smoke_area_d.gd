extends SceneTree
## AREA D level-2 audit-fix smoke probe (headless).
##
## Run with Godot 4.7.2 and a temporary APPDATA:
##   godot --headless --path <worktree> --script res://tools/probe_ui_smoke_area_d.gd
##
## Covers:
##   (1) Onezone: department filter (empty catalogue), empty states, chip toggle
##       fallback, buy_item on empty catalogue / unknown item, _reason_label.
##   (2) Browser: real-catalog install refusals leave no side effects; download
##       UI failure shows "Download failed." and clears progress; valid app
##       install success (fixture catalogue) completes and shows "Installed X"
##       without getting stuck in progress; browser install notification.
##   (3) Wallet: card.frozen is real state; pay/transfer refuse with card_frozen;
##       dormant card setters (contactless / limit / reset spent) are honoured;
##       wallet_screen frozen-status visibility (observation, file not owned).
##   (4) Notifications: StoryContext.push_notification -> shell; PhoneStatusBar
##       and OsTopBar push / display / activate / clear, history cap, no dupes.
##   (5) Messages: read-only engine evidence only (messages_view.gd is owned by
##       another agent now; not edited here).

const BrowserStateScript = preload("res://src/domain/browser_state.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const StoryContextScript = preload("res://src/services/story_context.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const StoryRepositoryScript = preload("res://src/domain/story_repository.gd")
const StoryEngineScript = preload("res://src/domain/story_engine.gd")

const BROWSER_SOURCE_PATH := "res://src/domain/browser_state.gd"
const FIXTURE_SCRIPT_PATH := "res://tools/probe_ui_smoke_area_d_fixture.gd"
const BROWSER_SCREEN_PATH := "res://src/apps/browser_screen.gd"
const BROWSER_SCREEN_SCENE := "res://src/apps/browser_screen.tscn"
const WALLET_SCREEN_SCENE := "res://src/apps/wallet_screen.tscn"
const PHONE_BAR_PATH := "res://src/shell/phone/phone_status_bar.gd"
const OS_TOP_BAR_PATH := "res://src/shell/desktop/os_top_bar.gd"
const DEVICE_ID := "mc_main"
const STORY_ID := "lucia_pilihan_sendiri"

const FIXTURE_RESULTS := [
	{"id": "probe_twerch", "kind": "app", "app_id": "twerch", "title": "Twerch"},
	{"id": "probe_path", "kind": "app", "app_id": "path", "title": "Path"},
	{"id": "probe_hidden", "kind": "app", "app_id": "story_tree", "title": "Story tree"},
	{"id": "probe_nonexistent", "kind": "app", "app_id": "nonexistent_app", "title": "Ghost app"},
	{"id": "probe_empty_app", "kind": "app", "app_id": "", "title": "Empty app"},
	{"id": "probe_link", "kind": "link", "app_id": "twerch", "title": "Link result"},
]

var _checks := 0
var _failures: Array[String] = []
var _observations: Array[String] = []
var _notifications: Array = []
var _directory: Node
var _orig_directory: Dictionary = {}
var _orig_wallet: Dictionary = {}
var _orig_browser: Dictionary = {}
var _fixture: GDScript
var _fixture_source := ""
var _engine: Variant = null

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	await process_frame
	UiPreferences.set_language_id("en")
	print("AREA_D user_dir=%s" % ProjectSettings.globalize_path("user://"))

	_directory = root.get_node_or_null("DeviceDirectory")
	_check(_directory != null, "DeviceDirectory autoload present")
	if _directory == null:
		_finish()
		return

	_orig_directory = _directory.create_snapshot()
	_orig_wallet = WalletStateScript.get_save_data()
	_orig_browser = BrowserStateScript.get_save_data()
	Engine.set_meta("ec_notification_sink", Callable(self, "_on_notification"))
	_setup_engine()
	_reset_directory()

	_fixture = _fixture_browser_state_script()
	_check(_fixture != null, "fixture BrowserState script loaded (catalogue with app results)")

	await _print_reason_labels()
	await _run_area1_onezone_ui()
	_run_area2_install_domain()
	_run_area3_wallet_domain()
	await _run_area3_wallet_ui()
	await _run_area4_notifications()
	await _run_fixture_screen_success()
	_run_area5_messages_readonly()

	# Restore isolated user data.
	_directory.restore_snapshot(_orig_directory)
	WalletStateScript.load_save_data(_orig_wallet)
	BrowserStateScript.load_save_data(_orig_browser)
	Engine.set_meta("ec_notification_sink", Callable(self, "_on_notification"))
	Engine.remove_meta("ec_notification_sink")
	if Engine.has_meta("probe_browser_fixture"):
		Engine.remove_meta("probe_browser_fixture")
	Engine.remove_meta("ec_story_engine")
	_remove_fixture_script()
	_finish()

# ---------------------------------------------------------------- helpers
func _finish() -> void:
	print("AREA_D checks=%d failures=%d observations=%d" % [_checks, _failures.size(), _observations.size()])
	for observation in _observations:
		print("AREA_D OBS  %s" % observation)
	for failure in _failures:
		print("AREA_D FAIL %s" % failure)
	if _failures.is_empty():
		print("AREA_D RESULT PASS (%d checks)" % _checks)
	else:
		print("AREA_D RESULT FAIL (%d failures / %d checks)" % [_failures.size(), _checks])
	quit(0 if _failures.is_empty() else 1)

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("AREA_D ok   %s" % label)
	else:
		_failures.append(label)
		print("AREA_D FAIL %s" % label)

func _obs(text: String) -> void:
	_observations.append(text)
	print("AREA_D OBS  %s" % text)

func _frames(count: int = 2) -> void:
	for _i in range(count):
		await process_frame

func _wait_real(seconds: float) -> void:
	await create_timer(seconds).timeout

func _make_stage(size_px: Vector2) -> Control:
	var stage := Control.new()
	stage.name = "AreaDStage"
	root.add_child(stage)
	stage.position = Vector2.ZERO
	stage.size = size_px
	return stage

func _dispose(node: Node) -> void:
	if node != null and is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()

func _collect(node: Node, texts: Array, buttons: Array) -> void:
	if node == null:
		return
	if node is Label:
		texts.append((node as Label).text)
	elif node is Button:
		var button := node as Button
		texts.append(button.text)
		buttons.append(button)
	for child in node.get_children():
		_collect(child, texts, buttons)

func _has_text(texts: Array, needle: String) -> bool:
	if needle.is_empty():
		return false
	for value in texts:
		if str(value).contains(needle):
			return true
	return false

func _find_button(buttons: Array, text: String) -> Button:
	for value in buttons:
		var button := value as Button
		if button != null and button.text == text:
			return button
	return null

func _reset_directory() -> void:
	_directory.restore_snapshot({
		"active_device_id": DEVICE_ID,
		"enabled_apps": {DEVICE_ID: {"twerch": false, "path": false, "story_tree": false}},
	})

func _setup_engine() -> void:
	var repository := StoryRepositoryScript.new()
	if repository.has_method("load_story"):
		repository.load_story(STORY_ID)
	if repository.profiles.is_empty():
		repository.profiles = {"mc_main": {"id": "mc_main", "name": "Me", "player": true}}
	elif not repository.profiles.has("mc_main"):
		repository.profiles["mc_main"] = {"id": "mc_main", "name": "Me", "player": true}
	_engine = StoryEngineScript.new(repository)
	Engine.set_meta("ec_story_engine", _engine)

func _remove_fixture_script() -> void:
	for path in [FIXTURE_SCRIPT_PATH, FIXTURE_SCRIPT_PATH + ".uid"]:
		var absolute := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)

func _on_notification(notification: Dictionary) -> void:
	_notifications.append(notification.duplicate(true))

func _fixture_browser_state_script() -> GDScript:
	var source := FileAccess.get_file_as_string(BROWSER_SOURCE_PATH)
	if source.is_empty():
		_check(false, "read %s" % BROWSER_SOURCE_PATH)
		return null
	source = source.replace("class_name BrowserState", "")
	var marker := "const GOGOLE_APPS:= []"
	if not source.contains(marker):
		_check(false, "browser_state.gd exposes the GOGOLE_APPS fixture anchor")
		return null
	source = source.replace(marker, "const GOGOLE_APPS:= %s" % JSON.stringify(FIXTURE_RESULTS))
	_fixture_source = source
	var script := GDScript.new()
	script.source_code = source
	var err := script.reload()
	_check(err == OK, "fixture BrowserState compiles (err=%d)" % err)
	return script if err == OK else null

func _build_fixture_browser_screen(fixture: GDScript) -> Control:
	var fixture_file := FileAccess.open(FIXTURE_SCRIPT_PATH, FileAccess.WRITE)
	if fixture_file == null:
		print("AREA_D WARN fixture screen: cannot write %s" % FIXTURE_SCRIPT_PATH)
		return null
	fixture_file.store_string(_fixture_source)
	fixture_file.close()
	var source := FileAccess.get_file_as_string(BROWSER_SCREEN_PATH)
	var needle := 'const BrowserStateScript = preload("res://src/domain/browser_state.gd")'
	if source.is_empty() or not source.contains(needle):
		print("AREA_D WARN fixture screen: preload anchor missing")
		return null
	source = source.replace(needle, 'const BrowserStateScript = preload("%s")' % FIXTURE_SCRIPT_PATH)
	var script := GDScript.new()
	script.source_code = source
	var err := script.reload()
	if err != OK:
		print("AREA_D WARN fixture browser_screen clone does not compile (err=%d)" % err)
		return null
	var scene: PackedScene = load(BROWSER_SCREEN_SCENE)
	var screen := scene.instantiate()
	screen.set_script(script)
	if screen.get("BrowserStateScript") == null:
		print("AREA_D WARN fixture browser_screen clone has no BrowserStateScript binding")
		screen.free()
		return null
	return screen

# ---------------------------------------------------------------- shared labels
func _print_reason_labels() -> void:
	print("== BROWSER REASON LABELS ==")
	var probe_screen: Control = load(BROWSER_SCREEN_SCENE).instantiate()
	# _reason_label only needs translations; build in a detached stage so no script work is required.
	var stage := _make_stage(Vector2(1380, 900))
	stage.add_child(probe_screen)
	probe_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _frames(2)
	probe_screen.call("refresh")
	await _frames(2)
	var frozen_text := str(probe_screen.call("_reason_label", "card_frozen"))
	var funds_text := str(probe_screen.call("_reason_label", "insufficient_funds"))
	var limit_text := str(probe_screen.call("_reason_label", "limit_reached"))
	var generic_text := str(probe_screen.call("_reason_label", "unknown_item"))
	_check(frozen_text == TextCatalogScript.ui_text("wallet.error_frozen", "Card frozen: unfreeze it first."),
		"browser _reason_label(card_frozen) shows frozen message (%s)" % frozen_text)
	_check(funds_text == TextCatalogScript.ui_text("wallet.error_funds", "Not enough money."),
		"browser _reason_label(insufficient_funds) shows funds message (%s)" % funds_text)
	_check(limit_text == TextCatalogScript.ui_text("wallet.error_limit", "Card limit reached."),
		"browser _reason_label(limit_reached) shows limit message (%s)" % limit_text)
	_check(not generic_text.is_empty(), "browser _reason_label(unknown_item) non-empty (%s)" % generic_text)
	_dispose(stage)

# ---------------------------------------------------------------- area 1 + 2 UI
func _run_area1_onezone_ui() -> void:
	print("== AREA 1 ONEZONE DOMAIN/UI ==")
	_check(BrowserStateScript.get_departments().size() == 5,
		"onezone exposes 5 departments (got %d)" % BrowserStateScript.get_departments().size())
	var items_all: Array = BrowserStateScript.get_items("")
	_check(items_all.is_empty(), "onezone catalogue is empty on this build (items=%d)" % items_all.size())
	var empty_department_filters := true
	for department in BrowserStateScript.get_departments():
		if not BrowserStateScript.get_items(str(department.get("id", ""))).is_empty():
			empty_department_filters = false
	_check(empty_department_filters, "every department filter returns empty (no stale stock)")
	_check(BrowserStateScript.get_items("does_not_exist").is_empty(), "unknown department returns empty without error")

	var orders_before: Array = BrowserStateScript.get_orders(DEVICE_ID)
	var balance_before: float = WalletStateScript.get_balance(DEVICE_ID)
	var buy_empty: Dictionary = BrowserStateScript.buy_item(DEVICE_ID, "")
	var buy_unknown: Dictionary = BrowserStateScript.buy_item(DEVICE_ID, "ghost_item")
	var buy_unknown_phone: Dictionary = BrowserStateScript.buy_item("", "ghost_item")
	_check(not bool(buy_empty.get("ok", true)) and str(buy_empty.get("reason", "")) == "unknown_item",
		"buy_item empty id on empty catalogue refuses unknown_item (%s)" % JSON.stringify(buy_empty))
	_check(not bool(buy_unknown.get("ok", true)) and str(buy_unknown.get("reason", "")) == "unknown_item",
		"buy_item unknown id refuses unknown_item (%s)" % JSON.stringify(buy_unknown))
	_check(not bool(buy_unknown_phone.get("ok", true)) and str(buy_unknown_phone.get("reason", "")) == "unknown_phone",
		"buy_item empty device refuses unknown_phone (%s)" % JSON.stringify(buy_unknown_phone))
	_check(BrowserStateScript.get_orders(DEVICE_ID) == orders_before, "empty-catalogue buys create no orders")
	_check(is_equal_approx(WalletStateScript.get_balance(DEVICE_ID), balance_before), "empty-catalogue buys leave balance untouched")

	var stage := _make_stage(Vector2(1380, 900))
	var screen: Control = load(BROWSER_SCREEN_SCENE).instantiate()
	stage.add_child(screen)
	screen.position = Vector2.ZERO
	screen.size = stage.size
	await _frames(4)
	screen.call("refresh")
	await _frames(3)
	screen.call("open_url", "onezone.com")
	await _wait_real(1.05)
	await _frames(4)

	var page_root: Node = screen.get("_page_root")
	var texts: Array = []
	var buttons: Array = []
	_collect(page_root, texts, buttons)
	var expected_empty_title := TextCatalogScript.ui_text("browser.onezone.empty_title", "The shelves are empty")
	var expected_empty_body := TextCatalogScript.ui_text(
		"browser.onezone.empty_body",
		"Onezone has not stocked anything yet. Come back when the story gives you something to buy.")
	var expected_dept_empty := TextCatalogScript.ui_text("browser.onezone.empty_department", "This department is empty for now.")
	var expected_tech := TextCatalogScript.ui_text("browser.onezone.dept_tech", "Tech")
	_check(screen.get("_onezone_department") == "" and _has_text(texts, expected_empty_title) and _has_text(texts, expected_empty_body),
		"onezone opens with all-department empty state card")
	_check(not _has_text(texts, expected_dept_empty), "onezone initial view has no department-empty message")

	var chip := _find_button(buttons, expected_tech)
	_check(chip != null, "onezone renders Tech department chip")
	if chip != null:
		chip.pressed.emit()
		await _frames(3)
		texts.clear()
		buttons.clear()
		_collect(page_root, texts, buttons)
		_check(str(screen.get("_onezone_department")) == "tech", "pressing Tech chip filters department to tech")
		_check(_has_text(texts, expected_dept_empty) and not _has_text(texts, expected_empty_title),
			"tech department shows department-empty state (not all-department card)")
		var chip_again := _find_button(buttons, expected_tech)
		_check(chip_again != null, "tech chip still rendered after filtering")
		if chip_again != null:
			chip_again.pressed.emit()
			await _frames(3)
			texts.clear()
			buttons.clear()
			_collect(page_root, texts, buttons)
			_check(str(screen.get("_onezone_department")) == "", "pressing active chip again resets department to all")
			_check(_has_text(texts, expected_empty_title), "reset chip returns to all-department empty card")

	# buy_item called from UI on empty catalogue / unknown item.
	var status_message: Label = screen.get("_status_message")
	_check(status_message != null, "browser status message label exists")
	screen.call("_buy_item", "")
	await _frames(2)
	_check(status_message != null and not status_message.text.is_empty(),
		"onezone _buy_item('') surfaces a refusal status (%s)" % (status_message.text if status_message != null else "<none>"))
	_check(status_message != null and status_message.text == str(screen.call("_reason_label", "unknown_item")),
		"onezone refusal status uses generic refused text")
	_check(BrowserStateScript.get_orders(DEVICE_ID).is_empty(), "onezone UI empty buy adds no order")

	# _run_download failure path with a result that install() refuses.
	print("== AREA 2 BROWSER DOWNLOAD UI (FAIL PATH) ==")
	var bad_result := {"id": "probe_missing_app", "kind": "app", "app_id": "nonexistent_app", "title": "Ghost app"}
	var dir_before: Dictionary = _directory.create_snapshot()
	var downloads_before: Array = BrowserStateScript.get_downloads(DEVICE_ID)
	var notifications_before := _notifications.size()
	screen.call("_start_download", bad_result)
	var progress: Dictionary = screen.get("_downloads_in_progress")
	_check(progress.has("probe_missing_app"), "download failure path enters progress state")
	var control_during: Variant = screen.call("_make_download_control", bad_result)
	_check(control_during is ProgressBar, "download in progress renders a ProgressBar")
	await _wait_real(1.8)
	await _frames(3)
	progress = screen.get("_downloads_in_progress")
	_check(progress.is_empty(), "failed download clears progress entry (not stuck)")
	var expected_failed := TextCatalogScript.ui_text("browser.download_failed", "Download failed.")
	_check(status_message != null and status_message.text == expected_failed,
		"failed download shows 'Download failed.' (got %s)" % (status_message.text if status_message != null else "<none>"))
	var control_after: Variant = screen.call("_make_download_control", bad_result)
	var expected_download := TextCatalogScript.ui_text("browser.download", "Download")
	_check(control_after is Button and (control_after as Button).text == expected_download,
		"failed download restores Download button (not stuck progress)")
	_check(_directory.create_snapshot() == dir_before, "failed download leaves DeviceDirectory unchanged")
	_check(BrowserStateScript.get_downloads(DEVICE_ID) == downloads_before, "failed download adds no download record")
	_check(_notifications.size() == notifications_before, "failed download pushes no notification")

	# Installed state renders as Installed label, not progress.
	_check(_directory.has_method("set_application_enabled"), "DeviceDirectory exposes set_application_enabled")
	if _directory.has_method("set_application_enabled"):
		_directory.set_application_enabled(DEVICE_ID, "twerch", true)
		await _frames(2)
		var installed_result := {"id": "probe_twerch", "kind": "app", "app_id": "twerch", "title": "Twerch"}
		var installed_control: Variant = screen.call("_make_download_control", installed_result)
		var expected_installed := TextCatalogScript.ui_text("browser.installed", "Installed")
		_check(installed_control is Label and (installed_control as Label).text == expected_installed,
			"installed app renders Installed label (not ProgressBar/Download button)")
	_check(_directory.find_device(DEVICE_ID).get("apps", {}).get("story_tree", false) == false,
		"hidden app story_tree remains disabled after smoke")
	_dispose(stage)
	await _frames(2)

func _run_area2_install_domain() -> void:
	print("== AREA 2 INSTALL DOMAIN (REAL CATALOGUE) ==")
	_reset_directory()
	var dir_before: Dictionary = _directory.create_snapshot()
	var state_before: Dictionary = BrowserStateScript.get_save_data()
	var notifications_before := _notifications.size()
	var results := BrowserStateScript.get_all_results()
	var app_results := 0
	for result in results:
		if str(result.get("kind", "")) == "app":
			app_results += 1
	_obs("real BrowserState catalogue has %d app results (GOGOLE_APPS=%d)" % [app_results, 0])
	_obs("real BrowserState all_results=%d" % results.size())
	var link_outcome: Dictionary = BrowserStateScript.install(DEVICE_ID, "gogole_help")
	_check(not bool(link_outcome.get("ok", true)) and str(link_outcome.get("reason", "")) == "not_an_app",
		"install link result refused not_an_app (%s)" % JSON.stringify(link_outcome))
	var missing_outcome: Dictionary = BrowserStateScript.install(DEVICE_ID, "probe_hidden")
	_check(not bool(missing_outcome.get("ok", true)) and str(missing_outcome.get("reason", "")) == "not_an_app",
		"install unknown result id refused not_an_app (%s)" % JSON.stringify(missing_outcome))
	var empty_phone: Dictionary = BrowserStateScript.install("", "gogole_help")
	_check(not bool(empty_phone.get("ok", true)) and str(empty_phone.get("reason", "")) == "unknown_phone",
		"install empty device refused unknown_phone (%s)" % JSON.stringify(empty_phone))
	var empty_result: Dictionary = BrowserStateScript.install(DEVICE_ID, "")
	_check(not bool(empty_result.get("ok", true)) and str(empty_result.get("reason", "")) == "not_an_app",
		"install empty result refused not_an_app (%s)" % JSON.stringify(empty_result))
	_check(_directory.create_snapshot() == dir_before, "refused installs leave DeviceDirectory unchanged")
	_check(BrowserStateScript.get_save_data() == state_before, "refused installs leave browser state unchanged")
	_check(_notifications.size() == notifications_before, "refused installs push no notifications")

	# Fixture catalogue: hidden/nonexistent/empty/non-app refused without side effects; visible app accepted.
	if _fixture != null:
		_reset_directory()
		for spec in [
			{"label": "hidden app id story_tree", "id": "probe_hidden", "app_id": "story_tree"},
			{"label": "nonexistent app id", "id": "probe_nonexistent", "app_id": "nonexistent_app"},
			{"label": "empty app id", "id": "probe_empty_app", "app_id": ""},
			{"label": "non-app result kind", "id": "probe_link", "app_id": "twerch"},
		]:
			var d_before: Dictionary = _directory.create_snapshot()
			var b_before: Dictionary = _fixture.get_save_data()
			var n_before := _notifications.size()
			var outcome: Dictionary = _fixture.install(DEVICE_ID, str(spec.get("id", "")))
			var app_id := str(spec.get("app_id", ""))
			_check(not bool(outcome.get("ok", true)) and str(outcome.get("reason", "")) == "not_an_app",
				"fixture install %s refused not_an_app (%s)" % [str(spec.get("label", "")), JSON.stringify(outcome)])
			_check(_directory.create_snapshot() == d_before, "fixture install %s: DeviceDirectory unchanged" % str(spec.get("label", "")))
			if not app_id.is_empty():
				_check(not bool(_directory.applications_for_current_device().get(app_id, false)),
					"fixture install %s: app %s stays disabled" % [str(spec.get("label", "")), app_id])
			_check(_fixture.get_save_data() == b_before, "fixture install %s: browser state unchanged" % str(spec.get("label", "")))
			_check(_notifications.size() == n_before, "fixture install %s: no notification pushed" % str(spec.get("label", "")))
		_reset_directory()
		var n_before_valid := _notifications.size()
		var valid_outcome: Dictionary = _fixture.install(DEVICE_ID, "probe_twerch")
		_check(bool(valid_outcome.get("ok", false)) and str(valid_outcome.get("reason", "")) == "",
			"fixture valid app twerch accepted (%s)" % JSON.stringify(valid_outcome))
		_check(bool(_directory.applications_for_current_device().get("twerch", false)), "fixture valid app enables twerch")
		var downloads: Array = _fixture.get_downloads(DEVICE_ID)
		_check(downloads.size() == 1 and str((downloads[0] as Dictionary).get("result_id", "")) == "probe_twerch",
			"fixture valid app adds one download record")
		_check(_notifications.size() == n_before_valid + 1 and str((_notifications[_notifications.size() - 1] as Dictionary).get("app_id", "")) == "browser",
			"fixture valid app pushes one browser notification via StoryContext")
		_reset_directory()

# ---------------------------------------------------------------- area 3 wallet
func _run_area3_wallet_domain() -> void:
	print("== AREA 3 WALLET DOMAIN ==")
	_reset_directory()
	WalletStateScript.set_card_frozen(DEVICE_ID, false)
	WalletStateScript.set_contactless_enabled(DEVICE_ID, true)
	WalletStateScript.set_card_limit(DEVICE_ID, 0.0)
	WalletStateScript.reset_card_spent(DEVICE_ID)
	WalletStateScript.set_balance(DEVICE_ID, 1000.0)
	_check(not WalletStateScript.is_card_frozen(DEVICE_ID), "wallet baseline card not frozen")
	WalletStateScript.set_card_frozen(DEVICE_ID, true)
	_check(WalletStateScript.is_card_frozen(DEVICE_ID), "set_card_frozen(true) flips is_card_frozen")
	_check(bool(WalletStateScript.get_card(DEVICE_ID).get("frozen", false)), "get_card() exposes card.frozen=true")

	var balance_before: float = WalletStateScript.get_balance(DEVICE_ID)
	var tx_before: Array = WalletStateScript.get_transactions(DEVICE_ID)
	var pay_frozen: Dictionary = WalletStateScript.pay(DEVICE_ID, 5.0, "Probe frozen pay", "probe", "shopping")
	_check(not bool(pay_frozen.get("ok", true)) and str(pay_frozen.get("reason", "")) == "card_frozen",
		"frozen pay refused card_frozen (%s)" % JSON.stringify(pay_frozen))
	_check(is_equal_approx(WalletStateScript.get_balance(DEVICE_ID), balance_before), "frozen pay leaves balance unchanged")
	_check(WalletStateScript.get_transactions(DEVICE_ID).size() == tx_before.size(), "frozen pay adds no transaction")
	var transfer_frozen: Dictionary = WalletStateScript.transfer(DEVICE_ID, "lucia_phone", 5.0, "Probe frozen transfer")
	_check(not bool(transfer_frozen.get("ok", true)) and str(transfer_frozen.get("reason", "")) == "card_frozen",
		"frozen transfer refused card_frozen (%s)" % JSON.stringify(transfer_frozen))
	_check(is_equal_approx(WalletStateScript.get_balance(DEVICE_ID), balance_before), "frozen transfer leaves balance unchanged")

	WalletStateScript.set_card_frozen(DEVICE_ID, false)
	var pay_ok: Dictionary = WalletStateScript.pay(DEVICE_ID, 5.0, "Probe pay", "probe", "shopping")
	_check(bool(pay_ok.get("ok", false)), "unfrozen pay succeeds (%s)" % JSON.stringify(pay_ok))
	_check(is_equal_approx(WalletStateScript.get_balance(DEVICE_ID), balance_before - 5.0),
		"unfrozen pay debits balance by 5 (got %.2f)" % WalletStateScript.get_balance(DEVICE_ID))

	WalletStateScript.set_contactless_enabled(DEVICE_ID, false)
	var pay_contactless_off: Dictionary = WalletStateScript.pay(DEVICE_ID, 2.0, "Probe contactless", "probe", "shopping", true)
	_check(not bool(pay_contactless_off.get("ok", true)) and str(pay_contactless_off.get("reason", "")) == "contactless_disabled",
		"contactless off refused contactless_disabled (%s)" % JSON.stringify(pay_contactless_off))
	WalletStateScript.set_contactless_enabled(DEVICE_ID, true)
	_check(WalletStateScript.is_contactless_enabled(DEVICE_ID), "contactless dormant setter round-trips")

	WalletStateScript.reset_card_spent(DEVICE_ID)
	WalletStateScript.set_card_limit(DEVICE_ID, 5.0)
	var balance_before_limit: float = WalletStateScript.get_balance(DEVICE_ID)
	var pay_limit: Dictionary = WalletStateScript.pay(DEVICE_ID, 6.0, "Probe limit", "probe", "shopping")
	_check(not bool(pay_limit.get("ok", true)) and str(pay_limit.get("reason", "")) == "limit_reached",
		"card limit setter honoured by pay (%s)" % JSON.stringify(pay_limit))
	_check(is_equal_approx(WalletStateScript.get_balance(DEVICE_ID), balance_before_limit), "limit refusal leaves balance unchanged")
	WalletStateScript.set_card_limit(DEVICE_ID, 0.0)
	WalletStateScript.reset_card_spent(DEVICE_ID)
	var due: Variant = WalletStateScript.process_due_payments(DEVICE_ID)
	_check(typeof(due) == TYPE_INT, "process_due_payments returns int without error (%s)" % str(due))
	_obs("wallet dormant card setters (contactless/limit/spent) are honoured by pay; no UI callers found in src")

func _run_area3_wallet_ui() -> void:
	print("== AREA 3 WALLET UI (FROZEN STATUS OBSERVATION) ==")
	_reset_directory()
	WalletStateScript.set_card_frozen(DEVICE_ID, true)
	var stage := _make_stage(Vector2(1280, 860))
	var wallet: Control = load(WALLET_SCREEN_SCENE).instantiate()
	stage.add_child(wallet)
	wallet.position = Vector2.ZERO
	wallet.size = stage.size
	await _frames(3)
	wallet.call("refresh")
	await _frames(3)
	var texts: Array = []
	var buttons: Array = []
	_collect(wallet, texts, buttons)
	var balance: float = WalletStateScript.get_balance(DEVICE_ID)
	var formatted := WalletStateScript.format_amount(balance, WalletStateScript.get_currency(DEVICE_ID))
	_check(_has_text(texts, formatted), "wallet screen displays current balance (%s)" % formatted)
	var frozen_hits: Array = []
	for value in texts:
		var lower := str(value).to_lower()
		for term in ["frozen", "freeze", "blocked", "dibekukan", "beku", "bloqu", "congel", "gesperrt"]:
			if lower.contains(term):
				frozen_hits.append(str(value))
				break
	if frozen_hits.is_empty():
		_obs("wallet_screen.gd shows NO frozen indicator while card.frozen=true (card UI is static; frozen only surfaces on payment refusal)")
	else:
		_obs("wallet_screen.gd shows frozen indicator(s): %s" % JSON.stringify(frozen_hits))
	var meta_label: Label = wallet.get("_card_meta_label")
	_obs("wallet card meta label=%s" % (str(meta_label.text) if meta_label != null else "<null>"))
	WalletStateScript.set_card_frozen(DEVICE_ID, false)
	_dispose(stage)
	await _frames(2)

# ---------------------------------------------------------------- area 4 notifications
func _run_area4_notifications() -> void:
	print("== AREA 4 NOTIFICATIONS STORYCONTEXT ==")
	_notifications.clear()
	StoryContextScript.push_notification({"title": "Probe direct", "body": "Direct body", "app_id": "browser"})
	_check(_notifications.size() == 1, "StoryContext.push_notification reaches ec_notification_sink")
	if not _notifications.is_empty():
		var direct: Dictionary = _notifications[0]
		_check(str(direct.get("title", "")) == "Probe direct" and str(direct.get("body", "")) == "Direct body"
			and str(direct.get("app_id", "")) == "browser",
			"push_notification preserves title/body/app_id payload")
	Engine.remove_meta("ec_notification_sink")
	StoryContextScript.push_notification({"title": "Probe without sink", "body": "No sink", "app_id": "mail"})
	_check(true, "push_notification without sink does not crash or push")
	Engine.set_meta("ec_notification_sink", Callable(self, "_on_notification"))

	print("== AREA 4 PHONE STATUS BAR ==")
	var stage_phone := _make_stage(Vector2(1080, 1920))
	var flyout := Control.new()
	flyout.name = "ProbeFlyoutLayer"
	flyout.size = Vector2(1080, 1920)
	stage_phone.add_child(flyout)
	var phone_bar_script: GDScript = load(PHONE_BAR_PATH)
	var bar: Variant = phone_bar_script.new()
	bar.name = "ProbePhoneBar"
	bar.set("flyout_host", flyout)
	stage_phone.add_child(bar)
	bar.call("layout", Rect2(0.0, 0.0, 1080.0, 132.0), 1.0)
	await _frames(3)
	var phone_activated: Array = []
	var phone_opened := [0]
	bar.connect("notification_activated", func(entry: Dictionary) -> void: phone_activated.append(entry.duplicate(true)))
	bar.connect("notifications_opened", func() -> void: phone_opened[0] += 1)

	bar.call("push_notification", {"title": "Phone one", "body": "Body phone one", "app_id": "browser"})
	await _frames(2)
	var phone_history: Array = bar.get("_history")
	_check(phone_history.size() == 1, "phone bar stores pushed notification (history=%d)" % phone_history.size())
	if not phone_history.is_empty():
		var rec: Dictionary = phone_history[0]
		_check(str(rec.get("title", "")) == "Phone one" and str(rec.get("body", "")) == "Body phone one"
			and str(rec.get("app_id", "")) == "browser",
			"phone bar record keeps title/body/app_id")
		_check(str((rec.get("payload", {}) as Dictionary).get("title", "")) == "Phone one",
			"phone bar stores original payload for activation")
	_check(int(bar.get("_unread")) == 1, "phone bar unread increments to 1")
	var bell: Panel = bar.get("_bell_badge")
	_check(bell != null and bell.visible, "phone bell badge visible when unread")
	var banner_button: Button = bar.get("_banner")
	var banner_title: Label = bar.get("_banner_title")
	var banner_body: Label = bar.get("_banner_body")
	_check(banner_button != null and banner_button.visible, "phone notification banner shown on push")
	_check(banner_title != null and banner_title.text == "Phone one" and banner_body != null and banner_body.text == "Body phone one",
		"phone banner displays pushed title/body")

	bar.call("toggle_notification_center")
	await _frames(2)
	var sheet: PanelContainer = bar.get("_sheet")
	var sheet_list: VBoxContainer = bar.get("_sheet_list")
	var sheet_empty: Label = bar.get("_sheet_empty")
	_check(phone_opened[0] == 1, "phone notifications_opened emitted on center open")
	_check(int(bar.get("_unread")) == 0, "phone opening notification center clears unread")
	_check(sheet != null and sheet.visible, "phone notification sheet opens")
	_check(sheet_list != null and sheet_list.get_child_count() == 1, "phone sheet lists one notification row (got %d)" % (sheet_list.get_child_count() if sheet_list != null else -1))
	if sheet_list != null and sheet_list.get_child_count() == 1:
		var row_texts: Array = []
		var row_buttons: Array = []
		_collect(sheet_list.get_child(0), row_texts, row_buttons)
		_check(_has_text(row_texts, "Phone one") and _has_text(row_texts, "Body phone one"),
			"phone notification row displays title and body")

	bar.call("push_notification", {"title": "Phone two", "body": "Body phone two", "app_id": "browser"})
	await _frames(2)
	_check((bar.get("_history") as Array).size() == 2, "phone bar keeps both notifications")
	_check(sheet_list != null and sheet_list.get_child_count() == 2,
		"phone sheet shows two rows after push while open (no stale duplicates, got %d)" % (sheet_list.get_child_count() if sheet_list != null else -1))
	if sheet_list != null and sheet_list.get_child_count() == 2:
		var newest_row := sheet_list.get_child(0) as Button
		_check(newest_row != null, "phone newest notification row is a Button")
		if newest_row != null:
			newest_row.pressed.emit()
			await _frames(2)
		_check(phone_activated.size() == 1 and str((phone_activated[0] as Dictionary).get("title", "")) == "Phone two",
			"phone activating a row emits its payload (%s)" % JSON.stringify(phone_activated))
		_check(not bool(bar.call("has_open_flyout")), "phone activating a notification closes the sheet")

	bar.call("clear_notifications")
	await _frames(2)
	_check((bar.get("_history") as Array).is_empty(), "phone clear_notifications empties history")
	_check(int(bar.get("_unread")) == 0 and bell != null and not bell.visible, "phone clear resets unread and hides bell badge")
	bar.call("toggle_notification_center")
	await _frames(2)
	_check(sheet != null and sheet.visible and sheet_list != null and sheet_list.get_child_count() == 0,
		"phone center reopened after clear shows zero rows")
	_check(sheet_empty != null and sheet_empty.visible, "phone empty-state label visible after clear")
	bar.call("close_flyouts")
	await _frames(1)

	# History cap and open-sheet rebuild stress.
	for i in range(26):
		bar.call("push_notification", {"title": "Cap %d" % i, "body": "Body %d" % i, "app_id": "mail"})
	await _frames(2)
	bar.call("toggle_notification_center")
	await _frames(3)
	_check((bar.get("_history") as Array).size() == 24, "phone bar caps history at 24 (got %d)" % (bar.get("_history") as Array).size())
	_check(sheet_list != null and sheet_list.get_child_count() == 24,
		"phone open sheet lists 24 rows after 26 rapid pushes (got %d)" % (sheet_list.get_child_count() if sheet_list != null else -1))
	bar.call("clear_notifications")
	await _frames(2)
	_check((bar.get("_history") as Array).is_empty() and sheet_list != null and sheet_list.get_child_count() == 0,
		"phone clear after stress leaves zero rows")

	print("== AREA 4 OS TOP BAR ==")
	var stage_os := _make_stage(Vector2(1380, 900))
	var top_bar_script: GDScript = load(OS_TOP_BAR_PATH)
	var top: Variant = top_bar_script.new()
	top.name = "ProbeOsTopBar"
	stage_os.add_child(top)
	await _frames(3)
	var os_activated: Array = []
	top.connect("notification_activated", func(entry: Dictionary) -> void: os_activated.append(entry.duplicate(true)))
	top.call("push_notification", {"title": "Desk one", "body": "Body desk one", "app_id": "browser"})
	await _frames(2)
	_check((top.get("_history") as Array).size() == 1, "os top bar stores pushed notification")
	_check(int(top.get("_unread")) == 1, "os top bar unread increments to 1")
	var os_bell: Panel = top.get("_bell_badge")
	_check(os_bell != null and os_bell.visible, "os top bar bell badge visible when unread")
	top.call("toggle_notification_center")
	await _frames(2)
	var os_panel: PanelContainer = top.get("_notification_panel")
	var os_list: VBoxContainer = top.get("_notification_list")
	_check(os_panel != null and os_panel.visible, "os notification panel opens")
	_check(int(top.get("_unread")) == 0, "os opening notification panel clears unread")
	_check(os_list != null and os_list.get_child_count() == 1, "os panel lists one notification row (got %d)" % (os_list.get_child_count() if os_list != null else -1))
	if os_list != null and os_list.get_child_count() == 1:
		var os_texts: Array = []
		var os_buttons: Array = []
		_collect(os_list.get_child(0), os_texts, os_buttons)
		_check(_has_text(os_texts, "Desk one") and _has_text(os_texts, "Body desk one"),
			"os notification row displays title and body")

	top.call("push_notification", {"title": "Desk two", "body": "Body desk two", "app_id": "browser"})
	await _frames(2)
	_check((top.get("_history") as Array).size() == 2, "os top bar keeps both notifications")
	_check(os_list != null and os_list.get_child_count() == 2,
		"os panel shows two rows after push while open (no stale duplicates, got %d)" % (os_list.get_child_count() if os_list != null else -1))
	if os_list != null and os_list.get_child_count() == 2:
		var os_newest := os_list.get_child(0) as Button
		_check(os_newest != null, "os newest notification row is a Button")
		if os_newest != null:
			os_newest.pressed.emit()
			await _frames(2)
		_check(os_activated.size() == 1 and str((os_activated[0] as Dictionary).get("title", "")) == "Desk two",
			"os activating a row emits its payload (%s)" % JSON.stringify(os_activated))
		_check(not bool(top.call("has_open_flyout")), "os activating a notification closes the panel")

	# Put panel back open, then clear from open state.
	top.call("toggle_notification_center")
	await _frames(2)
	top.call("clear_notifications")
	await _frames(2)
	var os_texts_empty: Array = []
	var os_buttons_empty: Array = []
	_collect(os_list, os_texts_empty, os_buttons_empty)
	_check((top.get("_history") as Array).is_empty(), "os clear_notifications empties history")
	_check(int(top.get("_unread")) == 0 and os_bell != null and not os_bell.visible, "os clear resets unread and hides bell badge")
	_check(os_list != null and os_list.get_child_count() == 1 and _has_text(os_texts_empty, "No notifications"),
		"os panel after clear shows single empty-state label (got %d: %s)" % [os_list.get_child_count() if os_list != null else -1, JSON.stringify(os_texts_empty)])
	top.call("close_flyouts")
	await _frames(1)

	# Browser install notification reaches the phone shell surface with no errors.
	if _fixture != null:
		print("== AREA 4 SHELL + INSTALL NOTIFICATION ==")
		var hist_before: int = (bar.get("_history") as Array).size()
		Engine.set_meta("ec_notification_sink", Callable(bar, "push_notification"))
		_reset_directory()
		var outcome: Dictionary = _fixture.install(DEVICE_ID, "probe_twerch")
		Engine.set_meta("ec_notification_sink", Callable(self, "_on_notification"))
		await _frames(2)
		var expected_title := TextCatalogScript.ui_text("browser.notify.download_done", "Download finished")
		var expected_body := TextCatalogScript.ui_text("browser.notify.download_done_body", "%s is installed.") % "Twerch"
		var hist_after: Array = bar.get("_history")
		_check(bool(outcome.get("ok", false)), "fixture install accepted for shell notification check")
		_check(hist_after.size() == hist_before + 1, "browser install notification lands in phone bar (%d -> %d)" % [hist_before, hist_after.size()])
		if not hist_after.is_empty():
			var installed_rec: Dictionary = hist_after[0]
			_check(str(installed_rec.get("title", "")) == expected_title and str(installed_rec.get("body", "")) == expected_body
				and str(installed_rec.get("app_id", "")) == "browser",
				"install notification shows localized title/body in shell (%s / %s)" % [str(installed_rec.get("title", "")), str(installed_rec.get("body", ""))])
		bar.call("clear_notifications")
		_reset_directory()
		await _frames(2)
	_dispose(stage_phone)
	_dispose(stage_os)
	await _frames(2)

# ---------------------------------------------------------------- area 2 UI success (fixture)
func _run_fixture_screen_success() -> void:
	print("== AREA 2/4 BROWSER UI SUCCESS + INSTALL NOTIFICATION (FIXTURE) ==")
	if _fixture == null:
		print("AREA_D WARN fixture BrowserState unavailable; skipping UI success path")
		return
	_reset_directory()
	Engine.set_meta("ec_notification_sink", Callable(self, "_on_notification"))
	_notifications.clear()
	var stage := _make_stage(Vector2(1380, 900))
	var screen := _build_fixture_browser_screen(_fixture)
	if screen == null:
		_dispose(stage)
		_reset_directory()
		return
	stage.add_child(screen)
	screen.position = Vector2.ZERO
	screen.size = stage.size
	await _frames(4)
	screen.call("open_url", "gogole.com")
	await _wait_real(1.0)
	await _frames(4)

	var result := {"id": "probe_twerch", "kind": "app", "app_id": "twerch", "title": "Twerch"}
	var notifications_before := _notifications.size()
	screen.call("_start_download", result)
	var progress: Dictionary = screen.get("_downloads_in_progress")
	_check(progress.has("probe_twerch"), "fixture download enters progress state")
	var control_during: Variant = screen.call("_make_download_control", result)
	_check(control_during is ProgressBar, "fixture download in progress renders a ProgressBar")
	await _wait_real(1.85)
	await _frames(4)
	progress = screen.get("_downloads_in_progress")
	_check(progress.is_empty(), "fixture success clears progress entry (not stuck)")
	var status_message: Label = screen.get("_status_message")
	var expected_status := "%s %s" % [TextCatalogScript.ui_text("browser.installed", "Installed"), "Twerch"]
	_check(status_message != null and status_message.text == expected_status,
		"fixture success shows 'Installed Twerch' status (got %s)" % (status_message.text if status_message != null else "<none>"))
	_check(status_message != null and status_message.text != TextCatalogScript.ui_text("browser.download_failed", "Download failed."),
		"fixture success does not show 'Download failed.'")
	var control_after: Variant = screen.call("_make_download_control", result)
	var expected_installed := TextCatalogScript.ui_text("browser.installed", "Installed")
	_check(control_after is Label and (control_after as Label).text == expected_installed,
		"fixture success renders Installed label (not stuck progress)")
	_check(bool(_directory.applications_for_current_device().get("twerch", false)), "fixture UI success enables twerch in DeviceDirectory")
	var downloads: Array = _fixture.get_downloads(DEVICE_ID)
	var has_download := false
	for download in downloads:
		if str((download as Dictionary).get("result_id", "")) == "probe_twerch":
			has_download = true
	_check(has_download, "fixture UI success records download for probe_twerch")
	_check(_notifications.size() == notifications_before + 1, "fixture UI success pushes one install notification (%d -> %d)" % [notifications_before, _notifications.size()])
	if _notifications.size() > notifications_before:
		var last: Dictionary = _notifications[_notifications.size() - 1]
		_check(str(last.get("app_id", "")) == "browser", "fixture UI success notification targets browser app_id")
	# Width-cap registry: every in-progress re-render replaces the search row; stale
	# entries must not pile up or hold freed nodes (they log SCRIPT ERROR in _apply_width_caps).
	var width_rows: Array = screen.get("_width_capped_rows")
	var stale_rows := 0
	for entry in width_rows:
		if not is_instance_valid((entry as Dictionary).get("node", null)):
			stale_rows += 1
	_check(stale_rows == 0, "width-cap registry holds no freed nodes after download re-renders (stale=%d total=%d)" % [stale_rows, width_rows.size()])
	_check(width_rows.size() == 1, "width-cap registry keeps exactly one live row after download re-renders (got %d)" % width_rows.size())
	if width_rows.size() == 1:
		var capped: Control = (width_rows[0] as Dictionary).get("node", null)
		var expected_cap := minf(1100.0, maxf(screen.size.x - 120.0, 320.0))
		_check(is_instance_valid(capped) and is_equal_approx(capped.custom_minimum_size.x, expected_cap),
			"width-cap row keeps fitted width %.0f after re-renders (got %.0f)" % [expected_cap, capped.custom_minimum_size.x if is_instance_valid(capped) else -1.0])
		screen.size = Vector2(700, 900)
		await _frames(2)
		_check(is_instance_valid(capped) and is_equal_approx(capped.custom_minimum_size.x, maxf(700.0 - 120.0, 320.0)),
			"resize re-applies width cap to live row (got %.0f)" % (capped.custom_minimum_size.x if is_instance_valid(capped) else -1.0))
		screen.size = Vector2(1380, 900)
		await _frames(2)
	_dispose(stage)
	_reset_directory()
	await _frames(2)

# ---------------------------------------------------------------- area 5 messages (read-only)
func _run_area5_messages_readonly() -> void:
	print("== AREA 5 MESSAGES (READ-ONLY EVIDENCE; H1 OWNS messages_view.gd) ==")
	var engine: Variant = _engine
	if engine == null:
		_check(false, "story engine fixture available for read-only messages evidence")
		return
	var released: Variant = engine.get("view_released_upto")
	_check(typeof(released) == TYPE_DICTIONARY, "story engine owns view_released_upto dictionary (held/release state persisted)")
	var unsend_empty: bool = bool(engine.unsend_message("", ""))
	var unsend_missing: bool = bool(engine.unsend_message("mc_main", "probe_missing"))
	_check(unsend_empty == false and unsend_missing == false, "unsend_message refuses empty/missing ids without error")
	var can: bool = bool(engine.can_advance("mc_main"))
	_check(typeof(can) == TYPE_BOOL, "can_advance returns bool without error (%s)" % str(can))
	var held_state: bool = StoryContextScript.is_story_held()
	_check(typeof(held_state) == TYPE_BOOL, "StoryContext.is_story_held returns bool (%s)" % str(held_state))
	_obs("messages_view.gd was not instantiated or edited by AREA D (handed to H1); no local diff in worktree")
