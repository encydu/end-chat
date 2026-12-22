class_name GameSnapshot



















const UiPreferences = preload("res://src/services/ui_preferences.gd")
const DisplayPreferencesScript = preload("res://src/infrastructure/display_preferences.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")



const STORY: = "story"
const OWNED_APPS: = "owned_apps"
const SETTINGS: = "settings"
const PROFILE: = "profile"
const DISPLAY: = "display"



const ACHIEVEMENTS: = "achievements"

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

	if with_settings:
		UiPreferences.import_state(_section(sections, SETTINGS))

	if owned_states != null:
		owned_states.restore(_section(sections, OWNED_APPS))
		RevisionBus.bump_all()

	var story: Dictionary = _section(sections, STORY)
	if engine == null or story.is_empty() or not engine.restore(story):
		return false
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
	var day_id: = str(story.get("day_id", ""))
	var wallet: Dictionary = _section(sections, OWNED_APPS).get("wallet", {})
	var profile: Dictionary = _section(sections, PROFILE)
	return {
		"day_id": day_id, 
		"day_title": repository.day_title(day_id) if repository != null else "", 
		"day": maxi(int(story.get("day", 1)), 1), 
		"clock": str(story.get("clock", "")), 
		"threads": int(story.get("unlocked_threads", []).size()), 
		"media": int(story.get("unlocked_media", []).size()), 
		"choices": int(story.get("choices", {}).size()), 
		"balance": float(wallet.get("mc_main", {}).get("balance", 0.0)), 
		"player_name": str(profile.get("first_name", story.get("player_first_name", ""))), 
	}

static func _section(sections: Dictionary, key: String) -> Dictionary:
	var value: Variant = sections.get(key, {})
	return value if value is Dictionary else {}
