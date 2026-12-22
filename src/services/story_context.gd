extends RefCounted
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")

static func _engine() -> StoryEngine:
	return Engine.get_meta("ec_story_engine") as StoryEngine if Engine.has_meta("ec_story_engine") else null



static func story_flag(name: String) -> bool:
	var engine: = _engine()
	return engine != null and bool(engine.flags.get(name, false))

static func get_active_story_id() -> String:
	var engine: = _engine()
	return str(engine.repository.story.get("id", "")) if engine != null else ""

static func get_player_display_name() -> String:
	var engine: = _engine()
	return engine.get_profile_name(str(engine.repository.story.get("player_profile", "mc_main"))) if engine != null else "Jhon"

static func get_story_day() -> int:
	var engine: = _engine()
	return engine.day if engine != null else 1

static func story_time() -> String:
	var engine: = _engine()
	return engine.clock if engine != null else ""





static func get_story_date() -> Dictionary:
	var engine: = _engine()
	return engine.date_dict() if engine != null else {}





static func display_clock() -> String:
	var told: = story_time()
	if not told.is_empty():
		return told
	var now: = Time.get_datetime_dict_from_system()
	return "%02d:%02d" % [int(now.hour), int(now.minute)]







static func badge_count(app_id: String) -> int:
	var engine: = _engine()
	if engine == null: return 0
	if app_id == "quests":
		return engine.pending_side_quests()





	if app_id == "messages":
		var waiting: = 0
		for id in engine.unlocked_threads:
			var thread: = str(id)
			if not engine.get_pending_choice(thread).is_empty()\
			or not engine.get_pending_payment(thread).is_empty()\
			or not engine.get_pending_link(thread).is_empty()\
			or not engine.get_pending_input(thread).is_empty()\
			or engine.can_advance(thread):
				waiting += 1
		return waiting


	if app_id == "ghostlink":
		return 1 if ghostlink_target_pending(engine) or ghostlink_live_pending(engine) else 0


	if app_id == "browser":
		return 1 if browser_pending(engine) else 0
	return 0




static func badge_pulses(app_id: String) -> bool:
	return app_id == "ghostlink" and badge_count(app_id) > 0

static func browser_pending(engine: StoryEngine) -> bool:
	return bool(engine.flags.get("lina_job_search_started", false))\
	and not bool(engine.flags.get("lina_kittycoffee_shared", false))

static func ghostlink_target_pending(engine: StoryEngine) -> bool:
	return _ghostlink_unread(engine, [
		["yuna_ghostlink_target", "yuna_ghostlink_used"], 
		["lina_antonio_ghostlink_target", "lina_antonio_ghostlink_used"], 
		["lina_antonio_ghostlink_lina_confront", "lina_antonio_ghostlink_lina_used"], 


		["vincent_ghostlink_target", "vincent_ghostlink_used"], 
	])



static func ghostlink_live_pending(engine: StoryEngine) -> bool:
	return _ghostlink_unread(engine, [
		["yuna_ghostlink_party_thread", "yuna_ghostlink_party_read"], 
		["lina_antonio_ghostlink_used", "lina_antonio_ghostlink_read"], 
		["lina_antonio_ghostlink_lina_used", "lina_antonio_ghostlink_lina_confront_read"], 
		["lina_antonio_ghostlink_lina_photos", "lina_antonio_ghostlink_lina_photos_read"], 
		["lina_antonio_ghostlink_lina_decision", "lina_antonio_ghostlink_lina_decision_read"], 
		["vincent_ghostlink_used", "vincent_ghostlink_read"], 

		["vincent_ghostlink_cine", "vincent_ghostlink_cine_read"], 
		["vincent_ghostlink_nuit", "vincent_ghostlink_nuit_read"], 
	])

static func _ghostlink_unread(engine: StoryEngine, pairs: Array) -> bool:
	for pair in pairs:
		if bool(engine.flags.get(pair[0], false)) and not bool(engine.flags.get(pair[1], false)):
			return true
	return false









static func skip_target() -> String:
	var engine: = _engine()
	if engine == null or not engine.can_skip_ahead(): return ""
	return engine.next_appointment_time()

static func skip_ahead() -> bool:
	var engine: = _engine()
	var moved: = engine.skip_ahead() if engine != null else false

	if moved: AchievementsScript.bump("time_skips")
	return moved




static func skip_hint() -> Dictionary:
	var engine: = _engine()
	if engine == null or engine.can_skip_ahead(): return {}
	var at: = engine.next_appointment_time()
	if at.is_empty(): return {}
	var names: Array[String] = []
	for thread in engine.skip_blockers():
		var who: = thread_contact_name(str(thread))
		if not who.is_empty() and not names.has(who): names.append(who)
	if names.is_empty(): return {}
	return {"time": at, "who": ", ".join(names)}



static func thread_contact_name(thread_id: String) -> String:
	var engine: = _engine()
	if engine == null or engine.repository == null: return ""
	for raw in engine.repository.get_thread(thread_id).get("participants", []):
		var pid: = str(raw)
		if pid.begins_with("mc_"): continue
		var profile: Dictionary = engine.repository.get_profile(pid)
		if profile.is_empty(): return pid.get_slice("_", 0).capitalize()
		return TextCatalogScript.content_field(profile, "name", pid)
	return ""










static func set_story_hold(held: bool) -> void :
	Engine.set_meta("ec_story_hold", held)

static func is_story_held() -> bool:
	return bool(Engine.get_meta("ec_story_hold", false))

static func push_notification(notification: Dictionary) -> void :
	if Engine.has_meta("ec_notification_sink"):
		var sink: Callable = Engine.get_meta("ec_notification_sink")
		if sink.is_valid(): sink.call(notification)
