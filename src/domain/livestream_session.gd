extends RefCounted

const DURATION:= 360.0
const VIEWER_TICK:= 3.0
const BUZZ_AT:= 30.0
const ROUND_INTERVAL:= Vector2i(20, 25)
const RESPONSE_WINDOW:= 10.0
const MAX_ROUNDS:= 8
const VIEWER_DONATION_INTERVAL:= Vector2i(30, 45)
const DONATION_COOLDOWN:= 120.0
const DONATIONS:= {10: 2, 50: 6, 100: 10, 500: 25}
const SCORES:= [-8, 4, 8]
const LANGUAGES:= ["fr", "en", "es", "pt_br", "id"]
const MAX_HISTORY:= 160

var definition: Dictionary
var state: Dictionary
var _rng:= RandomNumberGenerator.new()
var _payment_in_progress:= false

static func validate(data: Dictionary) -> String:
	if str(data.get("id", "")).is_empty(): return "missing_id"
	var rounds: Variant = data.get("rounds", [])
	if not rounds is Array or rounds.size() != MAX_ROUNDS: return "eight_rounds_required"
	for round_data in rounds:
		if not round_data is Dictionary: return "invalid_round"
		if not round_data.get("prompt", {}) is Dictionary: return "invalid_prompt"
		var prompt: Dictionary = round_data.get("prompt", {})
		for language in LANGUAGES:
			if str(prompt.get(language, "")).strip_edges().is_empty(): return "missing_translation"
		var options: Variant = round_data.get("options", [])
		if not options is Array or options.size() != 3: return "three_options_required"
		var scores:= []
		for option in options:
			if not option is Dictionary: return "invalid_option"
			if not option.get("text", {}) is Dictionary: return "invalid_text"
			var score: Variant = option.get("score", null)

			if not (score is int or score is float) or float(score) != float(int(score)) or not SCORES.has(int(score)): return "invalid_score"
			if scores.has(int(score)): return "duplicate_score"
			scores.append(int(score))
			for language in LANGUAGES:
				if str(option.get("text", {}).get(language, "")).strip_edges().is_empty(): return "missing_translation"
	var chatter: Variant = data.get("chatter", [])
	if not chatter is Array: return "invalid_chatter"
	for comment in chatter:
		if not comment is Dictionary: return "invalid_comment"
		if not comment.get("text", {}) is Dictionary: return "invalid_comment"
		var comment_text: Dictionary = comment.get("text", {})
		for language in LANGUAGES:
			if str(comment_text.get(language, "")).strip_edges().is_empty(): return "missing_translation"
	return ""

func _init(data: Dictionary, random_seed: int = 1) -> void:
	definition = data.duplicate(true)
	_rng.seed = random_seed
	state = {
		"version": 1, "elapsed": 0.0, "confidence": 0, "viewers": 12,
		"next_viewers": VIEWER_TICK, "next_round": _interval(ROUND_INTERVAL),
		"next_viewer_donation": _interval(VIEWER_DONATION_INTERVAL),
		"next_donation": 0.0, "rounds_opened": 0, "active_round": {},
		"thresholds": [], "history": [], "sequence": 0, "ended": false,
		"donations_total": 0, "viewer_donations_total": 0, "chatter_bag": [],
	}

func snapshot() -> Dictionary:
	var result:= state.duplicate(true)

	result["rng"] = str(_rng.state)
	result["definition_hash"] = JSON.stringify(definition).sha256_text()
	return result

func restore(saved: Dictionary) -> bool:
	if saved.get("version") != 1 or saved.get("definition_hash") != JSON.stringify(definition).sha256_text(): return false
	for key in state:
		if not saved.has(key): return false
	for key in ["elapsed", "confidence", "viewers", "next_viewers", "next_round", "next_viewer_donation", "next_donation", "rounds_opened", "sequence", "donations_total", "viewer_donations_total"]:
		if not (saved[key] is int or saved[key] is float) or not is_finite(float(saved[key])) or float(saved[key]) < 0: return false
	if float(saved.elapsed) > DURATION or float(saved.confidence) > 100 or int(saved.rounds_opened) > MAX_ROUNDS: return false
	if not saved.ended is bool or bool(saved.ended) != (float(saved.elapsed) == DURATION): return false
	if not saved.history is Array or saved.history.size() > MAX_HISTORY: return false
	for event in saved.history:
		if not event is Dictionary or not event.has_all(["kind", "sequence", "at"]): return false
		if str(event.kind) == "chat" and (int(event.get("index", -1)) < 0 or int(event.index) >= definition.get("chatter", []).size()): return false
		if str(event.kind) == "choice" and (int(event.get("round", -1)) < 0 or int(event.round) >= MAX_ROUNDS or int(event.get("option", -1)) < 0 or int(event.option) > 2 or not event.has("author")): return false
		if str(event.kind) in ["donation", "viewer_donation"] and not event.has("amount"): return false
	if not saved.chatter_bag is Array or not saved.thresholds is Array or not saved.active_round is Dictionary: return false
	for index in saved.chatter_bag:
		if not (index is int or index is float) or int(index) < 0 or int(index) >= definition.get("chatter", []).size(): return false
	for threshold in saved.thresholds:
		if not [60, 100].has(threshold): return false
	if not bool(saved.ended):
		for key in ["next_viewers", "next_round", "next_viewer_donation"]:
			if float(saved[key]) <= float(saved.elapsed) or float(saved[key]) > DURATION + 45: return false
	if not saved.active_round.is_empty():
		var active: Dictionary = saved.active_round
		if not active.has_all(["index", "order", "deadline"]) or not active.order is Array: return false
		if int(active.index) < 0 or int(active.index) >= int(saved.rounds_opened): return false
		if not active.order.has(0) or not active.order.has(1) or not active.order.has(2) or active.order.size() != 3: return false
		if not is_finite(float(active.deadline)) or float(active.deadline) <= float(saved.elapsed) or float(active.deadline) > DURATION: return false
	if not str(saved.get("rng", "")).is_valid_int(): return false
	state = saved.duplicate(true)
	_rng.state = int(saved.rng)
	return true

