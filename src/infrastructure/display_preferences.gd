class_name DisplayPreferences
extends RefCounted











signal changed
signal display_changed

static func path() -> String: return UserPaths.file("display-preferences-v1.json")
const DESKTOP: = "desktop"
const PHONE: = "phone"



const MAX_RESOLUTION: = Vector2i(1920, 1080)
const MIN_RESOLUTION: = Vector2i(1024, 640)




const DEFAULT_RESOLUTION: = Vector2i(1680, 1050)



const RESOLUTIONS: = [
	Vector2i(1920, 1080), 
	Vector2i(1680, 1050), 
	Vector2i(1600, 900), 
	Vector2i(1440, 900), 
	Vector2i(1366, 768), 
	Vector2i(1280, 720), 
	Vector2i(1024, 640), 
]

var mode: = DESKTOP
var resolution: = DEFAULT_RESOLUTION
var fullscreen: = false



var display_setup_done: = false

func load_preferences() -> void :
	var value: Variant = JsonDocument.read_optional(path())
	if value is Dictionary:
		var data: Dictionary = value
		mode = _normalize(str(data.get("mode", DESKTOP)))
		resolution = clamp_resolution(Vector2i(
			int(data.get("resolution_x", DEFAULT_RESOLUTION.x)), 
			int(data.get("resolution_y", DEFAULT_RESOLUTION.y))))
		fullscreen = bool(data.get("fullscreen", false))
		display_setup_done = bool(data.get("display_setup_done", false))

func set_mode(value: String) -> void :
	var normalized: = _normalize(value)
	if normalized == mode:
		return
	mode = normalized
	_save()
	changed.emit()

func toggle_mode() -> void :
	set_mode(PHONE if mode == DESKTOP else DESKTOP)

func is_phone() -> bool:
	return mode == PHONE



func set_display(new_resolution: Vector2i, new_fullscreen: bool) -> void :
	var wanted: = clamp_resolution(new_resolution)
	if wanted == resolution and new_fullscreen == fullscreen and display_setup_done:
		return
	resolution = wanted
	fullscreen = new_fullscreen
	display_setup_done = true
	_save()
	display_changed.emit()

static func clamp_resolution(value: Vector2i) -> Vector2i:
	return Vector2i(
		clampi(value.x, MIN_RESOLUTION.x, MAX_RESOLUTION.x), 
		clampi(value.y, MIN_RESOLUTION.y, MAX_RESOLUTION.y))



static func closest_resolution(value: Vector2i) -> Vector2i:
	var best: Vector2i = RESOLUTIONS[0]
	var best_gap: = -1
	for entry in RESOLUTIONS:
		var candidate: Vector2i = entry
		var gap: int = absi(candidate.x - value.x) + absi(candidate.y - value.y)
		if best_gap < 0 or gap < best_gap:
			best_gap = gap
			best = candidate
	return best

func _normalize(value: String) -> String:
	return PHONE if value == PHONE else DESKTOP

func _save() -> void :
	var file: = FileAccess.open(path(), FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({
			"schema": 2, 
			"mode": mode, 
			"resolution_x": resolution.x, 
			"resolution_y": resolution.y, 
			"fullscreen": fullscreen, 
			"display_setup_done": display_setup_done, 
		}, "\t"))
