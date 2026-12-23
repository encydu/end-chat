extends SceneTree

const PackageState = preload("res://src/domain/package_shift_state.gd")

var _checks:= 0
var _failures: Array[String] = []
const DEVICE:= "package_test"
const OTHER:= "another_device"

func _init() -> void:
	_run()
	PackageState.reset()
	if _failures.is_empty():
		print("Package shifts: PASS (%d checks)" % _checks)
	else:
		for failure in _failures: print("FAIL: " + failure)
		print("Package shifts: %d failure(s), %d checks" % [_failures.size(), _checks])
	quit(0 if _failures.is_empty() else 1)

func _run() -> void:
	_test_catalogue_and_answer_privacy()
	_test_scoring()
	_test_first_shift_and_bonus()
	_test_wrong_replay_and_resume()
	_test_bad_payloads()
	_test_all_three_shifts()

func _test_catalogue_and_answer_privacy() -> void:
	_check(PackageState.shifts().size() == 3, "there are three shifts")
	_check(PackageState.residents().size() == 5, "there are five residents")
	var total:= 0
	for shift in PackageState.shifts(): total += shift.get("packages", []).size()
	_check(total == 18, "the catalogue contains eighteen packages")
	PackageState.reset()
	_check(PackageState.start_shift(DEVICE, "orientation_lobby"), "first shift starts")
	_check(not PackageState.is_shift_unlocked(DEVICE, "busy_evening"), "second shift is initially locked")
	_check(not PackageState.start_shift(OTHER, "busy_evening"), "a locked shift cannot start")
	_check(not PackageState.is_shift_unlocked(OTHER, "busy_evening"), "opening a new device does not share progress")
	_check(not PackageState.start_shift(DEVICE, "not_a_shift"), "unknown shift is refused")
	var view:= PackageState.current_view(DEVICE)
	_check(not view.is_empty(), "active shift is visible")
	var card: Dictionary = view.package
	for forbidden in ["expected", "anomalies", "inspection", "comment"]:
		_check(not card.has(forbidden), "public card hides " + forbidden)
	_check(view.result.is_empty(), "answer is absent before submission")
	_check(not PackageState.complete_shift(DEVICE).is_empty() == false, "unfinished shift cannot complete")
	_check(PackageState.has_active_shift(DEVICE), "unfinished shift remains active")

func _test_scoring() -> void:
	for raw_shift in PackageState.shifts():
		for entry in raw_shift.get("packages", []):
			var id:= str(entry.get("id", ""))
			var expected: Dictionary = entry.get("expected", {})
			var correct:= PackageState.score_case(entry, str(expected.room), str(expected.verdict), ["scan"])
			_check(correct.perfect and correct.route_ok and correct.security_ok, "correct verdict solves " + id)
			_check(correct.used_tools == ["scan"], "tool history follows result of " + id)
			if str(expected.verdict) == PackageState.REPORT:
				var skipped:= PackageState.score_case(entry, "", PackageState.REPORT)
				_check(skipped.perfect and skipped.route_ignored, "report does not need a room: " + id)
				_check(skipped.security_ok and not skipped.has("expected_room"), "report is graded by security, not destination: " + id)
				var mistake:= PackageState.score_case(entry, str(expected.room), PackageState.SAFE)
				_check(not mistake.perfect and not mistake.security_ok, "sending a suspicious package is unsafe: " + id)
			else:
				var wrong_room:= "411" if str(expected.room) == "412" else "412"
				var wrong:= PackageState.score_case(entry, wrong_room, PackageState.SAFE)
				_check(not wrong.perfect and not wrong.route_ok and wrong.security_ok, "wrong room is scored separately: " + id)
				var withholding:= PackageState.score_case(entry, "", PackageState.REPORT)
				_check(not withholding.perfect and not withholding.route_ok and not withholding.security_ok, "missing destination is not excused: " + id)
	_check(PackageState.grade(100) == "S", "100 is grade S")
	_check(PackageState.grade(85) == "A", "85 is grade A")
	_check(PackageState.grade(70) == "B", "70 is grade B")
	_check(PackageState.grade(50) == "C", "50 is grade C")
	_check(PackageState.grade(49) == "D", "49 is grade D")

