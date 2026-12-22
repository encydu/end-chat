extends RefCounted

const TextureProvider = preload("res://src/services/texture_provider.gd")

const MIN_SFX_VOLUME: = 0.0
const MAX_SFX_VOLUME: = 1.0

static func path() -> String: return UserPaths.file("owned-app-preferences-v1.json")



const DEFAULT_WALLPAPER: = "res://assets/ui/backgrounds/desktop.png"
const DEFAULT_PHONE_WALLPAPER: = "res://assets/ui/backgrounds/phone.png"
static var _loaded: = false
static var _language: = "fr"
static var _wallpaper: = DEFAULT_WALLPAPER




static var _wallpaper_playlist: Array = []
static var _wallpaper_interval: = 0
static var _wallpaper_photos: Array = []


static var _wallpaper_fill: = true

static var _changelog_seen: = ""
static var _market_ratio: = 0.18
static var _ticket_ratio: = 0.24
static var _sfx_volume: = 0.8




static var _music_volume: = 0.7
static var _music_track: = ""
static var _music_shuffle: = false
static var _music_repeat: = "all"
static var _choice_influence: = true

static var _auto_send: = false



static var _achievement_pop: = true






static var _message_motion: = true




static var _reduced_effects: = false



static var _desktop_icons: = {}

static var _crypto_widget: = {}







static var _crypto_widget_shown: = false



static var _dock_hidden: Array = []

static var _dock_order: Array = []

static func _load() -> void :
	if _loaded: return
	_loaded = true
	if not FileAccess.file_exists(path()): return
	var file: = FileAccess.open(path(), FileAccess.READ)
	if file == null: return
	var value: Variant = JSON.parse_string(file.get_as_text())
	if value is Dictionary:
		_assign(value)
		_message_motion = bool(value.get("message_motion", _message_motion))
		_reduced_effects = bool(value.get("reduced_effects", _reduced_effects))






static func export_state() -> Dictionary:
	_load()
	return {
		"schema": 2, 
		"language": _language, 
		"wallpaper": _wallpaper, 
		"wallpaper_playlist": _wallpaper_playlist, 
		"wallpaper_interval": _wallpaper_interval, 
		"wallpaper_photos": _wallpaper_photos, 
		"wallpaper_fill": _wallpaper_fill, 
		"changelog_seen": _changelog_seen, 
		"market_ratio": _market_ratio, 
		"ticket_ratio": _ticket_ratio, 
		"sfx_volume": _sfx_volume, 
		"music_volume": _music_volume, 
		"music_track": _music_track, 
		"music_shuffle": _music_shuffle, 
		"music_repeat": _music_repeat, 
		"choice_influence": _choice_influence, 
		"auto_send": _auto_send, 
		"achievement_pop": _achievement_pop, 
		"desktop_icons": _desktop_icons, 
		"crypto_widget": _crypto_widget, 
		"crypto_widget_shown": _crypto_widget_shown, 
		"dock_hidden": _dock_hidden, 
		"dock_order": _dock_order, 
	}











static func import_state(data: Dictionary) -> void :
	if data.is_empty(): return
	_load()
	_assign(data, false)
	_save()

static func _assign(value: Dictionary, with_auto_send: bool = true) -> void :
	_language = str(value.get("language", _language))
	_wallpaper = str(value.get("wallpaper", _wallpaper))
	_wallpaper_playlist = _strings(value.get("wallpaper_playlist", _wallpaper_playlist))
	_wallpaper_interval = int(value.get("wallpaper_interval", _wallpaper_interval))
	_wallpaper_photos = _strings(value.get("wallpaper_photos", _wallpaper_photos))
	_wallpaper_fill = bool(value.get("wallpaper_fill", _wallpaper_fill))
	_changelog_seen = str(value.get("changelog_seen", _changelog_seen))
	_market_ratio = float(value.get("market_ratio", _market_ratio))
	_ticket_ratio = float(value.get("ticket_ratio", _ticket_ratio))
	_sfx_volume = float(value.get("sfx_volume", _sfx_volume))
	_music_volume = float(value.get("music_volume", _music_volume))
	_music_track = str(value.get("music_track", _music_track))
	_music_shuffle = bool(value.get("music_shuffle", _music_shuffle))
	_music_repeat = str(value.get("music_repeat", _music_repeat))
	_choice_influence = bool(value.get("choice_influence", _choice_influence))
	if with_auto_send: _auto_send = bool(value.get("auto_send", _auto_send))
	_achievement_pop = bool(value.get("achievement_pop", _achievement_pop))
	_desktop_icons = value.get("desktop_icons", _desktop_icons).duplicate(true)
	_crypto_widget = value.get("crypto_widget", _crypto_widget).duplicate(true)
	_crypto_widget_shown = bool(value.get("crypto_widget_shown", _crypto_widget_shown))
	var hidden: Variant = value.get("dock_hidden", _dock_hidden)
	if hidden is Array:
		_dock_hidden = []
		for id in hidden:
			_dock_hidden.append(str(id))
	var order: Variant = value.get("dock_order", _dock_order)
	if order is Array:
		_dock_order = []
		for id in order:
			_dock_order.append(str(id))





