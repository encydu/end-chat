class_name PackageShiftState
extends RefCounted

## Domain Paket Lobi. Tidak bergantung pada shell, scene, atau StoryEngine.
## Jawaban hanya dimasukkan ke view setelah resolve_case() berhasil.

const CATALOGUE_PATH:= "res://content/minigames/package_shifts.json"
const TOOLS:= ["scan", "weight", "wrap"]
const SAFE:= "safe"
const REPORT:= "report"
const SAVE_VERSION:= 1

const TextCatalogScript = preload("res://src/services/text_catalog.gd")

static var _catalogue: Dictionary = {}
static var _states: Dictionary = {}
static var _english: Dictionary = {}
static var _english_loaded:= false

static func text(key: String, fallback: String = "") -> String:
	if key.is_empty(): return fallback
	var translated: String = TextCatalogScript.ui_text(key, "")
	if not translated.is_empty(): return translated
	if not _english_loaded:
		_english_loaded = true
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://translations/en.json"))
		if parsed is Dictionary: _english = parsed.get("ui", {})
	var source = str(_english.get(key, fallback))
	return source if not source.is_empty() else key



# Only one clear of a given shift pays money; replay only improves the grade.
static func is_bonus_claimed(device_id: String, shift_id: String) -> bool:
	return (_state(device_id).get("bonuses", {}) as Dictionary).has(shift_id)

static func shifts() -> Array:
	return _catalogue_data().get("shifts", [])

static func residents() -> Array:
	return _catalogue_data().get("residents", [])

static func resident(room: String) -> Dictionary:
	for entry in residents():
		if str(entry.get("room", "")) == room: return (entry as Dictionary).duplicate(true)
	return {}

static func resident_name(room: String) -> String:
	var found:= resident(room)
	return text(str(found.get("name_key", "")), str(found.get("fallback", room))) if not found.is_empty() else room

static func shift(shift_id: String) -> Dictionary:
	for entry in shifts():
		if str(entry.get("id", "")) == shift_id:
			var result: Dictionary = (entry as Dictionary).duplicate(true)
			result.erase("packages")
			return result
	return {}

static func packages_for(shift_id: String) -> Array:
	for entry in shifts():
		if str(entry.get("id", "")) == shift_id: return entry.get("packages", [])
	return []

static func find_package(package_id: String) -> Dictionary:
	for shift_entry in shifts():
		for entry in shift_entry.get("packages", []):
			if str(entry.get("id", "")) == package_id: return (entry as Dictionary).duplicate(true)
	return {}

static func package_for(shift_id: String, index: int) -> Dictionary:
	var rows:= packages_for(shift_id)
	if index < 0 or index >= rows.size(): return {}
	return (rows[index] as Dictionary)

static func is_shift_unlocked(device_id: String, shift_id: String) -> bool:
	var definition:= shift(shift_id)
	if definition.is_empty(): return false
	var needed:= str(definition.get("unlock_after", ""))
	return needed.is_empty() or (_state(device_id).get("completed", {}) as Dictionary).has(needed)

static func start_shift(device_id: String, shift_id: String, restart: bool = false) -> bool:
	var state:= _state(device_id)
	var active: Dictionary = state.get("active", {})
	if not active.is_empty() and not restart: return str(active.get("shift_id", "")) == shift_id
	if not restart and not is_shift_unlocked(device_id, shift_id): return false
	if shift(shift_id).is_empty(): return false
	state.active = {"shift_id": shift_id, "index": 0, "selected_room": "", "used_tools": [], "results": [], "resolved": false, "streak": 0}
	_states[_key(device_id)] = state
	return true

static func has_active_shift(device_id: String) -> bool:
	return not (_state(device_id).get("active", {}) as Dictionary).is_empty()

static func active_shift_id(device_id: String) -> String:
	return str(_state(device_id).get("active", {}).get("shift_id", ""))

static func use_tool(device_id: String, tool_id: String) -> bool:
	var active:= _active(device_id)
	if active.is_empty() or bool(active.get("resolved", false)) or not TOOLS.has(tool_id): return false
	var entry:= current_package(device_id)
	var result: Dictionary = (entry.get("inspection", {}) as Dictionary).get(tool_id, {})
	if result.is_empty(): return false
	var used: Array = active.used_tools
	if not used.has(tool_id): used.append(tool_id)
	return true

static func select_room(device_id: String, room: String) -> bool:
	var active:= _active(device_id)
	if active.is_empty() or bool(active.get("resolved", false)): return false
	if not room.is_empty() and resident(room).is_empty(): return false
	active.selected_room = room
	return true

