class_name DesktopAppearanceSettings
extends RefCounted



class Events extends RefCounted:
	signal changed

const SEASONAL_RELEASE: = "normal-1.0.0"
const DEFAULTS: = {"theme": "violet", "icons": 85, "dock": 100, "titles": 100, "top_bar": 100, "halloween": false, "seasonal_release": SEASONAL_RELEASE}
const THEMES: = ["violet", "midnight", "lagoon", "rose", "amber", "graphite"]
const HUES: = {"midnight": 0.6, "lagoon": 0.47, "rose": 0.93, "amber": 0.075, "graphite": 0.61}
const LIMITS: = {"icons": Vector2i(70, 130), "dock": Vector2i(70, 140), "titles": Vector2i(80, 140), "top_bar": Vector2i(80, 130)}
static var events: = Events.new()
static var _loaded: = false
static var _state: Dictionary = DEFAULTS.duplicate()

static func path() -> String: return UserPaths.file("desktop-appearance-v1.json")

static func state() -> Dictionary:
	if not _loaded:
		_loaded = true
		var data: Variant = JsonDocument.read_optional(path())
		if not data is Dictionary: data = JsonDocument.read_optional(path() + ".bak")
		_state = normalize(data if data is Dictionary else {})


		if not data is Dictionary or data.get("seasonal_release", "") != SEASONAL_RELEASE:
			_write_state(_state)
	return _state.duplicate()

static func normalize(value: Dictionary) -> Dictionary:
	var result: = DEFAULTS.duplicate()
	if value.get("seasonal_release", "") == SEASONAL_RELEASE and value.get("halloween") is bool:
		result.halloween = value.halloween
	if str(value.get("theme", "")) in THEMES: result.theme = str(value.theme)
	for key in LIMITS:
		var number: Variant = value.get(key, DEFAULTS[key])
		if number is float or number is int:
			if is_finite(float(number)):
				result[key] = clampi(roundi(float(number) / 5.0) * 5, LIMITS[key].x, LIMITS[key].y)
	return result

static func update(values: Dictionary) -> bool:
	var wanted: = state()
	wanted.merge(values, true)
	wanted = normalize(wanted)
	if wanted == _state: return true
	if not _write_state(wanted): return false
	_state = wanted
	events.changed.emit()
	return true

static func _write_state(wanted: Dictionary) -> bool:
	var pending: = path() + ".pending"
	var file: = FileAccess.open(pending, FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(wanted, "\t"))
	file.flush()
	var ok: = file.get_error() == OK
	file.close()
	if not ok: return false
	if FileAccess.file_exists(path()):
		if DirAccess.copy_absolute(path(), path() + ".bak") != OK: return false
	if DirAccess.rename_absolute(pending, path()) != OK: return false
	return true

static func scale_for(key: String) -> float: return float(state().get(key, 100)) / 100.0
static func title_height() -> float: return (58.0 if state().halloween else 44.0) * scale_for("titles")
static func top_height() -> float: return (50.0 if state().halloween else 42.0) * scale_for("top_bar")
static func dock_reserve() -> float: return 62.0 * scale_for("dock") + 32.0

static func color(value: Color, theme: String = "") -> Color:
	if theme.is_empty() and bool(state().halloween): return HalloweenTheme.color(value)
	if theme.is_empty(): theme = str(state().theme)


	if theme == "violet" or not HUES.has(theme) or value.s < 0.045 or value.h < 0.67 or value.h > 0.87:
		return value
	var saturation: = value.s * (0.12 if theme == "graphite" else (0.78 if theme in ["rose", "amber", "lagoon"] else 0.95))
	return Color.from_hsv(fposmod(float(HUES[theme]) + (value.h - 0.73) * 0.2, 1.0), saturation, value.v, value.a)

static func background_color(value: Color) -> Color:
	var mapped: = color(value)
	if mapped == value or value.a < 0.5: return mapped


	while mapped.srgb_to_linear().get_luminance() > 0.18:
		mapped = mapped.darkened(0.05)
	return mapped

static func add_palette(owner: Control, excluded: Array[Node] = []) -> OsAppAppearance:
	var appearance: = OsAppAppearance.new()
	appearance.palette_only = true
	appearance.excluded_roots = excluded
	owner.add_child(appearance)
	appearance.attach(owner)
	return appearance
