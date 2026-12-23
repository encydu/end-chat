extends SceneTree

const LobbyScript = preload("res://src/services/lobby_narrative.gd")
const RepositoryScript = preload("res://src/domain/story_repository.gd")
const EngineScript = preload("res://src/domain/story_engine.gd")
const PackageScript = preload("res://src/domain/package_shift_state.gd")
const OwnedScript = preload("res://src/infrastructure/owned_app_state_repository.gd")
const THREAD:= "mc_lobby_guard"
const LINK:= "package://shift/orientation_lobby"
const DEVICE:= "mc_main"

var _checks:= 0
var _failures: Array[String] = []
var _main: Control

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	await process_frame
	await process_frame
	var owned = OwnedScript.new()
	owned.restore({})
	PackageScript.reset()
	_main = load("res://src/main.gd").new()
	var engine = _new_engine()
	_check_contract(engine)
	_check(not engine.unlocked_threads.has(THREAD), "the guard is not unlocked prematurely")
	_check(not LobbyScript.reconcile_after_restore(engine), "a fresh day-one save stays on its original story")
	_check(LobbyScript.on_day_completed(engine, engine.repository.first_day_id()), "the first-day event offers the job")
	_check(not LobbyScript.on_day_completed(engine, engine.repository.first_day_id()), "the first-day offer is not repeated")
	_check(not LobbyScript.offer_once(engine), "the general offer entry is also idempotent")
	var primary_before: Dictionary = {
		"thread": engine.thread_state.get("mc_lucia", {}).duplicate(true),
		"choices": engine.get_pending_choice("mc_lucia").duplicate(true),
		"history": engine.get_history("mc_lucia").duplicate(true),
		"flags": engine.flags.duplicate(true),
	}
	_advance_to_choice(engine, THREAD)
	_check(not engine.get_pending_choice(THREAD).is_empty(), "the invitation presents a real choice")
	_check(engine.get_history(THREAD).size() == 1, "only the invitation arrives before the player answers")
	_check(str(engine.get_history(THREAD)[0].get("sender", "")) == "lobby_guard", "the NPC message has the satpam sender")
	_check(engine.get_profile_name("lobby_guard") != engine.get_profile_name("lucia"), "the guard is not rendered as Lucia")
	_check_thread_unchanged(engine, primary_before, "ordinary offer flow")

	engine.choose(THREAD, 0)
	_advance_to_link(engine, THREAD)
	_check(engine.get_pending_link(THREAD).get("url", "") == LINK, "Bantu produces a blocking Mulai Shift link")
	_check(bool(engine.flags.get(LobbyScript.FLAG_ACCEPTED, false)), "accept is stored in the flow flags")
	_check_thread_unchanged(engine, primary_before, "choices and linked work")
	_check(engine.get_history(THREAD).size() == 4, "the player's reply, instructions, and link are actual message history")
	_main.engine = engine
	_main.input_overlay = Control.new()
	_main._on_lobby_job_requested(LINK)
	_check(not PackageScript.has_active_shift(DEVICE), "an active overlay cannot start a shift")
	_check(engine.thread_waiting_for_link(LINK) == THREAD, "a refused action does not consume the pending link")
	_main.input_overlay.free()
	_main.input_overlay = null

	for bad_url in ["package://shift/", "package://shift/other/extra", "https://package/shift/orientation_lobby", "package://shift/not_a_shift", "package://shift/unusual_manifest"]:
		_check(int(LobbyScript.start_from_link(engine, bad_url)) == int(LobbyScript.Action.UNAVAILABLE), "reject unsafe/locked URL: " + bad_url)
	_check(not PackageScript.has_active_shift(DEVICE), "rejected URLs do not change package state")
	_check(int(LobbyScript.start_from_link(engine, LINK)) == int(LobbyScript.Action.START), "a valid first job starts from the existing link")
	_check(PackageScript.active_shift_id(DEVICE) == "orientation_lobby", "the shift belongs to the player's device")
	_check(bool(engine.flags.get(LobbyScript.FLAG_WORK_STARTED, false)), "real work start has its own persistent flag")
	_check(int(LobbyScript.start_from_link(engine, LINK)) == int(LobbyScript.Action.RESUME), "reopening preserves an active shift")
	_check(int(LobbyScript.start_from_link(engine, "package://shift/busy_evening")) == int(LobbyScript.Action.UNAVAILABLE), "a pending shift cannot swap to a sibling URL")
	_check(PackageScript.active_shift_id(DEVICE) == "orientation_lobby", "invalid sibling launch does not replace active progress")
	engine.acknowledge_link(engine.thread_waiting_for_link(LINK))
	_check(engine.get_pending_link(THREAD).is_empty(), "the production link acknowledgement empties the pending link")
	var saved: Dictionary = engine.snapshot()
	var restored = _new_engine()
	_check(restored.restore(saved), "the narrative snapshot restores successfully")
	_check(not LobbyScript.offer_once(restored), "restored save does not send the invitation again")
	_check(bool(restored.flags.get(LobbyScript.FLAG_WORK_STARTED, false)), "work-start status survives the snapshot")
	_check(restored.get_history(THREAD).size() == engine.get_history(THREAD).size(), "guard message history survives the snapshot")
	PackageScript.reset()
	_check_deferred_manual_flow()
	_check_legacy_restore()
	_check_first_day_history_fallback()
	_check_earlier_shift_progression()
	_check_payments_and_replay()
	owned.restore({})
	if _main != null: _main.free()
	if _failures.is_empty(): print("Lobby narrative: PASS (%d checks)" % _checks)
	else: print("Lobby narrative: %d failures/%d checks" % [_failures.size(), _checks])
	quit(0 if _failures.is_empty() else 1)

