extends Node
class_name NovaShop

# Toko lokal: katalog dibangun dari media cerita, tanpa server.
# Saldo memakai NovaCoin lokal.

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const StoryContextScript = preload("res://src/services/story_context.gd")

const ALL:= "all"
const STORY_PATH:= "res://content/stories/lucia_pilihan_sendiri/media.json"
const FREE_DAY_KEY:= "free_day"
const SECONDS_PER_DAY:= 86400

signal catalog_changed
signal purchase_finished(ok: bool, message: String, item_id: String)
signal pull_finished(ok: bool, message: String, cards: Array)
signal sale_finished(ok: bool, message: String, amount: int)
signal image_ready(item_id: String)
signal asset_ready(asset: String)

var coin: NovaCoin

var items: Array = []
var offers: Array = []
var rarities: Array = []
var prices: Dictionary = {}
var pull_price:= 100
var sell_price:= 20
var selling:= false
var odds: Dictionary = {"commune": 60, "rare": 25, "epique": 12, "legendaire": 3}
var characters: Array = []
var balance:= 0
var linked:= true
var holder:= ""
var reachable:= true
var loading:= false
var buying:= ""
var last_duplicate:= false
var last_pull: Array = []
var multi_pull: Array = [1, 5]
# Read-only view: the free pull is available when the current story day has not
# consumed it yet (state stored in the shop save as "free_day"). An explicit
# assignment is kept as an override for the UI probes that preview both states
# (tools/probe_novashop_legibility.gd); production code never assigns it.
var _free_override: Variant = null
var free_available: bool:
	get:
		if _free_override != null:
			return bool(_free_override)
		return _free_available()
	set(value):
		_free_override = value
var decodes:= 0

var _textures: Dictionary = {}
var _media_paths: Dictionary = {}
var _state: Dictionary = {}
var _loaded:= false

static func cache_dir() -> String:
	return UserPaths.directory("shop")

static func cache_path(item_id: String) -> String:
	return _media_path(item_id)

static func _media_path(item_id: String) -> String:
	var root:= "res://content/stories/lucia_pilihan_sendiri/media/"
	for ext in [".jpg", ".png"]:
		var candidate: String = root + item_id + str(ext)
		if FileAccess.file_exists(candidate):
			return candidate
	return ""

static func _state_path() -> String:
	return UserPaths.file("novashop.json")

func _ready() -> void:
	_load_state()
	load_catalog()

func _load_state() -> void:
	if not FileAccess.file_exists(_state_path()):
		return
	var file:= FileAccess.open(_state_path(), FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_state = parsed

func _save_state() -> void:
	var file:= FileAccess.open(_state_path(), FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_state))
	file.close()

