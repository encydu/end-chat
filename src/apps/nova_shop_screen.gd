class_name NovaShopScreen
extends Control

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const NovaCoinGlyphScript = preload("res://src/ui/nova_coin_glyph.gd")
const NovaCoinBadgeScript = preload("res://src/ui/nova_coin_badge.gd")
const NovaCoinServiceScript = preload("res://src/services/nova_coin.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const StageScript = preload("res://src/apps/novashop/shop_stage.gd")
const HudScript = preload("res://src/apps/novashop/shop_hud.gd")
const SpaceScript = preload("res://src/apps/novashop/shop_space.gd")
const CardScript = preload("res://src/apps/novashop/shop_card_3d.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const CatalogScript = preload("res://src/apps/novashop/shop_catalog.gd")
const WidgetsScript = preload("res://src/apps/novashop/shop_widgets.gd")
const RailHudScript = preload("res://src/apps/novashop/shop_rail.gd")
const HomeHudScript = preload("res://src/apps/novashop/shop_home_hud.gd")
const SpaceHudScript = preload("res://src/apps/novashop/shop_space_hud.gd")
const RevealHudScript = preload("res://src/apps/novashop/shop_reveal_hud.gd")
const OverlaysScript = preload("res://src/apps/novashop/shop_overlays.gd")
const LayoutScript = preload("res://src/apps/novashop/shop_layout.gd")

const LEGEND_SOUND:= "res://assets/audio/novashop_legendaire.wav"

const PHONE_UI_SCALE:= 1.9
const DESIGN_HEIGHT:= 900.0
const RAIL_W:= 256.0
# PullSheet desktop: below this window width the sheet stacks on several rows
# (counts, pull button) instead of one crowded line. Sheet width is derived
# from the window: size.x - RAIL_W - SHEET_MARGIN * 2.
const SHEET_NARROW_X:= 760.0
const SHEET_MARGIN:= 16.0

const BG:= Color("05030e")
const INK:= Color("f4f0f7")
const DIM:= Color("a49bb0")
const FAINT:= Color("6b637a")
const PINK:= Color("ff2e88")
const GOOD:= Color("7de2b0")
const BAD:= Color("ff7390")
const GOLD:= Color("ffbf3f")
const GALAXY_C1:= Color("3b1c8f")
const GALAXY_C2:= Color("d0267a")

const BACK_TINT:= Color("c9a8ff")

const CHARS:= [
	{"id": "lucia", "name": "Lucia", "tint": Color("b89bff"), "portrait": "res://assets/quests/chars/lucia.png"},
	{"id": "nier", "name": "NieR", "tint": Color("ff7a59"), "portrait": "res://assets/quests/chars/nier.png"},
	{"id": "ruth", "name": "Ruth", "tint": Color("5ad1a1"), "portrait": "res://assets/quests/chars/ruth.png"},
]

const RARITIES:= {
	"legendaire": {"color": Color("ffbf3f"), "key": "novashop.rarity_legendaire", "fallback": "Legendary", "rank": 0},
	"epique": {"color": Color("b06cff"), "key": "novashop.rarity_epique", "fallback": "Epic", "rank": 1},
	"rare": {"color": Color("4da3ff"), "key": "novashop.rarity_rare", "fallback": "Rare", "rank": 2},
	"commune": {"color": Color("aab4c3"), "key": "novashop.rarity_commune", "fallback": "Common", "rank": 3},
}
const RARITY_ORDER:= ["commune", "rare", "epique", "legendaire"]
const FOIL:= {"legendaire": 1.0, "epique": 0.65, "rare": 0.2}

const ART_WIDTH:= 384
const ART_KEEP:= 32

const ART_JOBS_MAX:= 3

const NEVER:= 1000000.0

var engine: StoryEngine
var shop: NovaShop
var coin: NovaCoin
var phone_layout:= false

var external_card_opener: Callable = Callable()

var _built:= false
var _stage
var _hud
var _ui: Control
var _layers: Dictionary = {}
var _n: Dictionary = {}
var _flash: ColorRect
var _fade: ColorRect
var _amount_labels: Array = []
var _link_buttons: Array = []
var _overlay: Control
var _viewer: Control
var _sound: AudioStreamPlayer

var _t:= 0.0
var _mode:= "home"
var _offer_id:= ""
var _items: Array = []
var _count_choice:= 1
var _sheet_narrow:= false
var _layout: Dictionary = {}
var _layout_size:= Vector2.ZERO
var _layout_dirty:= true
var _home_key:= ""
var _space_key:= ""
var _scale_step:= 0
var _warm:= 0

var _fly:= 0.0
var _fly_target:= 0.0
var _fly_from:= Vector3.ZERO
var _appear:= 0.0
var _focus:= 0.0
var _focus_target:= 0.0
var _ceremony:= 0.0
var _ceremony_target:= 0.0
var _pal_c1:= GALAXY_C1
var _pal_c2:= GALAXY_C2
var _pal_settled:= false

var _pose_dirty:= 2
var _still_wait:= 0
var _settled_since:= 0

var _scroll:= 0.0
var _scroll_vel:= 0.0
var _scroll_target:= 0.0
var _slots: Array = []
var _front_index:= -1

var _pointer:= Vector2(-1.0, -1.0)
var _pressing:= false
var _press_pos:= Vector2.ZERO
var _press_scroll:= 0.0
var _dragging:= false
var _moved:= false
var _drag_vel:= 0.0
var _drag_last:= Vector2.ZERO
var _drag_time:= 0.0
var _tilt_amount:= 0.0
var _tilt_at:= Vector2.ZERO
var _hovering_card:= false

var _rv: Dictionary = {}

var _art: Dictionary = {}
var _art_order: Array = []
var _art_jobs: Dictionary = {}

var _art_wanted:= false

func _init() -> void:
	set_meta("desktop_native_layout", true)
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK

func setup(value: StoryEngine) -> void:
	engine = value
	if shop == null and Engine.has_meta("ec_novashop"):
		shop = Engine.get_meta("ec_novashop")
	if coin == null and Engine.has_meta("ec_novacoin"):
		coin = Engine.get_meta("ec_novacoin")
	_request_portraits()
	_tprof("construction", _build, 0.0)
	if shop != null:
		if not shop.catalog_changed.is_connected(_on_catalog):
			shop.catalog_changed.connect(_on_catalog)
			shop.image_ready.connect(_on_image_ready)
			shop.asset_ready.connect(_on_asset_ready)

			shop.pull_finished.connect(_on_pull_finished)
			shop.sale_finished.connect(_on_sale_finished)
		shop.load_catalog()
	if coin != null and not coin.changed.is_connected(_refresh_balance):
		coin.changed.connect(_refresh_balance)
	_sync_activity()

func refresh() -> void:
	if not _built:
		return
	_invalidate_counts()
	_refresh_balance()
	_rebuild_content()

func set_compact_layout(enabled: bool) -> void:
	set_meta("desktop_native_layout", not enabled)
	if phone_layout == enabled:
		return
	phone_layout = enabled
	if _built:
		_rebuild_all()

func get_max_logical_width() -> float:
	return 3600.0

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and _built:
		_sync_activity()
		if is_visible_in_tree():
			if shop != null:
				shop.load_catalog()
			if coin != null and coin.linked:
				coin.refresh()
	elif what == NOTIFICATION_EXIT_TREE and _built:
		_sync_activity()

func _sync_activity() -> void:
	var on:= _built and is_inside_tree() and is_visible_in_tree()
	set_process(on)
	if _stage != null:
		_stage.set_active(on and _ab != "no3d")
	if on:
		_warm = 2
		_pose_dirty = 2
		_frames_open = 0
		if _fade != null:
			_fade.modulate.a = 1.0
			_fade.visible = true
	elif _sound != null and is_instance_valid(_sound) and _sound.playing:
		_sound.stop()

func _ui_scale() -> float:
	if not phone_layout: return 1.0
	var by_height:= clampf(size.y / DESIGN_HEIGHT, 1.0, 2.1) if size.y > 0.0 else 1.0
	return maxf(by_height, PHONE_UI_SCALE)

func _s(value: float) -> float:
	return value * _ui_scale()

func _i(value: int) -> int:
	return int(roundf(float(value) * _ui_scale()))

func _t_(key: String, fallback: String) -> String:
	return TextCatalogScript.ui_text(key, fallback)

func _reduced() -> bool:
	return UiPreferencesScript.reduced_effects()

static func _seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)

static func _eo(u: float, p:= 3.0) -> float:
	return 1.0 - pow(1.0 - u, p)

static func _eio(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)

static func _back_out(u: float, s:= 1.5) -> float:
	var v:= u - 1.0
	return v * v * ((s + 1.0) * v + s) + 1.0

func _build() -> void:
	if _built:
		return
	_built = true
	_hud = HudScript.new(_ui_scale())
	var ground:= ColorRect.new()
	ground.name = "Ground"
	ground.color = BG
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(ground)
	_stage = StageScript.new()
	_stage.name = "Stage"
	add_child(_stage)
	_tprof("monde 3D", _stage.build.bind(self, phone_layout), 0.5)
	move_child(ground, 0)

	var vignette:= TextureRect.new()
	vignette.name = "Vignette"
	var g:= Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.0))
	g.set_color(1, Color(0.01, 0.0, 0.03, 0.72))
	g.add_point(0.55, Color(0, 0, 0, 0.0))
	var gt:= GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.48)
	gt.fill_to = Vector2(1.05, 1.05)
	gt.width = 256
	gt.height = 256
	vignette.texture = gt
	vignette.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	vignette.stretch_mode = TextureRect.STRETCH_SCALE
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)

	_flash = ColorRect.new()
	_flash.name = "Flash"
	_flash.color = Color(1.0, 0.86, 0.55)
	var add:= CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flash.material = add
	_flash.modulate.a = 0.0
	_flash.visible = false
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_flash)
	_ui = Control.new()
	_ui.name = "Hud"
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_ui)
	for id in ["home", "space", "big", "rail"]:
		var layer:= Control.new()
		layer.name = id.capitalize() + "Layer"
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_ui.add_child(layer)
		_layers[id] = layer

	_fade = ColorRect.new()
	_fade.name = "OpenFade"
	_fade.color = BG
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_fade)
	_scale_step = roundi(_ui_scale() * 10.0)
	if not resized.is_connected(_on_resized):
		resized.connect(_on_resized)

	if is_visible_in_tree():
		_content_dirty = true
		_initial_content = true
	else:
		_tprof("contenu", _rebuild_content, 0.5)
	_refresh_balance()

func _rebuild_all() -> void:
	_close_overlay()
	_rv = {}
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_built = false
	_stage = null
	_layers.clear()
	_n.clear()
	_amount_labels.clear()
	_link_buttons.clear()
	_home_key = ""
	_space_key = ""
	_layout_dirty = true
	_sound = null
	if _mode == "reveal" or _mode == "big":
		_mode = "space" if not _offer_id.is_empty() else "home"
	_focus = 0.0
	_focus_target = 0.0
	_ceremony = 0.0
	_ceremony_target = 0.0
	_build()
	if not _offer_id.is_empty() and shop != null:
		var offer: Dictionary = shop.offer_of(_offer_id)
		if not offer.is_empty():
			_space_key = ""
			_refresh_space(offer)
	_sync_activity()

func _on_resized() -> void:
	_layout_dirty = true

	if not is_visible_in_tree():
		return
	var step:= roundi(_ui_scale() * 10.0)
	if _built and step != _scale_step:
		_scale_step = step
		call_deferred("_rebuild_all")

var _offers_cache: Array = []
var _counts: Dictionary = {}
var _counts_valid:= false

func _invalidate_counts() -> void:
	_counts_valid = false
	_items_cache.clear()
	_const_cache.clear()

var _items_cache: Dictionary = {}
var _const_cache: Dictionary = {}

func _ensure_counts() -> void:
	if _counts_valid:
		return
	_counts_valid = true
	_offers_cache = []
	_counts = {}
	if shop == null:
		return
	var per_char: Dictionary = {}
	for raw in shop.items:
		var item: Dictionary = raw
		var c:= str(item.get("character", ""))
		var entry: Array = per_char.get(c, [0, 0])
		entry[0] += 1
		if bool(item.get("owned", false)):
			entry[1] += 1
		per_char[c] = entry
	for raw in shop.offers:
		var offer: Dictionary = raw
		var id:= str(offer.get("id", ""))
		var pool:= 0
		var owned:= 0
		for c in _offer_characters(offer):
			var entry: Array = per_char.get(c, [0, 0])
			pool += int(entry[0])
			owned += int(entry[1])
		_counts[id] = Vector2i(owned, pool)
		if not id.is_empty() and pool > 0:
			_offers_cache.append(offer)

func _offers() -> Array:
	_ensure_counts()
	return _offers_cache

func _offer_count(offer: Dictionary) -> Vector2i:
	_ensure_counts()
	return _counts.get(str(offer.get("id", "")), Vector2i.ZERO)