static func resolve_case(device_id: String, room: String, verdict: String) -> Dictionary:
	var active:= _active(device_id)
	if active.is_empty() or bool(active.get("resolved", false)): return {}
	if not [SAFE, REPORT].has(verdict): return {}
	if verdict == SAFE and resident(room).is_empty(): return {}
	var entry:= current_package(device_id)
	if entry.is_empty(): return {}
	var result:= score_case(entry, room, verdict, active.get("used_tools", []))
	active.selected_room = room
	active.results.append(result)
	active.resolved = true
	active.streak = int(active.get("streak", 0)) + 1 if bool(result.get("perfect", false)) else 0
	return result.duplicate(true)

static func score_case(entry: Dictionary, room: String, verdict: String, used_tools: Array = []) -> Dictionary:
	var expected: Dictionary = entry.get("expected", {})
	var expected_room:= str(expected.get("room", ""))
	var expected_verdict:= str(expected.get("verdict", SAFE))
	var security_ok:= verdict == expected_verdict
	# Lapor tidak dinilai dari kamar. Koreksi tujuan hanya berlaku ke paket aman.
	var route_ok:= room == expected_room if verdict == SAFE else expected_verdict == REPORT
	var result:= {
		"case_id": str(entry.get("id", "")), "room": room, "decision": verdict,
		"route_ok": route_ok, "security_ok": security_ok,
		"perfect": route_ok and security_ok, "route_ignored": verdict == REPORT and expected_verdict == REPORT,
		"reason_key": str(entry.get("reason_key", "")),
		"used_tools": used_tools.duplicate(),
	}
	if bool(result.route_ignored):
		result["selected_room"] = room
	if expected_verdict == REPORT:
		result["decision_label_key"] = "packages.action.report"
	else:
		result["expected_room"] = expected_room
	var comment: Dictionary = entry.get("comment", {})
	if not comment.is_empty():
		result["comment_resident_id"] = str(comment.get("resident_id", ""))
		result["comment_key"] = str(comment.get("correct_key" if result.perfect else "wrong_key", ""))
	return result

static func advance_case(device_id: String) -> bool:
	var active:= _active(device_id)
	if active.is_empty() or not bool(active.get("resolved", false)): return false
	if int(active.get("index", 0)) + 1 >= packages_for(str(active.get("shift_id", ""))).size(): return false
	active.index = int(active.get("index", 0)) + 1
	active.selected_room = ""
	active.used_tools = []
	active.resolved = false
	return true

static func complete_shift(device_id: String) -> Dictionary:
	var active:= _active(device_id)
	if active.is_empty() or not bool(active.get("resolved", false)): return {}
	var shift_id:= str(active.get("shift_id", ""))
	if int(active.get("index", 0)) + 1 != packages_for(shift_id).size(): return {}
	var results: Array = active.get("results", [])
	var route_ok:= 0
	var security_ok:= 0
	var perfect:= 0
	for outcome in results:
		if not (outcome is Dictionary): continue
		if bool(outcome.get("route_ok", false)): route_ok += 1
		if bool(outcome.get("security_ok", false)): security_ok += 1
		if bool(outcome.get("perfect", false)): perfect += 1
	var accuracy:= roundi(100.0 * perfect / maxi(1, results.size()))
	var definition:= shift(shift_id)
	var bonus_definition: Dictionary = definition.get("bonus", {})
	var bonus:= float(bonus_definition.get("base", 0.0)) + float(bonus_definition.get("per_perfect", 0.0)) * perfect
	var summary:= {
		"shift_id": shift_id, "package_count": results.size(), "route_correct": route_ok,
		"security_correct": security_ok, "perfect_count": perfect, "accuracy": accuracy, "grade": grade(accuracy),
		"bonus": snappedf(bonus, 0.01), "results": results.duplicate(true),
		"completion_token": _completion_token(device_id, shift_id, results),
	}
	var state:= _state(device_id)
	state.completed[shift_id] = true
	state.last_summary = summary.duplicate(true)
	var best: Dictionary = state.best.get(shift_id, {})
	if int(best.get("accuracy", -1)) < accuracy:
		state.best[shift_id] = {"accuracy": accuracy, "grade": summary.grade, "perfect_count": perfect}
	state.active = {}
	_states[_key(device_id)] = state
	return summary.duplicate(true)

static func grade(accuracy: int) -> String:
	if accuracy >= 100: return "S"
	if accuracy >= 85: return "A"
	if accuracy >= 70: return "B"
	if accuracy >= 50: return "C"
	return "D"