static func forget_everything() -> void :
	_loaded = false
	_language = "fr"
	_wallpaper = DEFAULT_WALLPAPER
	_wallpaper_playlist = []
	_wallpaper_interval = 0
	_wallpaper_photos = []
	_wallpaper_fill = true
	_changelog_seen = ""
	_market_ratio = 0.18
	_ticket_ratio = 0.24
	_sfx_volume = 0.8
	_music_volume = 0.7
	_music_track = ""
	_music_shuffle = false
	_music_repeat = "all"
	_choice_influence = true
	_auto_send = false
	_achievement_pop = true
	_message_motion = true
	_reduced_effects = false
	_desktop_icons = {}
	_crypto_widget = {}
	_crypto_widget_shown = false
	_dock_hidden = []
	_dock_order = []

static func _save() -> void :
	var file: = FileAccess.open(path(), FileAccess.WRITE)
	if file != null:

		var stored: = export_state()
		stored["message_motion"] = _message_motion
		stored["reduced_effects"] = _reduced_effects
		file.store_string(JSON.stringify(stored, "\t"))

static func get_wallpaper_path() -> String:
	_load()
	if HalloweenTheme.enabled():
		return HalloweenTheme.wallpaper(bool(Engine.get_meta("ec_phone_mode", false)))


	if _wallpaper == DEFAULT_WALLPAPER and bool(Engine.get_meta("ec_phone_mode", false))\
	and ResourceLoader.exists(DEFAULT_PHONE_WALLPAPER):
		return DEFAULT_PHONE_WALLPAPER


	return _wallpaper if TextureProvider.texture_exists(_wallpaper) else DEFAULT_WALLPAPER

static func set_wallpaper_path(value: String) -> void : _load();_wallpaper = value;_save()
static func reset_wallpaper() -> void : set_wallpaper_path(DEFAULT_WALLPAPER)

static func get_changelog_seen() -> String: _load();return _changelog_seen
static func set_changelog_seen(version: String) -> void : _load();_changelog_seen = version;_save()

static func is_changelog_pending() -> bool:
	return get_changelog_seen() != str(ProjectSettings.get_setting("application/config/version", ""))

static func get_wallpaper_fill() -> bool: _load();return _wallpaper_fill
static func set_wallpaper_fill(fill: bool) -> void : _load();_wallpaper_fill = fill;_save()

static func wallpaper_stretch_mode() -> int:
	if HalloweenTheme.enabled(): return TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return TextureRect.STRETCH_KEEP_ASPECT_COVERED if get_wallpaper_fill() else TextureRect.STRETCH_KEEP_ASPECT_CENTERED



static func get_chosen_wallpaper() -> String: _load();return _wallpaper


const WALLPAPER_INTERVALS: Array[int] = [0, 10, 30, 60, 300, 3600]

static func get_wallpaper_playlist() -> Array:
	_load()
	var kept: Array = []
	for path in _wallpaper_playlist:
		if TextureProvider.texture_exists(str(path)): kept.append(str(path))
	return kept
static func set_wallpaper_playlist(paths: Array) -> void : _load();_wallpaper_playlist = _strings(paths);_save()
static func toggle_wallpaper_in_playlist(path: String) -> bool:
	_load()
	var listed: Array = _strings(_wallpaper_playlist)
	var added: = not listed.has(path)
	if added: listed.append(path)
	else: listed.erase(path)
	_wallpaper_playlist = listed
	_save()
	return added
static func get_wallpaper_interval() -> int: _load();return _wallpaper_interval
static func set_wallpaper_interval(seconds: int) -> void :
	_load()
	_wallpaper_interval = seconds if WALLPAPER_INTERVALS.has(seconds) else 0
	_save()

static func is_wallpaper_rotating() -> bool:
	return get_wallpaper_interval() > 0 and get_wallpaper_playlist().size() >= 2

static func get_wallpaper_photos() -> Array:
	_load()
	var kept: Array = []
	for path in _wallpaper_photos:
		if ResourceLoader.exists(str(path)): kept.append(str(path))
	return kept

static func remember_wallpaper_photo(path: String) -> void :
	_load()
	var listed: Array = _strings(_wallpaper_photos)
	if path.is_empty() or listed.has(path): return
	listed.append(path)
	_wallpaper_photos = listed
	_save()