func _is_orb(offer: Dictionary) -> bool:
	var chars:= _offer_characters(offer)
	return chars.size() == 1 and str(offer.get("kind", "character")) != "custom"

func _offer_characters(offer: Dictionary) -> Array:
	return CatalogScript.offer_characters(offer)

func _offer_name(offer: Dictionary) -> String:
	return CatalogScript.offer_name(self, offer)

static func offer_title(offer: Dictionary) -> String:
	return CatalogScript.offer_title(offer)

static func _countdown_suffix(title: String) -> RegExMatch:
	return CatalogScript.countdown_suffix(title)

func _free_wait() -> int:
	if shop == null or shop.free_available or not _is_linked():
		return 0
	if shop.has_method("free_seconds_left"):
		var left:= int(shop.call("free_seconds_left"))
		if left > 0:
			return left
	if _free_guess_at > 0:
		return maxi(0, _free_guess - int((Time.get_ticks_msec() - _free_guess_at) / 1000))
	return 0

var _free_guess:= 0
var _free_guess_at:= 0
var _free_tick:= 0.0
var _free_was_waiting:= false

func _tick_free_line(delta: float) -> void:
	_free_tick -= delta
	if _free_tick > 0.0:
		return
	_free_tick = 1.0
	if shop == null:
		return
	var waiting:= _free_wait() > 0
	if _free_was_waiting and not waiting and not shop.loading:
		# The countdown ran out: reload so the day's free pull unlocks in the HUD.
		shop.load_catalog()
	_free_was_waiting = waiting
	var line: Control = _n.get("free_line")
	if line != null and is_instance_valid(line):
		_refresh_free_line()

func _note_free_guess() -> void:
	_free_guess = 0
	_free_guess_at = 0
	if shop == null or shop.free_available:
		return
	for raw in shop.offers:
		var found:= _countdown_suffix(str((raw as Dictionary).get("title", "")))
		if found != null:

			var unit:= 3600 if found.get_string(2) == "h" else 60
			_free_guess = int(found.get_string(1)) * unit + unit / 2
			_free_guess_at = Time.get_ticks_msec()
			return

func _wait_text(seconds: int) -> String:
	return CatalogScript.wait_text(self, seconds)

func _refresh_free_line() -> void:
	var line: Control = _n.get("free_line")
	if line == null or not is_instance_valid(line) or shop == null:
		return
	var offer: Dictionary = shop.offer_of(_offer_id)
	if offer.is_empty():
		line.visible = false
		return
	var text: Label = line.get_node_or_null("FreeText")
	var star: Label = line.get_node_or_null("FreeStar")
	if _free_for(offer):
		line.visible = _count_choice > 1
		_set_free_text(text, star, _t_("novashop.free_one", "Free daily draw available (1 card)"), GOOD)
		return
	var wait:= _free_wait() if shop.offer_takes_free(offer) else 0
	line.visible = wait > 0
	if wait > 0:
		_set_free_text(text, star, _t_("novashop.free_next", "Next free draw in %s") % _wait_text(wait), DIM)

func _set_free_text(text: Label, star: Label, value: String, color: Color) -> void:

	if text != null and text.text != value:
		text.text = value
	for label in [text, star]:
		if label != null and (label as Label).get_theme_color("font_color") != color:
			(label as Label).add_theme_color_override("font_color", color)

func _offer_tint(offer: Dictionary) -> Color:
	return CatalogScript.offer_tint(self, CHARS, offer)

func _offer_portrait(offer: Dictionary) -> Texture2D:
	var chars:= _offer_characters(offer)
	var tex:= _portrait(chars[0] if chars.size() == 1 else str(offer.get("id", "")))
	if tex == null:
		tex = _emblem()
	return tex

var _emblem_tex: Texture2D
func _emblem() -> Texture2D:
	if _emblem_tex == null:
		_emblem_tex = TextureProvider.load_texture("res://assets/ui/icons/novashop.png")
	return _emblem_tex

func _space_items(offer: Dictionary) -> Array:
	var cache_key:= str(offer.get("id", ""))
	if not _items_cache.has(cache_key):
		_items_cache[cache_key] = _sorted_items(offer)
	return (_items_cache[cache_key] as Array).duplicate()

func _sorted_items(offer: Dictionary) -> Array:
	return CatalogScript.sorted_items(self, CHARS, RARITIES, offer)

func carousel_items() -> Array:
	return _items.duplicate()

func current_mode() -> String:
	return _mode

func current_offer() -> String:
	return _offer_id

func _char_rank(id: String) -> int:
	return CatalogScript.char_rank(self, CHARS, id)

var _portraits: Dictionary = {}
var _portraits_pending: Dictionary = {}

func _request_portraits() -> void:
	for char_data in CHARS:
		var id:= str(char_data["id"])
		var path:= str(char_data["portrait"])
		if _portraits.has(id) or _portraits_pending.has(id):
			continue
		if ResourceLoader.load_threaded_request(path, "Texture2D") == OK:
			_portraits_pending[id] = path
		else:
			_portraits[id] = TextureProvider.load_texture(path)

func _collect_portraits() -> void:
	if _portraits_pending.is_empty():
		return
	for id in _portraits_pending.keys():
		var path: String = _portraits_pending[id]
		var status:= ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_portraits_pending.erase(id)
		var tex: Texture2D = ResourceLoader.load_threaded_get(path) as Texture2D if status == ResourceLoader.THREAD_LOAD_LOADED else null
		if tex == null:
			tex = TextureProvider.load_texture(path)
		_portraits[id] = tex
		_pose_dirty = 2
		for raw in _n.get("rail_rows", []):
			if is_instance_valid(raw) and str((raw as Node).get_meta("offer", "")) == id:
				raw.set("portrait", tex)
				raw.queue_redraw()
		break

func _portrait(character: String) -> Texture2D:
	if _portraits.has(character):
		return _portraits[character]
	if _portraits_pending.has(character):
		return null
	var tex: Texture2D = null
	for char_data in CHARS:
		if str(char_data["id"]) == character:
			tex = TextureProvider.load_texture(str(char_data["portrait"]))
	_portraits[character] = tex
	return tex

func _char_name(character: String) -> String:
	return CatalogScript.char_name(self, CHARS, character)

func _char_tint(character: String) -> Color:
	return CatalogScript.char_tint(CHARS, character)

var _title_counts: Dictionary = {}
var _title_counts_for:= -1

func _item_title(item: Dictionary) -> String:
	var title:= str(item.get("title", ""))
	var count:= shop.items.size() if shop != null else 0
	if _title_counts_for != count:
		_title_counts.clear()
		for raw in (shop.items if shop != null else []):
			var key:= str((raw as Dictionary).get("title", ""))
			_title_counts[key] = int(_title_counts.get(key, 0)) + 1
		_title_counts_for = count
	if int(_title_counts.get(title, 0)) > 1:
		return "%s · %s" % [title, _rarity_label(str(item.get("rarity", "")))]
	return title

func _rarity_meta(rarity: String) -> Dictionary:
	return CatalogScript.rarity_meta(self, RARITIES, rarity)

func _rarity_color(rarity: String) -> Color:
	return CatalogScript.rarity_color(self, RARITIES, rarity)

func _rarity_label(rarity: String) -> String:
	return CatalogScript.rarity_label(self, RARITIES, rarity)

func _offer_odds(offer: Dictionary) -> Array:
	return CatalogScript.offer_odds(self, offer)

func _rarity_order() -> Array:
	return CatalogScript.rarity_order(self, RARITIES, RARITY_ORDER)

func _balance() -> int:
	if coin != null and coin.linked and coin.balance >= 0:
		return coin.balance
	return shop.balance if shop != null else -1

func _is_linked() -> bool:
	return (coin != null and coin.linked) or (shop != null and shop.linked)

func _free_for(offer: Dictionary) -> bool:
	return shop != null and shop.free_available and shop.offer_takes_free(offer) and _is_linked()

func _card_art(item_id: String) -> Texture2D:
	if _art.has(item_id):
		return _art[item_id]
	if _art_jobs.has(item_id) or shop == null:
		return null
	if _art_jobs.size() >= ART_JOBS_MAX:
		_art_wanted = true
		return null
	var path:= NovaShop.cache_path(item_id)

	if shop.has_method("fetch_image"):
		if not bool(shop.call("fetch_image", item_id)):
			return null
	elif not FileAccess.file_exists(path):
		return null
	var job:= {"path": path, "image": null}
	job["task"] = WorkerThreadPool.add_task(_decode_art.bind(job), false, "novashop art")
	_art_jobs[item_id] = job
	return null

static func _decode_art(job: Dictionary) -> void:
	var image:= Image.load_from_file(str(job["path"]))
	if image == null or image.is_empty():
		return
	if image.get_width() > ART_WIDTH:
		image.resize(ART_WIDTH, maxi(1, int(roundf(float(ART_WIDTH) * image.get_height() / image.get_width()))), Image.INTERPOLATE_BILINEAR)
	image.generate_mipmaps()
	job["image"] = image

func _collect_art() -> void:
	if _art_jobs.is_empty():
		return
	var made:= 0
	for id in _art_jobs.keys():
		var job: Dictionary = _art_jobs[id]
		if not WorkerThreadPool.is_task_completed(int(job["task"])):
			continue
		WorkerThreadPool.wait_for_task_completion(int(job["task"]))
		_art_jobs.erase(id)
		var image: Image = job.get("image")
		if image == null:
			continue
		_art[id] = ImageTexture.create_from_image(image)
		_pose_dirty = 2
		_art_order.append(id)
		while _art_order.size() > ART_KEEP:
			var old: String = _art_order.pop_front()
			if not _is_shown(old):
				_art.erase(old)
			else:
				_art_order.append(old)
				break
		made += 1
		if made >= 1:
			break

func _exit_tree() -> void:
	_hud_steps.clear()
	for id in _art_jobs.keys():
		WorkerThreadPool.wait_for_task_completion(int((_art_jobs[id] as Dictionary)["task"]))
	_art_jobs.clear()

func _is_shown(item_id: String) -> bool:
	for slot in _slots:
		if str((slot as Dictionary).get("id", "")) == item_id:
			return true
	for card in _rv.get("cards", []):
		if str((card as Dictionary).get("id", "")) == item_id:
			return true
	return false

func _on_image_ready(item_id: String) -> void:
	_pose_dirty = 2
	_card_art(item_id)
	for candidate in [_viewer, _overlay]:
		var overlay:= candidate as Control
		if overlay == null or not is_instance_valid(overlay) or str(overlay.get_meta("item_id", "")) != item_id:
			continue
		var shown: TextureRect = overlay.find_child("Shown", true, false)
		if shown != null:
			shown.texture = shop.texture_for(item_id)
			shown.modulate = Color.WHITE
		var caption: Control = overlay.find_child("Wait", true, false)
		if caption != null:
			caption.visible = false

var _pack_arts: Dictionary = {}
func _pack_art(offer: Dictionary) -> Texture2D:
	var asset:= str(offer.get("image", ""))
	if asset.is_empty() or shop == null:
		return null
	if not _pack_arts.has(asset):
		_pack_arts[asset] = shop.asset_texture(asset)
	return _pack_arts[asset]

func _on_asset_ready(asset: String) -> void:
	_pack_arts[asset] = shop.asset_texture(asset) if shop != null else null

func _on_catalog() -> void:
	_note_free_guess()
	_pose_dirty = 2
	_invalidate_counts()

	_content_dirty = true
	_refresh_balance()
	if not _flush_queued:
		_flush_queued = true
		call_deferred("_flush_content")

var _content_dirty:= false
var _rail_pending:= false
var _initial_content:= false
var _portraits_to_load:= 0
var _frames_open:= 0
var _flush_queued:= false

func _flush_content() -> void:
	_flush_queued = false
	if not _content_dirty or _mode == "reveal":
		return
	_content_dirty = false
	_tprof("relecture du catalogue", func() -> void: _prof("relecture du catalogue", _rebuild_content), 0.0)

func _rebuild_content() -> void:
	_pose_dirty = 2
	if not _built:
		return
	var offers:= _offers()
	var key:= ""
	for offer in offers:
		var o: Dictionary = offer
		var n:= _offer_count(o)
		key += "%s:%d:%d:%s|" % [str(o.get("id", "")), n.y, n.x, offer_title(o)]
	key += "%s|%s|%s" % [str(shop != null and shop.reachable), str(_is_linked()), TextCatalogScript.ui_text("novashop.title", "NovaShop")]
	if key != _home_key:
		_home_key = key
		_build_home_hud(offers)

		if not phone_layout and (is_processing() or is_visible_in_tree() or _initial_content):
			_rail_pending = true
		else:
			_build_rail(offers)
		_layout_dirty = true
	if not _offer_id.is_empty():
		var offer: Dictionary = shop.offer_of(_offer_id) if shop != null else {}
		if offer.is_empty():
			_offer_id = ""
			_items = []
			if _mode != "reveal":
				_mode = "home"
				_fly_target = 0.0
		else:
			_refresh_space(offer)
	_refresh_rail()
	_refresh_status()
	_refresh_balance()

