class_name OsAppCatalog

const TextureProvider = preload("res://src/services/texture_provider.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const ICON_ROOT:= "res://assets/ui/icons/"

const APPS:= {
	"messages": {"title": "Messages", "icon": ICON_ROOT + "messages.png", "size": Vector2(1180, 900), "min_size": Vector2(440, 520), "accent": Color("35c66b"), "order": 0},
	"gallery": {"title": "Gallery", "icon": ICON_ROOT + "gallery.png", "size": Vector2(1080, 900), "min_size": Vector2(620, 620), "accent": Color("ff9500"), "order": 1},
	"quests": {"title": "Quests", "icon": ICON_ROOT + "quests.png", "size": Vector2(1180, 880), "min_size": Vector2(620, 520), "accent": Color("30d99a"), "order": 3},
	"settings": {"title": "Settings", "icon": ICON_ROOT + "settings.png", "size": Vector2(1100, 880), "min_size": Vector2(500, 620), "accent": Color("8e8e93"), "order": 4},
	"story_tree": {"title": "Story tree", "icon": ICON_ROOT + "story_tree.png", "size": Vector2(1120, 900), "min_size": Vector2(560, 620), "accent": Color("5856d6"), "order": 6},
	"wallet": {"title": "Wallet", "icon": ICON_ROOT + "wallet.png", "size": Vector2(1280, 860), "min_size": Vector2(880, 620), "accent": Color("5856d6"), "order": 7},
	"crypto": {"title": "Crypto", "icon": ICON_ROOT + "crypto.png", "size": Vector2(1520, 920), "min_size": Vector2(940, 620), "accent": Color("34c759"), "order": 8},
	"browser": {"title": "Browser", "icon": ICON_ROOT + "browser.png", "size": Vector2(1380, 900), "min_size": Vector2(900, 620), "accent": Color("4285f4"), "order": 9},
	"mail": {"title": "Mail", "icon": ICON_ROOT + "mail.png", "size": Vector2(1240, 860), "min_size": Vector2(720, 600), "accent": Color("60cdff"), "order": 10},
	"wixel": {"title": "Wixel", "icon": ICON_ROOT + "wixel.png", "size": Vector2(1620, 940), "min_size": Vector2(980, 640), "accent": Color("965de5"), "order": 11},
	"saves": {"title": "Saves", "icon": ICON_ROOT + "saves.png", "size": Vector2(1020, 900), "min_size": Vector2(560, 620), "accent": Color("2fb8a8"), "order": 12},

	"slutify": {"title": "Slutify", "icon": ICON_ROOT + "slutify.png", "size": Vector2(1180, 880), "min_size": Vector2(560, 600), "accent": Color("ff2e88"), "order": 13},
	"credits": {"title": "Credits", "icon": ICON_ROOT + "credits.png", "size": Vector2(720, 860), "min_size": Vector2(440, 560), "accent": Color("f2b03c"), "order": 14},
	"discord": {"title": "Discord", "icon": ICON_ROOT + "discord.png", "size": Vector2(720, 760), "min_size": Vector2(440, 520), "accent": Color("5865f2"), "order": 16},

	"achievements": {"title": "Achievements", "icon": ICON_ROOT + "achievements.png", "size": Vector2(860, 880), "min_size": Vector2(480, 560), "accent": Color("ffc94d"), "order": 17},

	"ghostlink": {"title": "GhostLink", "icon": ICON_ROOT + "ghostlink.png", "size": Vector2(960, 780), "min_size": Vector2(520, 540), "accent": Color("53f292"), "order": 18},

	"keyhole": {"title": "Keyhole", "icon": ICON_ROOT + "keyhole.png", "size": Vector2(980, 840), "min_size": Vector2(520, 580), "accent": Color("f5b942"), "order": 28},

	"novashop": {"title": "NovaShop", "icon": ICON_ROOT + "novashop.png", "size": Vector2(1180, 900), "min_size": Vector2(640, 620), "accent": Color("ff2e88"), "order": 19},

	"novacasino": {"title": "NovaCasino", "icon": ICON_ROOT + "novacasino.png", "size": Vector2(1020, 940), "min_size": Vector2(560, 640), "accent": Color("ffc45a"), "order": 20},

	"playtest": {"title": "Quest selector", "icon": ICON_ROOT + "playtest.png", "size": Vector2(900, 920), "min_size": Vector2(520, 620), "accent": Color("7de2b0"), "order": 21},

	"twerch": {"title": "Twerch", "icon": ICON_ROOT + "twerch.png", "size": Vector2(1280, 900), "min_size": Vector2(640, 620), "accent": Color("9147ff"), "order": 22},

	"wallpaper": {"title": "Wallpaper", "icon": ICON_ROOT + "wallpaper.png", "size": Vector2(1180, 900), "min_size": Vector2(760, 620), "accent": Color("a882ff"), "order": 23},

	"livestream": {"title": "Livestream", "icon": ICON_ROOT + "twerch.png", "size": Vector2(1280, 900), "min_size": Vector2(760, 620), "accent": Color("9147ff"), "order": 24},

	"path": {"title": "Path", "icon": ICON_ROOT + "path.png", "size": Vector2(1280, 860), "min_size": Vector2(820, 600), "accent": Color("b98cff"), "order": 27},

	"package_inspector": {"title": "Lobby Parcels", "icon": ICON_ROOT + "package_inspector.svg", "size": Vector2(1320, 960), "min_size": Vector2(720, 700), "accent": Color("c79359"), "order": 28},
	"image_viewer": {"title": "Images", "icon": "res://assets/ui/desktop/images.svg", "size": Vector2(820, 720), "min_size": Vector2(480, 420), "accent": Color("b58bf5"), "order": 26},
	"files": {"title": "Nova Files", "icon": "res://assets/ui/desktop/nova_files.svg", "size": Vector2(1100, 760), "min_size": Vector2(660, 500), "accent": Color("b58bf5"), "order": 25},
}
const IMAGE_WINDOW_PREFIX:= "image-viewer:"

static func is_image_window(id: String) -> bool: return id.begins_with(IMAGE_WINDOW_PREFIX)

## Visibility contract: single source of truth for desktop and phone.
## DeviceDirectory only stores which device apps are enabled; OsAppCatalog decides
## what that state means on each surface.
## - NEXT_UPDATE_APPS: catalog entries hidden on every surface until their update ships
##   (story_tree stays in DeviceDirectory.DEFAULT_APP_IDS so existing saves keep it).
## - DESKTOP_ACTIONS: desktop-only surfaces, always listed on desktop and never a phone
##   app nor a DeviceDirectory enabled_apps entry (files / Nova Files).
## - wallpaper is an explicit opt-in utility: catalog-visible on both surfaces, not in
##   DeviceDirectory.DEFAULT_APP_IDS, reachable from the desktop context menu and
##   Settings without being enabled, and listed as a tile only when a story enables it.
const NEXT_UPDATE_APPS:= ["story_tree"]
const DESKTOP_ACTIONS:= ["files"]

static func is_desktop_action(app_id: String) -> bool:
	return DESKTOP_ACTIONS.has(app_id)

static func is_app_visible(app_id: String, is_phone: bool = false) -> bool:
	if not has_app(app_id): return false
	if NEXT_UPDATE_APPS.has(app_id): return false
	if is_phone and is_desktop_action(app_id): return false
	return true

static func desktop_window_ids() -> Array:
	return visible_window_ids(false, true)

## Desktop/phone list of enabled catalog apps. Desktop actions are excluded here and
## appended at the end of desktop_window_ids() only, keeping their stable desktop slot
## and guaranteeing they never appear on phone or in device state.
static func visible_window_ids(is_phone: bool = false, include_desktop_actions: bool = false) -> Array:
	var device_directory: Node = Engine.get_main_loop().root.get_node_or_null("DeviceDirectory")
	var active: Dictionary = device_directory.applications_for_current_device() if device_directory != null else {}
	var ids:= ordered_ids().filter( func(id): return bool(active.get(id, false)) and is_app_visible(id, is_phone) and not is_desktop_action(id))
	if include_desktop_actions and not is_phone:
		for app_id in DESKTOP_ACTIONS:
			if is_app_visible(app_id, false) and not ids.has(app_id): ids.append(app_id)
	return ids

static func desktop_title(app_id: String) -> String:
	return DesktopOrganization.label(app_id, title(app_id))

const DEFAULT_SIZE:= Vector2(760, 900)
const DEFAULT_MIN_SIZE:= Vector2(440, 620)
const FALLBACK_ICON:= ICON_ROOT + "messages.png"
static var _icon_cache: Dictionary = {}

static func has_app(app_id: String) -> bool: return APPS.has(app_id)
static func get_app(app_id: String) -> Dictionary:
	return APPS.get("image_viewer" if is_image_window(app_id) else app_id, {})
static func ordered_ids(include_hidden: bool = false) -> Array:
	var ids:= APPS.keys().filter( func(id): return id != "image_viewer" and (include_hidden or is_app_visible(id)))
	ids.sort_custom( func(a, b): return int(APPS[a]["order"]) < int(APPS[b]["order"]))
	return ids
static func available_window_ids() -> Array:
	return visible_window_ids(false)
static func is_external(_app_id: String) -> bool: return false
static func title(app_id: String) -> String:
	if is_image_window(app_id): app_id = "image_viewer"
	var fallback:= str(get_app(app_id).get("title", app_id.capitalize()))
	return TextCatalog.translate(["app.%s" % app_id], fallback, UiPreferences.get_language_id())
static func window_size(app_id: String) -> Vector2: return get_app(app_id).get("size", DEFAULT_SIZE)
static func min_size(app_id: String) -> Vector2: return get_app(app_id).get("min_size", DEFAULT_MIN_SIZE)
static func accent(app_id: String) -> Color: return get_app(app_id).get("accent", OsTheme.ACCENT)
static func icon(app_id: String) -> Texture2D:
	var path:= str(get_app(app_id).get("icon", FALLBACK_ICON))
	if not _icon_cache.has(path):
		_icon_cache[path] = TextureProvider.load_texture(path)
	return _icon_cache[path]
