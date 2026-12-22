class_name BrowserState











const StoryContext = preload("res://src/services/story_context.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const HOME_URL: = "gogole.com"
const MAX_HISTORY: = 60



const SITES: = {
	"gogole.com": {
		"id": "gogole", 
		"name": "Gogole", 
		"title": "Gogole", 
		"tagline": "Search the whole net. Or at least this game.", 
		"accent": Color(0.259, 0.522, 0.957, 1.0), 
		"aliases": ["gogole", "gogole.fr", "www.gogole.com", "google", "google.com", "search"], 
	}, 
	"onezone.com": {
		"id": "onezone", 
		"name": "Onezone", 
		"title": "Onezone — everything, delivered", 
		"tagline": "Buy something for the people who matter.", 
		"accent": Color(1.0, 0.6, 0.11, 1.0), 
		"aliases": ["onezone", "onezone.fr", "www.onezone.com", "one zone", "amazon", "shop"], 
	}, 
	"fivurr.com": {
		"id": "fivurr", 
		"name": "Fivurr", 
		"title": "Fivurr — freelance work, start to finish", 
		"tagline": "Put your skills online and let the briefs come to you.", 
		"accent": Color(0.114, 0.729, 0.451, 1.0), 
		"aliases": ["fivurr", "fivurr.fr", "www.fivurr.com", "fiverr", "freelance", "gig"], 
	}, 


	"doubleline.app": {
		"id": "doubleline", 
		"name": "DoubleLine", 
		"title": "DoubleLine — one phone, two numbers", 
		"tagline": "A second number nobody knows about. Built by someone you trust.", 
		"accent": Color(0.36, 0.82, 0.56, 1.0), 
		"aliases": ["doubleline", "double line", "doubleline.app/install", "www.doubleline.app"], 
		"unlisted": true, 
	}, 



	"lustfit.club": {
		"id": "lustfit", 
		"name": "LustFit Club", 
		"title": "LustFit Club — Train. Sweat. Repeat.", 
		"tagline": "Train. Sweat. Repeat.", 
		"accent": Color(0.98, 0.42, 0.24, 1.0), 
		"aliases": ["lustfit", "lust fit", "lustfit.club", "www.lustfit.club"], 
		"unlisted": true, 
	}, 



	"ghostlink.app": {
		"id": "ghostlink", 
		"name": "GhostLink", 
		"title": "GhostLink — private build", 
		"tagline": "access granted.", 
		"accent": Color(0.325, 0.949, 0.573, 1.0), 
		"aliases": [], 
		"unlisted": true, 
	}, 




	"lamazone.com": {
		"id": "lamazone", 
		"name": "Lamazone", 
		"title": "Lamazone — everything you desire, delivered", 
		"tagline": "From wishlist to doorstep, overnight.", 
		"accent": Color(1.0, 0.643, 0.11, 1.0), 
		"aliases": ["lamazone", "lamazon", "www.lamazone.com", "lamazone.fr"], 
		"unlisted": true, 
	}, 




	"kittycoffee.fr": {
		"id": "kittycoffee", 
		"name": "KittyCoffee", 
		"title": "KittyCoffee — café · cats · all white", 
		"tagline": "An all-white café, cats everywhere.", 
		"accent": Color(0.78, 0.55, 0.4, 1.0), 
		"aliases": ["kittycoffee", "kitty coffee", "kitty", "www.kittycoffee.fr", "kittycoffee.com", "kittycoffee.fr"], 
		"story_listed": "lina_job_search_started", 
	}, 
}


const DEFAULT_BOOKMARKS: = ["gogole.com", "fivurr.com"]



const ONEZONE_DEPARTMENTS: = [
	{"id": "for_lina", "key": "browser.onezone.dept_lina", "label": "For Lucia"}, 
	{"id": "for_mira", "key": "browser.onezone.dept_mira", "label": "For NieR"}, 
	{"id": "tech", "key": "browser.onezone.dept_tech", "label": "Tech"}, 
	{"id": "home", "key": "browser.onezone.dept_home", "label": "Home"}, 
	{"id": "gifts", "key": "browser.onezone.dept_gifts", "label": "Gifts"}, 
]
const ONEZONE_ITEMS: = []





















const GOGOLE_APPS: = []



const GOGOLE_LINKS: = [
	{
		"id": "gogole_help", 
		"kind": "note", 
		"url": "gogole.com/help", 
		"title": "How does Gogole work?", 
		"snippet": "Type a site name to go there, or anything else to search. Downloads install on this phone.", 
		"keywords": ["help", "aide", "gogole", "comment", "how"], 
	}, 
	{
		"id": "fivurr_home", 
		"kind": "link", 
		"url": "fivurr.com", 
		"title": "Fivurr — freelance work, start to finish", 
		"snippet": "Publish one listing and clients write to you. Web design, code, whatever you can actually deliver.", 
		"keywords": ["fivurr", "fiverr", "freelance", "work", "travail", "job", "gig", "web", "site", "money", "money"], 
	}, 
]




static func get_story_links() -> Array:
	var links: = []
	if StoryContext.story_flag("lina_job_search_started"):
		links.append({
			"id": "kittycoffee", 
			"kind": "link", 
			"story": true, 
			"url": "kittycoffee.fr", 
			"title": TextCatalogScript.ui_text("browser.kittycoffee.result_title", "KittyCoffee — café · cats · all white"), 
			"snippet": TextCatalogScript.ui_text("browser.kittycoffee.result_snippet", "An all-white café, cats everywhere, a heart in every latte. 14 rue des Lanternes. We're hiring!"), 
			"keywords": ["kittycoffee", "kitty", "coffee", "café", "cafe", "chat", "chats", "cat", "cats", "travail", "job", 
				"emploi", "boulot", "recrute", "serveuse", "serveur", "barista", "salon", "thé", "blanc", "cozy", "chill", "lanternes"], 
		})
	return links



static func get_all_results() -> Array:
	var results: = []
	for entry in get_story_links():
		results.append(entry)
	for entry in GOGOLE_APPS:
		results.append(entry)
	for entry in GOGOLE_LINKS:
		results.append(entry)
	return results

static var _state_by_device: Dictionary = {}

static func get_revision() -> int:
	return RevisionBus.revision(RevisionBus.BROWSER)

static func _touch() -> void :
	RevisionBus.bump(RevisionBus.BROWSER)



static func get_site(url: String) -> Dictionary:
	var site: Dictionary = SITES.get(_site_url(url), {}).duplicate(true)
	if not site.is_empty():
		site["url"] = _site_url(url)
	return site

static func is_known_site(url: String) -> bool:
	return SITES.has(_site_url(url))



static func resolve(query: String) -> Dictionary:
	var clean: = query.strip_edges()
	if clean.is_empty():
		return {"url": HOME_URL, "page": "home", "site": "gogole.com", "query": ""}

	var lowered: = clean.to_lower().trim_prefix("https://").trim_prefix("http://").trim_suffix("/")
	for site_url in SITES.keys():
		var site: Dictionary = SITES[site_url]
		if lowered == site_url or lowered == str(site.get("id", "")) or site.get("aliases", []).has(lowered):
			return {"url": site_url, "page": "home", "site": site_url, "query": ""}


	for site_url in SITES.keys():
		if not lowered.begins_with("%s/" % site_url):
			continue

		var path: = lowered.substr(site_url.length() + 1)
		if site_url == "gogole.com" and path.begins_with("search"):
			return {"url": lowered, "page": "results", "site": site_url, "query": _extract_search_query(path)}
		return {"url": lowered, "page": "home", "site": site_url, "query": ""}


	if _looks_like_domain(lowered):
		return {"url": lowered, "page": "not_found", "site": "", "query": ""}

	return search_url(clean)

static func search_url(query: String) -> Dictionary:
	var clean: = query.strip_edges()
	return {
		"url": "gogole.com/search?q=%s" % clean.to_lower().replace(" ", "+"), 
		"page": "results", 
		"site": "gogole.com", 
		"query": clean, 
	}


static func search(query: String) -> Array:
	var terms: = _split_terms(query)
	if terms.is_empty():
		return []

	var scored: = []
	for result in get_all_results():
		var score: = 0
		var haystack: = ("%s %s %s" % [
			str(result.get("title", "")), 
			str(result.get("snippet", "")), 
			" ".join(result.get("keywords", [])), 
		]).to_lower()
		for term in terms:
			if haystack.contains(term):
				score += 1
		if score > 0:
			var entry: Dictionary = result.duplicate(true)


			entry["score"] = score + (100 if bool(result.get("story", false)) else 0)
			scored.append(entry)

	scored.sort_custom( func(left, right) -> bool:
		if int(left.get("score", 0)) == int(right.get("score", 0)):
			return str(left.get("title", "")) < str(right.get("title", ""))
		return int(left.get("score", 0)) > int(right.get("score", 0))
	)
	return scored



static func get_featured_results() -> Array:
	var featured: = []
	for result in get_story_links():
		featured.append(result.duplicate(true))
	for result in GOGOLE_APPS:
		if str(result.get("kind", "")) == "app":
			featured.append(result.duplicate(true))
	for result in GOGOLE_LINKS:
		featured.append(result.duplicate(true))
	return featured



static func get_departments() -> Array:
	return ONEZONE_DEPARTMENTS.duplicate(true)

static func get_items(department_id: String = "") -> Array:
	var items: = []
	for item in ONEZONE_ITEMS:
		if department_id.is_empty() or str(item.get("department", "")) == department_id:
			items.append(item.duplicate(true))
	return items

static func get_orders(device_id: String) -> Array:
	var raw = _device_state(device_id).get("orders", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []



static func buy_item(device_id: String, item_id: String) -> Dictionary:
	var state: = _device_state(device_id)
	if state.is_empty():
		return {"ok": false, "reason": "unknown_phone"}

	var item: = {}
	for candidate in ONEZONE_ITEMS:
		if str(candidate.get("id", "")) == item_id:
			item = candidate
			break
	if item.is_empty():
		return {"ok": false, "reason": "unknown_item"}

	var price: = float(item.get("price", 0.0))
	var result: = WalletState.pay(device_id, price, "Onezone", str(item.get("title", "")), "shopping")
	if not bool(result.get("ok", false)):
		return result

	var orders: Array = state.get("orders", [])
	orders.push_front({
		"id": _make_id("order"), 
		"item_id": item_id, 
		"title": str(item.get("title", "")), 
		"price": price, 
		"time": Time.get_unix_time_from_system(), 
	})
	state["orders"] = orders
	_state_by_device[_clean(device_id)] = state
	_touch()
	return {"ok": true, "reason": ""}



static func get_downloads(device_id: String) -> Array:
	var raw = _device_state(device_id).get("downloads", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func is_downloaded(device_id: String, result_id: String) -> bool:
	for download in get_downloads(device_id):
		if str(download.get("result_id", "")) == result_id:
			return true
	return false





static func install(device_id: String, result_id: String) -> Dictionary:
	var state: = _device_state(device_id)
	if state.is_empty():
		return {"ok": false, "reason": "unknown_phone"}

	var result: = {}
	for candidate in get_all_results():
		if str(candidate.get("id", "")) == result_id:
			result = candidate
			break
	if result.is_empty() or str(result.get("kind", "")) != "app":
		return {"ok": false, "reason": "not_an_app"}

	var app_id: = str(result.get("app_id", "")).strip_edges()
	if app_id.is_empty():
		return {"ok": false, "reason": "not_an_app"}




	var directory: = _directory()
	if directory != null:
		directory.set_application_enabled(device_id, app_id, true)

	var downloads: Array = state.get("downloads", [])
	downloads.push_front({
		"id": _make_id("download"), 
		"result_id": result_id, 
		"app_id": app_id, 
		"title": str(result.get("title", "")), 
		"time": Time.get_unix_time_from_system(), 
	})
	state["downloads"] = downloads
	_state_by_device[_clean(device_id)] = state
	_touch()

	StoryContext.push_notification({
		"title": TextCatalogScript.ui_text("browser.notify.download_done", "Download finished"), 
		"body": TextCatalogScript.ui_text("browser.notify.download_done_body", "%s is installed.") % str(result.get("title", "")), 
		"app_id": "browser", 
	})
	return {"ok": true, "reason": ""}



static func get_bookmarks(device_id: String) -> Array:
	var raw = _device_state(device_id).get("bookmarks", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func is_bookmarked(device_id: String, url: String) -> bool:
	return get_bookmarks(device_id).has(_site_url(url))

static func toggle_bookmark(device_id: String, url: String) -> bool:
	var state: = _device_state(device_id)
	var site_url: = _site_url(url)
	if state.is_empty() or site_url.is_empty():
		return false

	var bookmarks: Array = state.get("bookmarks", [])
	if bookmarks.has(site_url):
		bookmarks.erase(site_url)
	else:
		bookmarks.append(site_url)
	state["bookmarks"] = bookmarks
	_state_by_device[_clean(device_id)] = state
	_touch()
	return bookmarks.has(site_url)

static func get_history(device_id: String) -> Array:
	var raw = _device_state(device_id).get("history", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func push_history(device_id: String, url: String, title: String) -> void :
	var state: = _device_state(device_id)
	if state.is_empty():
		return

	var history: Array = state.get("history", [])

	if not history.is_empty() and str(history[0].get("url", "")) == url:
		return

	history.push_front({"url": url, "title": title, "time": Time.get_unix_time_from_system()})
	AchievementsScript.note_site(url)
	while history.size() > MAX_HISTORY:
		history.pop_back()
	state["history"] = history
	_state_by_device[_clean(device_id)] = state
	_touch()

static func clear_history(device_id: String) -> void :
	var state: = _device_state(device_id)
	if state.is_empty():
		return

	state["history"] = []
	_state_by_device[_clean(device_id)] = state
	_touch()



static func get_save_data() -> Dictionary:
	return DeviceStateStore.export_table(_state_by_device)

static func load_save_data(data: Dictionary) -> void :
	_state_by_device = DeviceStateStore.import_table(data)
	_touch()

static func restore_devices(device_ids: Array, state_by_phone: Dictionary) -> void :
	_state_by_device = DeviceStateStore.restore_devices(_state_by_device, device_ids, state_by_phone)
	_touch()

static func forget_devices(device_ids: Array) -> void :
	_state_by_device = DeviceStateStore.forget_devices(_state_by_device, device_ids)
	_touch()



static func _device_state(device_id: String) -> Dictionary:
	var clean_device_id: = _clean(device_id)
	if clean_device_id.is_empty():
		return {}

	if not _state_by_device.has(clean_device_id):
		_state_by_device[clean_device_id] = {}

	var state: Dictionary = _state_by_device.get(clean_device_id, {})
	if not state.has("bookmarks") or typeof(state.get("bookmarks")) != TYPE_ARRAY:
		state["bookmarks"] = DEFAULT_BOOKMARKS.duplicate()
	if not state.has("history") or typeof(state.get("history")) != TYPE_ARRAY:
		state["history"] = []
	if not state.has("downloads") or typeof(state.get("downloads")) != TYPE_ARRAY:
		state["downloads"] = []
	if not state.has("orders") or typeof(state.get("orders")) != TYPE_ARRAY:
		state["orders"] = []
	_state_by_device[clean_device_id] = state
	return state


static func _site_url(url: String) -> String:
	var clean: = url.strip_edges().to_lower()
	var slash: = clean.find("/")
	return clean.substr(0, slash) if slash > 0 else clean

static func _looks_like_domain(text: String) -> bool:
	if text.contains(" ") or not text.contains("."):
		return false

	var suffix: = text.get_extension()
	return suffix.length() >= 2 and suffix.length() <= 6

static func _extract_search_query(path: String) -> String:
	var marker: = path.find("q=")
	if marker < 0:
		return ""

	return path.substr(marker + 2).replace("+", " ").uri_decode().strip_edges()

static func _split_terms(query: String) -> Array:
	var terms: = []
	for raw_term in query.strip_edges().to_lower().split(" ", false):
		var term: = str(raw_term).strip_edges()
		if term.length() >= 2 and not terms.has(term):
			terms.append(term)
	return terms

static func _directory() -> Node:
	var loop: = Engine.get_main_loop()
	if loop is SceneTree and (loop as SceneTree).root != null:
		return (loop as SceneTree).root.get_node_or_null("DeviceDirectory")
	return null

static func _make_id(prefix: String) -> String:
	return "%s_%d_%d" % [prefix, int(Time.get_unix_time_from_system()), randi_range(100, 999)]

static func _clean(device_id: String) -> String:
	return device_id.strip_edges()
