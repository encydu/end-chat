class_name HalloweenBackdrop
extends TextureRect

func _ready() -> void :
	name = "HalloweenBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modulate = Color(1, 1, 1, 0.42)
	DesktopAppearanceSettings.events.changed.connect(_refresh)
	_refresh()

func _refresh() -> void :
	visible = HalloweenTheme.enabled()
	if visible: texture = load(HalloweenTheme.wallpaper(bool(Engine.get_meta("ec_phone_mode", false)))) as Texture2D