func _refresh_space(offer: Dictionary) -> void:
	_pose_dirty = 2
	var keep:= ""
	if _front_index >= 0 and _front_index < _items.size():
		keep = str((_items[_front_index] as Dictionary).get("id", ""))
	_items = _space_items(offer)
	if not keep.is_empty():
		for i in _items.size():
			if str((_items[i] as Dictionary).get("id", "")) == keep:
				var shift:= float(i) - roundf(_scroll)
				_scroll += shift
				_scroll_target += shift
				break
	_scroll = clampf(_scroll, 0.0, maxf(0.0, _items.size() - 1.0))
	_scroll_target = clampf(_scroll_target, 0.0, maxf(0.0, _items.size() - 1.0))
	_build_constellation(offer)
	_build_space_hud(offer)

func _build_constellation(offer: Dictionary) -> void:
	if _stage == null:
		return
	var c:= _constellation_data(offer)
	_stage.space.set_constellation(c["points"], c["lit"], _offer_tint(offer), c["joined"])

func _constellation_data(offer: Dictionary) -> Dictionary:
	_ensure_layout()
	var L:= _layout
	var front: Vector3 = L["front"]
	var center:= Vector3(front.x, front.y + (2.6 if phone_layout else 0.5), - float(L["D"]) - 14.0 - 3.0)
	var cache_key:= "%s|%s" % [str(offer.get("id", "")), str(center)]
	if not _const_cache.has(cache_key):
		var pool: Array = shop.offer_items(offer).duplicate()
		pool.sort_custom( func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("id", "")) < str(b.get("id", "")))
		var extent:= Vector2(5.0, 5.5) if phone_layout else Vector2(15.0, 8.0)
		var made: Dictionary = SpaceScript.constellation_points(str(offer.get("id", "")), pool.size(), center, extent)
		var lit: Array = []
		for item in pool:
			lit.append(bool((item as Dictionary).get("owned", false)))
		made["lit"] = lit
		_const_cache[cache_key] = made
	return _const_cache[cache_key]

func _balance_chip() -> Control:
	return HomeHudScript.balance_chip(self)

func _refresh_balance() -> void:
	HomeHudScript.refresh_balance(self)

func _open_link_panel() -> void:
	if Engine.has_meta("ec_novacoin_open"):
		(Engine.get_meta("ec_novacoin_open") as Callable).call()

func _button_shell(content: Control, faces: Array, pad: Vector2) -> Button:
	return WidgetsScript.button_shell(content, faces, pad)

func _face(bg: Color, radius: float, border:= Color(0, 0, 0, 0), border_w:= 0, shadow:= Color(0, 0, 0, 0)) -> StyleBoxFlat:
	return WidgetsScript.face(self, bg, radius, border, border_w, shadow)

func _row_box(sep: float) -> HBoxContainer:
	return WidgetsScript.row_box(self, sep)

func _button_primary(text: String, price: String, font:= 17.0) -> Button:
	return WidgetsScript.button_primary(self, text, price, font)

func _set_primary(b: Button, text: String, price: String, color:= PINK) -> void:
	WidgetsScript.set_primary(b, text, price, color)

static func button_text(b: Button) -> String:
	return WidgetsScript.button_text(b)

func _button_secondary(text: String, font:= 15.0, border:= Color(1, 1, 1, 0.18)) -> Button:
	return WidgetsScript.button_secondary(self, text, font, border)

func _set_secondary_text(b: Button, text: String) -> void:
	WidgetsScript.set_secondary_text(b, text)

func _button_round(glyph: String, side: float, font:= 28.0) -> Button:
	return WidgetsScript.button_round(self, glyph, side, font)

func _hit_button(name_text: String) -> Button:
	return WidgetsScript.hit_button(self, name_text)

func _centered(text: String, font: float, color: Color, bold:= false) -> Label:
	return WidgetsScript.centered(self, text, font, color, bold)

func _vbox(sep: float, center:= true) -> VBoxContainer:
	return WidgetsScript.vbox(self, sep, center)

func _place(ctrl: Control, at: Vector2, anchor:= Vector2.ZERO) -> void:
	WidgetsScript.place(ctrl, at, anchor)

func _alpha(ctrl: Control, a: float) -> void:
	WidgetsScript.alpha(ctrl, a)

func _rarity_pill(rarity: String, font:= 12.0) -> PanelContainer:
	return WidgetsScript.rarity_pill(self, rarity, font)

func _copies_pill(copies: int, font:= 12.0) -> PanelContainer:
	return WidgetsScript.copies_pill(self, copies, font)

func _build_home_hud(offers: Array) -> void:
	HomeHudScript.build_home_hud(self, offers)

func _count_line() -> Control:
	return HomeHudScript.count_line(self)

func _refresh_status() -> void:
	HomeHudScript.refresh_status(self)

func _build_rail(offers: Array) -> void:
	RailHudScript.build_rail(self, offers)


func _rail_row(id: String, text: String, portrait: Texture2D, tint: Color, progress: float, parent: Control, count:= "") -> Button:
	return RailHudScript.rail_row(self, id, text, portrait, tint, progress, parent, count)

func _refresh_rail() -> void:
	RailHudScript.refresh_rail(self)

func _build_space_hud(offer: Dictionary) -> void:
	SpaceHudScript.build_space_hud(self, offer)

var _hud_steps: Array = []

var _stage_hud:= false
var _hud_steps_frame:= 0

func _finish_hud(all:= true) -> void:
	while not _hud_steps.is_empty():
		var step: Callable = _hud_steps.pop_front()
		step.call()
		if not all:
			return

func _make_sell_bar(offer: Dictionary) -> Control:
	return SpaceHudScript.make_sell_bar(self, offer)

func _build_sheet(offer: Dictionary, layer: Control) -> void:
	SpaceHudScript.build_sheet(self, offer, layer)

func _count_button(offer: Dictionary, n: int) -> Button:
	return SpaceHudScript.count_button(self, offer, n)

func choose_count(n: int) -> void:
	_finish_hud()
	_pose_dirty = 2
	if shop == null or not shop.offers_count(n):
		return
	_count_choice = n
	_space_key = ""
	var o: Dictionary = shop.offer_of(_offer_id)
	if not o.is_empty():
		_build_space_hud(o)

func _refresh_sheet() -> void:
	SpaceHudScript.refresh_sheet(self)

func _on_sheet_resized() -> void:
	# Desktop keeps _ui_scale() == 1.0 at every window size, so the sheet is not
	# rebuilt on resize. Re-stage the space HUD only when the window crosses the
	# narrow threshold (the sheet switches between one row and stacked rows).
	if not _built or phone_layout or not _layers.has("space") or _offer_id.is_empty() or shop == null:
		return
	var want:= size.x < SHEET_NARROW_X
	if want == _sheet_narrow:
		return
	_sheet_narrow = want
	_space_key = ""
	if _mode == "space" or _mode == "big":
		call_deferred("_restage_space_hud")

func _restage_space_hud() -> void:
	if not _built or phone_layout or shop == null or _offer_id.is_empty():
		return
	if _mode != "space" and _mode != "big":
		return
	var offer: Dictionary = shop.offer_of(_offer_id)
	if offer.is_empty():
		return
	_finish_hud()
	_refresh_space(offer)

func _pack_icon(tint: Color) -> Control:
	return SpaceHudScript.pack_icon(self, tint)


func _refresh_caption(force:= false) -> void:
	SpaceHudScript.refresh_caption(self, force)

func _build_big_hud(_offer: Dictionary) -> void:
	SpaceHudScript.build_big_hud(self, _offer)

func _front_item() -> Dictionary:
	if _items.is_empty():
		return {}
	var index:= clampi(int(roundf(_scroll)), 0, _items.size() - 1)
	return _items[index]

func _refresh_big() -> void:
	SpaceHudScript.refresh_big(self)

func _open_front_viewer() -> void:
	var item:= _front_item()
	if not item.is_empty():
		_open_viewer(item)

func _enter_space(offer_id: String) -> void:
	_pose_dirty = 2
	if shop == null:
		return
	var offer: Dictionary = shop.offer_of(offer_id)
	if offer.is_empty() or _mode == "reveal":
		return
	_ensure_layout()
	if _mode == "home" and _fly < 0.5:
		_fly_from = _mark_pos(offer_id)
	if offer_id != _offer_id or _items.is_empty():
		_offer_id = offer_id
		_tprof("cartes de l'espace", func() -> void: _items = _space_items(offer), 0.5)
		_scroll = 0.0
		_scroll_target = 0.0
		_scroll_vel = 0.0
		_appear = 0.0
		_space_key = ""
		_tprof("constellation", _build_constellation.bind(offer), 0.5)
		_stage_hud = true
		_tprof("interface de l'espace", _build_space_hud.bind(offer), 0.5)
		_stage_hud = false
	_mode = "space"
	_fly_target = 1.0
	_focus_target = 0.0
	_refresh_rail()

var _space_warmed:= false
var _warm_step:= 0

func _warm_space() -> void:
	if _space_warmed or shop == null:
		return
	var offers:= _offers()
	if offers.is_empty():
		return
	var offer: Dictionary = offers[mini(1, offers.size() - 1)]
	match _warm_step:
		0:
			var scratch:= Control.new()
			scratch.visible = false
			add_child(scratch)
			_build_sheet(offer, scratch)
			scratch.queue_free()
			_n.erase("buy")
			_n.erase("free_line")
			_n.erase("counts")
			_n.erase("sheet")
		1:
			_build_big_hud(offer)
		2:

			for o in offers:
				if str((o as Dictionary).get("id", "")) == NovaShop.ALL:
					_space_items(o)
					_constellation_data(o)
		_:
			_space_warmed = true
			var keep_items:= _items
			_offer_id = str(offer.get("id", ""))
			_items = _space_items(offer)
			_space_key = ""
			_build_space_hud(offer)
			_offer_id = ""
			_items = keep_items
			_space_key = ""
	_warm_step += 1

func open_space(offer_id: String) -> void:
	_prof("space enter", _enter_space.bind(offer_id))

func _go_home() -> void:
	_pose_dirty = 2
	if _mode == "reveal":
		return
	_mode = "home"
	_fly_target = 0.0
	_focus_target = 0.0
	_refresh_rail()

func go_home() -> void:
	_go_home()

func _step(direction: int) -> void:
	_pose_dirty = 2
	if (_mode != "space" and _mode != "big") or _items.is_empty():
		return
	_scroll_vel = 0.0
	_scroll_target = clampf(roundf(_scroll_target) + direction, 0.0, _items.size() - 1.0)

func scroll_to(index: int, instant:= false) -> void:
	_pose_dirty = 2
	_scroll_vel = 0.0
	_scroll_target = clampf(float(index), 0.0, maxf(0.0, _items.size() - 1.0))
	if instant:
		_scroll = _scroll_target
		_refresh_caption(true)

func open_big() -> void:
	_open_big()

func _open_big() -> void:
	_finish_hud()
	_pose_dirty = 2
	if _mode != "space":
		return
	_mode = "big"
	_focus_target = 1.0
	_refresh_big()

func _close_big() -> void:
	_pose_dirty = 2
	if _mode != "big":
		return
	_mode = "space"
	_focus_target = 0.0

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or (_overlay != null and is_instance_valid(_overlay)):
		return
	if event.is_action_pressed("ui_cancel"):
		if _mode == "big":
			_close_big()
		elif _mode == "space":
			_go_home()
		else:
			return
		get_viewport().set_input_as_handled()
	elif _mode == "space" and event.is_action_pressed("ui_left"):
		_step(-1)
		get_viewport().set_input_as_handled()
	elif _mode == "space" and event.is_action_pressed("ui_right"):
		_step(1)
		get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	_pose_dirty = 2
	if event is InputEventMouseMotion:
		var motion:= event as InputEventMouseMotion
		_pointer = motion.position
		if _pressing and motion.position.distance_to(_press_pos) > _s(14.0):
			_moved = true
		if _pressing and _mode == "space":
			var dx:= motion.position.x - _press_pos.x
			if not _dragging and absf(dx) > _s(10.0):
				_dragging = true
				_drag_last = motion.position
				_drag_time = _t
			if _dragging:
				var unit:= _step_px()
				_scroll = clampf(_press_scroll - dx / unit, -0.35, maxf(0.0, _items.size() - 1.0) + 0.35)
				var dt:= maxf(_t - _drag_time, 0.001)
				var v:= - (motion.position.x - _drag_last.x) / unit / dt
				_drag_vel = lerpf(_drag_vel, v, 0.5)
				_drag_last = motion.position
				_drag_time = _t
				accept_event()
		return
	if event is InputEventMouseButton:
		var button:= event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_LEFT:
			if button.pressed and _mode == "space":
				_step(-1)
				accept_event()
			return
		if button.button_index == MOUSE_BUTTON_WHEEL_DOWN or button.button_index == MOUSE_BUTTON_WHEEL_RIGHT:
			if button.pressed and _mode == "space":
				_step(1)
				accept_event()
			return
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		_pointer = button.position
		if button.pressed:
			_pressing = true
			_moved = false
			_dragging = false
			_drag_vel = 0.0
			_press_pos = button.position
			_press_scroll = _scroll
			_tilt_at = button.position
			accept_event()
			return
		if not _pressing:
			return
		_pressing = false
		if _dragging:
			_dragging = false
			_scroll_vel = clampf(_drag_vel, -14.0, 14.0)
			_scroll_target = clampf(roundf(_scroll + _scroll_vel * 0.18), 0.0, maxf(0.0, _items.size() - 1.0))
			accept_event()
			return

		if not _moved:
			_tap(button.position)
		accept_event()

