extends RefCounted

const Session = preload("res://src/domain/livestream_session.gd")
const Wallet = preload("res://src/domain/wallet_state.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
static var _sessions: Dictionary = {}
static var _saved: Dictionary = {}
static var generation: = 0



static func open(definition: Dictionary):
	if not Session.validate(definition).is_empty(): return null
	var id: = str(definition.id)
	if _sessions.has(id):
		if JSON.stringify(_sessions[id].definition) != JSON.stringify(definition): return null
		return _sessions[id]
	var session = Session.new(definition, int(Time.get_unix_time_from_system()))
	if _saved.has(id):
		if not _saved[id] is Dictionary or not session.restore(_saved[id]): return null
	_sessions[id] = session
	return session

static func donate(id: String, amount: int) -> Dictionary:
	if not _sessions.has(id): return {"ok": false, "reason": "unavailable"}
	var result: Dictionary = _sessions[id].donate(amount, func(value: int) -> Dictionary:
		return Wallet.pay("mc_main", value, "Twerch", str(_sessions[id].definition.get("channel", "")), "fun"))
	if bool(result.get("ok", false)):
		AchievementsScript.bump("mira_live_donated_total", amount)
		AchievementsScript.record_max("mira_live_biggest_donation", amount)
	return result



static func discard(id: String) -> void :
	_sessions.erase(id)
	_saved.erase(id)

static func session_of(id: String):
	return _sessions.get(id)

static func bonus(id: String, kind: String, payload: Dictionary, points: int) -> bool:
	if not _sessions.has(id): return false
	return _sessions[id].apply_bonus(kind, payload, points)

static func get_save_data() -> Dictionary:
	var result: = _saved.duplicate(true)
	for id in _sessions: result[id] = _sessions[id].snapshot()
	return result

static func load_save_data(data: Dictionary) -> void :
	_sessions.clear()
	_saved = data.duplicate(true)
	generation += 1