static func forget_wallpaper_photo(path: String) -> void :
	_load()
	var listed: Array = _strings(_wallpaper_photos)
	listed.erase(path)
	_wallpaper_photos = listed
	var playlist: Array = _strings(_wallpaper_playlist)
	playlist.erase(path)
	_wallpaper_playlist = playlist
	_save()

static func _strings(value: Variant) -> Array:
	var out: Array = []
	if value is Array:
		for item in value:
			var text: = str(item)
			if not text.is_empty() and not out.has(text): out.append(text)
	return out

static func get_language_id() -> String: _load();return _normalized(_language)
static func set_language_id(value: String) -> void : _load();_language = _normalized(value);_save()






static func _normalized(value: String) -> String:
	var catalog: Script = load("res://src/services/text_catalog.gd")
	return catalog.canonical_language(value) if catalog != null else value
static func get_crypto_market_ratio() -> float: _load();return _market_ratio
static func set_crypto_market_ratio(value: float) -> void : _load();_market_ratio = clampf(value, 0.08, 0.35);_save()
static func get_crypto_ticket_ratio() -> float: _load();return _ticket_ratio
static func set_crypto_ticket_ratio(value: float) -> void : _load();_ticket_ratio = clampf(value, 0.08, 0.35);_save()
static func get_auto_send() -> bool: _load();return _auto_send
static func set_auto_send(value: bool) -> void : _load();_auto_send = value;_save()
static func achievement_pop_enabled() -> bool: _load();return _achievement_pop
static func set_achievement_pop_enabled(value: bool) -> void : _load();_achievement_pop = value;_save()
static func message_motion_enabled() -> bool: _load();return _message_motion
static func set_message_motion_enabled(value: bool) -> void : _load();_message_motion = value;_save()
static func reduced_effects() -> bool: _load();return _reduced_effects
static func set_reduced_effects(value: bool) -> void : _load();_reduced_effects = value;_save()

static func get_sfx_volume() -> float: _load();return _sfx_volume
static func set_sfx_volume(value: float) -> void : _load();_sfx_volume = clampf(value, 0.0, 1.0);_save()

static func get_music_volume() -> float: _load();return _music_volume
static func set_music_volume(value: float) -> void : _load();_music_volume = clampf(value, 0.0, 1.0);_save()
static func get_music_track() -> String: _load();return _music_track
static func set_music_track(value: String) -> void : _load();_music_track = value;_save()
static func get_music_shuffle() -> bool: _load();return _music_shuffle
static func set_music_shuffle(value: bool) -> void : _load();_music_shuffle = value;_save()
static func get_music_repeat() -> String: _load();return _music_repeat
static func set_music_repeat(value: String) -> void : _load();_music_repeat = value;_save()







static func get_crypto_widget_shown() -> bool: _load();return _crypto_widget_shown
static func set_crypto_widget_shown(value: bool) -> void : _load();_crypto_widget_shown = value;_save()

static func get_crypto_widget() -> Dictionary: _load();return _crypto_widget.duplicate(true)
static func set_crypto_widget(value: Dictionary) -> void : _load();_crypto_widget = value.duplicate(true);_save()

static func get_desktop_icon_slots() -> Dictionary:
	_load()
	var result: = {}
	for app_id in _desktop_icons:
		var parts: = str(_desktop_icons[app_id]).split(",")
		if parts.size() != 2: continue
		if not parts[0].is_valid_int() or not parts[1].is_valid_int(): continue
		result[str(app_id)] = Vector2i(int(parts[0]), int(parts[1]))
	return result

static func set_desktop_icon_slots(slots: Dictionary) -> void :
	_load()
	var stored: = {}
	for app_id in slots:
		var slot: Vector2i = slots[app_id]
		stored[str(app_id)] = "%d,%d" % [slot.x, slot.y]
	_desktop_icons = stored
	_save()

static func choice_influence_enabled() -> bool: _load();return _choice_influence
static func set_choice_influence_enabled(value: bool) -> void : _load();_choice_influence = value;_save()


static func get_dock_hidden() -> Array: _load();return _dock_hidden.duplicate()
static func is_dock_pinned(app_id: String) -> bool: _load();return not _dock_hidden.has(app_id)
static func set_dock_pinned(app_id: String, pinned: bool) -> void :
	_load()
	if pinned:
		_dock_hidden.erase(app_id)
	elif not _dock_hidden.has(app_id):
		_dock_hidden.append(app_id)
	_save()
static func get_dock_order() -> Array: _load();return _dock_order.duplicate()
static func set_dock_order(ids: Array) -> void :
	_load()
	_dock_order = []
	for id in ids:
		_dock_order.append(str(id))
	_save()