func _step_px() -> float:
	_ensure_layout()
	return maxf(_s(60.0), float(_layout.get("step_px", 200.0)))

func _tap(at: Vector2) -> void:
	match _mode:
		"home":
			for raw in _n.get("marks", []):
				var mark: Dictionary = raw
				var hit: Button = mark["hit"]
				if hit.visible and Rect2(hit.position, hit.size).has_point(at):
					_enter_space(str(mark["id"]))
					return
		"space":
			for raw in _slots:
				var slot: Dictionary = raw
				if absf(float(slot["rel"])) < 0.5 and _stage.card_rect(slot["card"]).has_point(at):
					_open_big()
					return
			for raw in _slots:
				var slot: Dictionary = raw
				if absf(float(slot["rel"])) >= 0.5 and absf(float(slot["rel"])) < 2.5 and _stage.card_rect(slot["card"]).has_point(at):
					_scroll_vel = 0.0
					_scroll_target = float(slot["index"])
					return
		"big":
			var card = _slots_front_card()
			if card != null and _stage.card_rect(card).grow(_s(20)).has_point(at):
				return
			_close_big()
		"reveal":
			_reveal_tap(at)

func _slots_front_card():
	for raw in _slots:
		if absf(float((raw as Dictionary)["rel"])) < 0.5:
			return (raw as Dictionary)["card"]
	return null

func _process(delta: float) -> void:
	if not is_visible_in_tree() or _stage == null:
		_sync_activity()
		return
	var _prof_t0:= Time.get_ticks_usec()
	_process_body(delta)
	_tick_free_line(delta)
	if _trace:
		var now:= Time.get_ticks_usec()
		print("NSP_TRACE %d intervalle %.1f pose %.2f traitement %.2f physique %.2f navigation %.2f objets %d mode %s" % [_trace_n, (now - _trace_last) / 1000.0, (now - _prof_t0) / 1000.0, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_NAVIGATION_PROCESS) * 1000.0, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), _mode])
		_trace_last = now
		_trace_n += 1
	if _profile:
		var spent:= Time.get_ticks_usec() - _prof_t0
		if spent > 300:
			_note_step("TOTAL", spent / 1000.0)
		_prof_sum += spent
		_prof_max = maxi(_prof_max, spent)
		_prof_n += 1
		if _prof_n >= 60:
			print("NSP_PROFIL mode %s : pose %.2f ms/image, pire %.2f" % [_mode, _prof_sum / 60000.0, _prof_max / 1000.0])
			_prof_sum = 0
			_prof_max = 0
			_prof_n = 0

var _profile:= OS.get_environment("ENDCHAT_NSP_PROFIL") == "1"
var _trace:= OS.get_environment("ENDCHAT_NSP_TRACE") == "1"
var _ab:= OS.get_environment("ENDCHAT_NSP_AB")
var _trace_last:= 0

func _tprof(label: String, f: Callable, limit:= 2.0) -> void:
	if not _trace and not _profile:
		f.call()
		return
	var t0:= Time.get_ticks_usec()
	f.call()
	var ms:= (Time.get_ticks_usec() - t0) / 1000.0
	if _profile and ms > 0.3:
		_note_step(label, ms)
	if _trace and ms > limit:
		print("NSP_ETAPE %s %.2f ms" % [label, ms])

func _note_step(label: String, ms: float) -> void:
	Engine.set_meta("nsp_note", str(Engine.get_meta("nsp_note", "")) + "%s %.1f; " % [label, ms])
var _trace_n:= 0
var _prof_sum:= 0
var _prof_n:= 0
var _prof_max:= 0

func _prof(label: String, f: Callable) -> void:
	var t0:= Time.get_ticks_usec()
	f.call()
	if _profile:
		_note_step(label, (Time.get_ticks_usec() - t0) / 1000.0)
		print("NSP_PROFIL %s : %.2f ms" % [label, (Time.get_ticks_usec() - t0) / 1000.0])

func _process_body(delta: float) -> void:
	delta = minf(delta, 0.1)
	var reduced:= _reduced()
	_t += delta
	_tprof("art", _collect_art)
	if _stage.space.poll():
		_pose_dirty = 2
	_tprof("mise en place", _ensure_layout)

	_fly = move_toward(_fly, _fly_target, delta / (1.4 if _fly_target > _fly else 0.9))
	if (_mode == "space" or _mode == "big" or _mode == "reveal") and not _offer_id.is_empty() and _fly_target > 0.5:
		if _fly > 0.4:
			_appear = move_toward(_appear, 1.0, delta / 1.15)
	else:
		_appear = move_toward(_appear, 0.0, delta / 0.4)
	_focus = move_toward(_focus, _focus_target, delta / (0.6 if _focus_target > _focus else 0.4))
	_ceremony = move_toward(_ceremony, _ceremony_target, delta / 0.35)
	if reduced:

		_fly = move_toward(_fly, _fly_target, delta / 0.3)
		if _fly_target > 0.5 and not _offer_id.is_empty():
			_appear = move_toward(_appear, 1.0, delta / 0.3)

	if not _dragging and not _items.is_empty():
		if absf(_scroll_vel) > 0.01:
			_scroll += _scroll_vel * delta
			_scroll_vel *= exp( - delta * 5.0)
			_scroll_target = clampf(roundf(_scroll + _scroll_vel * 0.18), 0.0, _items.size() - 1.0)
			if absf(_scroll_vel) < 1.2:
				_scroll_vel = 0.0
		else:
			_scroll = lerpf(_scroll, _scroll_target, 1.0 - exp( - delta * 11.0))
			if absf(_scroll - _scroll_target) < 0.0005:
				_scroll = _scroll_target
		_scroll = clampf(_scroll, -0.35, _items.size() - 1.0 + 0.35)
	elif _dragging:
		_scroll_target = clampf(roundf(_scroll), 0.0, maxf(0.0, _items.size() - 1.0))

	var tilting:= false
	if _mode == "big" or (_mode == "reveal" and bool(_rv.get("tilt", false))):
		tilting = _pressing or ( not phone_layout and _hovering_card)
	_tilt_amount = move_toward(_tilt_amount, 1.0 if tilting else 0.0, delta / 0.25)
	if tilting:
		_tilt_at = _tilt_at.lerp(_pointer, 1.0 - exp( - delta * 18.0))
	if _mode == "reveal":
		_reveal_tick()

	var settled:= _rv.is_empty() and not _dragging and not _pressing and _scroll_vel == 0.0\
	and _scroll == _scroll_target and _fly == _fly_target and _focus == _focus_target\
	and _ceremony == _ceremony_target and (_appear == 0.0 or _appear == 1.0)\
	and _tilt_amount == 0.0 and _art_jobs.is_empty() and not _art_wanted and _warm == 0 and not _fade.visible\
	and _pal_settled and not _hovering_card
	if not settled:
		_pose_dirty = 2

	if _pose_dirty > 0:
		_pose_dirty -= 1
		_stage.set_still(false)
		_still_wait = 2
		_tprof("pose", _pose.bind(reduced, delta))
	elif _still_wait > 0:

		_still_wait -= 1
		if _still_wait == 0:
			_stage.set_still(true)

	_frames_open += 1
	if _initial_content and _frames_open > 1:
		_initial_content = false
		if _content_dirty:
			_content_dirty = false
			_tprof("contenu", _rebuild_content, 0.5)
	elif _rail_pending:
		_rail_pending = false
		_tprof("rail", func() -> void: _build_rail(_offers()))
		_refresh_rail()
		_refresh_status()
		_refresh_balance()
	elif not _space_warmed and _mode == "home" and _frames_open > 3 and _home_key != "":

		_tprof("warm-up", _warm_space, 0.5)
	_collect_portraits()
	if _warm > 0:
		_warm -= 1

		if not reduced and _stage.fx_built:
			_stage.fx.warm(_stage.cam.position + Vector3(0, 0, -3))
	if _fade.visible:
		_fade.modulate.a = move_toward(_fade.modulate.a, 0.0, delta / 0.3) if _warm <= 0 else 1.0
		_fade.visible = _fade.modulate.a > 0.001

func _ensure_layout() -> void:
	LayoutScript.ensure_layout(self)

func _compute_layout() -> void:
	LayoutScript.compute_layout(self)

func _compute_home_layout() -> void:
	LayoutScript.compute_home_layout(self)

func _mark_pos(offer_id: String) -> Vector3:
	return LayoutScript.mark_pos(self, offer_id)

func _pose(reduced: bool, delta: float) -> void:
	var cam: Camera3D = _stage.cam
	_stage.begin_frame()
	_art_wanted = false
	_flash.modulate.a = 0.0
	cam.position = Vector3.ZERO
	cam.rotation = Vector3.ZERO

	var t:= 0.0
	var fe:= _eio(_fly)
	cam.position.z = -3.0 * fe if not reduced else 0.0

	var offer: Dictionary = shop.offer_of(_offer_id) if shop != null and not _offer_id.is_empty() else {}
	var tint:= _offer_tint(offer) if not offer.is_empty() else Color("c9a8ff")
	var c1:= GALAXY_C1.lerp(Color("2a1a7a").lerp(tint.darkened(0.55), 0.5), fe)
	var c2:= GALAXY_C2.lerp(tint.lerp(Color("5c7cff"), 0.35), fe)
	var k:= 1.0 - exp( - delta * 6.0)
	_pal_c1 = _pal_c1.lerp(c1, k)
	_pal_c2 = _pal_c2.lerp(c2, k)

	_pal_settled = _pal_c1.is_equal_approx(c1) or (Vector4(_pal_c1.r - c1.r, _pal_c1.g - c1.g, _pal_c1.b - c1.b, 0).length() < 0.004 and Vector4(_pal_c2.r - c2.r, _pal_c2.g - c2.g, _pal_c2.b - c2.b, 0).length() < 0.004)
	if _pal_settled:
		_pal_c1 = c1
		_pal_c2 = c2
	_stage.space.set_palette(_pal_c1, _pal_c2, 1.0)
	var star_light:= 1.0 - 0.45 * clampf(_focus, 0.0, 1.0)

	var speed:= _scroll_vel if absf(_scroll_vel) > 0.0 else (_drag_vel if _dragging else 0.0)
	if not reduced:
		cam.position.x += - clampf(speed, -8.0, 8.0) * 0.035
	var ceremony:= clampf(_ceremony, 0.0, 1.0)
	_slots = []
	_hovering_card = false
	if ceremony < 0.999:
		if _fly < 0.92:
			_tprof("accueil", _pose_home.bind(t, 1.0 - ceremony, _fly if not reduced else 0.0, (1.0 - _fly) if reduced else 1.0), 1.0)
		if not _offer_id.is_empty() and _appear > 0.001:
			_tprof("carrousel", _pose_carousel.bind(t, _appear * (1.0 - ceremony), reduced), 1.0)
		var const_a:= _seg(_appear, 0.3, 1.0) * (1.0 - 0.8 * clampf(_focus, 0.0, 1.0)) * (1.0 - ceremony)
		_stage.space.set_constellation_alpha(const_a if not _offer_id.is_empty() else 0.0)
	else:
		_stage.space.set_constellation_alpha(0.0)
	if not _rv.is_empty():
		star_light *= _pose_reveal(reduced)
	_stage.space.set_time(0.0 if reduced else 1.0, star_light)
	if _ab != "nohud":
		_tprof("hud", _pose_hud.bind(ceremony), 1.0)
	_flash.visible = _flash.modulate.a > 0.003
	_stage.end_frame()

