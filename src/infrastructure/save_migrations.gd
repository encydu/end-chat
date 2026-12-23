class_name SaveMigrations

const CURRENT_SCHEMA:= 5

const MAX_LEGACY_DAYS:= 999

static func current_game_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))

static func envelope(sections: Dictionary, meta: Dictionary, slot_id: String, label: String, playtime: float, created_at: int = 0, story_id: String = "") -> Dictionary:
	var now:= int(Time.get_unix_time_from_system())
	return {
		"save_schema": CURRENT_SCHEMA,
		"game_version": current_game_version(),
		"story_id": story_id,
		"slot": slot_id,
		"label": label,
		"created_at": created_at if created_at > 0 else now,
		"updated_at": now,
		"playtime": maxf(playtime, 0.0),
		"meta": meta,
		"sections": sections,
	}

static func upgrade(raw: Dictionary, slot_id: String = "") -> Dictionary:
	if raw.is_empty():
		return {}

	var result: Dictionary = {}
	var origin:= ""
	var incoming:= 0

	if raw.has("save_schema"):
		incoming = _to_int(raw.get("save_schema"), -1)
		if incoming < 1 or incoming > CURRENT_SCHEMA:
			# Unreadable schema, or a save written by a newer build: never hand it to the game.
			return {}
		result = raw.duplicate(true)
		origin = "v%d" % incoming
	elif _to_int(raw.get("schema"), 0) == 2 and raw.has("story"):
		if not (raw.get("story") is Dictionary):
			return {}
		result = _from_v2(raw)
		incoming = 2
		origin = "v2"
	elif raw.has("thread_state"):
		result = _from_v1(raw)
		incoming = 1
		origin = "v1"
	else:
		return {}

	if incoming < 4:
		result = _rename_active_device(result)
	if incoming < 5:
		result = _chapters_to_days(result)

	if _to_int(result.get("save_schema"), 0) < CURRENT_SCHEMA:
		result["save_schema"] = CURRENT_SCHEMA

	if not slot_id.is_empty():
		result["slot"] = slot_id
	if origin != "v%d" % CURRENT_SCHEMA:
		var previous: Dictionary = result.get("origin", {})
		previous["migrated_from"] = origin
		result["origin"] = previous
	return _with_defaults(result)

static func is_from_the_future(envelope_data: Dictionary) -> bool:
	return _to_int(envelope_data.get("save_schema"), CURRENT_SCHEMA) > CURRENT_SCHEMA

static func compare_versions(left: String, right: String) -> int:
	var a:= left.split(".")
	var b:= right.split(".")
	for index in maxi(a.size(), b.size()):
		var first:= int(a[index]) if index < a.size() else 0
		var second:= int(b[index]) if index < b.size() else 0
		if first != second:
			return -1 if first < second else 1
	return 0

static func _from_v1(raw: Dictionary) -> Dictionary:

	return {
		"save_schema": CURRENT_SCHEMA,
		"sections": {GameSnapshot.STORY: raw.duplicate(true)},
	}

static func _chapters_to_days(result: Dictionary) -> Dictionary:
	var sections: Variant = result.get("sections", {})
	if not (sections is Dictionary):
		return result
	var story: Variant = (sections as Dictionary).get(GameSnapshot.STORY, {})
	if not (story is Dictionary):
		return result

	var updated: Dictionary = (story as Dictionary).duplicate(true)
	var day:= clampi(_to_int(updated.get("day", 1), 1), 1, MAX_LEGACY_DAYS)
	updated.erase("chapter")
	updated.erase("reached_chapters")
	updated["day_id"] = "day_%d" % day
	var reached: Array[String] = []
	for number in range(1, day + 1):
		reached.append("day_%d" % number)
	updated["reached_days"] = reached

	var histories: Variant = updated.get("histories", {})
	if histories is Dictionary:
		for thread_id in (histories as Dictionary):
			var items: Variant = (histories as Dictionary)[thread_id]
			if not (items is Array):
				continue
			for item in (items as Array):
				if item is Dictionary and (item as Dictionary).has("chapter"):
					(item as Dictionary)["day_id"] = (item as Dictionary)["chapter"]
					(item as Dictionary).erase("chapter")

	(sections as Dictionary)[GameSnapshot.STORY] = updated
	result["sections"] = sections

	result.erase("meta")
	return result

static func _rename_active_device(result: Dictionary) -> Dictionary:
	var sections: Variant = result.get("sections", {})
	if not (sections is Dictionary):
		return result
	var owned: Variant = (sections as Dictionary).get(GameSnapshot.OWNED_APPS, {})
	if not (owned is Dictionary):
		return result
	var contacts: Variant = (owned as Dictionary).get("contacts", {})
	if not (contacts is Dictionary) or not (contacts as Dictionary).has("active_phone_id"):
		return result

	var renamed: Dictionary = (contacts as Dictionary).duplicate(true)
	renamed["active_device_id"] = renamed["active_phone_id"]
	renamed.erase("active_phone_id")
	(owned as Dictionary)["contacts"] = renamed
	(sections as Dictionary)[GameSnapshot.OWNED_APPS] = owned
	result["sections"] = sections
	return result

static func _from_v2(raw: Dictionary) -> Dictionary:
	return {
		"save_schema": CURRENT_SCHEMA,
		"sections": {
			GameSnapshot.STORY: _to_dict(raw.get("story")).duplicate(true),
			GameSnapshot.OWNED_APPS: _to_dict(raw.get("owned_apps")).duplicate(true),
		},
	}

static func _with_defaults(result: Dictionary) -> Dictionary:
	var now:= int(Time.get_unix_time_from_system())
	result["sections"] = _to_dict(result.get("sections"))
	result["game_version"] = str(result.get("game_version", ""))
	result["story_id"] = str(result.get("story_id", ""))
	result["label"] = str(result.get("label", ""))
	result["created_at"] = _to_int(result.get("created_at"), now)
	result["updated_at"] = _to_int(result.get("updated_at"), int(result["created_at"]))
	result["playtime"] = maxf(_to_float(result.get("playtime"), 0.0), 0.0)
	var meta: Variant = result.get("meta", {})
	if not (meta is Dictionary) or (meta as Dictionary).is_empty():
		result["meta"] = GameSnapshot.describe(result["sections"])
	return result

static func _to_dict(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _to_int(value: Variant, fallback: int = 0) -> int:
	if value is int: return value
	if value is float: return int(value)
	if value is bool: return 1 if value else 0
	if value is String and (value as String).strip_edges().is_valid_int(): return int((value as String).strip_edges())
	return fallback

static func _to_float(value: Variant, fallback: float = 0.0) -> float:
	if value is int or value is float: return float(value)
	if value is String and (value as String).strip_edges().is_valid_float(): return float((value as String).strip_edges())
	return fallback
