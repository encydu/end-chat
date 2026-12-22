class_name DesktopImageLibrary
extends RefCounted










const LOCATION: = "images"
const CARDS: = "cards"
const PREFIX: = "photo:"
const CARD_PREFIX: = "card:"
const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
static var _thumbs: Dictionary = {}

static func engine() -> StoryEngine:
	return Engine.get_meta("ec_story_engine") as StoryEngine if Engine.has_meta("ec_story_engine") else null

static func shop() -> NovaShop:
	return Engine.get_meta("ec_nova_shop") as NovaShop if Engine.has_meta("ec_nova_shop") else null

static func is_photo(id: String) -> bool:
	return id.begins_with(PREFIX)

static func is_card(id: String) -> bool:
	return id.begins_with(CARD_PREFIX)


static func is_virtual_location(id: String) -> bool:
	return id == LOCATION or id == CARDS


static func is_image(id: String) -> bool:
	return is_photo(id) or is_card(id)

static func record(id: String) -> Dictionary:
	if is_card(id): return _card_record(id)
	var story: = engine()
	if story == null or not is_photo(id): return {}
	var key: = id.trim_prefix(PREFIX)
	if not story.unlocked_media.has(key): return {}
	var value: = story.repository.get_media(key)
	if value.is_empty() or TextureProvider.is_video(value): return {}
	return value




static func _card_record(id: String) -> Dictionary:
	var store: = shop()
	if store == null: return {}
	var item_id: = id.trim_prefix(CARD_PREFIX)
	var item: Dictionary = store.item(item_id)
	if item.is_empty() or not bool(item.get("owned", false)): return {}
	if not store.has_texture(item_id):
		store.texture_for(item_id)
		return {}
	return {"id": item_id, "card": true, "title": str(item.get("title", "")), 
		"rarity": str(item.get("rarity", "")), "character": str(item.get("character", ""))}

static func items() -> Array:
	var result: Array = []
	var story: = engine()
	if story == null: return result
	for key in story.unlocked_media:
		var id: = PREFIX + str(key)
		if not record(id).is_empty() and not result.has(id): result.append(id)
	return result

static func card_items() -> Array:
	var result: Array = []
	var store: = shop()
	if store == null: return result
	for raw in store.owned_items():
		var id: = CARD_PREFIX + str((raw as Dictionary).get("id", ""))
		if not record(id).is_empty() and not result.has(id): result.append(id)
	return result

static func filename(id: String) -> String:
	var data: = record(id)
	if data.is_empty(): return ""
	var title: = ""
	if is_card(id):


		title = ("%s · %s" % [str(data.get("title", "")), _rarity_label(str(data.get("rarity", "")))]).validate_filename().strip_edges()
	else:
		title = TextCatalog.content_field(data, "title", str(data.get("path", "")).get_file().get_basename()).validate_filename().strip_edges()
	if title.is_empty(): title = "Image"
	return title if title.to_lower().ends_with(".png") else title + ".png"

static func _rarity_label(rarity: String) -> String:
	var store: = shop()
	if store != null:
		for raw in store.rarities:
			if str((raw as Dictionary).get("id", "")) == rarity: return str((raw as Dictionary).get("label", rarity.capitalize()))
	return rarity.capitalize()

static func signature() -> String:
	var story: = engine()
	if story == null: return ""
	return "%s:%s:%s:%s" % [story.get_instance_id(), story.unlocked_media.hash(), story.repository.media.hash(), card_items().size()]

static func texture(id: String) -> Texture2D:
	var data: = record(id)
	if data.is_empty(): return null
	if is_card(id): return shop().texture_for(str(data.get("id", "")))
	return TextureProvider.load_texture(str(data.get("path", "")))

static func thumbnail(id: String) -> Texture2D:
	var data: = record(id)
	if data.is_empty(): return null
	var path: = str(data.get("path", "")) if not is_card(id) else id
	var key: = "%s:%s" % [engine().get_instance_id() if engine() != null else 0, path]
	if _thumbs.has(key): return _thumbs[key]
	var source: Texture2D = null
	if is_card(id): source = texture(id)
	elif not path.is_empty() and ResourceLoader.exists(path): source = load(path) as Texture2D
	if source == null: return null

	var pixels: = source.get_image()
	if pixels == null or pixels.is_empty(): return null
	if pixels.is_compressed() and pixels.decompress() != OK: return null
	var ratio: = minf(1.0, 128.0 / maxf(pixels.get_width(), pixels.get_height()))
	pixels.resize(maxi(1, roundi(pixels.get_width() * ratio)), maxi(1, roundi(pixels.get_height() * ratio)), Image.INTERPOLATE_BILINEAR)
	var result: = ImageTexture.create_from_image(pixels)
	_thumbs[key] = result
	while _thumbs.size() > 160: _thumbs.erase(_thumbs.keys()[0])
	return result
