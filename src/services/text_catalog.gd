extends RefCounted

const StoryLanguageScript = preload("res://src/services/story_language.gd")
const DIR: = "res://translations"
const UiPreferences = preload("res://src/services/ui_preferences.gd")
static var _cache: Dictionary = {}




static func available_languages() -> Array:
	return [
		{"id": "fr", "label": "Français"}, 
		{"id": "en", "label": "English"}, 
		{"id": "es", "label": "Español"}, 
		{"id": "pt_br", "label": "Português"}, 
		{"id": "id", "label": "Bahasa Indonesia"}, 
	]

static func get_language_ids() -> Array:
	var ids: Array = []
	for language in available_languages(): ids.append(str(language.id))
	return ids

static func canonical_language(value: String) -> String:
	return value if get_language_ids().has(value) else "fr"

static func key_variants(key: String) -> Array:
	return [key, "ui.%s" % key]










static func content_field(data: Dictionary, field: String, fallback: String = "") -> String:
	var source: = str(data.get(field, fallback))



	if field == "body" or field == "label" or (field == "title" and str(data.get("kind", "")) == "notice"):
		var story: = StoryLanguageScript.lookup(str(data.get("sender", "")), source)
		if not story.is_empty():
			return story
	var language: = UiPreferences.get_language_id()
	if language == SOURCE_LANGUAGE:
		return source
	var translated: = str(data.get("%s_%s" % [field, language], ""))


	return translated if not translated.is_empty() else source

const SOURCE_LANGUAGE: = "fr"




static func ui_text(key: String, fallback: String) -> String:
	return translate(key_variants(key), fallback, UiPreferences.get_language_id())

static func translate(candidates: Array, fallback: String, language_id: String = "fr") -> String:
	var strings: = _strings(language_id)
	for candidate in candidates:
		var key: = str(candidate)
		if strings.has(key):
			return str(strings[key])
	return fallback

static func _strings(language_id: String) -> Dictionary:
	if _cache.has(language_id): return _cache[language_id]
	var path: = "%s/%s.json" % [DIR, language_id]
	if not FileAccess.file_exists(path):
		_cache[language_id] = {}
		return {}
	var file: = FileAccess.open(path, FileAccess.READ)
	var value: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	var result: Dictionary = value.get("ui", {}) if value is Dictionary else {}
	_cache[language_id] = result
	return result