func advance(seconds: float) -> void:
	if bool(state.ended) or not is_finite(seconds) or seconds <= 0.0: return
	var target:= minf(DURATION, float(state.elapsed) + seconds)

	while float(state.elapsed) < target:
		var at:= minf(target, minf(float(state.next_viewers), float(state.next_viewer_donation)))
		at = minf(at, float(state.next_round))
		if not state.active_round.is_empty(): at = minf(at, float(state.active_round.deadline))
		state.elapsed = at
		if at >= DURATION:
			state.ended = true
			state.active_round = {}
			_emit("ended", {"confidence": state.confidence})
			break
		if not state.active_round.is_empty() and at >= float(state.active_round.deadline):
			_emit("choice_timeout", {"round": state.active_round.index})
			state.active_round = {}
		if at >= float(state.next_viewers):
			var change:= _rng.randi_range(1, 10) * (-1 if _rng.randi_range(0, 1) == 0 else 1)
			state.viewers = clampi(int(state.viewers) + change, 100, 200) if at >= BUZZ_AT else clampi(int(state.viewers) + change, 5, 35)
			if is_equal_approx(at, BUZZ_AT): state.viewers = _rng.randi_range(100, 200)
			state.next_viewers = at + VIEWER_TICK
			_chatter()
		if at >= float(state.next_viewer_donation):
			var amount:= _rng.randi_range(1, 5)
			state.viewer_donations_total += amount
			_emit("viewer_donation", {"amount": amount})
			_add_confidence(1)
			state.next_viewer_donation = at + _interval(VIEWER_DONATION_INTERVAL)
		if at >= float(state.next_round): _open_round()

func donation_reason(amount: int) -> String:
	if bool(state.ended): return "ended"
	if _payment_in_progress: return "payment_in_progress"
	if not DONATIONS.has(amount): return "invalid_amount"
	if float(state.elapsed) < float(state.next_donation): return "cooldown"
	return ""

func donate(amount: int, pay: Callable) -> Dictionary:
	var reason:= donation_reason(amount)
	if not reason.is_empty(): return {"ok": false, "reason": reason}
	if not pay.is_valid(): return {"ok": false, "reason": "payment_unavailable"}
	_payment_in_progress = true
	var payment: Dictionary = pay.call(amount)
	_payment_in_progress = false
	if not bool(payment.get("ok", false)): return payment
	state.next_donation = float(state.elapsed) + DONATION_COOLDOWN
	state.donations_total += amount
	_emit("donation", {"amount": amount})
	_add_confidence(int(DONATIONS[amount]))
	return {"ok": true, "reason": ""}

func choose(round_index: int, option_index: int, player_name: String) -> bool:
	if bool(state.ended) or state.active_round.is_empty(): return false
	var active: Dictionary = state.active_round
	if round_index != int(active.index) or float(state.elapsed) >= float(active.deadline): return false
	if not active.order.has(option_index): return false
	var option: Dictionary = definition.rounds[round_index].options[option_index]

	state.active_round = {}
	_emit("choice", {"round": round_index, "option": option_index, "author": player_name})
	_add_confidence(int(option.score))
	return true

func apply_bonus(kind: String, payload: Dictionary, points: int) -> bool:
	if bool(state.ended): return false
	_emit(kind, payload)
	_add_confidence(points)
	return true

func events_after(sequence: int) -> Array:
	return state.history.filter( func(event: Dictionary) -> bool: return int(event.sequence) > sequence).duplicate(true)

func _open_round() -> void:
	var index:= int(state.rounds_opened)
	var order:= [0, 1, 2]
	_shuffle(order)
	state.active_round = {"index": index, "order": order, "deadline": float(state.elapsed) + RESPONSE_WINDOW}
	state.rounds_opened = index + 1
	state.next_round = float(state.elapsed) + _interval(ROUND_INTERVAL) if index + 1 < MAX_ROUNDS else DURATION
	_emit("choice_open", {"round": index})

func _chatter() -> void:
	var chatter: Array = definition.get("chatter", [])
	if chatter.is_empty(): return
	if state.chatter_bag.is_empty():
		state.chatter_bag = range(chatter.size())
		_shuffle(state.chatter_bag)
	_emit("chat", {"index": state.chatter_bag.pop_back()})

func _add_confidence(points: int) -> void:
	state.confidence = clampi(int(state.confidence) + points, 0, 100)
	for threshold in [60, 100]:
		if int(state.confidence) >= threshold and not state.thresholds.has(threshold):
			state.thresholds.append(threshold)
			_emit("threshold", {"value": threshold})

func _emit(kind: String, payload: Dictionary = {}) -> void:
	state.sequence += 1
	var event:= payload.duplicate(true)
	event.merge({"kind": kind, "sequence": state.sequence, "at": state.elapsed}, true)
	state.history.append(event)
	if state.history.size() > MAX_HISTORY: state.history.pop_front()

func _interval(bounds: Vector2i) -> float:
	return float(_rng.randi_range(bounds.x, bounds.y))

func _shuffle(values: Array) -> void:
	for index in range(values.size() - 1, 0, -1):
		var other:= _rng.randi_range(0, index)
		var old: Variant = values[index]
		values[index] = values[other]
		values[other] = old