func _pose_home(t: float, alpha: float, fly: float, fade:= 1.0) -> void:
	var cam_pos: Vector3 = _stage.cam.position
	var marks: Dictionary = _layout.get("marks", {})
	var target:= _fly_from
	var front: Vector3 = _layout["front"]
	var shift:= Vector3( - target.x + front.x, - target.y + front.y, 0.0) * _eio(clampf(fly * 1.5, 0.0, 1.0)) + Vector3(0, 0, 3.6) * _eio(fly)
	var orb_i:= 0
	var pack_i:= 0
	var _tt:= Time.get_ticks_usec()
	var offers_now:= _offers()
	if _trace and Time.get_ticks_usec() - _tt > 500:
		print("NSP_ETAPE comptes %.2f ms" % ((Time.get_ticks_usec() - _tt) / 1000.0))
	for raw in offers_now:
		_tt = Time.get_ticks_usec()
		var offer: Dictionary = raw
		var id:= str(offer.get("id", ""))
		if not marks.has(id):
			continue
		var mark: Dictionary = marks[id]
		var p: Vector3 = mark["pos"]
		var is_target:= id == _offer_id
		var a:= alpha * fade * ((1.0 - smoothstep(0.55, 0.9, fly)) if is_target else (1.0 - smoothstep(0.1, 0.45, fly)))
		if bool(mark["orb"]):
			if orb_i >= _stage.orbs.size():
				continue
			var mi: MeshInstance3D = _stage.orbs[orb_i]
			_stage.orb_used[orb_i] = true
			orb_i += 1
			var bob:= sin(t * 0.9 + orb_i * 1.7) * 0.03
			mi.position = cam_pos + p + Vector3(0, bob, 0) + shift
			var sc: float = mark["scale"]
			mi.scale = Vector3(sc, sc, 1.0)
			var m: ShaderMaterial = mi.material_override
			var tex:= _offer_portrait(offer)
			if not m.has_meta("tex") or m.get_meta("tex") != tex:
				m.set_meta("tex", tex)
				m.set_shader_parameter("tex", tex)
				if tex != null:
					m.set_shader_parameter("tex_aspect", float(tex.get_width()) / float(tex.get_height()))
			var n:= _offer_count(offer)
			_param(m, "tint", _offer_tint(offer))
			_param(m, "progress", float(n.x) / float(maxi(1, n.y)))
			_param(m, "opacity", a)
			_param(m, "glow", 1.0)
			_param(m, "pulse_phase", float(orb_i))
			_param(m, "pulse", 0.0 if _reduced() else 1.0)
			mi.visible = a > 0.003
			mi.sorting_offset = 1.0
			var center: Vector2 = _stage.to_ctrl(mi.position)
			mark["screen"] = center
			mark["radius"] = _stage.to_ctrl(mi.position + Vector3(sc * 0.36, 0, 0)).x - center.x
			mark["bottom"] = _stage.to_ctrl(mi.position + Vector3(0, - sc * 0.36 - 0.02, 0))
			if _trace and Time.get_ticks_usec() - _tt > 500:
				print("NSP_ETAPE astre %s %.2f ms" % [id, (Time.get_ticks_usec() - _tt) / 1000.0])
		else:
			var sc2: float = mark["scale"]
			var tint:= _offer_tint(offer)
			for k in 3:
				var ci:= 14 + pack_i * 3 + k
				if ci >= _stage.cards.size():
					break
				var c = _stage.cards[ci]
				var art: Texture2D = _pack_art(offer) if k == 1 else null
				_dress(c, "", art != null, art, tint)
				c.rarity_color = tint.lightened(0.15)
				c.flip = (PI if art == null else 0.0) + sin(t * 0.7) * 0.28
				c.rotation = Vector3(0.05 * sin(t * 0.9), 0, (k - 1) * 0.07)
				c.scale = Vector3.ONE * sc2
				c.position = cam_pos + p + Vector3((k - 1) * 0.05 * sc2, sin(t * 1.1) * 0.025 + (1 - k) * 0.012 * sc2, -0.03 * absf(k - 1)) + shift * 0.5
				c.opacity = a
				c.edge_glow = 0.18 + 0.1 * sin(t * 2.0)
				c.halo = 0.55 if k == 1 else 0.0
				c.halo_color = tint.lerp(Color("b06cff"), 0.5)
				c.shadow = 0.35
				c.sheen = 0.5
				c.light = Vector2(0.5 + sin(t * 0.7) * 0.4, 0.3)
				c.foil = 0.0
				c.set_draw_bias(2.0 + (0.01 if k == 1 else 0.0))
				c.visible = a > 0.003
				c.apply()
			pack_i += 1
			if _trace and Time.get_ticks_usec() - _tt > 500:
				print("NSP_ETAPE paquet %s %.2f ms" % [id, (Time.get_ticks_usec() - _tt) / 1000.0])
			var middle: Vector3 = cam_pos + p + shift * 0.5
			var center2: Vector2 = _stage.to_ctrl(middle)
			mark["screen"] = center2
			mark["radius"] = _stage.to_ctrl(middle + Vector3(CardScript.W * 0.5 * sc2, 0, 0)).x - center2.x
			mark["bottom"] = _stage.to_ctrl(middle + Vector3(0, -0.5 * sc2 - 0.05, 0))
		mark["alpha"] = a

static func _param(m: ShaderMaterial, key: String, value: Variant) -> void:
	var memo: Dictionary = m.get_meta("memo", {})
	if memo.has(key) and memo[key] == value:
		return
	memo[key] = value
	m.set_meta("memo", memo)
	m.set_shader_parameter(key, value)

func _dress(c, rarity: String, owned: bool, art: Texture2D, tint: Color) -> void:
	c.rarity_color = _rarity_color(rarity) if not rarity.is_empty() else tint
	c.tint = tint
	c.art = art if owned else null
	c.locked = not owned or art == null
	if art != null:
		c.art_aspect = float(art.get_width()) / float(art.get_height())
	c.foil = float(FOIL.get(rarity, 0.0)) if owned else 0.0
	c.edge_glow = 0.0
	c.flash = 0.0
	c.fade = 0.0
	c.opacity = 1.0
	c.halo = 0.0
	c.halo_spread = 11.0
	c.shadow = 0.45
	c.flip = 0.0
	c.used = true
	c.hide_face = false
	c.sheen = 0.45
	c.light = Vector2(0.3, 0.22)
	c.scale = Vector3.ONE
	c.rotation = Vector3.ZERO
	c.visible = true

func _owned_art(item: Dictionary) -> Array:
	var id:= str(item.get("id", ""))
	var art:= _card_art(id)
	if art != null:
		return [art, 0.0]
	var face:= _portrait(str(item.get("character", "")))
	if face == null:
		face = _emblem()
	return [face, 0.45]

func _pose_carousel(t: float, appear: float, reduced: bool) -> void:
	var L:= _layout
	var cam_pos: Vector3 = _stage.cam.position
	var base: Vector3 = cam_pos + (L["front"] as Vector3)
	var sc: float = L["sc"]
	var R: float = L["R"]
	var step: float = L["step"]
	var f:= clampf(_focus, 0.0, 1.0)
	var fb:= clampf(_back_out(f, 1.1), 0.0, 1.15) if _focus_target > 0.5 and not reduced else _eio(f)
	var center_i:= int(roundf(_scroll))
	var slot:= 0
	_front_index = -1
	var offer: Dictionary = shop.offer_of(_offer_id)
	var single:= _offer_characters(offer).size() == 1
	for k in range(-4, 5):
		var idx:= center_i + k
		if idx < 0 or idx >= _items.size() or slot >= 9:
			continue
		var rel:= float(idx) - _scroll
		var c = _stage.cards[slot]
		slot += 1
		var item: Dictionary = _items[idx]
		var owned:= bool(item.get("owned", false))
		var rarity:= str(item.get("rarity", "commune"))
		var art_fade:= 0.0
		var art: Texture2D = null

		var moving:= absf(_scroll - _scroll_target) > 0.05 or _dragging or absf(_scroll_vel) > 0.0
		if owned and absf(rel) < (1.5 if moving else 3.5):
			var got:= _owned_art(item)
			art = got[0]
			art_fade = got[1]
		var tint:= _offer_tint(offer) if single else _char_tint(str(item.get("character", "")))
		_dress(c, rarity, owned and art != null, art, tint)
		c.scale = Vector3.ONE * sc
		var ang:= rel * step
		var a:= _eo(clampf(appear * 1.7 - absf(rel) * 0.16, 0.0, 1.0))
		var bob:= sin(t * 0.9 + idx) * 0.012 * sc
		var pos:= base + Vector3(R * sin(ang), bob, - R + R * cos(ang))
		pos.z -= (1.0 - a) * 5.0 * (0.0 if reduced else 1.0)
		c.position = pos
		c.rotation = Vector3(0, ang * 0.85, 0)
		c.opacity = a * (1.0 - smoothstep(3.0, 4.3, absf(rel)))
		c.fade = maxf(clampf(absf(rel) * 0.3, 0.0, 0.78), art_fade)
		c.light = Vector2(0.3 - rel * 0.3, 0.22)
		c.sheen = 0.45 * (1.0 - clampf(absf(rel), 0.0, 1.0)) + 0.15
		c.set_draw_bias(5.0 - absf(rel))

		c.shadow = 0.4 if absf(rel) < 1.6 else 0.0
		if absf(rel) < 0.5:
			_front_index = idx
			if owned:
				c.halo = 0.35 if rarity != "legendaire" else 0.7
				c.halo_color = _rarity_color(rarity)

			if f > 0.0:
				var big: Vector3 = cam_pos + (L["big"] as Vector3)
				c.position = c.position.lerp(big, fb)
				c.scale = Vector3.ONE * lerpf(sc, float(L["big_sc"]), clampf(fb, 0.0, 1.0))
				c.rotation.y = lerpf(c.rotation.y, 0.0, clampf(fb, 0.0, 1.0))
				c.set_draw_bias(9.0)
				c.halo = lerpf(c.halo, 0.6 if owned else 0.25, f)
				c.halo_color = _rarity_color(rarity)
				c.shadow = lerpf(0.4, 0.7, f)
				c.fade = art_fade * f
				if not reduced:
					c.rotation.x += sin(t * 1.3) * 0.02 * f
					c.rotation.y += sin(t * 0.9) * 0.03 * f
				if _tilt_amount > 0.0:
					_tilt_from(c, _tilt_at, _tilt_amount * f)
				_hovering_card = _stage.card_rect(c).has_point(_pointer)
		elif f > 0.0:
			c.fade = lerpf(c.fade, 0.9, f)
			c.opacity *= 1.0 - 0.75 * f
		c.visible = c.opacity > 0.003
		c.apply()
		_slots.append({"card": c, "rel": rel, "index": idx, "id": str(item.get("id", ""))})

func _tilt_from(card, at: Vector2, amount: float) -> void:
	var rect: Rect2 = _stage.card_rect(card)
	var half:= (rect.size * 0.5).max(Vector2.ONE)
	var o:= ((at - rect.get_center()) / half).clamp(Vector2(-1.2, -1.2), Vector2(1.2, 1.2))
	card.rotation.x += o.y * 0.26 * amount
	card.rotation.y += o.x * 0.32 * amount
	card.light = card.light.lerp(Vector2(0.5, 0.5) + o * 0.5, amount)
	card.sheen = lerpf(card.sheen, 1.0, amount)