func _test_first_shift_and_bonus() -> void:
	PackageState.reset()
	_check(PackageState.start_shift(DEVICE, "orientation_lobby"), "starting the full-shift test")
	for tool_id in PackageState.TOOLS:
		_check(PackageState.use_tool(DEVICE, tool_id), "tool opens: " + tool_id)
	_check(PackageState.use_tool(DEVICE, "scan"), "reopening a tool is harmless")
	_check(PackageState.use_tool(DEVICE, "not_a_tool") == false, "unknown tool is refused")
	_check(PackageState.current_view(DEVICE).used_tools.size() == 3, "tool history is de-duplicated")
	_check(PackageState.resolve_case(DEVICE, "", PackageState.SAFE).is_empty(), "safe result without destination is refused")
	_check(PackageState.resolve_case(DEVICE, "412", "invented").is_empty(), "invalid verdict is refused")
	var first:= PackageState.resolve_case(DEVICE, "412", PackageState.SAFE)
	_check(first.perfect, "correct first result")
	_check(PackageState.resolve_case(DEVICE, "412", PackageState.SAFE).is_empty(), "double resolution is ignored")
	_check(not PackageState.select_room(DEVICE, "413"), "selection cannot change after commit")
	_check(not PackageState.use_tool(DEVICE, "weight"), "tools cannot change a resolved result")
	var resolved_view:= PackageState.current_view(DEVICE)
	_check(resolved_view.resolved and str(resolved_view.result.get("expected_room", "")) == "412", "result unlocks after commit")
	_check(PackageState.advance_case(DEVICE), "next package advances")
	_check(not PackageState.advance_case(DEVICE), "next package cannot be skipped before solving")
	_check(PackageState.current_view(DEVICE).used_tools.is_empty(), "tools reset for the next package")
	_check(not PackageState.start_shift(DEVICE, "busy_evening"), "another shift cannot replace an unfinished shift")
	_solve_remaining(DEVICE)
	var summary:= PackageState.complete_shift(DEVICE)
	_check(not summary.is_empty(), "last package completes the shift")
	_check(summary.perfect_count == 6 and summary.accuracy == 100 and summary.grade == "S", "all six perfect results receive S")
	_check(summary.route_correct == 6 and summary.security_correct == 6, "route and safety scores are both retained")
	_check(is_equal_approx(summary.bonus, 10.0), "first-shift perfect bonus is 10")
	_check(not PackageState.has_active_shift(DEVICE), "finishing releases the active shift")
	_check(PackageState.is_shift_unlocked(DEVICE, "busy_evening"), "second shift unlocks after completion")
	_check(not PackageState.is_shift_unlocked(OTHER, "busy_evening"), "progress remains per device")
	var forged:= summary.duplicate(true)
	forged.completion_token = "not_real"
	_check(is_zero_approx(PackageState.claim_bonus(DEVICE, forged)), "forged result cannot claim a bonus")
	forged = summary.duplicate(true)
	forged.bonus = 99999.0
	_check(is_equal_approx(PackageState.claim_bonus(DEVICE, forged), 10.0), "catalogue decides the reward, not UI input")
	_check(is_zero_approx(PackageState.claim_bonus(DEVICE, summary)), "double-claim is refused")
	_check(is_zero_approx(PackageState.claim_bonus(OTHER, summary)), "another device cannot steal a reward")
	_check(PackageState.complete_shift(DEVICE).is_empty(), "shift completion cannot trigger twice")

func _test_wrong_replay_and_resume() -> void:
	_check(PackageState.start_shift(DEVICE, "orientation_lobby"), "perfect shift can be replayed")
	var first_wrong:= PackageState.resolve_case(DEVICE, "411", PackageState.SAFE)
	_check(not first_wrong.perfect and not first_wrong.route_ok and first_wrong.security_ok, "replay can make a mistake")
	_check(PackageState.current_view(DEVICE).streak == 0, "a wrong result resets the streak")
	var saved:= PackageState.get_save_data()
	PackageState.reset()
	PackageState.load_save_data(saved)
	var restored:= PackageState.current_view(DEVICE)
	_check(restored.resolved and restored.index == 0 and restored.package.id == "tutorial_lucia_tea", "restore keeps the current resolved package")
	_check(PackageState.resolve_case(DEVICE, "412", PackageState.SAFE).is_empty(), "restored result is still locked")
	_check(PackageState.advance_case(DEVICE), "restored result can advance")
	_check(PackageState.select_room(DEVICE, "413"), "a valid destination is selected")
	_check(not PackageState.select_room(DEVICE, "999"), "unknown destination is refused")
	_check(PackageState.use_tool(DEVICE, "scan"), "scan can be used on the second package")
	saved = PackageState.get_save_data()
	PackageState.load_save_data(saved)
	_check(PackageState.current_view(DEVICE).selected_room == "413", "snapshot restores room selection")
	_check(PackageState.current_view(DEVICE).used_tools == ["scan"], "snapshot restores revealed tools")
	_solve_remaining(DEVICE)
	var lower:= PackageState.complete_shift(DEVICE)
	_check(lower.perfect_count == 5 and lower.accuracy == 83 and lower.grade == "B", "one wrong answer produces 83 percent and grade B")
	_check(PackageState.best_for(DEVICE, "orientation_lobby").accuracy == 100, "worse replay cannot overwrite best score")
	_check(PackageState.completed_for(DEVICE, "orientation_lobby"), "best completion stays recorded")
	_check(is_zero_approx(PackageState.claim_bonus(DEVICE, lower)), "replay does not duplicate the bonus")
	_check(PackageState.start_shift(DEVICE, "orientation_lobby", true), "explicit restart is supported")
	_check(PackageState.current_view(DEVICE).used_tools.is_empty(), "restart clears revealed tools")

