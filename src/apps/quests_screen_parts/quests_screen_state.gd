extends RefCounted

# Logika status/aksi quest, pencarian quest, nama karakter & hitungan galeri QuestsScreen (dipindah dari quests_screen.gd, perilaku sama).
# Semua fungsi statis menerima host (QuestsScreen) sebagai parameter pertama bila perlu.

const TextCatalog = preload("res://src/services/text_catalog.gd")

static func _state_of(host, quest: Dictionary, step: Dictionary) -> Dictionary:
	if step.is_empty():
		return {"subtitle": host._empty_reason(quest),
			"action": "", "lit": false, "armed": false, "press": Callable()}
	if not host._requirements_met(step):
		var waiting = host._waiting_for_step(quest, step)
		if not waiting.is_empty():
			return {"subtitle": waiting,
				"action": "", "lit": false, "armed": false, "press": Callable()}
		return {"subtitle": host._t("quests.locked_main", "The story isn’t there yet"),
			"action": "", "lit": false, "armed": false, "press": Callable()}

	var title = TextCatalog.content_field(step, "title", str(step.get("id", "")))
	var at:= str(step.get("start_time", ""))
	var quest_id:= str(quest.get("id", ""))

	if host.engine.is_step_started(str(step.get("id", ""))):
		return {"subtitle": "%s · %s" % [title, host._t("quests.running", "under way")],
			"action": host._t("quests.open", "Open"), "lit": true, "armed": false,
			"press": host._open.bind(step)}

	var tomorrow:= bool(step.get("next_day", false))
	if host.engine.is_quest_armed(quest_id):
		var scheduled = host._t("quests.scheduled_tomorrow", "Set for tomorrow at %s") % at if tomorrow\
		else host._t("quests.scheduled", "Set for %s") % at

		if not host.engine.can_disarm_quest(quest_id):
			return {"subtitle": scheduled,
				"action": host._t("quests.locked_on", "Locked in"), "lit": true, "armed": true,
				"press": Callable()}
		return {"subtitle": scheduled,
			"action": host._t("quests.disarm", "Cancel"), "lit": true, "armed": true,
			"press": host.engine.disarm_quest.bind(quest_id)}

	if not host.engine.can_take_quest(quest_id):

		var holder = host.engine.busy_quest()
		return {"subtitle": host._t("quests.another_running_named", "Finish %s’s storyline first") % host._char_name(holder) if not holder.is_empty()
				else host._t("quests.another_running", "Another storyline is under way"),
			"action": "", "lit": false, "armed": false, "press": Callable()}

	if at.is_empty():
		return {"subtitle": title, "action": host._t("quests.open", "Open"),
			"lit": true, "armed": false, "press": host._start.bind(quest_id, step)}
	var when = host._t("quests.at_tomorrow", "%s · tomorrow at %s") % [title, at] if tomorrow\
	else host._t("quests.at", "%s · at %s") % [title, at]
	return {"subtitle": when ,
		"action": host._t("quests.arm", "Set up"), "lit": true, "armed": false,
		"press": host.engine.arm_quest.bind(quest_id, step)}

static func _empty_reason(host, quest: Dictionary) -> String:
	var dead: Dictionary = host.engine.dead_steps(quest)
	if dead.is_empty():
		return host._t("quests.soon", "Nothing yet")
	return host._t("quests.route_end", "You’ve played everything written for your route, for now.")

static func _requirements_met(host, step: Dictionary) -> bool:
	return host.engine.requirements_met(step.get("requirements", []))

static func _waiting_for_step(host, quest: Dictionary, step: Dictionary) -> String:
	if host.engine == null or host.engine.repository == null:
		return ""

	var candidates: Array = TesterJump.needs_list(step)
	var needs: Dictionary = {}
	var alive: Dictionary = {}
	for raw in candidates:
		var other_quest_dict = TesterJump.quest_of(host.engine, str((raw as Dictionary).get("quest", "")))
		if other_quest_dict.is_empty() or host.engine.dead_steps(other_quest_dict).has(str((raw as Dictionary).get("step", ""))): continue
		if alive.is_empty(): alive = raw

		var other_step:= _step_of(other_quest_dict, str((raw as Dictionary).get("step", "")))
		if other_step.is_empty(): continue
		var other_done:= str(other_step.get("done_flag", ""))
		if other_done.is_empty() or not bool(host.engine.flags.get(other_done, false)):
			needs = raw;break
	if needs.is_empty(): needs = alive
	if needs.is_empty() and not candidates.is_empty(): needs = candidates[0]
	if needs.is_empty():
		return ""
	var other_quest:= str(needs.get("quest", ""))
	var other_id:= str(needs.get("step", ""))
	for listed in host.engine.repository.quests:
		if str((listed as Dictionary).get("id", "")) != other_quest:
			continue
		for other in (listed as Dictionary).get("steps", []):
			if str((other as Dictionary).get("id", "")) != other_id:
				continue
			var done:= str((other as Dictionary).get("done_flag", ""))
			if not done.is_empty() and bool(host.engine.flags.get(done, false)):
				return ""
			return host._t("quests.needs_step", "Finish %s's quest “%s” to continue %s's.") % [
				host._char_name(other_quest), TextCatalog.content_field(other, "title", other_id),
				host._char_name(str(quest.get("id", "")))]
	return ""

static func _step_of(quest: Dictionary, step_id: String) -> Dictionary:
	for other in quest.get("steps", []):
		if str((other as Dictionary).get("id", "")) == step_id: return other
	return {}

static func _char_name(host, quest_id: String) -> String:
	for entry in host.CHARS:
		if str((entry as Dictionary).get("quest", "")) == quest_id:
			return str((entry as Dictionary).get("name", quest_id))
	return quest_id.capitalize()

static func _quest_of(host, quest_id: String) -> Dictionary:
	for quest in host.engine.repository.quests:
		if str(quest.get("id", "")) == quest_id:
			return quest
	return {}

static func _photo_stats(host, collection: String) -> Vector2i:
	var media: Dictionary = host.engine.repository.media
	var ids:= {}
	for media_id in host.engine.repository.gallery_media:
		ids[str(media_id)] = true
	for media_id in host.engine.unlocked_media:
		if media.has(str(media_id)): ids[str(media_id)] = true
	var total:= 0
	var opened:= 0
	for media_id in ids:
		if str(media.get(media_id, {}).get("collection", "")) != collection: continue
		total += 1
		if host.engine.unlocked_media.has(media_id): opened += 1
	return Vector2i(opened, total)
