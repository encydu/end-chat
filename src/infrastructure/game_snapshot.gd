class_name GameSnapshot

const UiPreferences = preload("res://src/services/ui_preferences.gd")
const DisplayPreferencesScript = preload("res://src/infrastructure/display_preferences.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")

const STORY:= "story"
const OWNED_APPS:= "owned_apps"
const SETTINGS:= "settings"
const PROFILE:= "profile"
const DISPLAY:= "display"

const ACHIEVEMENTS:= "achievements"

static func collect(engine: StoryEngine, owned_states: OwnedAppStateRepository, onboarding: OnboardingState, display: DisplayPreferences) -> Dictionary:
	return {
		STORY: engine.snapshot() if engine != null else {},
		OWNED_APPS: owned_states.snapshot() if owned_states != null else {},
		SETTINGS: UiPreferences.export_state(),
		PROFILE: onboarding.to_dictionary() if onboarding != null else {},
		DISPLAY: {"mode": display.mode if display != null else DisplayPreferencesScript.DESKTOP},
		ACHIEVEMENTS: AchievementsScript.export_section(),
	}

static func apply(sections: Dictionary, engine: StoryEngine, owned_states: OwnedAppStateRepository, onboarding: OnboardingState, display: DisplayPreferences, with_settings: bool = true) -> bool:
	if sections.is_empty():
		return false

	# The story section is validated and restored first: engine.restore() can reject a save,
	# so settings/owned apps must not be mutated before that check passes.
	var story: Dictionary = _section(sections, STORY)
	if engine == null or story.is_empty() or not _story_is_restorable(story):
		return false
	if not engine.restore(story):
		return false

	if with_settings:
		UiPreferences.import_state(_section(sections, SETTINGS))

	if owned_states != null:
		owned_states.restore(_section(sections, OWNED_APPS))
		RevisionBus.bump_all()
	AchievementsScript.merge_section(_section(sections, ACHIEVEMENTS))

	if onboarding != null:
		onboarding.apply_dictionary(_section(sections, PROFILE))
		onboarding.save_state()
		if onboarding.has_identity():
			engine.player_first_name = onboarding.first_name
			engine.player_last_name = onboarding.last_name

	if display != null and with_settings:
		display.set_mode(str(_section(sections, DISPLAY).get("mode", display.mode)))
	return true

static func describe(sections: Dictionary, repository: StoryRepository = null) -> Dictionary:
	var story: Dictionary = _section(sections, STORY)
	var day_id:= str(story.get("day_id", ""))
	var wallet: Dictionary = _dictionary(_section(sections, OWNED_APPS).get("wallet", {}))
	var profile: Dictionary = _section(sections, PROFILE)
	return {
		"day_id": day_id,
		"day_title": repository.day_title(day_id) if repository != null else "",
		"day": maxi(_integer(story.get("day", 1), 1), 1),
		"clock": str(story.get("clock", "")),
		"threads": _count(story.get("unlocked_threads", [])),
		"media": _count(story.get("unlocked_media", [])),
		"choices": _count(story.get("choices", {})),
		"balance": _number(_dictionary(wallet.get("mc_main", {})).get("balance", 0.0)),
		"player_name": str(profile.get("first_name", story.get("player_first_name", ""))),
	}

# Keys engine.restore() copies with .duplicate(true) or typed Array.assign(); a corrupt save with
# another container type would abort restore halfway through and leave mixed state behind.
const STORY_DICTIONARY_KEYS:= ["thread_state", "histories", "flags", "choices", "pending_choices",
	"pending_monologues", "pending_scenes", "live_progress", "vn_progress", "pending_payments",
	"pending_links", "pending_waits", "pending_inputs", "variables", "thread_clocks", "armed_quests",
	"activity_order"]
const STORY_ARRAY_KEYS:= ["unlocked_threads", "unlocked_media", "favorite_media", "viewed_media",
	"reached_days", "started_quests", "started_steps"]

static func _story_is_restorable(story: Dictionary) -> bool:
	if _integer(story.get("schema", 0), -1) != 1:
		return false
	if story.has("day") and not (story["day"] is int or story["day"] is float):
		return false
	for key in STORY_DICTIONARY_KEYS:
		if story.has(key) and not (story[key] is Dictionary):
			return false
	for key in STORY_ARRAY_KEYS:
		if story.has(key) and not (story[key] is Array):
			return false
	return true

static func _section(sections: Dictionary, key: String) -> Dictionary:
	var value: Variant = sections.get(key, {})
	return value if value is Dictionary else {}

static func _dictionary(value: Variant) -> Dictionary:
	return value if value is Dictionary else {}

static func _count(value: Variant) -> int:
	if value is Array: return (value as Array).size()
	if value is Dictionary: return (value as Dictionary).size()
	if value is String: return (value as String).length()
	return 0

static func _integer(value: Variant, fallback: int = 0) -> int:
	if value is int: return value
	if value is float: return int(value)
	if value is bool: return 1 if value else 0
	if value is String and (value as String).strip_edges().is_valid_int(): return int((value as String).strip_edges())
	return fallback

static func _number(value: Variant, fallback: float = 0.0) -> float:
	if value is int or value is float: return float(value)
	if value is String and (value as String).strip_edges().is_valid_float(): return float((value as String).strip_edges())
	return fallback
