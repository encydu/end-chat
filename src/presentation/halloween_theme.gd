class_name HalloweenTheme
extends RefCounted



const ROOT: = "res://assets/themes/halloween/"
const AMBER: = Color("ffb65c")
const EMBER: = Color("ee8745")
const MIST: = Color("b1ead5")
const PORTRAITS: = ["lucia", "nier", "ruth"]

static func enabled() -> bool:
	return bool(DesktopAppearanceSettings.state().get("halloween", false))

static func wallpaper(phone: bool = false) -> String:
	return ROOT + ("phone-night.png" if phone else "desktop-night.png")

static func color(value: Color) -> Color:
	if value.a == 0.0: return value

	if value.s < 0.045:
		if value.v > 0.02 and value.v < 0.3:
			return Color.from_hsv(0.925, 0.3, value.v, value.a)
		return value
	if value.h < 0.58 or value.h > 0.9: return value
	if value.v < 0.37:


		return Color.from_hsv(0.925, clampf(value.s * 0.75, 0.3, 0.55), value.v * 0.86, value.a)
	return Color.from_hsv(0.075, minf(value.s * 0.82, 0.82), value.v, value.a)

static func texture(original: Texture2D) -> Texture2D:
	if not enabled() or original == null: return original
	if original is GradientTexture2D and original.gradient != null:
		var colors: PackedColorArray = original.gradient.colors
		var changed: = false
		for index in colors.size():
			var mapped: = color(colors[index])
			changed = changed or mapped != colors[index]
			colors[index] = mapped
		if not changed: return original
		var copy: = original.duplicate() as GradientTexture2D
		copy.gradient = original.gradient.duplicate()
		copy.gradient.colors = colors
		return copy
	var source: = original.resource_path
	var replacement: = ""
	if source.begins_with("res://assets/ui/icons/") or source.begins_with("res://assets/app_icons/"):
		replacement = ROOT + "icons/" + source.get_file().get_basename() + ".svg"
	elif source.begins_with("res://assets/ui/desktop/"):
		replacement = ROOT + "icons/" + source.get_file()
	elif source.begins_with("res://assets/quests/chars/"):
		replacement = ROOT + "portraits/" + source.get_file()
	elif source == "res://assets/ui/backgrounds/onboarding.png":
		replacement = wallpaper(bool(Engine.get_meta("ec_phone_mode", false)))
	if replacement.is_empty() or not ResourceLoader.exists(replacement): return original
	return load(replacement) as Texture2D

static func install(owner: Control, skip_shells: bool = false) -> OsAppAppearance:
	var layer: = OsAppAppearance.new()
	layer.name = "SeasonalAppearance"
	layer.palette_only = true
	layer.seasonal_only = true
	layer.skip_shells = skip_shells
	owner.add_child(layer)
	layer.attach(owner)
	return layer

static func add_trim(owner: Control, reserved_right: float = 0.0) -> void :
	var trim: = HalloweenTrim.new()
	trim.reserved_right = reserved_right
	owner.add_child(trim)
	owner.move_child(trim, 0)



static func add_title_trim(row: HBoxContainer) -> void :
	var trim: = HalloweenTrim.new()
	trim.layout_slot = true
	row.add_child(trim)

static func add_header_wash(owner: Control) -> void :
	var wash: = HalloweenTrim.new()
	wash.background_only = true
	owner.add_child(wash)
	owner.move_child(wash, 0)