static func claim_bonus(device_id: String, summary: Dictionary) -> float:
	var state:= _state(device_id)
	var recorded: Dictionary = state.get("last_summary", {})
	var shift_id:= str(recorded.get("shift_id", ""))
	# Token berasal dari keputusan aktual, skor dibandingkan satu per satu,
	# dan nominal tidak pernah dipercaya dari parameter UI.
	if recorded.is_empty(): return 0.0
	for key in ["shift_id", "completion_token", "accuracy", "grade", "perfect_count", "package_count", "route_correct", "security_correct"]:
		if summary.get(key) != recorded.get(key): return 0.0
	if not bool(state.completed.get(shift_id, false)) or state.bonuses.has(shift_id): return 0.0
	var bonus_definition: Dictionary = shift(shift_id).get("bonus", {})
	var amount:= snappedf(float(bonus_definition.get("base", 0.0)) + float(bonus_definition.get("per_perfect", 0.0)) * int(recorded.get("perfect_count", 0)), 0.01)
	if not is_finite(amount) or amount <= 0.0: return 0.0
	state.bonuses[shift_id] = amount
	_states[_key(device_id)] = state
	return amount

static func best_for(device_id: String, shift_id: String) -> Dictionary:
	return (_state(device_id).get("best", {}) as Dictionary).get(shift_id, {}).duplicate(true)

static func completed_for(device_id: String, shift_id: String) -> bool:
	return bool(_state(device_id).get("completed", {}).get(shift_id, false))

static func last_summary(device_id: String) -> Dictionary:
	return _state(device_id).get("last_summary", {}).duplicate(true)

static func current_view(device_id: String) -> Dictionary:
	var active:= _active(device_id)
	if active.is_empty(): return {}
	var entry:= current_package(device_id)
	var index:= int(active.get("index", 0))
	var rows:= packages_for(str(active.get("shift_id", "")))
	var results: Array = active.get("results", [])
	var perfect:= 0
	for outcome in results:
		if bool((outcome as Dictionary).get("perfect", false)): perfect += 1
	var view:= {
		"shift_id": str(active.get("shift_id", "")), "index": index, "count": rows.size(),
		"package": public_case(entry), "selected_room": str(active.get("selected_room", "")),
		"used_tools": active.get("used_tools", []).duplicate(), "resolved": bool(active.get("resolved", false)),
		"streak": int(active.get("streak", 0)), "perfect_count": perfect,
		"tool_results": {}, "result": results.back().duplicate(true) if bool(active.get("resolved", false)) and not results.is_empty() else {},
	}
	for tool_id in active.get("used_tools", []):
		if TOOLS.has(str(tool_id)): (view.tool_results as Dictionary)[tool_id] = tool_result(entry, str(tool_id))
	return view

static func public_case(entry: Dictionary) -> Dictionary:
	var out:= {}
	for key in ["id", "title_key", "printed_recipient", "printed_room", "tracking_code", "sender", "contents_key", "declared_weight", "condition", "style", "tutorial_key", "tutorial_tool"]:
		out[key] = (entry as Dictionary).get(key, "")
	return out

static func tool_result(entry: Dictionary, tool_id: String) -> Dictionary:
	if not TOOLS.has(tool_id): return {}
	var result: Dictionary = (entry.get("inspection", {}) as Dictionary).get(tool_id, {}).duplicate(true)
	if result.is_empty(): return {}
	match tool_id:
		"scan":
			result["recipient_name"] = resident_name(str(result.get("recipient_id", ""))) if not str(result.get("recipient_id", "")).is_empty() else ""
		"weight":
			result["declared"] = float(entry.get("declared_weight", 0.0))
			result["difference"] = snappedf(float(result.get("actual", 0.0)) - float(result.declared), 0.01)
	return result

static func saved_score(device_id: String, shift_id: String) -> int:
	return int(best_for(device_id, shift_id).get("accuracy", 0))

static func get_save_data() -> Dictionary:
	return _states.duplicate(true)

static func load_save_data(raw: Dictionary) -> void:
	_states.clear()
	for device in raw:
		var source: Variant = raw[device]
		if not (source is Dictionary): continue
		var state:= _fresh_state()
		for field in ["completed", "best", "bonuses"]:
			var values: Variant = source.get(field, {})
			if not (values is Dictionary): continue
			for id in values:
				if shift(str(id)).is_empty(): continue
				if field == "completed":
					if bool(values[id]): state.completed[id] = true
				elif field == "best" and values[id] is Dictionary:
					state.best[id] = _safe_best(values[id])
				elif field == "bonuses":
					var amount:= snappedf(_safe_number(values[id], 0.0), 0.01)
					if is_finite(amount) and amount > 0.0: state.bonuses[id] = amount
		var summary: Variant = source.get("last_summary", {})
		if summary is Dictionary and not shift(str(summary.get("shift_id", ""))).is_empty():
			state.last_summary = (summary as Dictionary).duplicate(true)
		_states[_key(str(device))] = state
		_restore_active(str(device), source.get("active", {}))

