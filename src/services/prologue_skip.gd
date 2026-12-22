class_name PrologueSkip






















const SecondLineProfileScript = preload("res://src/domain/second_line_profile.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const CryptoStateScript = preload("res://src/domain/crypto_state.gd")

const MAX_PASSES: = 20000
const MAX_ROUTE_DEPTH: = 8






const PREFERRED_KEYS: = {
	"ch1_choice_trap": "trap", 
	"ch1_mira_skin_choice": "non", 
}


const DEFAULT_SECOND_NAME: = "Sacha"
const DEFAULT_BIRTH_DATE: = "14/02/2003"
const SECOND_LINE_SITE: = "doubleline"




static func done_flag(engine: StoryEngine) -> String:
	if engine == null or engine.repository == null: return ""
	return engine.repository.free_after_flag()



static func is_done(engine: StoryEngine) -> bool:
	if engine == null or engine.repository == null: return false
	for flag in engine.repository.free_after_flags():
		if bool(engine.flags.get(str(flag), false)): return true
	return false

static func is_available(engine: StoryEngine) -> bool:
	return engine != null and not done_flag(engine).is_empty() and not is_done(engine)


const ROUTE_CHOICE: = "ch1_choice_trap"

static func route_choice_available(engine: StoryEngine) -> bool:
	return engine != null and not done_flag(engine).is_empty()

static func skip_to_route_choice(engine: StoryEngine, device_id: String) -> Dictionary:
	if not route_choice_available(engine):
		return {"ok": false, "passes": 0}
	var before: = engine.snapshot()
	var wallet: = WalletStateScript.get_save_data()
	var crypto: = CryptoStateScript.get_save_data()
	var previous_choices: = engine.choices.duplicate(true)
	var restarted: = engine.choices.has(ROUTE_CHOICE) or is_done(engine)
	if restarted: engine.reset()
	var passes: = _play(engine, device_id, {}, [], true, previous_choices)
	var ok: = str(engine.get_pending_choice("mc_marc").get("id", "")) == ROUTE_CHOICE
	if not ok: engine.restore(before)

	WalletStateScript.load_save_data(wallet)
	CryptoStateScript.load_save_data(crypto)
	return {"ok": ok, "passes": passes, "restarted": restarted}




static func skip(engine: StoryEngine, device_id: String, second_line: Dictionary = {}, route_flags: Array = [], replay_choices: Dictionary = {}) -> Dictionary:
	if not is_available(engine):
		return {"ok": false, "passes": 0, "restarted": false}
	var passes: = _play(engine, device_id, second_line, route_flags, false, replay_choices)
	if is_done(engine):
		return {"ok": true, "passes": passes, "restarted": false}




	engine.reset()
	passes += _play(engine, device_id, second_line, route_flags, false, replay_choices)
	return {"ok": is_done(engine), "passes": passes, "restarted": true}







static func _play(engine: StoryEngine, device_id: String, second_line: Dictionary, route_flags: Array = [], stop_at_route_choice: bool = false, replay_choices: Dictionary = {}) -> int:
	var line_due: = _second_line_link_seen(engine)
	var passes: = 0
	while passes < MAX_PASSES:
		passes += 1
		if line_due:
			_open_second_line(engine, device_id, second_line)
			line_due = false
		var moved: = false
		for raw in engine.unlocked_threads.duplicate():
			if stop_at_route_choice and str(engine.get_pending_choice("mc_marc").get("id", "")) == ROUTE_CHOICE:
				return passes
			var thread: = str(raw)
			var link: Dictionary = engine.get_pending_link(thread)
			if not link.is_empty() and _is_second_line_link(link):
				line_due = true
			if play_one_gesture(engine, thread, device_id, route_flags, replay_choices):
				moved = true
		if not moved and not line_due:
			break
	return passes










static func play_one_gesture(engine: StoryEngine, thread: String, device_id: String, route_flags: Array = [], replay_choices: Dictionary = {}) -> bool:
	if not engine.get_pending_monologue(thread).is_empty():
		engine.acknowledge_monologue(thread)
		return true
	if not engine.get_pending_scene(thread).is_empty():
		engine.acknowledge_scene(thread)
		return true
	if not engine.get_pending_link(thread).is_empty():
		engine.acknowledge_link(thread)
		return true




	var wait: Dictionary = engine.get_pending_wait(thread)
	if not wait.is_empty():
		engine.raise_flag(str(wait.get("flag", "")))
		return true
	var payment: Dictionary = engine.get_pending_payment(thread)
	if not payment.is_empty():
		_settle(engine, thread, payment, device_id)
		return true
	var choice: Dictionary = engine.get_pending_choice(thread)
	if not choice.is_empty():
		engine.choose(thread, _pick(choice, engine, route_flags, false, replay_choices))
		return true
	if engine.can_advance(thread):
		engine.advance(thread)
		return true
	return false

static func _pick(choice: Dictionary, engine: StoryEngine = null, route_flags: Array = [], stop_at_route_choice: bool = false, replay_choices: Dictionary = {}) -> int:
	var options: Array = choice.get("options", [])



	if engine != null and engine.repository != null and not route_flags.is_empty():
		var best_index: = -1
		var best_distance: = MAX_ROUTE_DEPTH + 1
		for index in options.size():
			var next: = str((options[index] as Dictionary).get("next", ""))
			var distance: = _route_flag_distance(engine.repository, next, route_flags)
			if distance < best_distance:
				best_distance = distance
				best_index = index
		if best_index >= 0:
			return best_index
	var wanted: = str(replay_choices.get(str(choice.get("id", "")), PREFERRED_KEYS.get(str(choice.get("id", "")), "")))
	if not wanted.is_empty():
		for index in options.size():
			if str((options[index] as Dictionary).get("key", index)) == wanted:
				return index
	return 0

static func _route_flag_distance(repository: StoryRepository, first: String, route_flags: Array) -> int:
	var pending: Array = [{"block": first, "depth": 0}]
	var visited: = {}
	while not pending.is_empty():
		var node: Dictionary = pending.pop_front()
		var block: = str(node["block"])
		var depth: = int(node["depth"])
		if block.is_empty() or visited.has(block) or depth > MAX_ROUTE_DEPTH:
			continue
		visited[block] = true
		for raw in repository.get_block(block):
			var step: Dictionary = raw
			var kind: = str(step.get("kind", ""))
			if kind == "effect" and str(step.get("effect", "")) == "set_flag":
				var args: Dictionary = step.get("args", {})
				if bool(args.get("value", true)) and route_flags.has(str(args.get("flag", ""))):
					return depth
			var targets: Array = []
			if step.has("next"):
				targets.append(step["next"])
			if kind == "route":
				targets.append(step.get("block", ""))
			elif kind == "choice":
				for option in step.get("options", []):
					targets.append((option as Dictionary).get("next", ""))
			elif kind == "branch":
				for branch in step.get("branches", []):
					targets.append((branch as Dictionary).get("next", ""))
				targets.append(step.get("fallback", ""))
			for target in targets:
				pending.append({"block": str(target), "depth": depth + 1})
	return MAX_ROUTE_DEPTH + 1




static func _settle(engine: StoryEngine, thread: String, payment: Dictionary, device_id: String) -> void :
	var amount: = float(payment.get("amount", 0.0))
	if amount > 0.0 and WalletStateScript.can_afford(device_id, amount):
		WalletStateScript.debit(device_id, amount, 
			str(payment.get("label", "Transfert")), 
			engine.get_profile_name(str(payment.get("sender", ""))), 
			engine.clock, "transfer")
		engine.settle_payment(thread, true)
		return
	engine.settle_payment(thread, false)








static func _is_second_line_link(link: Dictionary) -> bool:
	return str(link.get("url", "")).to_lower().contains(SECOND_LINE_SITE)


static func prepare_second_line(engine: StoryEngine, device_id: String) -> void :
	if not engine.unlocked_threads.has(SecondLineProfileScript.MARC_THREAD) and _second_line_link_seen(engine):
		_open_second_line(engine, device_id, {})

static func _second_line_link_seen(engine: StoryEngine) -> bool:
	for key in engine.histories:
		for item in engine.histories[key]:
			var step: Dictionary = item
			if str(step.get("kind", "")) == "link" and _is_second_line_link(step):
				return true
	return false

static func _open_second_line(engine: StoryEngine, device_id: String, second_line: Dictionary) -> void :
	if not SecondLineProfileScript.is_configured(device_id):
		SecondLineProfileScript.install(device_id)
		var name: = str(second_line.get("display_name", "")).strip_edges()
		SecondLineProfileScript.configure(device_id, {
			"display_name": name if not name.is_empty() else DEFAULT_SECOND_NAME, 
			"birth_date": str(second_line.get("birth_date", DEFAULT_BIRTH_DATE)), 
		})



	if not engine.unlocked_threads.has(SecondLineProfileScript.MARC_THREAD):
		SecondLineProfileScript.open_marc_line(engine)