func load_catalog() -> void:
	if loading:
		return
	loading = true
	items = []
	_media_paths = {}
	rarities = [
		{"id": "commune", "label": "Commune", "color": "aab4c3", "rank": 3},
		{"id": "rare", "label": "Rare", "color": "4da3ff", "rank": 2},
		{"id": "epique", "label": "Épique", "color": "b06cff", "rank": 1},
		{"id": "legendaire", "label": "Legendary", "color": "ffbf3f", "rank": 0},
	]
	prices = {"commune": 100, "rare": 250, "epique": 600, "legendaire": 1500}
	pull_price = 100
	sell_price = 20
	characters = []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(STORY_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		var media: Variant = (parsed as Dictionary).get("media", {})
		if typeof(media) == TYPE_DICTIONARY:
			for item_id in (media as Dictionary):
				var record: Dictionary = (media as Dictionary)[item_id]
				var character:= str(record.get("collection", "Lucia")).to_lower()
				if not characters.has(character):
					characters.append(character)
				var path:= str(record.get("path", ""))
				_media_paths[str(item_id)] = path
				var owned:= bool((_state.get("owned", {}) as Dictionary).get(str(item_id), false))
				var dupes:= int((_state.get("dupes", {}) as Dictionary).get(str(item_id), 0))
				items.append({
					"id": str(item_id),
					"title": str(record.get("title", item_id)),
					"character": character,
					"rarity": _rarity_of(str(item_id)),
					"owned": owned,
					"dupes": dupes,
				})
	offers = _offers_from_characters()
	linked = true
	reachable = true
	balance = coin.balance if coin != null else 0
	loading = false
	catalog_changed.emit()

func _rarity_of(item_id: String) -> String:
	if item_id.contains("nue"):
		return "legendaire"
	if item_id.contains("nuit") or item_id.contains("biblio"):
		return "epique"
	if item_id.contains("blouse") or item_id.contains("cuisine"):
		return "rare"
	return "commune"

func _offers_from_characters() -> Array:
	var out: Array = []
	if items.is_empty():
		return out
	out.append({"id": ALL, "kind": "mixed", "title": "", "tint": "", "image": "",
		"price": pull_price, "free_ok": true, "characters": characters.duplicate()})
	for name in characters:
		if items_of(str(name)).is_empty():
			continue
		out.append({"id": str(name), "kind": "character", "title": "", "tint": "", "image": "",
			"price": pull_price, "free_ok": true, "characters": [str(name)]})
	return out

func offer_of(offer_id: String) -> Dictionary:
	for entry in offers:
		if str(entry.get("id", "")) == offer_id:
			return entry
	return {}

func offer_items(offer: Dictionary) -> Array:
	var pool: Array = []
	for name in offer.get("characters", []):
		pool.append(str(name))
	if pool.is_empty():
		return []
	return items.filter( func(entry: Dictionary) -> bool: return pool.has(str(entry.get("character", ""))))

func offer_remaining(offer: Dictionary) -> int:
	return offer_items(offer).filter( func(entry: Dictionary) -> bool: return not bool(entry.get("owned", false))).size()

func offer_price(offer: Dictionary) -> int:
	if offer.has("price"):
		return int(offer.get("price", pull_price))
	return pull_price

func pull_cost(offer: Dictionary, count: int = 1) -> int:
	return offer_price(offer) * count

func offers_count(count: int) -> bool:
	return multi_pull.has(count)

func offer_takes_free(offer: Dictionary) -> bool:
	return bool(offer.get("free_ok", true))

func free_day_used() -> int:
	return int(_state.get(FREE_DAY_KEY, 0))

func _free_available() -> bool:
	return StoryContextScript.get_story_day() != free_day_used()

func free_seconds_left() -> int:
	if _free_available():
		return 0
	return _seconds_until_next_story_day()

func _seconds_until_next_story_day() -> int:
	var clock:= StoryContextScript.story_time()
	if clock.is_empty():
		var now:= Time.get_time_dict_from_system()
		return maxi(0, SECONDS_PER_DAY - (int(now.hour) * 3600 + int(now.minute) * 60 + int(now.second)))
	var parts:= clock.split(":")
	if parts.size() < 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return SECONDS_PER_DAY
	var minutes:= clampi(int(parts[0]), 0, 23) * 60 + clampi(int(parts[1]), 0, 59)
	return maxi(0, SECONDS_PER_DAY - minutes * 60)

func item(item_id: String) -> Dictionary:
	for entry in items:
		if str(entry.get("id", "")) == item_id:
			return entry
	return {}

func owned_items() -> Array:
	return items.filter( func(entry: Dictionary) -> bool: return bool(entry.get("owned", false)))

func price_of(rarity: String) -> int:
	return int(prices.get(rarity, 0))

func items_of(character: String) -> Array:
	if character == ALL:
		return items.duplicate()
	return items.filter( func(entry: Dictionary) -> bool: return str(entry.get("character", "")) == character)

func dupes_of(item_id: String) -> int:
	return int(item(item_id).get("dupes", 0))

func duplicates_total(character: String = "") -> int:
	var total:= 0
	for entry in items:
		if character.is_empty() or str(entry.get("character", "")) == character:
			total += int(entry.get("dupes", 0))
	return total

func duplicates_value(character: String = "") -> int:
	return duplicates_total(character) * sell_price

func duplicates_of(chars: Array) -> int:
	if chars.is_empty():
		return duplicates_total()
	var total:= 0
	for name in chars:
		if not str(name).is_empty():
			total += duplicates_total(str(name))
	return total

func remaining_of(character: String) -> int:
	return items_of(character).filter( func(entry: Dictionary) -> bool: return not bool(entry.get("owned", false))).size()

func pull(offer_id: String, use_free:= false, count:= 1) -> void:
	if not buying.is_empty():
		return
	var offer: Dictionary = offer_of(offer_id)
	if offer.is_empty():
		_pull_failed(TextCatalogScript.ui_text("novashop.err_refused", "Pull refused: %s") % offer_id)
		return
	if not offers_count(count) or (use_free and count > 1) or (use_free and not offer_takes_free(offer)):
		_pull_failed(TextCatalogScript.ui_text("novashop.err_refused", "Pull refused: %s") % ("x%d" % count))
		return
	var free_pull:= use_free
	if free_pull and not _free_available():
		_pull_failed(TextCatalogScript.ui_text("novashop.err_free_used", "Today's free pull is already taken. Come back tomorrow!"))
		return
	var cost:= 0 if free_pull else pull_cost(offer, count)
	if not free_pull and (coin == null or coin.balance < cost):
		_pull_failed(TextCatalogScript.ui_text("novashop.err_short", "You don't have enough NovaCoins for this pull."))
		return
	buying = offer_id
	if cost > 0:
		coin.add(-cost)
	var pool: Array = offer_items(offer)
	var cards: Array = []
	for i in count:
		if pool.is_empty():
			break
		var picked: Dictionary = _weighted_pick(pool)
		var item_id:= str(picked.get("id", ""))
		var entry: Dictionary = item(item_id)
		var was_owned:= bool(entry.get("owned", false))
		if was_owned:
			entry["dupes"] = int(entry.get("dupes", 0)) + 1
		else:
			entry["owned"] = true
		_state["owned"] = _owned_map()
		_state["dupes"] = _dupes_map()
		_save_state()
		cards.append({"id": item_id, "title": str(entry.get("title", "")), "rarity": str(entry.get("rarity", "")),
			"character": str(entry.get("character", "")), "duplicate": was_owned,
			"dupes": int(entry.get("dupes", 0))})
	buying = ""
	balance = coin.balance if coin != null else 0
	last_pull = cards
	last_duplicate = bool(cards[0].get("duplicate", false)) if not cards.is_empty() else false
	if free_pull and not cards.is_empty():
		_state[FREE_DAY_KEY] = StoryContextScript.get_story_day()
		_save_state()
	for won in cards:
		_count_pull(won, free_pull)
	catalog_changed.emit()
	var first: Dictionary = cards[0] if not cards.is_empty() else {}
	var message:= ""
	if cards.size() > 1:
		var fresh:= cards.filter( func(card: Dictionary) -> bool: return not bool(card.get("duplicate", false))).size()
		message = TextCatalogScript.ui_text("novashop.won_many", "%d cards pulled: %d new, %d duplicates.") % [cards.size(), fresh, cards.size() - fresh]
	elif last_duplicate:
		message = TextCatalogScript.ui_text("novashop.won_dupe", "Duplicate: “%s” is already in your collection.") % str(first.get("title", ""))
	else:
		message = TextCatalogScript.ui_text("novashop.won", "It's yours! “%s” joins your collection.") % str(first.get("title", ""))
	pull_finished.emit(true, message, cards)
	purchase_finished.emit(true, message, str(first.get("id", "")))

func _weighted_pick(pool: Array) -> Dictionary:
	var total:= 0
	for entry in pool:
		total += int(odds.get(str((entry as Dictionary).get("rarity", "commune")), 1))
	var roll:= randi() % maxi(total, 1)
	var acc:= 0
	for entry in pool:
		acc += int(odds.get(str((entry as Dictionary).get("rarity", "commune")), 1))
		if roll < acc:
			return entry
	return pool[0]

func _owned_map() -> Dictionary:
	var out:= {}
	for entry in items:
		if bool(entry.get("owned", false)):
			out[str(entry.get("id", ""))] = true
	return out

func _dupes_map() -> Dictionary:
	var out:= {}
	for entry in items:
		if int(entry.get("dupes", 0)) > 0:
			out[str(entry.get("id", ""))] = int(entry.get("dupes", 0))
	return out

func _pull_failed(message: String) -> void:
	pull_finished.emit(false, message, [])
	purchase_finished.emit(false, message, "")

func _count_pull(won: Dictionary, use_free: bool) -> void:
	AchievementsScript.bump("shop_pulls")
	if use_free: AchievementsScript.bump("shop_free_pulls")
	if str(won.get("rarity", "")) == "legendaire": AchievementsScript.bump("shop_legendaries")
	var character:= str(won.get("character", ""))
	if not character.is_empty() and character != ALL and not items_of(character).is_empty() and remaining_of(character) == 0:
		AchievementsScript.record_max("shop_collections_complete", 1)

func sell_duplicates(item_id: String = "") -> void:
	await _sell([] if item_id.is_empty() else [item_id])

func sell_duplicates_of(chars: Array) -> void:
	if _covers_catalog(chars):
		await _sell([])
		return
	var targets: Array = []
	for entry in items:
		if chars.has(str(entry.get("character", ""))) and int(entry.get("dupes", 0)) > 0:
			targets.append(str(entry.get("id", "")))
	if targets.is_empty():
		if not selling:
			sale_finished.emit(false, TextCatalogScript.ui_text("novashop.err_sell_none", "No duplicate to sell."), 0)
		return
	await _sell(targets)

func _covers_catalog(chars: Array) -> bool:
	if chars.is_empty():
		return true
	for entry in items:
		if not chars.has(str(entry.get("character", ""))):
			return false
	return true

func _sell(targets: Array) -> void:
	if selling:
		return
	selling = true
	var amount:= 0
	for entry in items:
		var item_id:= str(entry.get("id", ""))
		if not targets.is_empty() and not targets.has(item_id):
			continue
		var dupes:= int(entry.get("dupes", 0))
		if dupes <= 0:
			continue
		entry["dupes"] = 0
		amount += dupes * sell_price
	selling = false
	if amount <= 0:
		sale_finished.emit(false, TextCatalogScript.ui_text("novashop.err_sell_none", "No duplicate to sell."), 0)
		return
	if coin != null:
		coin.add(amount)
	balance = coin.balance if coin != null else 0
	_state["dupes"] = _dupes_map()
	_save_state()
	AchievementsScript.bump("shop_dupes_sold")
	catalog_changed.emit()
	sale_finished.emit(true, TextCatalogScript.ui_text("novashop.sold", "Sold! +%s NovaCoins added to your balance.") % NovaCoinScript.format_amount(amount), amount)

func texture_for(item_id: String) -> Texture2D:
	if _textures.has(item_id):
		return _textures[item_id]
	var path: String = str(_media_paths.get(item_id, ""))
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var texture:= _load_texture(path)
	if texture != null:
		_textures[item_id] = texture
	return texture

func has_texture(item_id: String) -> bool:
	return _textures.has(item_id) or not str(_media_paths.get(item_id, "")).is_empty()

func fetch_image(item_id: String) -> bool:
	if _textures.has(item_id):
		return true
	var path: String = str(_media_paths.get(item_id, ""))
	return not path.is_empty() and FileAccess.file_exists(path)

func _load_texture(path: String) -> Texture2D:
	decodes += 1
	var image:= Image.new()
	if image.load(path) != OK or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)

func asset_texture(asset: String) -> Texture2D:
	return null
