class_name OnboardingState
extends RefCounted



static func path() -> String: return UserPaths.file("onboarding-profile-v3.json")
var language: = "fr"
var language_selected: = false
var age_confirmed: = false
var disclaimer_confirmed: = false
var first_name: = ""
var last_name: = ""
var nova_seen: = false


var fivurr_seen: = false

var wixel_seen: = false
var quests_seen: = false



var ntr_seen: = false

func load_state() -> void :
	if not FileAccess.file_exists(path()): return
	var file: = FileAccess.open(path(), FileAccess.READ)
	var data: Variant = JSON.parse_string(file.get_as_text()) if file != null else null
	if data is not Dictionary: return
	apply_dictionary(data)




func to_dictionary() -> Dictionary:
	return {
		"schema": 2, 
		"language": language, 
		"language_selected": language_selected, 
		"age_confirmed": age_confirmed, 
		"disclaimer_confirmed": disclaimer_confirmed, 
		"first_name": first_name, 
		"last_name": last_name, 
		"nova_seen": nova_seen, 
		"fivurr_seen": fivurr_seen, 
		"wixel_seen": wixel_seen, 
		"quests_seen": quests_seen, 
		"ntr_seen": ntr_seen, 
	}

func apply_dictionary(data: Dictionary) -> void :
	if data.is_empty(): return
	language = str(data.get("language", language))
	language_selected = bool(data.get("language_selected", language_selected))
	age_confirmed = bool(data.get("age_confirmed", age_confirmed))
	disclaimer_confirmed = bool(data.get("disclaimer_confirmed", disclaimer_confirmed))
	first_name = str(data.get("first_name", first_name))
	last_name = str(data.get("last_name", last_name))
	nova_seen = bool(data.get("nova_seen", nova_seen))
	fivurr_seen = bool(data.get("fivurr_seen", fivurr_seen))
	wixel_seen = bool(data.get("wixel_seen", wixel_seen))
	quests_seen = bool(data.get("quests_seen", quests_seen))
	ntr_seen = bool(data.get("ntr_seen", ntr_seen))

func save_state() -> void :
	var file: = FileAccess.open(path(), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(to_dictionary(), "\t"))

func has_identity() -> bool: return not first_name.strip_edges().is_empty() and not last_name.strip_edges().is_empty()