static func reset() -> void:
	_states.clear()

static func _catalogue_data() -> Dictionary:
	if not _catalogue.is_empty(): return _catalogue
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE_PATH))
	if parsed is Dictionary: _catalogue = parsed
	return _catalogue

static func _key(device_id: String) -> String:
	var key:= device_id.strip_edges()
	return key if not key.is_empty() else "mc_main"

static func _fresh_state() -> Dictionary:
	return {"active": {}, "completed": {}, "best": {}, "bonuses": {}, "last_summary": {}}

static func _state(device_id: String) -> Dictionary:
	var key:= _key(device_id)
	if not _states.has(key) or not (_states[key] is Dictionary): _states[key] = _fresh_state()
	var state: Dictionary = _states[key]
	for field in ["completed", "best", "bonuses"]:
		if not (state.get(field, {}) is Dictionary): state[field] = {}
	if not (state.get("active", {}) is Dictionary): state.active = {}
	if not (state.get("last_summary", {}) is Dictionary): state.last_summary = {}
	return state

static func _active(device_id: String) -> Dictionary:
	return (_state(device_id).get("active", {}) as Dictionary)

static func current_package(device_id: String) -> Dictionary:
	var active:= _active(device_id)
	if active.is_empty(): return {}
	return package_for(str(active.get("shift_id", "")), int(active.get("index", 0)))

static func _completion_token(device_id: String, shift_id: String, results: Array) -> String:
	var pieces:= [_key(device_id), shift_id]
	for result in results:
		pieces.append("%s:%s:%s" % [str(result.get("case_id", "")), str(result.get("room", "")), str(result.get("decision", ""))])
	return "|".join(pieces).sha256_text()

static func _safe_best(value: Dictionary) -> Dictionary:
	var accuracy:= clampi(_safe_int(value.get("accuracy", 0)), 0, 100)
	return {"accuracy": accuracy, "grade": grade(accuracy), "perfect_count": maxi(0, _safe_int(value.get("perfect_count", 0)))}

static func _safe_number(value: Variant, fallback: float = 0.0) -> float:
	if typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT: return float(value)
	if typeof(value) == TYPE_STRING and String(value).is_valid_float(): return String(value).to_float()
	return fallback

static func _safe_int(value: Variant, fallback: int = 0) -> int:
	return int(_safe_number(value, float(fallback)))

static func _restore_active(device_id: String, raw: Variant) -> void:
	if not (raw is Dictionary) or shift(str(raw.get("shift_id", ""))).is_empty(): return
	var shift_id:= str(raw.get("shift_id", ""))
	var rows:= packages_for(shift_id)
	if rows.is_empty(): return
	var index:= clampi(_safe_int(raw.get("index", 0)), 0, rows.size() - 1)
	var state:= _state(device_id)
	state.active = {"shift_id": shift_id, "index": index, "selected_room": "", "used_tools": [], "results": [], "resolved": false, "streak": maxi(0, _safe_int(raw.get("streak", 0)))}
	if resident(str(raw.get("selected_room", ""))).size() > 0:
		state.active.selected_room = str(raw.get("selected_room", ""))
	for tool_id in raw.get("used_tools", []) if raw.get("used_tools", []) is Array else []:
		if TOOLS.has(str(tool_id)) and not state.active.used_tools.has(str(tool_id)): state.active.used_tools.append(str(tool_id))
	var raw_results: Variant = raw.get("results", [])
	if raw_results is Array:
		for i in mini(raw_results.size(), rows.size()):
			if not (raw_results[i] is Dictionary): break
			var safety: Dictionary = (raw_results[i] as Dictionary).duplicate(true)
			if str(safety.get("case_id", "")) != str(rows[i].get("id", "")): break
			state.active.results.append(safety)
	var resolved: bool = bool(raw.get("resolved", false)) and state.active.results.size() == index + 1
	state.active.resolved = resolved
	if resolved:
		var last: Dictionary = state.active.results.back()
		if not last.has("route_ok") or not last.has("security_ok") or not last.has("decision"):
			state.active.results.clear()
			state.active.resolved = false
