extends SceneTree

const PackageState = preload("res://src/domain/package_shift_state.gd")
const OwnedStatesScript = preload("res://src/infrastructure/owned_app_state_repository.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const AppCatalog = preload("res://src/shell/desktop/os_app_catalog.gd")
const StoryRepositoryScript = preload("res://src/domain/story_repository.gd")
const StoryEngineScript = preload("res://src/domain/story_engine.gd")
const PACKAGE_TEST_ACHIEVEMENTS:= "user://package-integration-achievements.json"

class ScenarioPackageView:
	extends Control
	var underway:= false
	func holds_story() -> bool:
		return visible and underway

var _scenario_view: ScenarioPackageView

var _checks:= 0
var _failures: Array[String] = []
var main: Control
var owned: RefCounted

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	await process_frame
	main = load("res://src/main.gd").new()
	owned = OwnedStatesScript.new()
	PackageState.reset()
	owned.restore({})
	AchievementsScript.path_override = PACKAGE_TEST_ACHIEVEMENTS
	if FileAccess.file_exists(PACKAGE_TEST_ACHIEVEMENTS):
		DirAccess.remove_absolute(PACKAGE_TEST_ACHIEVEMENTS)
	AchievementsScript.reload_from_disk()
	_check(AppCatalog.has_app("package_inspector"), "app is in the OS catalogue")
	_check(AppCatalog.icon("package_inspector") != null, "the package icon imports successfully")
	var directory: Node = root.get_node_or_null("DeviceDirectory")
	_check(directory != null and directory.applications_for_current_device().get("package_inspector", false), "app is enabled for a legacy save")
	_check(owned.snapshot().has("package_shifts"), "the new self-contained state section exists")
	owned.reset()
	_check(PackageState.get_save_data().is_empty(), "reset clears package progress without affecting other apps")
	_check(PackageState.start_shift("mc_main", "orientation_lobby"), "fresh save starts the tutorial shift")
	_check(_package_hold_helper(), "main can query the active shift while allowing overlay holds")
	_check(not PackageState.is_bonus_claimed("mc_main", "orientation_lobby"), "a fresh shift has no bonus history")
	var base_balance: float = WalletState.get_balance("mc_main")
	var base_transactions: int = WalletState.get_transactions("mc_main").size()
	var summary:= _solve_with_main_handler()
	_check(summary.get("grade", "") == "S", "main receives the real completed summary")
	_check(is_equal_approx(WalletState.get_balance("mc_main") - base_balance, 10.0), "main credits the perfect bonus once")
	_check(WalletState.get_transactions("mc_main").size() == base_transactions + 1, "wallet gets exactly one new transaction")
	_check(AchievementsScript.counter("package_shifts_completed") >= 1.0, "completion counter received the cleared shift")
	_check(AchievementsScript.counter("package_perfect_shift") >= 6.0, "perfect-shift maximum is recorded")
	_check(AchievementsScript.counter("package_suspicious_reports") >= 2.0, "two correct reports reached the achievement counter")
	var repository:= StoryRepositoryScript.new()
	_check(repository.load_story("lucia_nier_ruth"), "real story fixture loads for achievement evaluation")
	AchievementsScript.evaluate(StoryEngineScript.new(repository))
	_check(AchievementsScript.is_unlocked("package_first_shift"), "first-shift achievement unlocks")
	_check(AchievementsScript.is_unlocked("package_perfect_shift"), "perfect-shift achievement unlocks")
	main._on_package_shift_finished(summary)
	_check(is_equal_approx(WalletState.get_balance("mc_main") - base_balance, 10.0), "repeated adapter input does not duplicate money")
	_check(WalletState.get_transactions("mc_main").size() == base_transactions + 1, "repeated adapter input creates no new transaction")
	_check(main._save_pending, "complete handler requests autosave")
	var snapshot: Dictionary = owned.snapshot()
	owned.reset()
	_check(PackageState.get_save_data().is_empty(), "reset before restore works")
	owned.restore(snapshot)
	_check(PackageState.completed_for("mc_main", "orientation_lobby"), "completed shift is restored")
	_check(PackageState.best_for("mc_main", "orientation_lobby").accuracy == 100, "best grade is restored")
	_check(PackageState.is_bonus_claimed("mc_main", "orientation_lobby"), "claimed bonus survives snapshot/restore")
	_check(is_zero_approx(PackageState.claim_bonus("mc_main", summary)), "restored claimed bonus cannot be claimed again")
	_check(is_equal_approx(WalletState.get_balance("mc_main") - base_balance, 10.0), "restore does not create another reward")
	owned.restore({})
	_check(not PackageState.completed_for("mc_main", "orientation_lobby"), "old saves without the new section get a clean package state")
	_check(PackageState.current_view("mc_main").is_empty(), "legacy save creates no synthetic active shift")
	owned.restore(snapshot)
	_check(not _package_hold_helper(), "finished shift does not keep the story held")
	_complete_third_report(repository)
	_check(AchievementsScript.is_unlocked("package_security"), "three correct reports unlock the security achievement")
	_main_cleanup()
	main.free()
	PackageState.reset()
	AchievementsScript.flush()
	if FileAccess.file_exists(PACKAGE_TEST_ACHIEVEMENTS):
		DirAccess.remove_absolute(PACKAGE_TEST_ACHIEVEMENTS)
	if _failures.is_empty(): print("Package integration: PASS (%d checks)" % _checks)
	else:
		for failure in _failures: print("FAIL: " + failure)
		print("Package integration: %d failures/%d checks" % [_failures.size(), _checks])
	quit(0 if _failures.is_empty() else 1)

func _solve_with_main_handler() -> Dictionary:
	while PackageState.has_active_shift("mc_main"):
		if not PackageState.current_view("mc_main").resolved:
			var entry:= PackageState.current_package("mc_main")
			var result:= PackageState.resolve_case("mc_main", str(entry.expected.room), str(entry.expected.verdict))
			if not result.is_empty(): main._on_package_case_resolved(result)
		if not PackageState.advance_case("mc_main") and not PackageState.has_active_shift("mc_main"): break
		if not PackageState.has_active_shift("mc_main"): break
		if PackageState.current_view("mc_main").resolved and PackageState.current_view("mc_main").index == 5: break
	var summary:= PackageState.complete_shift("mc_main")
	main._on_package_shift_finished(summary)
	return summary

func _complete_third_report(repository: StoryRepository) -> void:
	_check(PackageState.start_shift("mc_main", "busy_evening"), "completed tutorial unlocks the second shift")
	for _index in range(4):
		var entry:= PackageState.current_package("mc_main")
		var result:= PackageState.resolve_case("mc_main", str(entry.expected.room), str(entry.expected.verdict))
		_check(result.get("perfect", false), "earlier second-shift parcel resolves correctly")
		_check(PackageState.advance_case("mc_main"), "advance toward the risky parcel")
	var risky:= PackageState.current_package("mc_main")
	var result:= PackageState.resolve_case("mc_main", "", PackageState.REPORT)
	_check(result.get("security_ok", false) and result.get("route_ignored", false), "the third report is valid without choosing a room")
	main._on_package_case_resolved(result)
	AchievementsScript.evaluate(StoryEngineScript.new(repository))

func _package_hold_helper() -> bool:
	if _scenario_view == null:
		_scenario_view = ScenarioPackageView.new()
		main.app_views["package_inspector"] = _scenario_view
	_scenario_view.underway = PackageState.has_active_shift("mc_main")
	_scenario_view.visible = _scenario_view.underway
	return main._package_shift_holds_story()

func _main_cleanup() -> void:
	if _scenario_view != null:
		_scenario_view.free()
		_scenario_view = null
	main.app_views.clear()

func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition: _failures.append(description)