func _check_contract(engine: Variant) -> void:
	var repository: Variant = engine.repository
	var original: Dictionary = repository.flow.blocks.duplicate(true)
	var before_thread_count: int = repository.threads.size()
	var file_before:= FileAccess.get_file_as_string("res://content/stories/lucia_nier_ruth/flow.json")
	LobbyScript.install(repository)
	LobbyScript.install(repository)
	var preserved:= true
	for block_id in original:
		if repository.flow.blocks.get(block_id, []) != original[block_id]: preserved = false
	_check(preserved, "install preserves every pre-existing block in memory")
	_check(FileAccess.get_file_as_string("res://content/stories/lucia_nier_ruth/flow.json") == file_before, "install never rewrites the master flow on disk")
	_check(repository.threads.size() == before_thread_count, "a second install adds no duplicate thread")
	var count:= 0
	for thread in repository.threads:
		if str(thread.get("id", "")) == THREAD: count += 1
	_check(count == 1, "the guard thread is installed exactly once")
	var profile: Dictionary = repository.get_profile("lobby_guard")
	_check(bool(profile.get("adult", false)) and int(profile.get("age", 0)) >= 21, "the fictional guard is explicitly an adult")
	_check(repository.get_thread(THREAD).get("participants", []).has("mc_main"), "the thread has the normal player participant")
	for id in ["LOBBY_JOB_OFFER", "LOBBY_ACCEPT", "LOBBY_LATER", "LOBBY_PAID_PERFECT", "LOBBY_PAID_REVIEW"]:
		_check(not repository.get_block(id).is_empty(), "installed narrative block: " + id)

func _check_deferred_manual_flow() -> void:
	var engine = _new_engine()
	_check(LobbyScript.offer_once(engine), "defer scenario receives the invitation")
	_advance_to_choice(engine, THREAD)
	engine.choose(THREAD, 1)
	_advance_to_end(engine, THREAD)
	LobbyScript.observe_progress(engine)
	_check(bool(engine.flags.get(LobbyScript.FLAG_DEFERRED, false)), "Lain kali is persisted")
	_check(engine.get_pending_link(THREAD).is_empty(), "Lain kali never produces a job link")
	_check(int(LobbyScript.start_from_link(engine, LINK)) == int(LobbyScript.Action.START), "a later, manual start is accepted")
	LobbyScript.observe_progress(engine)
	_check(bool(engine.flags.get(LobbyScript.FLAG_ACCEPTED, false)) and not bool(engine.flags.get(LobbyScript.FLAG_DEFERRED, false)), "real manual acceptance supersedes deferral")
	_check(bool(engine.flags.get(LobbyScript.FLAG_WORK_STARTED, false)), "manual acceptance is recorded by actual work, not the original refusal")