func _test_bad_payloads() -> void:
	PackageState.load_save_data({DEVICE: []})
	_check(not PackageState.has_active_shift(DEVICE), "invalid old payload is ignored")
	PackageState.load_save_data({DEVICE: {
		"active": {"shift_id": "unknown"}, "completed": {"unknown": true},
		"best": {"orientation_lobby": {"accuracy": "oops", "perfect_count": []}},
		"bonuses": {"orientation_lobby": {"invalid": {}}, "unknown": 50},
	}})
	_check(PackageState.best_for(DEVICE, "orientation_lobby").accuracy == 0, "invalid best score falls back safely")
	_check(is_zero_approx(PackageState.claim_bonus(DEVICE, {})), "corrupt reward remains inert")
	PackageState.load_save_data({DEVICE: {"active": {
		"shift_id": "orientation_lobby", "index": "2", "selected_room": "999",
		"used_tools": ["scan", "scan", "unknown"], "resolved": true,
		"results": [{"case_id": "wrong_case"}],
	}}})
	var restored:= PackageState.current_view(DEVICE)
	_check(restored.index == 2 and restored.selected_room == "", "restore clamps index and rejects invalid room")
	_check(restored.used_tools == ["scan"], "restore cleans up duplicate/unknown tools")
	_check(not restored.resolved and restored.result.is_empty(), "restore rejects a mismatched result")
	PackageState.load_save_data({DEVICE: {"active": []}})
	_check(not PackageState.has_active_shift(DEVICE), "empty legacy active state starts cleanly")
	_check(not PackageState.is_shift_unlocked(DEVICE, "missing_shift"), "missing shift is not considered unlocked")

func _test_all_three_shifts() -> void:
	PackageState.reset()
	var expected_bonuses:= [10.0, 12.0, 14.0]
	for shift in PackageState.shifts():
		var id:= str(shift.id)
		_check(PackageState.start_shift(DEVICE, id), "sequential access to " + id)
		_solve_remaining(DEVICE)
		var summary:= PackageState.complete_shift(DEVICE)
		_check(summary.package_count == 6 and summary.perfect_count == 6, "all cases of " + id + " can be solved")
		_check(is_equal_approx(PackageState.claim_bonus(DEVICE, summary), expected_bonuses[PackageState.shifts().find(shift)]), "correct one-time reward for " + id)
		_check(is_zero_approx(PackageState.claim_bonus(DEVICE, summary)), "no repeated reward for " + id)
	_check(PackageState.is_shift_unlocked(DEVICE, "unusual_manifest"), "all progression unlocked")

func _solve_remaining(device_id: String) -> void:
	while PackageState.has_active_shift(device_id):
		var view:= PackageState.current_view(device_id)
		_check(not view.resolved, "new package begins unresolved")
		var full:= PackageState.find_package(str(view.package.id))
		var expected: Dictionary = full.get("expected", {})
		var chosen_room:= str(expected.room)
		var result:= PackageState.resolve_case(device_id, chosen_room, str(expected.verdict))
		if result.is_empty():
			_check(false, "resolve refused at " + JSON.stringify(view))
			return
		_check(result.get("perfect", false), "full-shift solution succeeds at " + str(view.package.id))
		var index:= int(view.index)
		var count:= int(view.count)
		if index < count - 1:
			var advanced:= PackageState.advance_case(device_id)
			if not advanced:
				_check(false, "advance refused after " + JSON.stringify(PackageState.current_view(device_id)))
				return
		else:
			return

func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition: _failures.append(description)
