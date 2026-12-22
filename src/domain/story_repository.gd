class_name StoryRepository
extends RefCounted

const JsonDocumentScript = preload("res://src/core/json_document.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")

var story: Dictionary = {}
var flow: Dictionary = {}
var threads: Array = []
var profiles: Dictionary = {}
var media: Dictionary = {}
var quests: Array = []
var _free_threads: Array = []
var _free_after_flag:= ""
var _free_after_flags: Array[String] = []

var gallery_media: Dictionary = {}

var delivered_media: Dictionary = {}

func load_story(story_id: String) -> bool:
	var root:= "res://content/stories/%s" % story_id
	var story_value = JsonDocumentScript.read(root + "/story.json")
	var flow_value = JsonDocumentScript.read(root + "/flow.json")
	var thread_value = JsonDocumentScript.read(root + "/threads.json")
	var profile_value = JsonDocumentScript.read(root + "/profiles.json")
	var media_value = JsonDocumentScript.read(root + "/media.json")

	var quest_value = JsonDocumentScript.read(root + "/quests.json")
	if not story_value is Dictionary or not flow_value is Dictionary:
		return false
	if not thread_value is Dictionary or not profile_value is Dictionary or not media_value is Dictionary:
		return false
	story = story_value
	flow = flow_value
	threads = thread_value.get("threads", [])
	profiles = profile_value.get("profiles", {})
	media = media_value.get("media", {})
	quests = quest_value.get("quests", []) if quest_value is Dictionary else []
	_free_threads = quest_value.get("free_threads", []) if quest_value is Dictionary else []
	_free_after_flag = str(quest_value.get("free_after_flag", "")) if quest_value is Dictionary else ""

	_free_after_flags = []
	if quest_value is Dictionary:
		for flag in quest_value.get("free_after_flags", []):
			_free_after_flags.append(str(flag))
	if _free_after_flags.is_empty() and not _free_after_flag.is_empty():
		_free_after_flags.append(_free_after_flag)
	_collect_gallery_media()
	return not story.is_empty() and not flow.is_empty()

func _collect_gallery_media() -> void:
	var delivered:= {}
	for block_id in flow.get("blocks", {}):
		for step in flow["blocks"][block_id]:
			if str(step.get("kind", "")) == "call":
				for line in step.get("lines", []):
					var shown:= str((line as Dictionary).get("image", ""))
					if not shown.is_empty(): delivered[shown] = true
				continue

			if str(step.get("kind", "")) == "live_scene":
				for shown in StoryEngine.live_media(step): delivered[str(shown)] = true
				continue
			if str(step.get("kind", "")) == "vn_scene":
				continue
			if str(step.get("kind", "")) != "image":
				continue
			delivered[str(step.get("media_id", ""))] = true
	delivered_media = delivered
	gallery_media = {}

	for media_id in media:
		if bool(media[media_id].get("playtest", false)):
			if delivered.has(str(media_id)):
				gallery_media[media_id] = media[media_id]
		elif delivered.has(str(media_id)) or bool(media[media_id].get("premium", false)):
			gallery_media[media_id] = media[media_id]

func get_thread(thread_id: String) -> Dictionary:
	for thread in threads:
		if str(thread.get("id", "")) == thread_id:
			return thread
	return {}

func get_profile(profile_id: String) -> Dictionary:
	return profiles.get(profile_id, {})

func get_media(media_id: String) -> Dictionary:
	return media.get(media_id, {})

func get_block(block_id: String) -> Array:
	return flow.get("blocks", {}).get(block_id, [])

func free_threads() -> Array:
	return _free_threads

func free_after_flag() -> String:
	return _free_after_flag

func free_after_flags() -> Array[String]:
	return _free_after_flags

func get_days() -> Array:
	return story.get("days", [])

func first_day_id() -> String:
	var days:= get_days()
	return str(days[0].get("id", "")) if not days.is_empty() else ""

func get_day(day_id: String) -> Dictionary:
	for day in get_days():
		if str(day.get("id", "")) == day_id:
			return day
	return {}

func day_title(day_id: String) -> String:
	return TextCatalogScript.content_field(get_day(day_id), "title")

func day_subtitle(day_id: String) -> String:
	return TextCatalogScript.content_field(get_day(day_id), "subtitle")

func day_start(day_id: String) -> Dictionary:
	var day:= get_day(day_id)
	if day.is_empty(): return {"thread": "", "block": ""}
	var thread:= str(day.get("start_thread", ""))
	var block:= str(day.get("start_block", ""))

	if day_id == first_day_id():
		if thread.is_empty(): thread = str(flow.get("start_thread", ""))
		if block.is_empty(): block = str(flow.get("start_block", ""))
	return {
		"thread": thread,
		"block": block,
	}

func day_index(day_id: String) -> int:
	var days:= get_days()
	for index in days.size():
		if str(days[index].get("id", "")) == day_id: return index
	return -1