func _check_legacy_restore() -> void:
	PackageScript.reset()
	var legacy = _new_engine()
	var record: Dictionary = legacy.snapshot()
	record.day = 4
	var migrated = _new_engine()
	_check(migrated.restore(record), "an older save restores successfully")
	_check(not migrated.flags.has(LobbyScript.FLAG_SEEN), "the legacy fixture genuinely has no new offer flag")
	_check(LobbyScript.reconcile_after_restore(migrated), "a legacy post-day-one save gets the fallback offer")
	_check(not LobbyScript.reconcile_after_restore(migrated), "legacy reconciliation does not duplicate the offer")
	PackageScript.reset()
	var legacy_active = _new_engine()
	_check(PackageScript.start_shift(DEVICE, "orientation_lobby"), "legacy partial work starts through production rules")
	var entry: Dictionary = PackageScript.current_package(DEVICE)
	var result: Dictionary = PackageScript.resolve_case(DEVICE, str(entry.expected.room), str(entry.expected.verdict))
	_check(not result.is_empty(), "the saved partial case resolves with the real package rules")
	PackageScript.advance_case(DEVICE)
	var continued = _new_engine()
	_check(continued.restore(legacy_active.snapshot()), "an older save restores with the new module installed")
	_check(LobbyScript.preferred_shift(continued) == "orientation_lobby", "a legacy active shift is resumed, not reset")
	_check(PackageScript.current_view(DEVICE).index == 1 and not PackageScript.current_view(DEVICE).resolved, "partial progress continues at the next undecided case after migration")
	_main.engine = continued
	var finished: Dictionary = _complete_shift(continued, false)
	_check(not finished.is_empty(), "resumed legacy work can be finished with real rules")
	_check(PackageScript.is_bonus_claimed(DEVICE, "orientation_lobby"), "the first valid payment of this resumed shift is recorded once")

func _check_payments_and_replay() -> void:
	PackageScript.reset()
	var early_engine = _new_engine()
	var early_summary: Dictionary = _complete_shift(early_engine, true)
	_check(early_summary.get("accuracy", 0) == 100, "the pre-introduction job is completed with real perfect inputs")
	_check(not bool(early_engine.flags.get("lobby_paid_orientation_lobby", false)), "work before the invitation never fabricates payment narration")
	PackageScript.reset()
	var engine = _new_engine()
	_main.engine = engine
	LobbyScript.offer_once(engine)
	var balance: float = WalletState.get_balance(DEVICE)
	var transactions: int = WalletState.get_transactions(DEVICE).size()
	var summary: Dictionary = _complete_shift(engine, false)
	_check(int(summary.get("accuracy", 0)) < 100, "the first paid fixture makes one legitimate mistake")
	_check(str(engine.thread_state.get(THREAD, {}).get("block", "")) == "LOBBY_PAID_REVIEW", "an imperfect payment uses the review variant")
	_check(is_equal_approx(WalletState.get_balance(DEVICE) - balance, 9.0), "the wallet receives exactly 4 base + 5 perfect-case euros")
	_check(WalletState.get_transactions(DEVICE).size() == transactions + 1, "the imperfect but valid payment creates one transaction")
	_check(bool(engine.flags.get("lobby_paid_orientation_lobby", false)), "the payment narration marker is persisted for this shift")
	_advance_to_end(engine, THREAD)
	var history_count: int = engine.get_history(THREAD).size()
	_main._on_package_shift_finished(summary)
	_advance_to_end(engine, THREAD)
	_check(is_equal_approx(WalletState.get_balance(DEVICE) - balance, 9.0), "repeated payment input cannot duplicate wallet money")
	_check(engine.get_history(THREAD).size() == history_count, "a repeated payment event cannot duplicate satpam messages")
	_check(not LobbyScript.on_shift_paid(engine, summary, 0.0), "a zero-claim replay never generates a payment message")
	var shifts: Array = PackageScript.shifts()
	for index in range(1, shifts.size()):
		var next_summary: Dictionary = _complete_shift(engine, true)
		_check(str(next_summary.get("shift_id", "")) == str(shifts[index].get("id", "")), "next real completed shift: " + str(shifts[index].get("id", "")))
		_check(str(engine.thread_state.get(THREAD, {}).get("block", "")) == "LOBBY_PAID_PERFECT", "a 100% result uses the perfect-payment variant")
		_check(int(PackageScript.best_for(DEVICE, str(shifts[index].get("id", ""))).get("accuracy", 0)) == 100, "best grade is preserved for the newly completed shift")
		_advance_to_end(engine, THREAD)
		_main._on_package_shift_finished(next_summary)
	_check(is_equal_approx(WalletState.get_balance(DEVICE) - balance, 35.0), "three valid shifts make exactly 9 + 12 + 14 euros")
	var claimed_state: Dictionary = PackageScript.get_save_data()
	PackageScript.load_save_data(claimed_state)
	for shift in shifts:
		_check(PackageScript.is_bonus_claimed(DEVICE, str(shift.id)), "claimed reward survives save/restore: " + str(shift.id))
	_check(int(LobbyScript.start_from_link(engine, LINK)) == int(LobbyScript.Action.REVIEW), "a completed valid link reviews rather than duplicating work")
	_check(not PackageScript.has_active_shift(DEVICE), "review mode does not create an active replay")
	var last_history: int = engine.get_history(THREAD).size()
	var after_restart = _new_engine()
	after_restart.restore(engine.snapshot())
	_check(not LobbyScript.offer_once(after_restart), "saved payment history does not reissue an invitation")
	_check(after_restart.get_history(THREAD).size() == last_history, "restart preserves exactly the payment messages")
	_check(not LobbyScript.on_shift_paid(after_restart, PackageScript.last_summary(DEVICE), 14.0), "a restored paid marker blocks repeated narration")