func _pose_hud(ceremony: float) -> void:
	var home_a:= (1.0 - _seg(_fly, 0.0, 0.25)) * (1.0 - ceremony)
	var space_a:= _seg(_appear, 0.55, 1.0) * (1.0 - ceremony)
	var f:= clampf(_focus, 0.0, 1.0)
	_alpha(_layers["home"], home_a)
	_alpha(_layers["space"], space_a * (1.0 - f) if not _offer_id.is_empty() else 0.0)
	_alpha(_layers["big"], _seg(f, 0.55, 1.0) * (1.0 - ceremony) if not _offer_id.is_empty() else 0.0)
	_alpha(_layers["rail"], 1.0 - ceremony)
	if home_a > 0.01:
		for raw in _n.get("marks", []):
			var mark: Dictionary = raw
			var place: Dictionary = (_layout.get("marks", {}) as Dictionary).get(str(mark["id"]), {})
			var hit: Button = mark["hit"]
			var cap: Control = mark["cap"]
			if place.is_empty() or not place.has("screen"):
				hit.visible = false
				cap.visible = false
				continue
			var a:= float(place.get("alpha", 1.0))
			var bottom: Vector2 = place["bottom"]

			if not cap.has_meta("sized"):
				cap.reset_size()
				cap.set_meta("sized", true)
			cap.position = (bottom + Vector2( - cap.size.x * 0.5, 4)).round()
			cap.modulate.a = a
			cap.visible = a > 0.01
			var center: Vector2 = place["screen"]
			var radius: float = absf(float(place["radius"]))
			var h_top:= center.y - (radius if bool(place["orb"]) else radius / CardScript.W)
			var w:= maxf(radius * 2.0, cap.size.x)
			hit.position = Vector2(center.x - w * 0.5, h_top)
			hit.size = Vector2(w, cap.position.y + cap.size.y - h_top)
			hit.visible = a > 0.3
		var notes: Control = _n.get("notes")
		if notes != null and is_instance_valid(notes):
			if not notes.has_meta("sized") or str(notes.get_meta("sized")) != (_n["empty"] as Label).text + (_n["status"] as Label).text:
				notes.reset_size()
				notes.set_meta("sized", (_n["empty"] as Label).text + (_n["status"] as Label).text)
			var free: Rect2 = _layout["free"]
			notes.position = (free.get_center() - notes.size * 0.5 + Vector2(0, size.y * 0.1)).round()
	if space_a * (1.0 - f) > 0.01:
		var cap2: Control = _n.get("caption")
		if cap2 != null and is_instance_valid(cap2):
			_refresh_caption()
			var front: Vector3 = _layout["front"]
			var sc: float = _layout["sc"]
			var bottom2: Vector2 = _stage.to_ctrl(_stage.cam.position + front + Vector3(0, -0.5 * sc, 0))
			if str(cap2.get_meta("sized", "")) != str(_n.get("caption_key", "")):
				cap2.reset_size()
				cap2.set_meta("sized", str(_n.get("caption_key", "")))
			cap2.position = (bottom2 + Vector2( - cap2.size.x * 0.5, _s(16) if phone_layout else 12.0)).round()

			var still:= 1.0 - clampf(absf(_scroll - roundf(_scroll)) * 3.0, 0.0, 1.0)
			cap2.modulate.a = still
		if not phone_layout:
			var front_px: Vector2 = _layout["front_px"]
			var free2: Rect2 = _layout["free"]
			for side in [-1, 1]:
				var arrow: Control = _n.get("arrow%d" % side)
				if arrow != null and is_instance_valid(arrow):
					var where:= Vector2(free2.position.x + 24 if side < 0 else free2.end.x - 24, front_px.y)
					if arrow.get_meta("at", Vector2.INF) != where:
						arrow.set_meta("at", where)
						_place(arrow, where, Vector2(0 if side < 0 else 1, 0.5))
					var off: bool = (side < 0 and _scroll_target <= 0.0) or (side > 0 and _scroll_target >= _items.size() - 1)
					if (arrow as Button).disabled != off:
						(arrow as Button).disabled = off
	if f > 0.01 and not _offer_id.is_empty():
		var bigcap: Control = _n.get("big_cap")
		if bigcap != null and is_instance_valid(bigcap):
			var big_px: Vector2 = _layout["big_px"]
			var big_h: float = _layout["big_h"]
			if phone_layout:
				_place(bigcap, Vector2(size.x * 0.5, big_px.y + big_h * 0.5 + _s(26)), Vector2(0.5, 0))
				_place(_n["big_actions"], Vector2(size.x * 0.5, size.y - _s(64)), Vector2(0.5, 1))
				_place(_n["big_hint"], Vector2(size.x * 0.5, size.y - _s(26)), Vector2(0.5, 1))
			else:
				var x:= big_px.x + big_h * CardScript.W * 0.5 + 48.0
				var width:= clampf(size.x - x - 28.0, 200.0, 360.0)
				(_n["big_title"] as Control).custom_minimum_size.x = width
				(_n["big_hint"] as Control).custom_minimum_size.x = width
				_place(bigcap, Vector2(x, big_px.y), Vector2(0, 0.5))

func _on_pull_pressed(offer_id: String) -> void:
	if shop == null:
		return
	if not _is_linked():
		_open_link_panel()
		return
	_open_confirm(offer_id, _count_choice)

func _open_confirm(offer_id: String, count:= 1) -> void:
	OverlaysScript.open_confirm(self, offer_id, count)

func _on_pull_finished(ok: bool, message: String, cards: Array) -> void:
	if ok:
		_close_overlay()
		if not cards.is_empty():
			_prof("reveal start", func() -> void: _start_reveal(cards, message))
		return
	if _overlay == null or not is_instance_valid(_overlay) or _overlay.name != "Confirm":
		return
	var result: Label = _overlay.find_child("Result", true, false)
	if result != null:
		result.text = message
		result.visible = true
	var cancel: Button = _overlay.find_child("Cancel", true, false)
	if cancel != null:
		cancel.disabled = false
		_set_secondary_text(cancel, _t_("novashop.close", "Close"))

func _arrival_end(i: int) -> float:
	return 0.15 + i * 0.13 + 0.8

func _start_reveal(cards: Array, message: String) -> void:
	_finish_hud()
	_pose_dirty = 2
	_stage.ensure_fx()
	_close_overlay()
	var reduced:= _reduced()
	var rv:= {"t0": _t, "cards": [], "message": message, "queue": false, "next_at": 0.0,
		"legend": -1, "legend_t0": 0.0, "legend_skip": 0.0, "back_t0": -1.0, "grid_t0": -1.0, "skip": 0.0,
		"offer": _offer_id, "reduced": reduced, "tilt": false}
	for raw in cards:
		var won: Dictionary = raw
		var id:= str(won.get("id", ""))
		var item: Dictionary = shop.item(id) if shop != null else {}
		if item.is_empty():
			item = won
		var rarity:= str(won.get("rarity", item.get("rarity", "commune")))
		(rv["cards"] as Array).append({"id": id, "item": item, "rarity": rarity, "dup": bool(won.get("duplicate", false)),
			"dupes": int(won.get("dupes", item.get("dupes", 0))), "tf": NEVER, "tremble": false,
			"character": str(item.get("character", won.get("character", "")))})
		_card_art(id)
	var n: int = (rv["cards"] as Array).size()
	rv["n"] = n
	if n == 1:
		var r:= str((rv["cards"][0] as Dictionary)["rarity"])
		if r == "legendaire":
			rv["legend"] = 0
			rv["legend_t0"] = _t
			rv["flip_at"] = 2.22 if not reduced else 1.2
		else:
			rv["flip_at"] = (1.55 if r == "epique" else 1.3) if not reduced else 0.6
	_rv = rv
	_mode = "reveal"
	_ceremony_target = 1.0
	_focus_target = 0.0
	_build_reveal_hud()
	if n == 1 and int(rv["legend"]) == 0:
		_play_legend_sound(0.0)

func reveal_state() -> Dictionary:
	return _rv

func _now() -> float:
	return _t - float(_rv.get("t0", _t)) + float(_rv.get("skip", 0.0))

func _play_legend_sound(offset: float) -> void:
	var volume:= UiPreferencesScript.get_sfx_volume()
	if volume <= 0.0 or not ResourceLoader.exists(LEGEND_SOUND):
		return
	if _sound == null or not is_instance_valid(_sound):
		_sound = AudioStreamPlayer.new()
		_sound.name = "LegendSound"
		_sound.stream = load(LEGEND_SOUND)
		add_child(_sound)
	_sound.volume_db = linear_to_db(volume)
	_sound.play(maxf(offset, 0.0))

func _all_flipped(now: float) -> bool:
	for raw in _rv.get("cards", []):
		if float((raw as Dictionary)["tf"]) > now:
			return false
	return true

func _flip_card(i: int, now: float) -> void:
	var card: Dictionary = (_rv["cards"] as Array)[i]
	if float(card["tf"]) < NEVER:
		return
	if str(card["rarity"]) == "legendaire":
		_start_lot_legend(i, now)
		return
	var tf:= maxf(now, _arrival_end(i))
	if str(card["rarity"]) == "epique" and not bool(_rv.get("reduced", false)):
		card["tremble"] = true
		tf += 0.35
	card["tf"] = tf

func _start_lot_legend(i: int, now: float) -> void:
	var card: Dictionary = (_rv["cards"] as Array)[i]
	_rv["legend"] = i
	_rv["legend_t0"] = _t
	_rv["legend_skip"] = 0.0
	_rv["back_t0"] = -1.0
	var reduced:= bool(_rv.get("reduced", false))
	card["tf"] = now + ((2.22 - 0.8) if not reduced else 0.6)
	_play_legend_sound(0.8)

func _legend_time() -> float:
	var base:= 0.0 if int(_rv.get("n", 1)) == 1 else 0.8
	return _t - float(_rv["legend_t0"]) + base + float(_rv.get("legend_skip", 0.0))

func _reveal_tick() -> void:
	if _rv.is_empty():
		return
	var now:= _now()
	var n: int = _rv["n"]
	if n == 1:
		return
	var legend: int = _rv["legend"]
	if legend >= 0:
		var back_t0: float = _rv["back_t0"]
		if back_t0 >= 0.0 and _t - back_t0 > 0.55:
			_rv["legend"] = -1
			_rv["back_t0"] = -1.0
			_rv["next_at"] = now + 0.25
		return
	if bool(_rv["queue"]) and now >= float(_rv["next_at"]):
		for i in n:
			var card: Dictionary = (_rv["cards"] as Array)[i]
			if float(card["tf"]) < NEVER:
				continue
			_flip_card(i, now)
			_rv["next_at"] = maxf(float(card["tf"]), now) + 0.42
			break
	if float(_rv["grid_t0"]) < 0.0 and _all_flipped(now):
		var last:= 0.0
		for raw in _rv["cards"]:
			last = maxf(last, float((raw as Dictionary)["tf"]))
		if now > last + 1.0:
			_rv["grid_t0"] = now

func _reveal_tap(at: Vector2) -> void:
	if _rv.is_empty():
		return
	var now:= _now()
	var n: int = _rv["n"]
	var reduced:= bool(_rv["reduced"])
	if n == 1:
		if int(_rv["legend"]) == 0:
			var lt:= _legend_time()
			if lt < 2.0 and not reduced:
				_rv["legend_skip"] = float(_rv["legend_skip"]) + (2.0 - lt)
				if _sound != null and is_instance_valid(_sound) and _sound.playing:
					_sound.seek(2.0)
				return
			if lt > (3.4 if not reduced else 2.0):
				_close_reveal()
			return
		var flip_at: float = _rv["flip_at"]
		if now < flip_at:
			_rv["skip"] = float(_rv["skip"]) + (flip_at - now)
			return
		if now > flip_at + 0.9:
			_close_reveal()
		return
	var legend: int = _rv["legend"]
	if legend >= 0:
		if float(_rv["back_t0"]) < 0.0 and _legend_time() > (3.4 if not reduced else 2.0):
			_rv["back_t0"] = _t
		return
	if float(_rv["grid_t0"]) >= 0.0:
		return

	for i in n:
		var card: Dictionary = (_rv["cards"] as Array)[i]
		if float(card["tf"]) < NEVER or now < _arrival_end(i) - 0.2:
			continue
		if _stage.card_rect(_reveal_card(i)).has_point(at):
			_flip_card(i, now)
			return

func reveal_all() -> void:
	if _rv.is_empty() or int(_rv["n"]) <= 1:
		return
	_rv["queue"] = true
	_rv["next_at"] = maxf(_now(), _arrival_end(0))

func reveal_flip(i: int) -> void:
	if not _rv.is_empty() and i >= 0 and i < int(_rv["n"]):
		_flip_card(i, _now())

func reveal_tap_center() -> void:
	_reveal_tap(size * 0.5)

func _close_reveal() -> void:
	_pose_dirty = 2
	var first:= ""
	for raw in _rv.get("cards", []):
		first = str((raw as Dictionary)["id"])
		break
	_rv = {}
	var layer: Control = _layers.get("reveal")
	if layer != null and is_instance_valid(layer):
		layer.queue_free()
	_layers.erase("reveal")
	_ceremony_target = 0.0
	_mode = "space" if not _offer_id.is_empty() else "home"

	if _content_dirty:
		_content_dirty = false
		_invalidate_counts()
		var keep:= _offer_id
		_offer_id = ""
		_rebuild_content()
		_offer_id = keep
	if not _offer_id.is_empty() and shop != null:
		var offer: Dictionary = shop.offer_of(_offer_id)
		if not offer.is_empty():
			_items = _space_items(offer)
			_space_key = ""
			_build_constellation(offer)
			_build_space_hud(offer)

			for i in _items.size():
				if str((_items[i] as Dictionary).get("id", "")) == first:
					_scroll = float(i)
					_scroll_target = float(i)
					_scroll_vel = 0.0
					break

func close_reveal() -> void:
	_prof("reveal close", _close_reveal)

func _build_reveal_hud() -> void:
	RevealHudScript.build_reveal_hud(self)

func _refresh_again() -> void:
	var again = _rv.get("hud_again")
	if again == null or not is_instance_valid(again) or (again as Button).is_queued_for_deletion():
		return
	var cost:= int(_rv.get("again_cost", 0))
	_set_primary(again, _t_("novashop.again", "Again ×%d") % int(_rv["n"]), NovaCoinServiceScript.format_amount(cost), PINK if _balance() >= cost else Color(PINK, 0.55))

func _summary_text() -> String:
	return RevealHudScript.summary_text(self)

func _stamp_font() -> Font:
	return RevealHudScript.stamp_font(self)

func _set_stamp(i: int) -> void:
	RevealHudScript.set_stamp(self, i)

func _pose_reveal(reduced: bool) -> float:
	var now:= _now()
	var n: int = _rv["n"]
	var light:= 1.0
	_rv["tilt"] = false
	if n == 1:
		var card: Dictionary = (_rv["cards"] as Array)[0]
		if str(card["rarity"]) == "legendaire":
			light = _pose_legend(0, _legend_time(), reduced, _t)
		else:
			_pose_single(card, now, reduced, _t)
	else:
		_pose_lot(now, reduced, _t)
		if int(_rv["legend"]) >= 0:
			light = _pose_legend(int(_rv["legend"]), _legend_time(), reduced, _t)
	return light

