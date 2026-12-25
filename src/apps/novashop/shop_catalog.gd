extends RefCounted
## NovaShop catalogue / rarity / text helpers, extracted verbatim from nova_shop_screen.gd.
## Pure lookups receive the screen as `host` and the data tables (CHARS, RARITIES,
## RARITY_ORDER) from the screen so the tables stay owned by nova_shop_screen.gd.

const DIM:= Color("a49bb0")

static func offer_characters(offer: Dictionary) -> Array:
	var out: Array = []
	for name in offer.get("characters", []):
		out.append(str(name))
	return out

static func offer_name(host: NovaShopScreen, offer: Dictionary) -> String:
	var written:= offer_title(offer)
	if not written.is_empty():
		return written
	return host._char_name(str(offer.get("id", "")))

static func offer_title(offer: Dictionary) -> String:
	var title:= str(offer.get("title", ""))
	var found:= countdown_suffix(title)
	if found == null or not bool(offer.get("free_ok", true)):
		return title
	var name:= title.substr(0, found.get_start()).strip_edges()
	var id:= str(offer.get("id", ""))
	if str(offer.get("kind", "character")) != "custom" and not id.is_empty() and name == id.substr(0, 1).to_upper() + id.substr(1):
		return ""
	return name

static var _countdown_re: RegEx
static func countdown_suffix(title: String) -> RegExMatch:
	if _countdown_re == null:
		_countdown_re = RegEx.create_from_string("\\s*·\\s*(\\d+)\\s*([hm])$")
	return _countdown_re.search(title)

static func wait_text(host: NovaShopScreen, seconds: int) -> String:
	if seconds >= 3600:
		return host._t_("novashop.wait_hours", "%d h") % int(seconds / 3600)
	return host._t_("novashop.wait_minutes", "%d min") % maxi(1, int(seconds / 60))

static func char_name(host: NovaShopScreen, chars: Array, character: String) -> String:
	if character == NovaShop.ALL:
		return host._t_("novashop.mixed_name", "All the girls")
	for char_data in chars:
		if str(char_data["id"]) == character:
			return str(char_data["name"])
	return character.capitalize()

static func char_tint(chars: Array, character: String) -> Color:
	if character == NovaShop.ALL:
		return Color("c9a8ff")
	for char_data in chars:
		if str(char_data["id"]) == character:
			return char_data["tint"]
	return Color("c9a8ff")

static func char_rank(host: NovaShopScreen, chars: Array, id: String) -> int:
	var order: Array = host.shop.characters if host.shop != null and not host.shop.characters.is_empty() else []
	if order.is_empty():
		for entry in chars:
			order.append(str(entry["id"]))
	var index:= order.find(id)
	return index if index >= 0 else order.size()

static func offer_tint(host: NovaShopScreen, chars: Array, offer: Dictionary) -> Color:
	var written:= str(offer.get("tint", ""))
	if written.is_valid_html_color():
		return Color(written)
	var names:= offer_characters(offer)
	if names.size() == 1:
		return char_tint(chars, names[0])
	return char_tint(chars, str(offer.get("id", "")))

static func rarity_meta(host: NovaShopScreen, rarities: Dictionary, rarity: String) -> Dictionary:
	for raw in (host.shop.rarities if host.shop != null else []):
		var entry:= raw as Dictionary
		if str(entry.get("id", "")) != rarity:
			continue
		var color_text:= str(entry.get("color", ""))
		return {
			"color": Color(color_text) if color_text.is_valid_html_color() else DIM,
			"label": str(entry.get("label", rarity.capitalize())),
			"rank": int(entry.get("rank", 9)),
		}
	if rarities.has(rarity):
		var known: Dictionary = rarities[rarity]
		return {"color": known["color"], "label": str(known["fallback"]), "rank": int(known["rank"])}
	return {"color": DIM, "label": rarity.capitalize(), "rank": 9}

static func rarity_color(host: NovaShopScreen, rarities: Dictionary, rarity: String) -> Color:
	return rarity_meta(host, rarities, rarity)["color"]

static func rarity_label(host: NovaShopScreen, rarities: Dictionary, rarity: String) -> String:
	if rarities.has(rarity):
		var known: Dictionary = rarities[rarity]
		return host._t_(str(known["key"]), str(known["fallback"]))
	return str(rarity_meta(host, rarities, rarity)["label"])

static func offer_odds(host: NovaShopScreen, offer: Dictionary) -> Array:
	var present: Dictionary = {}
	for entry in host.shop.offer_items(offer):
		present[str((entry as Dictionary).get("rarity", ""))] = true
	var total:= 0
	for rarity in host._rarity_order():
		if present.has(rarity):
			total += int(host.shop.odds.get(rarity, 0))
	if total <= 0:
		return []
	var out: Array = []
	for rarity in host._rarity_order():
		if not present.has(rarity):
			continue
		var chance:= int(host.shop.odds.get(rarity, 0))
		if chance <= 0:
			continue
		out.append({"rarity": rarity, "percent": int(roundf(100.0 * float(chance) / float(total)))})
	return out

static func rarity_order(host: NovaShopScreen, rarities: Dictionary, rarity_default: Array) -> Array:
	var out: Array = []
	for raw in (host.shop.rarities if host.shop != null else []):
		out.append(str((raw as Dictionary).get("id", "")))
	if out.is_empty():
		return rarity_default.duplicate()
	out.sort_custom( func(a: String, b: String) -> bool:
		return int(rarity_meta(host, rarities, a)["rank"]) > int(rarity_meta(host, rarities, b)["rank"]))
	return out

static func sorted_items(host: NovaShopScreen, chars: Array, rarities: Dictionary, offer: Dictionary) -> Array:
	var ranks: Dictionary = {}
	var names: Dictionary = {}
	var keyed: Array = []
	for raw in (host.shop.offer_items(offer) if host.shop != null else []):
		var item: Dictionary = raw
		var r:= str(item.get("rarity", ""))
		if not ranks.has(r):
			ranks[r] = int(rarity_meta(host, rarities, r)["rank"])
		var c:= str(item.get("character", ""))
		if not names.has(c):
			names[c] = char_rank(host, chars, c)
		keyed.append([0 if bool(item.get("owned", false)) else 1, int(ranks[r]), int(names[c]), str(item.get("title", "")), item])
	keyed.sort_custom( func(a: Array, b: Array) -> bool:
		for k in 3:
			if a[k] != b[k]:
				return a[k] < b[k]
		return (a[3] as String).naturalnocasecmp_to(b[3]) < 0)
	return keyed.map( func(k: Array) -> Dictionary: return k[4])