func _complete_shift(engine: Variant, perfect: bool) -> Dictionary:
	var shift_id:= PackageScript.active_shift_id(DEVICE)
	if shift_id.is_empty():
		for shift in PackageScript.shifts():
			var id:= str(shift.get("id", ""))
			if PackageScript.is_shift_unlocked(DEVICE, id) and not PackageScript.completed_for(DEVICE, id):
				_check(PackageScript.start_shift(DEVICE, id), "start available shift for payment: " + id)
				_main.engine = engine
				_main._on_package_shift_started(id)
				shift_id = id
				break
	var made_choice:= false
	for _step in range(16):
		if not PackageScript.has_active_shift(DEVICE): break
		var view: Dictionary = PackageScript.current_view(DEVICE)
		if bool(view.get("resolved", false)):
			if int(view.index) >= int(view.count) - 1: break
			_check(PackageScript.advance_case(DEVICE), "advance a previously resolved package")
			continue
		var full: Dictionary = PackageScript.find_package(str(view.package.id))
		var expected: Dictionary = full.get("expected", {})
		var room:= str(expected.get("room", ""))
		var verdict:= str(expected.get("verdict", ""))
		if not perfect and not made_choice and verdict == PackageScript.SAFE:
			room = "411" if room != "411" else "412"
		var result: Dictionary = PackageScript.resolve_case(DEVICE, room, verdict)
		_check(not result.is_empty(), "resolve payment package " + str(view.package.id))
		if result.is_empty(): return {}
		made_choice = true
		if int(view.index) < int(view.count) - 1:
			_check(PackageScript.advance_case(DEVICE), "advance after " + str(view.package.id))
		else:
			break
	var summary: Dictionary = PackageScript.complete_shift(DEVICE)
	_main.engine = engine
	_main._on_package_shift_finished(summary)
	return summary

func _check_first_day_history_fallback() -> void:
	var old_repository = RepositoryScript.new()
	_check(old_repository.load_story("lucia_nier_ruth"), "the pre-install story loads for legacy migration")
	var legacy = EngineScript.new(old_repository)
	legacy.route_thread("mc_lucia", "D1_EVENING_END")
	var has_day_end:= false
	for _step in range(20):
		if not legacy.get_pending_monologue("mc_lucia").is_empty():
			legacy.acknowledge_monologue("mc_lucia")
		legacy.advance("mc_lucia")
		for message in legacy.get_history("mc_lucia"):
			if str(message.get("kind", "")) == "day_end": has_day_end = true
		if has_day_end: break
	_check(has_day_end, "the legacy fixture reaches the real first-day ending")
	_check(legacy.day == 1, "the fixture stops before the next-day counter advances")
	var restored = _new_engine()
	_check(restored.restore(legacy.snapshot()), "the real first-day save restores into the installed narrative")
	_check(restored.day == 1, "the day counter is still one before opening the next day")
	_check(LobbyScript.reconcile_after_restore(restored), "the day_end history supplies the missing legacy invitation")
	_check(not LobbyScript.reconcile_after_restore(restored), "history-based migration still offers only once")