func _reveal_card(i: int):
	return _stage.cards[9 + i]

func _arrive(c, t: float, t0: float, dur: float, from: Vector3, to: Vector3, turns: float, reduced: bool) -> float:
	var u:= _seg(t, t0, t0 + dur)
	c.hide_face = true
	if reduced:
		c.position = to
		c.flip = PI
		c.opacity = _seg(t, t0, t0 + 0.3) if t >= t0 else 0.0
		return u
	var e:= _eo(u, 3.2)
	c.position = from.lerp(to, e) + Vector3(0, sin(u * PI) * 0.18, 0)
	c.flip = PI + TAU * turns * (1.0 - e)
	c.rotation.z = (1.0 - e) * 0.5
	c.rotation.x = (1.0 - e) * -0.35
	c.opacity = smoothstep(0.0, 0.12, u) if t >= t0 else 0.0
	return u

func _turn(c, t: float, t0: float, dur: float, lift: float, reduced: bool) -> float:
	if t < t0:
		return 0.0
	c.hide_face = false
	var u:= _seg(t, t0, t0 + dur)
	if reduced:
		c.flip = PI * (1.0 - _eio(u))
		return u
	c.flip = PI * (1.0 - _back_out(u, 1.35))
	var bump:= sin(clampf(u, 0.0, 1.0) * PI)
	c.position += Vector3(0, bump * 0.04, bump * lift) * c.scale.x
	c.rotation.x += - bump * 0.12
	return u

func _signature(rarity: String, ts: float, at: Vector3, slot: int, k: float, reduced: bool) -> void:
	if ts < 0.0 or ts > 3.0 or reduced:
		return
	var col:= _rarity_color(rarity)
	var fx = _stage.fx
	var ring_i:= slot % 3
	var spark_i:= slot % 6
	match rarity:
		"rare":
			fx.ring(ring_i, _eo(_seg(ts, 0.0, 0.75), 2.0), at + Vector3(0, 0, -0.05), 1.15 * k, col.lerp(Color.WHITE, 0.2), 0.9, 0.045)
			fx.sparks(spark_i, ts, at, col, Color("e6f3ff"), {"count": 60, "life": 1.15, "size": 0.02 * k, "drag": 2.8, "gravity": Vector3(0, -0.15, 0), "intensity": 1.0})
		"epique":
			fx.ring(ring_i, _eo(_seg(ts, 0.0, 0.85), 2.0), at + Vector3(0, 0, -0.05), 1.55 * k, col.lerp(Color.WHITE, 0.25), 1.1, 0.05)
			fx.ring((ring_i + 1) % 3, _eo(_seg(ts, 0.12, 1.15), 2.0), at + Vector3(0, 0, -0.06), 2.3 * k, Color("ff5fb4"), 0.7, 0.03)
			fx.sparks(spark_i, ts, at, col, Color("ff8fd0"), {"count": 120, "life": 1.5, "size": 0.024 * k, "drag": 2.4, "gravity": Vector3(0, -0.12, 0), "intensity": 1.1})
			_flash.color = Color(0.7, 0.4, 1.0)
			_flash.modulate.a = maxf(_flash.modulate.a, 0.22 * (1.0 - _seg(ts, 0.0, 0.45)))
		"legendaire":
			pass
		_:
			fx.sparks(spark_i, ts, at, Color("dfe4ee"), Color.WHITE, {"count": 26, "life": 0.85, "size": 0.016 * k, "drag": 3.2, "gravity": Vector3(0, -0.1, 0), "intensity": 0.8})

func _pose_single(card: Dictionary, t: float, reduced: bool, clock: float) -> void:
	var L:= _layout
	var c = _reveal_card(0)
	var rarity:= str(card["rarity"])
	var got:= _owned_art(card["item"])
	_dress(c, rarity, true, got[0], BACK_TINT)
	var sc: float = L["single_sc"]
	c.scale = Vector3.ONE * sc
	var cam_pos: Vector3 = _stage.cam.position
	var to: Vector3 = cam_pos + (L["single"] as Vector3)
	var from: Vector3 = cam_pos + (L["from"] as Vector3)
	_arrive(c, t, 0.0, 0.85, from, to, 3.0, reduced)
	var col:= _rarity_color(rarity)
	var flip_at: float = _rv["flip_at"]

	var tease: float = float({"rare": 0.28, "epique": 0.75}.get(rarity, 0.0)) * _seg(t, 0.85 if not reduced else 0.2, 1.25 if not reduced else 0.5)
	if rarity == "epique" and not reduced:
		tease *= 0.75 + 0.25 * sin(clock * 14.0)
		if t > flip_at - 0.35 and t < flip_at:
			c.position += Vector3(sin(clock * 83.0), cos(clock * 71.0), 0) * 0.004 * sc
	c.edge_glow = tease
	if not reduced:
		c.position.y += sin(clock * 2.2) * 0.01 * sc
	_turn(c, t, flip_at, 0.55 if not reduced else 0.4, 0.12, reduced)
	var ts:= t - (flip_at + (0.16 if not reduced else 0.2))
	c.flash = ((1.0 - _seg(ts, 0.0, 0.3)) * (0.55 if ts >= 0.0 else 0.0) * (0.4 if rarity == "commune" else 1.0)) if not reduced else 0.0
	if ts >= 0.0:
		c.edge_glow = tease * (1.0 - _seg(ts, 0.0, 0.4))
	c.halo = float({"rare": 0.55, "epique": 0.85}.get(rarity, 0.3)) * (_seg(ts, 0.0, 0.25) if ts >= 0.0 else 0.0) + tease * 0.4
	c.halo_color = col
	c.fade = float(got[1]) * _seg(ts, 0.0, 0.2)
	_signature(rarity, ts, to, 0, sc, reduced)
	c.light = Vector2(0.15 + 0.7 * _seg(t, flip_at + 0.3, flip_at + 1.6), 0.25)
	c.sheen = 0.6
	if t > flip_at + 0.9:
		_rv["tilt"] = true
		if _tilt_amount > 0.0:
			_tilt_from(c, _tilt_at, _tilt_amount)
		_hovering_card = _stage.card_rect(c).has_point(_pointer)
	c.set_draw_bias(9.0)
	c.apply()
	_pose_reveal_hud_single(t, flip_at, c, false)

func _pose_reveal_hud_single(t: float, flip_at: float, c, legend: bool) -> void:
	var top: Control = _rv["hud_top"]
	_place(top, Vector2(size.x * 0.5, _s(40) if phone_layout else 26.0), Vector2(0.5, 0))
	_alpha(top, 1.0 - _seg(t, flip_at - (1.3 if legend else 0.0), flip_at + 0.3 - (1.3 if legend else 0.0)))
	var rect: Rect2 = _stage.card_rect(c)
	var bottom:= Vector2(rect.get_center().x, rect.end.y)
	var stamp_box: Control = _rv["hud_stamp_box"]
	var u:= _seg(t, flip_at + (0.4 if legend else 0.35), flip_at + (0.73 if legend else 0.65))
	if stamp_box.get_child_count() > 0:
		var stamp: Control = stamp_box.get_child(0)
		stamp.reset_size()
		stamp_box.size = stamp.size
		stamp.position = Vector2.ZERO
		var off:= ((_s(30) if phone_layout else 22.0) if legend else (_s(18) if phone_layout else 16.0))
		stamp_box.position = (bottom + Vector2(0, off) - stamp_box.size * 0.5).round()
		stamp_box.pivot_offset = stamp_box.size * 0.5
		stamp_box.scale = Vector2.ONE * lerpf(2.4 if legend else 1.8, 1.0, _back_out(u, 2.2 if legend else 2.0))
		_alpha(stamp_box, u)
	var won: Control = _rv["hud_won"]
	_place(won, bottom + Vector2(0, (_s(62) if phone_layout else 46.0) if legend else (_s(50) if phone_layout else 38.0)), Vector2(0.5, 0))
	_alpha(won, _seg(t, flip_at + (0.78 if legend else 0.55), flip_at + (1.18 if legend else 0.9)))
	var hint: Control = _rv["hud_hint"]
	_place(hint, Vector2(size.x * 0.5, size.y - (_s(28) if phone_layout else 24.0)), Vector2(0.5, 1))
	_alpha(hint, _seg(t, flip_at + (1.7 if legend else 1.2), flip_at + (2.1 if legend else 1.6)))

func _pose_legend(i: int, lt: float, reduced: bool, clock: float) -> float:
	var L:= _layout
	var card: Dictionary = (_rv["cards"] as Array)[i]
	var n: int = _rv["n"]
	var c = _reveal_card(i)
	var got:= _owned_art(card["item"])
	_dress(c, "legendaire", true, got[0], BACK_TINT)
	var sc: float = L["single_sc"]
	var to: Vector3 = L["single"]
	_set_stamp(i)
	var light:= 1.0
	var back_t0: float = _rv.get("back_t0", -1.0)
	var back:= _eio(_seg(_t, back_t0, back_t0 + 0.55)) if back_t0 >= 0.0 else 0.0
	if not reduced:

		var push:= 0.2 * _eio(_seg(lt, 0.8, 2.25)) + 0.16 * _eo(_seg(lt, 2.32, 2.6)) - 0.2 * _eio(_seg(lt, 2.7, 4.2))
		var shake:= 0.012 * pow(_seg(lt, 1.2, 2.2), 2.0) * (1.0 if lt < 2.2 else 0.0)
		shake += 0.03 * (1.0 - _seg(lt, 2.32, 2.85)) * (1.0 if lt >= 2.32 else 0.0)
		_stage.cam.position = Vector3(sin(clock * 71.0) * shake, cos(clock * 59.0) * shake, - push * (1.0 - back))
	if n == 1:
		c.scale = Vector3.ONE * sc
		_arrive(c, lt, 0.0, 0.8, L["from"], to, 3.0, reduced)
	else:
		var fan:= _fan_slot(i, n)
		var u:= _eio(_seg(lt, 0.8, 1.3))
		c.position = (fan["pos"] as Vector3).lerp(to, u)
		c.scale = Vector3.ONE * lerpf(float(fan["scale"]), sc, u)
		c.rotation.z = lerpf(float(fan["rotz"]), 0.0, u)
		c.flip = PI
		c.hide_face = true
		c.opacity = 1.0
	if not reduced:
		c.position.y += sin(clock * 2.2) * 0.008 * sc

	var tension:= _seg(lt, 0.8, 2.2) if not reduced else _seg(lt, 0.4, 1.1)
	var pulse:= (0.8 + 0.2 * sin(clock * (10.0 + tension * 14.0))) if not reduced else 1.0
	c.edge_glow = tension * 1.4 * pulse
	c.halo = tension * (1.3 if not reduced else 0.6) * pulse
	c.halo_color = GOLD
	c.halo_spread = lerpf(13.0, 7.0, tension)
	var flip_at:= 2.22 if not reduced else 1.2
	var burst:= 2.32 if not reduced else 1.4
	if not reduced:
		var tremble:= pow(tension, 2.0) * 0.022 * (1.0 if lt < 2.2 else 0.0)
		c.position += Vector3(sin(clock * 97.0), cos(clock * 83.0), 0) * tremble * sc
		c.rotation.z += sin(clock * 61.0) * tremble * 1.5
		_stage.fx.sparks(0, lt - 0.8, to, GOLD, Color("fff3c9"), {"count": 140, "life": 1.4, "size": 0.022 * sc, "implode": true, "intensity": 0.9 * (1.0 - _seg(lt, 2.1, 2.3))})
		var dark:= tension * (1.0 - _seg(lt, 2.3, 2.9))
		light = 1.0 - 0.6 * dark
		_stage.space.set_palette(_pal_c1.lerp(Color("3a2410"), _seg(lt, 2.3, 3.2) * 0.6 * (1.0 - back)), _pal_c2.lerp(GOLD, _seg(lt, 2.3, 3.2) * 0.55 * (1.0 - back)), 1.0 - 0.55 * dark + 0.5 * (1.0 - _seg(lt, 2.3, 3.4)) * (1.0 if lt > 2.3 else 0.0))
	_turn(c, lt, flip_at, 0.42, 0.16, reduced)
	var ts:= lt - burst
	if ts >= 0.0:
		c.edge_glow = 1.4 * (1.0 - _seg(ts, 0.0, 0.6))
		c.halo = lerpf(1.6 if not reduced else 0.8, 0.8 + 0.15 * sin(clock * 2.4), _seg(ts, 0.0, 1.0))
		c.halo_spread = lerpf(6.5, 11.0, _seg(ts, 0.0, 1.0))
		if not reduced and back <= 0.0:
			c.flash = 0.7 * (1.0 - _seg(ts, 0.0, 0.3))
			_flash.color = Color(1.0, 0.85, 0.5)
			_flash.modulate.a = 0.75 * pow(1.0 - _seg(ts, 0.0, 0.32), 2.0)
			var fx = _stage.fx
			fx.ring(0, _eo(_seg(ts, 0.0, 0.9), 2.2), to + Vector3(0, 0, -0.08), 2.4 * sc, Color("ffd27a"), 1.4, 0.05)
			fx.ring(1, _eo(_seg(ts, 0.14, 1.4), 2.0), to + Vector3(0, 0, -0.1), 4.2 * sc, Color("fff0c0"), 0.8, 0.025)
			fx.ring(2, _eo(_seg(ts, 0.3, 1.6), 2.0), to + Vector3(0, 0, -0.12), 1.4 * sc, Color("ff9a3f"), 0.6, 0.06)
			fx.sparks(1, ts, to, GOLD, Color("fffbe8"), {"count": 220, "life": 1.9, "size": 0.03 * sc, "drag": 1.9, "gravity": Vector3(0, -0.22, 0), "intensity": 1.3})
			fx.sparks(2, ts - 0.05, to, Color("ff9a3f"), GOLD, {"count": 120, "life": 2.4, "size": 0.05 * sc, "drag": 3.2, "gravity": Vector3(0, -0.1, 0), "intensity": 0.8})
			fx.sparks(3, ts - 0.4, to + Vector3(0, 0.9 * sc, 0.1), GOLD, Color.WHITE, {"count": 90, "life": 3.6, "size": 0.014 * sc, "drag": 0.6, "gravity": Vector3(0, -0.35, 0), "intensity": 0.9})
			fx.rays(0.75 * _seg(ts, 0.0, 0.35) * (0.85 + 0.15 * sin(clock * 1.7)), to + Vector3(0, 0, -0.2), 2.4 * sc, clock * 0.12, GOLD)
	c.foil = 0.8
	c.light = Vector2(0.1 + 0.8 * _seg(lt, 2.6, 4.0), 0.2 + 0.2 * _seg(lt, 2.6, 4.0))
	c.sheen = 0.75
	c.fade = float(got[1]) * _seg(ts, 0.0, 0.3)
	if lt > burst + 1.6 and back <= 0.0:
		_rv["tilt"] = true
		if _tilt_amount > 0.0:
			_tilt_from(c, _tilt_at, _tilt_amount)
		_hovering_card = _stage.card_rect(c).has_point(_pointer)

	if back > 0.0:
		var slot:= _grid_slot(i, n) if float(_rv["grid_t0"]) >= 0.0 else _fan_slot(i, n)
		c.position = c.position.lerp(slot["pos"], back)
		c.scale = c.scale.lerp(Vector3.ONE * float(slot["scale"]), back)
		c.rotation = c.rotation.lerp(Vector3(0, 0, float(slot["rotz"])), back)
		c.halo = lerpf(c.halo, 0.6, back)
	c.set_draw_bias(12.0)
	c.apply()
	_pose_reveal_hud_single(lt, flip_at, c, true)
	if back > 0.0:
		for key in ["hud_stamp_box", "hud_won", "hud_hint"]:
			var ctrl: Control = _rv[key]
			_alpha(ctrl, ctrl.modulate.a * (1.0 - back))
	if n > 1:
		_alpha(_rv["hud_top"], 0.0)
	return light

func _fan_slot(i: int, n: int) -> Dictionary:
	return LayoutScript.fan_slot(self, i, n)

func _phone_grid() -> Dictionary:
	return LayoutScript.phone_grid(self)

func _grid_slot(i: int, n: int) -> Dictionary:
	return LayoutScript.grid_slot(self, i, n)

func _pose_lot(now: float, reduced: bool, clock: float) -> void:
	var n: int = _rv["n"]
	var L:= _layout
	var cam_pos: Vector3 = _stage.cam.position
	var grid_t0: float = _rv["grid_t0"]
	var to_grid:= _eio(_seg(now, grid_t0, grid_t0 + 0.7)) if grid_t0 >= 0.0 else 0.0
	var legend: int = _rv["legend"]
	var back_t0: float = _rv.get("back_t0", -1.0)
	var dim:= 0.0
	if legend >= 0:
		dim = _seg(_legend_time(), 0.8, 1.2)
		if back_t0 >= 0.0:
			dim *= 1.0 - _seg(_t, back_t0, back_t0 + 0.4)
	for i in n:
		if i == legend:
			continue
		var card: Dictionary = (_rv["cards"] as Array)[i]
		var c = _reveal_card(i)
		var rarity:= str(card["rarity"])
		var got:= _owned_art(card["item"])
		_dress(c, rarity, true, got[0], BACK_TINT)
		var fan:= _fan_slot(i, n)
		var grid:= _grid_slot(i, n)
		var t0:= 0.15 + i * 0.13
		var from: Vector3 = cam_pos + (L["from"] as Vector3)
		var fan_pos: Vector3 = cam_pos + (fan["pos"] as Vector3)
		c.scale = Vector3.ONE * float(fan["scale"])
		_arrive(c, now, t0, 0.8, from, fan_pos, 2.0, reduced)
		var settle:= _seg(now, t0 + 0.5, t0 + 0.8)
		c.rotation.z = lerpf(c.rotation.z, float(fan["rotz"]), settle) if not reduced else float(fan["rotz"])
		if not reduced:
			c.position.y += sin(clock * 1.8 + i) * 0.006 * c.scale.x
		c.set_draw_bias(float(i) * 0.1)
		var col:= _rarity_color(rarity)
		var tf: float = card["tf"]

		var arrived:= _seg(now, t0 + 0.9, t0 + 1.3)
		if rarity == "epique":
			c.edge_glow = arrived * ((0.55 + 0.25 * sin(clock * 12.0)) if not reduced else 0.6) * (1.0 - _seg(now, tf + 0.2, tf + 0.5))
			if bool(card["tremble"]) and now > tf - 0.35 and now < tf:
				c.position += Vector3(sin(clock * 83.0), cos(clock * 71.0), 0) * 0.004 * c.scale.x
		elif rarity == "legendaire":
			c.edge_glow = arrived * ((0.8 + 0.3 * sin(clock * 16.0)) if not reduced else 0.9) * (1.0 - _seg(now, tf + 0.2, tf + 0.5))
		elif rarity == "rare":
			c.edge_glow = arrived * 0.22 * (1.0 - _seg(now, tf + 0.2, tf + 0.5))
		_turn(c, now, tf, 0.45 if not reduced else 0.35, 0.1, reduced)
		var ts:= now - (tf + 0.12)
		c.flash = ((1.0 - _seg(ts, 0.0, 0.3)) * 0.5 if ts >= 0.0 else 0.0) if not reduced else 0.0
		c.halo = (0.25 if rarity == "commune" else (0.9 if rarity == "legendaire" else 0.5)) * (_seg(ts, 0.0, 0.2) if ts >= 0.0 else 0.0) + c.edge_glow * 0.3
		c.halo_color = GOLD if rarity == "legendaire" else col
		c.fade = float(got[1]) * (_seg(ts, 0.0, 0.2) if ts >= 0.0 else 0.0)
		c.light = Vector2(0.2 + 0.6 * _seg(now, tf + 0.2, tf + 1.4), 0.25)
		if to_grid > 0.0:
			c.position = c.position.lerp(cam_pos + (grid["pos"] as Vector3), to_grid)
			c.rotation.z = lerpf(c.rotation.z, 0.0, to_grid)
			c.scale = Vector3.ONE * lerpf(float(fan["scale"]), float(grid["scale"]), to_grid)
			c.set_draw_bias(1.0)
		if rarity != "legendaire":
			_signature(rarity, ts, fan_pos + Vector3(0, 0, 0.05), i, float(fan["scale"]), reduced)
		if dim > 0.0:
			c.fade = maxf(c.fade, 0.85 * dim)
			c.opacity *= 1.0 - 0.6 * dim
		c.visible = c.opacity > 0.003
		c.apply()

	var top: Control = _rv["hud_top"]
	_place(top, Vector2(size.x * 0.5, _s(40) if phone_layout else 26.0), Vector2(0.5, 0))
	if legend < 0:
		_alpha(top, _seg(now, 0.2, 0.6) * (1.0 - to_grid))
		for key in ["hud_stamp_box", "hud_won", "hud_hint"]:
			_alpha(_rv[key], 0.0)
	var low:= 0.0
	for i in n:
		var fs:= _fan_slot(i, n)
		low = maxf(low, _stage.to_ctrl(cam_pos + (fs["pos"] as Vector3) + Vector3(0, -0.5 * float(fs["scale"]), 0)).y)
	var flip_hint: Control = _rv["hud_flip_hint"]
	_place(flip_hint, Vector2(size.x * 0.5, low + (_s(34) if phone_layout else 26.0)), Vector2(0.5, 0))
	var started:= false
	var left:= false
	for raw in _rv["cards"]:
		if float((raw as Dictionary)["tf"]) < NEVER:
			started = true
		else:
			left = true
	_alpha(flip_hint, _seg(now, 1.1, 1.4) * (0.0 if started or legend >= 0 else 1.0))
	var all: Button = _rv["hud_all"]
	_place(all, Vector2(size.x * 0.5, size.y - (_s(70) if phone_layout else 50.0)), Vector2(0.5, 1))
	_alpha(all, _seg(now, 1.1, 1.4) * (1.0 if left and not bool(_rv["queue"]) and legend < 0 else 0.0))
	var summary: Control = _rv["hud_summary"]
	summary.custom_minimum_size.x = size.x * 0.8
	if phone_layout:
		_place(summary, Vector2(size.x * 0.5, float(_phone_grid()["y0"]) - _s(24)), Vector2(0.5, 1))
	else:
		_place(summary, Vector2(size.x * 0.5, 70.0), Vector2(0.5, 0))
	_alpha(summary, _seg(now, grid_t0 + 0.55, grid_t0 + 0.95) if grid_t0 >= 0.0 else 0.0)
	var labels: Array = _rv["hud_labels"]
	for i in n:
		var lab: Control = labels[i]
		var gs:= _grid_slot(i, n)
		var bottom: Vector2 = _stage.to_ctrl(cam_pos + (gs["pos"] as Vector3) + Vector3(0, -0.5 * float(gs["scale"]), 0))
		_place(lab, bottom + Vector2(0, _s(10) if phone_layout else 10.0), Vector2(0.5, 0))
		_alpha(lab, (_seg(now, grid_t0 + 0.6 + i * 0.06, grid_t0 + 0.9 + i * 0.06) * to_grid) if grid_t0 >= 0.0 else 0.0)
	var end: Control = _rv["hud_end"]
	if phone_layout:

		var g:= _phone_grid()
		var rows_end: float = g["end"] if n >= 5 else float(g["y0"]) + (float(g["h"]) + float(g["label"])) * 1.5
		_place(end, Vector2(size.x * 0.5, minf(rows_end + _s(28), size.y - _s(40) - end.size.y)), Vector2(0.5, 0))
	else:
		_place(end, Vector2(size.x * 0.5, size.y - 30.0), Vector2(0.5, 1))
	_alpha(end, _seg(now, grid_t0 + 0.85, grid_t0 + 1.25) if grid_t0 >= 0.0 else 0.0)

func _open_sell_confirm(item_id: String, chars: Array = []) -> void:
	OverlaysScript.open_sell_confirm(self, item_id, chars)

func _on_sale_finished(ok: bool, message: String, _amount: int) -> void:
	var sheet:= _overlay if _overlay != null and is_instance_valid(_overlay) and _overlay.name == "SellConfirm" else null
	if ok:
		_close_overlay()
		_rebuild_content()
		_overlay = _make_scrim()
		_overlay.name = "Sold"
		var width:= _s(340.0)
		var done:= _make_sheet(_overlay, width)
		var column:= UiKit.column(done, _i(12), true)
		var text:= UiKit.wrapped_label(message, _i(15), GOOD)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.size = Vector2(width - _s(36.0), 0.0)
		column.add_child(text)
		var close:= _button_secondary(_t_("novashop.close", "Close"), 14)
		close.name = "Close"
		close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		close.pressed.connect(_close_overlay)
		column.add_child(close)
		return
	if sheet == null:
		return
	var result: Label = sheet.find_child("Result", true, false)
	if result != null:
		result.text = message
		result.visible = true
	var cancel: Button = sheet.find_child("Cancel", true, false)
	if cancel != null:
		cancel.disabled = false
		_set_secondary_text(cancel, _t_("novashop.close", "Close"))

func _open_viewer(item: Dictionary) -> void:
	OverlaysScript.open_viewer(self, item)

func _make_scrim(alpha: float = 0.62) -> Control:
	return OverlaysScript.make_scrim(self, alpha)

func _make_sheet(host: Control, width: float) -> PanelContainer:
	return OverlaysScript.make_sheet(self, host, width)

func _close_overlay() -> void:
	OverlaysScript.close_overlay(self)