func _check_earlier_shift_progression() -> void:
	PackageScript.reset()
	var earlier = _new_engine()
	var old_summary: Dictionary = _complete_shift(earlier, true)
	_check(not earlier.flags.has(LobbyScript.FLAG_SEEN), "existing worker has no invitation")
	var second = _new_engine()
	_check(second.restore(earlier.snapshot()), "old completed shift restores")
	_check(LobbyScript.on_day_completed(second, second.repository.first_day_id()), "existing worker receives invitation")
	_check_available_offer(second, str(PackageScript.shifts()[1].id))
	var balance_before: float = WalletState.get_balance(DEVICE)
	_complete_shift(second, true)
	_check(is_equal_approx(WalletState.get_balance(DEVICE) - balance_before, 12.0), "only the next payment is added")
	_check(is_zero_approx(PackageScript.claim_bonus(DEVICE, old_summary)), "old bonus cannot repeat")
	var third = _new_engine()
	_check(LobbyScript.on_day_completed(third, third.repository.first_day_id()), "a worker with two completed shifts is invited")
	_check_available_offer(third, str(PackageScript.shifts()[2].id))

func _check_available_offer(engine: Variant, wanted_id: String) -> void:
	_check(LobbyScript.preferred_shift(engine) == wanted_id, "offer picks unfinished shift: " + wanted_id)
	_advance_to_choice(engine, THREAD)
	_check(not engine.get_pending_choice(THREAD).is_empty(), "continued work presents a choice")
	engine.choose(THREAD, 0)
	_advance_to_link(engine, THREAD)
	var url: String = LobbyScript.SHIFT_PREFIX + wanted_id
	_check(str(engine.get_pending_link(THREAD).get("url", "")) == url, "link targets unfinished shift: " + wanted_id)
	_check(int(LobbyScript.start_from_link(engine, url)) == int(LobbyScript.Action.START), "continued link starts the real next shift")

func _new_engine() -> Variant:
	var repository = RepositoryScript.new()
	_check(repository.load_story("lucia_nier_ruth"), "the production repository loads")
	LobbyScript.install(repository)
	return EngineScript.new(repository)

func _advance_to_choice(engine: Variant, thread: String) -> void:
	for _step in range(24):
		if not engine.get_pending_choice(thread).is_empty(): return
		engine.advance(thread)

func _advance_to_link(engine: Variant, thread: String) -> void:
	for _step in range(24):
		if not engine.get_pending_link(thread).is_empty(): return
		engine.advance(thread)

func _advance_to_end(engine: Variant, thread: String) -> void:
	for _step in range(24):
		if not engine.get_pending_choice(thread).is_empty() or not engine.get_pending_link(thread).is_empty(): return
		var previous: Dictionary = engine.thread_state.get(thread, {}).duplicate(true)
		engine.advance(thread)
		if engine.thread_state.get(thread, {}) == previous: return

func _check_thread_unchanged(engine: Variant, before: Dictionary, context: String) -> void:
	_check(engine.thread_state.get("mc_lucia", {}) == before.get("thread", before), "main-story cursor stays intact during " + context)
	_check(engine.get_pending_choice("mc_lucia") == before.get("choices", {}), "main-story choices stay intact during " + context)
	_check(engine.get_history("mc_lucia") == before.get("history", []), "main-story history stays intact during " + context)
	var untouched:= true
	for key in before.get("flags", {}):
		if engine.flags.get(key, null) != before.flags[key]: untouched = false
	_check(untouched, "original story flags survive " + context)

func _check(condition: bool, description: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(description)
		print("FAIL: ", description)
