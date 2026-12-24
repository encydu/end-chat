class_name PathScreen
extends Control

const S = preload("res://src/apps/path/path_style.gd")
const G = preload("res://src/apps/path/path_glyph.gd")
const Canvas = preload("res://src/apps/path/path_canvas.gd")
const Plan = preload("res://src/apps/path/path_plan.gd")
const PathServiceScript = preload("res://src/services/path_service.gd")
const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const TextureProviderScript = preload("res://src/services/texture_provider.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const StoryLanguageScript = preload("res://src/services/story_language.gd")

const PHONE_WIDTH:= 540.0
const TRUNK:= "trunk"

const TEXTS:= {
	"title": "Path", "subtitle": "Where you stand with each of them",
	"here": "You are here", "in_progress": "In progress", "steps": "%d / %d steps", "steps_n": "%d steps",
	"photos_of": "%d / %d photos", "photos_n": "%d photos",
	"your_choice": "Your choice", "not_taken": "Not taken", "choice_ahead": "A choice lies ahead",
	"routes_n": "%d possible routes", "route_current": "Your route", "route_done": "Completed",
	"route_ahead": "Not reached yet", "route_closed": "Not taken", "route_unwritten": "Not written yet",
	"end_written": "More is coming", "end_unwritten": "Not written yet",
	"path_of": "%s's path", "junction": "Fork · %d routes", "open": "See her path",
	"other_route": "On a route you didn't take", "routes": "Routes", "back": "Back",
	"no_follow": "Leads nowhere", "elsewhere": "Not on her path", "reserved_here": "What comes next is reserved",
	"empty": "No story yet.",
	"waiting": "Waiting", "wait_prologue": "Opens after the prologue", "wait_girl": "Waiting on %s",
	"wait_story": "Waiting for the story to move on", "skipped": "Skipped", "closed_by": "Closed by your choice with %s",
	"missed": "This choice was never made in this playthrough, so what follows stays closed.",
	"choices_n": "%d possible answers", "same_route": "Same route", "skips_one": "Skips 1 step",
	"skips_n": "Skips %d steps",
	"ending_unwritten": "Her route isn't written yet", "ending_blocked": "Closed by another of your choices",
	"ending_dead": "Your choice ended her story here", "only_on": "Depends on your answer",

	"zoom_chip": "Inner paths", "zoom_inside": "Inside this step", "zoom_choices_n": "%d choices", "zoom_choice_one": "1 choice",
	"zoom_photos_only": "No choices in this step: here are its photos.", "zoom_nothing": "Nothing else to see in this step.",
	"zoom_end": "End of the step", "zoom_join": "The paths meet again", "zoom_unseen": "A choice to come",
	"zoom_missed": "Never came up", "zoom_missed_line": "In this playthrough, the conversation took another path.",
	"zoom_answers_n": "%d answers", "zoom_same": "Same outcome, whatever you answer.", "zoom_answer_n": "Answer %d",
	"zoom_no_photo": "No photos", "zoom_photo_one": "1 photo", "zoom_photo_of_one": "%d / 1 photo", "zoom_straight": "Goes straight on", "zoom_ends": "Ends the step",
	"zoom_rejoins": "Same outcome as another answer", "zoom_rejoins_label": "Same outcome as “%s”",
	"zoom_after_label": "After “%s”", "zoom_after_n": "After answer %d",
}

const ZOOM_IN:= 0.62
const ZOOM_OUT:= 0.42

const ZOOM_GROW_AT:= 0.4
const ZOOM_GROW:= 0.85
const ZoomScript = preload("res://src/apps/path/path_zoom.gd")
const MediaViewerScript = preload("res://src/ui/overlays/media_viewer.gd")

var engine: StoryEngine
var phone:= false

var frozen:= false
var clock:= 0.0
var menu_in:= 1.0
var open_p:= 0.0
var unfold:= 1.0
var scroll:= 0.0
var scroll_x:= 0.0
var swap_p:= 1.0
var screen:= "menu"
var hover_index:= -1

var menu_builds:= 0
var path_builds:= 0
var card_updates:= 0
var last_menu_ms:= 0.0
var last_path_ms:= 0.0

var W:= PHONE_WIDTH
var H:= 1000.0
var _k:= 1.0
var _stage: Control

var _container: SubViewportContainer
var _vp: SubViewport
var _stage_phone:= false
var _bg: Control
var _stars: Array = []
var _layout_key:= ""
var _model_revision:= -1
var _girls: Array = []
var _girl_revisions: Dictionary = {}

var _menu: Control
var _menu_body: Control
var _menu_header: Control
var _cards: Array = []
var _menu_scroll:= 0.0
var _menu_height:= 0.0
var _menu_pill: Control

var _girl_index:= -1
var _girl: Dictionary = {}
var _plan: Dictionary = {}
var _focus: Dictionary = {}
var _accent:= Color("8e7dff")
var _path: Control
var _scroll_box: Control
var _content: Control
var _canvas: Control
var _lanes: Array = []
var _rows: Array = []
var _avatar: TextureRect
var _hero_portrait: TextureRect
var _flyer: TextureRect
var _sticky: Control
var _here_pill: Control
var _geom_dirty:= 0
var _lit_total:= 0.0
var _beacon_y:= -1.0
var _reveal_top:= 0.0
var _geom_sig:= 0.0
var _swap_y:= 1000000000.0
var _avatar_x:= 0.0
var _swap_dir:= 1.0
var _content_h:= 0.0
var _lanes_w:= 0.0
var _swap_from:= -1

var _hits: Array = []
var _press:= false
var _press_pos:= Vector2.ZERO
var _last_pos:= Vector2.ZERO
var _dragging:= false
var _drag_axis:= ""
var _vel:= Vector2.ZERO
var _scroll_goal:= -1.0
var _lazy: Array = []

var _open_dir:= 0
var _unfold_run:= false
var _menu_run:= false
var _swap_run:= false

var zoom_p:= 0.0
var zoom_opens:= 0
var _zoom_dir:= 0
var _zoom: Control
var _zoom_step:= ""
var _zoom_lens: Control
var _lens_box: StyleBoxFlat
var _zoom_flyer: Label
var _zoom_from:= Rect2()
var _zoom_title_from:= Rect2()
var _zoom_title_size:= 16.0
var _zoom_focus:= Vector2.ZERO
var _zoom_origin_label: Label
var _zoom_unfold_run:= false
var _zoom_swipe:= 0.0
var _viewer: Node
var _left_back: Control
var _kb_index:= -1
var _kb_ring: Control
var _bus_seen:= -1
var _service_language:= ""

func _init() -> void:
	set_meta("desktop_native_layout", true)
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	focus_mode = Control.FOCUS_ALL

func setup(value: StoryEngine = null) -> void:
	if value != null: engine = value
	if engine == null and Engine.has_meta("ec_story_engine"):
		engine = Engine.get_meta("ec_story_engine") as StoryEngine
	_subscribe()
	if is_inside_tree(): _sync(true)

func set_compact_layout(compact: bool) -> void:
	if phone == compact and _stage != null: return
	phone = compact
	_layout_key = ""
	if is_inside_tree(): call_deferred("_sync", true)

func refresh() -> void:
	PathServiceScript.reset()
	_sync(false)

func _subscribe() -> void:
	if engine == null: return
	if not engine.changed.is_connected(_on_engine_changed):
		engine.changed.connect(_on_engine_changed)

func _on_engine_changed() -> void:
	if not is_inside_tree() or not is_visible_in_tree(): return
	call_deferred("_sync", false)

func _enter_tree() -> void:
	_subscribe()

func _exit_tree() -> void:
	if engine != null and engine.changed.is_connected(_on_engine_changed):
		engine.changed.disconnect(_on_engine_changed)

func handle_back() -> bool:

	if _viewer != null and is_instance_valid(_viewer) and _viewer.is_inside_tree():
		_viewer.call("close")
		_viewer = null
		return true
	if zoom_active():
		if _zoom_dir >= 0: close_zoom(true)
		return true
	if screen == "path" and _open_dir >= 0:
		go_back(true)
		return true
	return false

func _ready() -> void:
	if engine == null and Engine.has_meta("ec_story_engine"):
		engine = Engine.get_meta("ec_story_engine") as StoryEngine
	_subscribe()
	set_process(is_visible_in_tree())

	call_deferred("_sync", false)

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_inside_tree():
		set_process(is_visible_in_tree())
		if is_visible_in_tree():
			_sync(false)
			if focus_mode != Control.FOCUS_NONE and not has_focus(): grab_focus()

			if screen == "menu" and not frozen:
				menu_in = 0.0
				_menu_run = true
	elif what == NOTIFICATION_RESIZED and is_inside_tree():
		call_deferred("_sync", false)

func _ensure_stage() -> void:
	if _stage != null and _stage_phone == phone: return
	if _stage != null:

		var old: Node = _container if _container != null else _stage
		old.queue_free()
		_container = null
		_vp = null
		_menu = null
		_path = null
		_flyer = null
		_cards.clear()
		_rows.clear()
		_lanes.clear()
		_hits.clear()
		_lazy.clear()
		_forget_zoom()
		_kb_ring = null
		_kb_index = -1
		screen = "menu"
		_girl_index = -1
		_layout_key = ""
	_stage_phone = phone
	_stage = Control.new()
	_stage.name = "Stage"
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if phone:
		_container = SubViewportContainer.new()
		_container.name = "PhoneCanvas"
		_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_container.stretch = false
		add_child(_container)
		_vp = SubViewport.new()
		_vp.transparent_bg = false
		_vp.gui_disable_input = true
		_vp.size_2d_override_stretch = true
		_vp.render_target_update_mode = SubViewport.UPDATE_WHEN_PARENT_VISIBLE
		_container.add_child(_vp)
		_vp.add_child(_stage)
	else:
		add_child(_stage)
	_bg = Control.new()
	_bg.name = "Night"
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.draw.connect(_draw_night)
	_stage.add_child(_bg)
	_kb_ring = Control.new()
	_kb_ring.name = "KeyboardRing"
	_kb_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kb_ring.visible = false
	_kb_ring.draw.connect(_draw_kb_ring)
	_stage.add_child(_kb_ring)

func _sync(force: bool) -> void:
	if not is_inside_tree(): return
	var language:= "%s|%s" % [UiPreferencesScript.get_language_id(), StoryLanguageScript.active()]
	if _service_language != "" and _service_language != language:
		PathServiceScript.reset()
	_service_language = language
	_ensure_stage()
	var logical:= _logical_size()
	var key:= "%s|%d|%d|%s" % [phone, int(logical.x), int(logical.y), language]
	var relayout:= key != _layout_key

	if relayout and _menu != null and not is_visible_in_tree(): return
	var model: Dictionary = PathServiceScript.model(engine) if engine != null else {"girls": [], "revision": -1}
	_bus_seen = RevisionBus.revision(RevisionBus.STORY_PATH)
	var girls: Array = model.get("girls", [])
	var revision:= int(model.get("revision", -1))
	if not relayout and not force and revision == _model_revision and _menu != null: return
	var same_girls:= girls.size() == _girls.size()
	if same_girls:
		for i in girls.size():
			if str(girls[i].get("id", "")) != str(_girls[i].get("id", "")): same_girls = false
	var changed: Array = []
	for i in girls.size():
		var id:= str(girls[i].get("id", ""))
		if int(girls[i].get("revision", -1)) != int(_girl_revisions.get(id, -2)): changed.append(i)
	_girls = girls
	_model_revision = revision
	for g in girls: _girl_revisions[str(g.get("id", ""))] = int(g.get("revision", -1))
	if relayout or _menu == null or not same_girls:
		_layout_key = key
		_apply_size(logical)
		_build_menu()
		if screen == "path" and _girl_index >= 0 and _girl_index < _girls.size():
			_build_path(true)
			_refresh_zoom(true)
		elif screen == "path":
			_close_path_now()
		return

	for i in changed:
		_update_card(int(i))
	if screen == "path" and changed.has(_girl_index):
		_build_path(true)
		_refresh_zoom(false)

func _logical_size() -> Vector2:
	var sz:= size
	if sz.x < 2.0 or sz.y < 2.0: sz = Vector2(1080, 1920) if phone else Vector2(1280, 860)
	if phone:
		var k:= sz.x / PHONE_WIDTH
		return Vector2(PHONE_WIDTH, sz.y / k)
	return sz

func _apply_size(logical: Vector2) -> void:
	W = logical.x
	H = logical.y
	_k = size.x / W if size.x > 2.0 else 1.0
	_stage.size = Vector2(W, H)
	if _vp != null:
		var px:= Vector2i(int(ceil(maxf(size.x, 2.0))), int(ceil(maxf(size.y, 2.0))))
		_container.position = Vector2.ZERO
		_container.size = Vector2(px)
		_vp.size = px
		_vp.size_2d_override = Vector2i(int(W), int(ceil(H)))
	_bg.size = _stage.size
	_stars.clear()
	var rng:= RandomNumberGenerator.new()
	rng.seed = 7
	for i in (90 if phone else 120):
		_stars.append({"p": Vector2(rng.randf() * W, rng.randf() * H * 1.6), "r": rng.randf_range(0.5, 1.5),
			"ph": rng.randf() * TAU, "d": rng.randf_range(0.15, 0.5)})

func t(key: String) -> String:
	return TextCatalogScript.ui_text("path." + key, str(TEXTS.get(key, key)))

func _tier_text(tier: int) -> String:
	match tier:
		2: return ContentAudienceScript.label("incoming")
		3: return ContentAudienceScript.label("supporter")
		0, 1: return ""
		_: return ContentAudienceScript.label("playtest")

func _summary(i: int) -> Dictionary:
	return Plan.summary(_girls[i], _girls)

func _texture(path: String) -> Texture2D:
	return TextureProviderScript.load_texture(path) if not path.is_empty() else null

func _draw_night() -> void:
	_bg.draw_rect(Rect2(Vector2.ZERO, _bg.size), S.NIGHT)
	var k:= open_p if screen == "path" else 0.0
	var a:= Color("6d4cff").lerp(_accent, k)
	var b:= Color("ff5fa2").lerp(_accent.lerp(Color("6d4cff"), 0.5), k)
	var sc:= scroll if screen == "path" else _menu_scroll
	var par:= sc * 0.12
	var drift:= Vector2(sin(clock * 0.21), cos(clock * 0.17)) * 18.0
	if phone:
		S.draw_glow(_bg, Vector2(W * 0.85, 120 - par) + drift, 420, Color(a, 0.3))
		S.draw_glow(_bg, Vector2(W * 0.05, 620 - par) - drift, 380, Color(b, 0.13))
		S.draw_glow(_bg, Vector2(W * 0.7, 1150 - par * 0.5) + drift, 420, Color(a, 0.12))
	else:
		S.draw_glow(_bg, Vector2(W * 0.18, 80) + drift, 520, Color(a, 0.26))
		S.draw_glow(_bg, Vector2(W * 0.82, H * 0.9) - drift, 560, Color(b, 0.1))
		S.draw_glow(_bg, Vector2(W * 0.55, -60) + drift, 420, Color(a, 0.1))
	for s in _stars:
		var p: Vector2 = s.p
		p.y = fposmod(p.y - sc * float(s.d), H * 1.6) - H * 0.3
		var tw:= 0.35 + 0.65 * (0.5 + 0.5 * sin(clock * 1.3 + float(s.ph)))
		_bg.draw_circle(p, float(s.r), Color(1, 1, 1, 0.22 * tw), true, -1.0, true)

func _build_menu() -> void:
	var started:= Time.get_ticks_usec()
	menu_builds += 1
	_kb_index = -1
	if _menu != null:
		_menu.queue_free()
	_hits = _hits.filter( func(h: Dictionary) -> bool: return str(h.kind) != "girl")
	_cards.clear()
	_menu = Control.new()
	_menu.name = "Menu"
	_menu.size = Vector2(W, H)
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_menu)
	if _path != null: _stage.move_child(_menu, _path.get_index())
	_menu_body = Control.new()
	_menu_body.size = Vector2(W, H)
	_menu_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(_menu_body)

	_menu_header = Control.new()
	_menu_header.size = Vector2(W, 140)
	_menu_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu_body.add_child(_menu_header)
	var x0:= 24.0 if phone else 56.0
	var y0:= 22.0 if phone else 40.0
	var title:= S.label(t("title"), 46 if phone else 44, S.INK, 700)
	title.position = Vector2(x0, y0)
	_menu_header.add_child(title)
	var seen:= 0
	var total:= 0
	for g in _girls:
		seen += int(g.get("photos_unlocked", 0))
		total += int(g.get("photos_total", 0))
	_menu_pill = _photo_pill(seen, total, true)
	_menu_header.add_child(_menu_pill)
	_menu_pill.reset_size()
	_menu_pill.position = Vector2(W - x0 - _menu_pill.size.x, y0 + 12)
	var sub:= S.wrap(S.label(t("subtitle"), 17, S.DIM), 2)
	sub.position = Vector2(x0 + 2, y0 + (62 if phone else 60))
	sub.size.x = W - x0 * 2 - (0.0 if phone else 300.0)
	_menu_header.add_child(sub)

	if _girls.is_empty():
		var empty:= S.wrap(S.label(t("empty"), 18, S.DIM), 3)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.position = Vector2(x0, H * 0.42)
		empty.size.x = W - x0 * 2
		_menu_body.add_child(empty)
	for i in _girls.size():
		var card:= _menu_card(i)
		_menu_body.add_child(card.slot)
		_cards.append(card)
	_menu_height = 0.0
	for c in _cards: _menu_height = maxf(_menu_height, (c.slot as Control).position.y + (c.slot as Control).size.y + 28.0)
	_menu_scroll = clampf(_menu_scroll, 0.0, maxf(0.0, _menu_height - H))
	last_menu_ms = float(Time.get_ticks_usec() - started) / 1000.0

func _menu_slot_rect(i: int) -> Rect2:
	if phone:
		return Rect2(16, 142 + i * 256, W - 32, 256)
	var n:= maxi(1, _girls.size())
	var cols:= clampi(int(floor((W - 112.0 + 20.0) / 220.0)), 1, n)
	var cw:= minf(300.0, (W - 112.0 - (cols - 1) * 20.0) / cols)
	var row:= i / cols
	var col:= i % cols
	var used:= cols * cw + (cols - 1) * 20.0
	var left:= (W - used) * 0.5
	var slot_h:= minf(540.0, maxf(320.0, H - 150.0 - 28.0))
	return Rect2(left + col * (cw + 20.0), 150 + row * (slot_h + 32.0), cw, slot_h)

func _update_card(i: int) -> void:
	if i < 0 or i >= _cards.size(): return
	card_updates += 1
	var old: Dictionary = _cards[i]
	var index:= (old.slot as Control).get_index()
	_hits = _hits.filter( func(h: Dictionary) -> bool: return not (str(h.kind) == "girl" and int(h.index) == i))
	(old.slot as Control).queue_free()
	var card:= _menu_card(i)
	_menu_body.add_child(card.slot)
	_menu_body.move_child(card.slot, index)
	_cards[i] = card

	var seen:= 0
	var total:= 0
	for g in _girls:
		seen += int(g.get("photos_unlocked", 0))
		total += int(g.get("photos_total", 0))
	var label:= _menu_pill.find_child("Count", true, false) as Label
	if label != null: label.text = "%d / %d" % [seen, total]

func _photo_pill(seen: int, total: int, big: bool = false) -> PanelContainer:
	var p:= S.panel(S.GLASS, 99, 12 if big else 9, 7 if big else 4, S.GLASS_STROKE)
	var r:= S.hbox(7)
	p.add_child(r)
	r.add_child(G.make("camera", 16 if big else 13, S.DIM))
	var l:= S.label("%d / %d" % [seen, total], (20 if big else 18) if phone else (15 if big else 13), S.INK, 600)
	l.name = "Count"
	r.add_child(l)
	return p

func _chip(text: String, color: Color, size_: int = 13, filled: bool = false) -> PanelContainer:

	var p:= S.panel(Color(S.NIGHT_2.lerp(color, 0.22 if filled else 0.16), 0.88), 99, 9, 3, Color(color, 0.5))
	var r:= S.hbox(6)
	p.add_child(r)
	r.add_child(G.make("dot", size_ - 1, color))
	r.add_child(S.label(text, size_, color.lightened(0.45), 600))
	return p

func _tier_pill(tier: int, size_: int = 12) -> PanelContainer:
	var c:= S.tier_color(tier)
	var p:= S.panel(Color(c, 0.16), 99, 8, 3, Color(c, 0.5))
	var r:= S.hbox(5)
	p.add_child(r)
	r.add_child(G.make("lock", size_ + 1, c.lightened(0.4)))
	r.add_child(S.label(_tier_text(tier), size_, c.lightened(0.5), 700))
	return p

func _menu_card(i: int) -> Dictionary:
	var g: Dictionary = _girls[i]
	var sm:= _summary(i)
	var accent:= S.girl_accent(i)
	var slot_rect:= _menu_slot_rect(i)
	var slot:= Control.new()
	slot.name = "Girl_%s" % str(g.get("id", i))
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.position = slot_rect.position
	slot.size = slot_rect.size
	var card_rect: Rect2
	var pr_h: float
	if phone:
		card_rect = Rect2(0, 50, slot_rect.size.x, 206)
		pr_h = 318.0
	else:
		card_rect = Rect2(0, 70, slot_rect.size.x, slot_rect.size.y - 70.0)
		pr_h = 560.0
	var rad:= 30 if phone else 26

	var card:= Control.new()
	card.position = card_rect.position
	card.size = card_rect.size
	card.clip_contents = true
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.draw.connect( func() -> void:
		card.draw_style_box(S.box(S.NIGHT_2.lerp(accent, 0.09), rad), Rect2(Vector2.ZERO, card.size)))
	slot.add_child(card)
	var light:= Control.new()
	light.size = card.size
	light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	light.draw.connect(_draw_card_light.bind(light, accent, i))

	S.rounded(light, card.size, rad)
	card.add_child(light)

	var pclip:= Control.new()
	pclip.position = Vector2(0, card_rect.position.y - (54 if phone else 76))
	pclip.size = Vector2(card_rect.size.x, card_rect.end.y - pclip.position.y)
	pclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(pclip)
	var portrait:= TextureRect.new()
	portrait.texture = _texture(str(g.get("portrait", "")))
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var asp:= 0.684
	if portrait.texture != null and portrait.texture.get_height() > 0:
		asp = float(portrait.texture.get_width()) / float(portrait.texture.get_height())
	portrait.size = Vector2(pr_h * asp, pr_h)
	if phone:
		portrait.position = Vector2(card_rect.size.x - portrait.size.x + 6, 0)
	else:
		portrait.position = Vector2((card_rect.size.x - portrait.size.x) * 0.5, 0)
	portrait.pivot_offset = Vector2(portrait.size.x * 0.5, portrait.size.y)
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE

	S.rounded(portrait, Vector2(pclip.size.x, pclip.size.y + 200.0), rad, Vector2( - portrait.position.x, -200.0))
	pclip.add_child(portrait)

	var info:= Control.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(info)
	var col:= S.vbox(6)
	info.add_child(col)
	col.add_child(S.one_line(S.label(str(g.get("name", "")), 34 if phone else 30, S.INK, 700)))
	var card_info: Dictionary = sm.get("card", {})
	var here_step: Dictionary = sm.get("here_step", {})
	if bool(g.get("closed", false)):
		col.add_child(S.wrap(S.label(t("other_route"), 14, S.FAINT), 2))
	else:
		if not str(card_info.get("name", "")).is_empty():
			var chip_row:= S.hbox(0)
			chip_row.add_child(_chip(str(card_info.name), S.route_color(str(card_info.get("color_kind", TRUNK)))))
			col.add_child(chip_row)
		col.add_child(S.spacer(2))
		col.add_child(S.label(t("here").to_upper(), 13, Color(accent, 0.95), 700, 2))
		var where:= str(here_step.get("title", ""))
		if not str((g.get("position", {}) as Dictionary).get("fork", "")).is_empty(): where = t("choice_ahead")
		elif where.is_empty(): where = _ending_text(g)
		col.add_child(S.wrap(S.label(where, 17, S.INK, 600), 1 if phone else 2))
	var stats:= S.hbox(14)
	var st_col:= S.vbox(5)
	var steps_total:= int(card_info.get("steps_total", 0))
	var steps_done:= int(card_info.get("steps_done", 0))
	if steps_total > 0:
		st_col.add_child(S.label(t("steps") % [steps_done, steps_total], 13, S.DIM, 600))
		var bar:= Control.new()
		bar.custom_minimum_size = Vector2(110 if phone else 120, 5)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ratio:= float(steps_done) / maxf(1.0, float(steps_total))
		bar.draw.connect( func() -> void:
			bar.draw_style_box(S.box(Color(1, 1, 1, 0.1), 3), Rect2(Vector2.ZERO, bar.size))
			bar.draw_style_box(S.box(accent, 3), Rect2(Vector2.ZERO, Vector2(maxf(6.0, bar.size.x * ratio), bar.size.y))))
		st_col.add_child(bar)
		stats.add_child(st_col)
	var cam:= S.hbox(5)
	cam.add_child(G.make("camera", 14, S.DIM))
	cam.add_child(S.label("%d / %d" % [int(g.get("photos_unlocked", 0)), int(g.get("photos_total", 0))], 13, S.INK, 600))
	stats.add_child(cam)
	if int(sm.get("locked", 0)) > 0:
		var lk:= S.hbox(4)
		lk.add_child(G.make("lock", 13, S.FAINT))
		lk.add_child(S.label(str(int(sm.locked)), 13, S.DIM, 600))
		stats.add_child(lk)

	if phone:
		info.position = Vector2(22, card_rect.position.y + 16)
		col.custom_minimum_size.x = card_rect.size.x * 0.56
		col.size.x = card_rect.size.x * 0.56
		info.add_child(stats)
		stats.position = Vector2(0, card_rect.size.y - 46)
		var side_fade:= S.fade_rect(Vector2(card_rect.size.x * 0.75, card_rect.size.y), true)
		S.rounded(side_fade, card_rect.size, rad)
		card.add_child(side_fade)
	else:

		var fade_layer:= Control.new()
		fade_layer.position = card_rect.position
		fade_layer.size = card_rect.size
		fade_layer.clip_contents = true
		fade_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(fade_layer)
		slot.move_child(fade_layer, info.get_index())
		var fade:= S.fade_rect(Vector2(card_rect.size.x, 330), false)
		fade.position = Vector2(0, card_rect.size.y - 330)
		S.rounded(fade, card_rect.size, rad, Vector2(0, - (card_rect.size.y - 330)))
		fade_layer.add_child(fade)
		var fade2:= S.fade_rect(Vector2(card_rect.size.x, 250), false)
		fade2.position = Vector2(0, card_rect.size.y - 250)
		S.rounded(fade2, card_rect.size, rad, Vector2(0, - (card_rect.size.y - 250)))
		fade_layer.add_child(fade2)
		for l in col.find_children("*", "Label", true, false):
			if l.get_parent().get_parent() is PanelContainer: continue
			(l as Label).add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
			(l as Label).add_theme_constant_override("shadow_outline_size", 8)
			(l as Label).add_theme_constant_override("shadow_offset_y", 1)
		col.custom_minimum_size.x = card_rect.size.x - 36
		col.size.x = card_rect.size.x - 36
		col.add_child(S.spacer(6))

		stats.remove_child(cam)
		var line2:= S.hbox(14)
		line2.add_child(cam)
		for extra in stats.get_children():
			if extra != st_col:
				stats.remove_child(extra)
				line2.add_child(extra)
		col.add_child(stats)
		col.add_child(line2)
		info.position = Vector2(18, card_rect.end.y - 56)
		col.resized.connect(_pin_above.bind(col))
	var edge:= Control.new()
	edge.position = card_rect.position
	edge.size = card_rect.size
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(edge)
	edge.draw.connect( func() -> void:
		var hov:= hover_index == i
		var b: StyleBoxFlat = S.box(Color.TRANSPARENT, rad, Color(accent, 0.75) if hov else Color(1, 1, 1, 0.1), 2 if hov else 1).duplicate()
		b.draw_center = false
		edge.draw_style_box(b, Rect2(Vector2.ZERO, edge.size)))
	var hint: Control = null
	if not phone:
		hint = S.panel(Color(S.NIGHT, 0.7), 99, 10, 5, Color(accent, 0.5))
		var open_row:= S.hbox(6)
		hint.add_child(open_row)
		open_row.add_child(S.label(t("open"), 13, accent.lightened(0.35), 700))
		open_row.add_child(G.make("arrow_right", 13, accent.lightened(0.35)))
		hint.position = Vector2(16, card_rect.end.y - 44)
		hint.modulate.a = 0.0
		slot.add_child(hint)

		info.position.y -= 34
	_hits.append({"kind": "girl", "index": i, "node": edge})
	return {"slot": slot, "card": card, "light": light, "portrait": portrait, "pclip": pclip, "info": info,
		"edge": edge, "hint": hint, "base_y": slot.position.y, "accent": accent, "rect": card_rect}

func _pin_above(col: Control) -> void:
	if is_instance_valid(col): col.position.y = - col.size.y

func _pin_routes(routes: Control, floor_y: float) -> void:
	if is_instance_valid(routes): routes.position.y = maxf(floor_y, H - 24.0 - routes.size.y)

func _ending_text(g: Dictionary) -> String:
	match str(g.get("ending", "written")):
		"unwritten": return t("ending_unwritten")
		"blocked":
			for r in g.get("routes", []):
				for st in (r as Dictionary).get("steps", []):
					var line:= _closed_by_line(st)
					if (st as Dictionary).has("closed_by") and not line.is_empty(): return line
			return t("ending_blocked")
		"dead_end": return t("ending_dead")
	return t("end_written")

func _draw_card_light(light: Control, accent: Color, i: int) -> void:
	var sz:= light.size
	var hov:= hover_index == i
	if phone:
		S.draw_glow(light, Vector2(sz.x * 0.78, sz.y * 0.35), 210, Color(accent, 0.5 if hov else 0.4))
		S.draw_glow(light, Vector2(sz.x * 0.1, sz.y * 1.05), 170, Color(accent, 0.12))
	else:
		S.draw_glow(light, Vector2(sz.x * 0.5, sz.y * 0.3), 230, Color(accent, 0.55 if hov else 0.38))
		S.draw_glow(light, Vector2(sz.x * 0.5, sz.y * 1.0), 200, Color(accent, 0.18))

	var ph:= fmod(clock + i * 1.3, 7.0) / 1.1
	if ph < 1.0:
		var x:= lerpf( - sz.x * 0.4, sz.x * 1.4, ph)
		var pts:= PackedVector2Array([Vector2(x, 0), Vector2(x + 46, 0), Vector2(x - 74, sz.y), Vector2(x - 120, sz.y)])
		light.draw_colored_polygon(pts, Color(1, 1, 1, 0.05 * sin(ph * PI)))

func girl_index_of(girl_id: String) -> int:
	for i in _girls.size():
		if str(_girls[i].get("id", "")) == girl_id: return i
	return -1

func open_girl(i: int, animated: bool = true) -> void:
	if i < 0 or i >= _girls.size(): return
	_girl_index = i
	_accent = S.girl_accent(i)
	_focus = {}
	screen = "path"
	scroll = 0.0
	scroll_x = 0.0
	_vel = Vector2.ZERO
	_scroll_goal = -1.0
	hover_index = -1
	_swap_from = -1
	swap_p = 1.0
	_build_path(false)
	if animated and not frozen:
		open_p = 0.0
		unfold = 0.0
		_open_dir = 1
		_unfold_run = false
	else:
		open_p = 1.0
		unfold = 1.0
		_open_dir = 0

func go_back(animated: bool = true) -> void:
	if screen != "path": return
	if animated and not frozen:
		_open_dir = -1
	else:
		_close_path_now()

func _close_path_now() -> void:
	_close_zoom_now()
	screen = "menu"
	open_p = 0.0
	_open_dir = 0
	if _path != null: _path.queue_free()
	_path = null
	_content = null
	_canvas = null
	_scroll_box = null
	_sticky = null
	_here_pill = null
	_hero_portrait = null
	_avatar = null
	_rows.clear()
	_lanes.clear()
	_lazy.clear()
	_girl_index = -1
	_hits = _hits.filter( func(h: Dictionary) -> bool: return str(h.kind) == "girl")
	if _flyer != null: _flyer.visible = false
	_bg.queue_redraw()

func focus_option(fork_id: String, index: int) -> void:
	if screen != "path": return
	var before:= -1
	for r in _rows:
		if str((r.plan as Dictionary).get("fork", "")) == fork_id and str(r.kind) == "fork":
			before = int((r.plan as Dictionary).get("focus", -1))
	_focus[fork_id] = index
	_rebuild_with_swap(fork_id, 1.0 if index > before else -1.0)

func focus_route(route_id: String) -> void:
	if screen != "path": return
	var routes:= {}
	for r in _girl.get("routes", []): routes[str(r.id)] = r
	var forks:= {}
	for f in _girl.get("forks", []): forks[str(f.id)] = f
	var cursor:= route_id
	var guard:= 0
	while not cursor.is_empty() and cursor != TRUNK and routes.has(cursor) and guard < 16:
		guard += 1
		var fork_id:= str(routes[cursor].get("fork", ""))
		if forks.has(fork_id):
			var options: Array = forks[fork_id].get("options", [])
			for j in options.size():
				if str(options[j].get("route", "")) == cursor: _focus[fork_id] = j

			var up:= str(forks[fork_id].get("parent_fork", ""))
			if forks.has(up):
				var upo: Array = forks[up].get("options", [])
				for j in upo.size():
					if str(upo[j].get("key", "")) == str(forks[fork_id].get("parent_option", "")): _focus[up] = j
		cursor = str(routes[cursor].get("parent", ""))
	_rebuild_with_swap("")
	await get_tree().process_frame
	await get_tree().process_frame
	for r in _rows:
		var pr: Dictionary = r.plan
		if str(pr.get("route", "")) == route_id and int((r.lane as Dictionary).col) == 0:
			_scroll_to(maxf(0.0, _row_top(r) - (220.0 if phone else 120.0)))
			break

func _rebuild_with_swap(fork_id: String, direction: float = 1.0) -> void:
	var keep:= scroll
	_build_path(true)
	scroll = keep
	_swap_from = -1
	_swap_dir = direction
	_swap_y = 1000000000.0
	if not fork_id.is_empty():
		for i in _rows.size():
			if str((_rows[i].plan as Dictionary).get("fork", "")) == fork_id and str(_rows[i].kind) == "fork":
				_swap_from = i

		if _swap_from >= 0 and _swap_from + 1 < _rows.size() and str(_rows[_swap_from + 1].kind) == "band":
			_swap_from += 1
	swap_p = 0.0 if not frozen else 1.0
	_swap_run = not frozen

func _build_path(keep_scroll: bool) -> void:
	var started:= Time.get_ticks_usec()
	path_builds += 1
	_kb_index = -1
	var keep:= scroll
	if _path != null: _path.queue_free()
	_rows.clear()
	_lanes.clear()
	_lazy.clear()
	_here_pill = null
	_avatar = null
	_hits = _hits.filter( func(h: Dictionary) -> bool: return str(h.kind) == "girl")
	_girl = _girls[_girl_index]
	_plan = Plan.build(_girl, _girls, _focus, not phone)
	_path = Control.new()
	_path.name = "Path"
	_path.size = Vector2(W, H)
	_path.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(_path)
	if phone: _build_path_phone()
	else: _build_path_desktop()
	_geom_dirty = 2
	scroll = keep if keep_scroll else 0.0
	last_path_ms = float(Time.get_ticks_usec() - started) / 1000.0

func _here_card() -> Dictionary:
	var owner:= str(_plan.get("here_route", ""))
	for c in _plan.get("cards", []):
		if str(c.route) == owner: return c
	return {}

func _hero_stats(col: VBoxContainer, horizontal: bool) -> void:
	var card:= _here_card()
	var sm:= Plan.summary(_girl, _girls)
	var rows: Array = []
	if not card.is_empty():
		var chip_row:= S.hbox(0)
		chip_row.add_child(_chip(str(card.name), S.route_color(str(card.color_kind)), 14 if phone else 13, true))
		col.add_child(chip_row)
	col.add_child(S.spacer(6 if phone else 4))
	var line:= S.hbox(8)
	col.add_child(line)
	var steps_card: Dictionary = sm.get("card", {})
	if int(steps_card.get("steps_total", 0)) > 0:
		line.add_child(_stat_block(t("steps") % [int(steps_card.steps_done), int(steps_card.steps_total)]))
		if not horizontal:
			line = S.hbox(8)
			col.add_child(line)
	line.add_child(_photo_pill(int(_girl.get("photos_unlocked", 0)), int(_girl.get("photos_total", 0))))
	if int(sm.get("locked", 0)) > 0:
		var lk:= S.panel(S.GLASS, 99, 9, 4, S.GLASS_STROKE)
		var lkr:= S.hbox(5)
		lk.add_child(lkr)
		lkr.add_child(G.make("lock", 13, S.DIM))
		lkr.add_child(S.label(str(int(sm.locked)), 13, S.INK, 600))
		line.add_child(lk)

func _stat_block(text: String) -> Control:
	var p:= S.panel(S.GLASS, 99, 10, 4, S.GLASS_STROKE)
	p.add_child(S.label(text, 13, S.INK, 600))
	return p

func _build_path_phone() -> void:
	_scroll_box = _path
	_content = Control.new()
	_content.size = Vector2(W, 4000)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path.add_child(_content)

	var hero:= Control.new()
	hero.size = Vector2(W, 360)
	hero.clip_contents = true
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(hero)
	var hl:= Control.new()
	hl.size = hero.size
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent:= _accent
	hl.draw.connect( func() -> void: S.draw_glow(hl, Vector2(W * 0.72, 150), 260, Color(accent, 0.42)))
	hero.add_child(hl)
	_hero_portrait = _portrait_rect(560.0)
	_hero_portrait.position = Vector2(W - _hero_portrait.size.x + 40, 20)
	hero.add_child(_hero_portrait)
	var fade:= S.fade_rect(Vector2(W, 150), false)
	fade.position = Vector2(0, 210)
	hero.add_child(fade)
	hero.add_child(S.fade_rect(Vector2(W * 0.7, 360), true))
	var col:= S.vbox(8)
	col.position = Vector2(24, 120)
	col.custom_minimum_size.x = W * 0.6
	col.size.x = W * 0.6
	hero.add_child(col)
	col.add_child(S.one_line(S.label(str(_girl.get("name", "")), 56, S.INK, 700)))
	_hero_stats(col, true)

	var y:= 372.0
	var cards: Array = _plan.get("cards", [])
	if not cards.is_empty():
		var grid:= GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		grid.position = Vector2(16, y)
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_content.add_child(grid)
		var cw:= (W - 32.0 - 10.0) * 0.5
		for c in cards:
			var rc:= _route_card(c, cw)
			grid.add_child(rc)
			_hits.append({"kind": "route", "route": str(c.route), "node": rc})
		y += grid.get_combined_minimum_size().y + 26.0
	else:
		y += 4.0
	var head:= S.label((t("path_of") % str(_girl.get("name", ""))).to_upper(), 12, S.FAINT, 700, 2)
	head.position = Vector2(24, y)
	_content.add_child(head)

	_canvas = Canvas.new()
	_canvas.size = _content.size
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_canvas)
	var plan_lanes: Array = _plan.get("lanes", [])
	if not plan_lanes.is_empty():
		var lane:= _new_lane(plan_lanes[0], Vector2(0, y + 40.0), W)
		_fill_lane(lane)
	_avatar = S.round_texture(_texture(str(_girl.get("avatar", ""))), 54.0)
	_avatar.modulate.a = 0.0
	_content.add_child(_avatar)

	_sticky = Control.new()
	_sticky.size = Vector2(W, 64)
	_sticky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path.add_child(_sticky)
	var bar_bg:= ColorRect.new()
	bar_bg.name = "Bg"
	bar_bg.color = S.NIGHT
	bar_bg.size = _sticky.size
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sticky.add_child(bar_bg)
	var bar_line:= ColorRect.new()
	bar_line.color = Color(1, 1, 1, 0.07)
	bar_line.position = Vector2(0, _sticky.size.y - 1)
	bar_line.size = Vector2(W, 1)
	bar_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(bar_line)

	var bar_fade:= S.fade_rect(Vector2(W, 34), false, 1.0)
	bar_fade.flip_v = true
	bar_fade.position = Vector2(0, _sticky.size.y)
	bar_bg.add_child(bar_fade)
	var mini:= S.hbox(10)
	mini.name = "Mini"
	mini.position = Vector2(72, 12)
	_sticky.add_child(mini)
	mini.add_child(S.round_texture(_texture(str(_girl.get("avatar", ""))), 36.0))
	var mc:= S.vbox(-2)
	mini.add_child(mc)
	mc.add_child(S.label(str(_girl.get("name", "")), 17, S.INK, 700))
	var card:= _here_card()
	var sub:= str(card.get("name", ""))
	if int(card.get("steps_total", 0)) > 0:
		sub = ("%s · " % sub if not sub.is_empty() else "") + t("steps") % [int(card.steps_done), int(card.steps_total)]
	mc.add_child(S.label(sub, 12, S.DIM))
	var back:= _back_button()
	back.position = Vector2(14, 10)
	_sticky.add_child(back)
	_hits.append({"kind": "back", "node": back})

func _portrait_rect(height: float) -> TextureRect:
	var r:= TextureRect.new()
	r.texture = _texture(str(_girl.get("portrait", "")))
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	var asp:= 0.684
	if r.texture != null and r.texture.get_height() > 0: asp = float(r.texture.get_width()) / float(r.texture.get_height())
	r.size = Vector2(height * asp, height)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _back_button() -> Control:
	var b:= Control.new()
	b.size = Vector2(44, 44)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.tooltip_text = t("back")
	b.draw.connect( func() -> void:
		b.draw_circle(Vector2(22, 22), 22, Color(S.NIGHT, 0.55), true, -1.0, true)
		b.draw_circle(Vector2(22, 22), 21.5, Color(1, 1, 1, 0.14), false, 1.0, true)
		G.draw_glyph(b, "chevron_left", Rect2(12, 12, 20, 20), S.INK, 2.0))
	return b

func _route_status_text(c: Dictionary) -> String:
	match str(c.get("status", "")):
		"current": return t("route_current")
		"done": return t("route_done")
		"closed": return t("route_closed")
		"unwritten": return t("route_unwritten")
	return t("route_ahead")

func _route_card(c: Dictionary, width: float) -> Control:
	var color:= S.route_color(str(c.color_kind))
	var mine:= str(c.status) == "current"
	var p:= S.panel(Color(color, 0.1) if mine else S.GLASS, 18, 14, 11, Color(color, 0.55) if mine else S.GLASS_STROKE)
	p.custom_minimum_size.x = width
	var v:= S.vbox(4)
	p.add_child(v)
	var top:= S.hbox(7)
	v.add_child(top)
	top.add_child(G.make("dot", 12, color))
	top.add_child(S.one_line(S.label(str(c.name), 15, S.INK, 700)))
	v.add_child(S.one_line(S.label(_route_status_text(c), 12, color.lightened(0.35) if mine else S.FAINT, 600)))
	var cam:= S.hbox(5)
	v.add_child(cam)
	cam.add_child(G.make("camera", 13, S.DIM))
	cam.add_child(S.label("%d / %d" % [int(c.photos_unlocked), int(c.photos_total)], 13, S.INK, 600))
	var sp:= Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cam.add_child(sp)
	cam.add_child(S.label(t("steps_n") % int(c.steps_total), 12, S.FAINT, 600))

	if int(c.tier) > 0 and str(c.status) != "closed":
		var tr:= S.hbox(0)
		tr.add_child(_tier_pill(int(c.tier), 11))
		v.add_child(tr)
	var bar:= Control.new()
	bar.custom_minimum_size = Vector2(0, 4)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ratio:= float(c.photos_unlocked) / maxf(1.0, float(c.photos_total))
	bar.draw.connect( func() -> void:
		bar.draw_style_box(S.box(Color(1, 1, 1, 0.08), 2), Rect2(Vector2.ZERO, bar.size))
		if ratio > 0.0:
			bar.draw_style_box(S.box(color, 2), Rect2(Vector2.ZERO, Vector2(maxf(4.0, bar.size.x * ratio), bar.size.y))))
	v.add_child(bar)
	return p

func _route_line(c: Dictionary) -> Control:
	var color:= S.route_color(str(c.color_kind))
	var mine:= str(c.status) == "current"
	var p:= S.panel(Color(color, 0.1) if mine else S.GLASS, 14, 14, 8, Color(color, 0.55) if mine else S.GLASS_STROKE)
	var h:= S.hbox(10)
	p.add_child(h)
	h.add_child(G.make("dot", 12, color))
	var v:= S.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(S.one_line(S.label(str(c.name), 14, S.INK, 700)))
	var status:= S.hbox(6)
	v.add_child(status)
	status.add_child(S.one_line(S.label(_route_status_text(c), 11, color.lightened(0.35) if mine else S.FAINT, 600)))
	if int(c.tier) > 0 and str(c.status) != "closed":
		h.add_child(_tier_pill(int(c.tier), 11))
	var cam:= S.hbox(5)
	cam.custom_minimum_size.x = 78
	cam.alignment = BoxContainer.ALIGNMENT_END
	cam.add_child(G.make("camera", 13, S.DIM))
	cam.add_child(S.label("%d / %d" % [int(c.photos_unlocked), int(c.photos_total)], 13, S.INK, 600))
	h.add_child(cam)
	return p

func _left_width() -> float:
	return 404.0 if W >= 1100.0 else 344.0

func _build_path_desktop() -> void:
	var lw:= _left_width()

	var left:= Control.new()
	left.size = Vector2(lw, H)
	left.clip_contents = true
	left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path.add_child(left)
	var ll:= Control.new()
	ll.size = left.size
	ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var accent:= _accent
	var hh:= H
	ll.draw.connect( func() -> void:
		S.draw_glow(ll, Vector2(lw * 0.62, 250), 300, Color(accent, 0.4))
		ll.draw_line(Vector2(lw - 1, 0), Vector2(lw - 1, hh), Color(1, 1, 1, 0.06), 1.0))
	left.add_child(ll)
	_hero_portrait = _portrait_rect(minf(600.0, H * 0.84))
	_hero_portrait.position = Vector2(lw - _hero_portrait.size.x + 46, 24)
	left.add_child(_hero_portrait)

	var fade:= S.fade_rect(Vector2(lw, 240), false, 1.0)
	fade.position = Vector2(0, roundf(minf(280.0, H * 0.39)))
	left.add_child(fade)
	var solid:= ColorRect.new()
	solid.color = S.NIGHT
	solid.position = Vector2(0, fade.position.y + 240.0)
	solid.size = Vector2(lw, H)
	solid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(solid)
	left.add_child(S.fade_rect(Vector2(lw * 0.65, H), true))

	var back:= _back_button()
	back.position = Vector2(28, 28)
	left.add_child(back)
	_left_back = back
	_hits.append({"kind": "back", "node": back})
	var col:= S.vbox(8)
	col.position = Vector2(30, 92)
	col.custom_minimum_size.x = lw - 60
	col.size.x = lw - 60
	left.add_child(col)
	col.add_child(S.one_line(S.label(str(_girl.get("name", "")), 50, S.INK, 700)))
	_hero_stats(col, false)

	var cards: Array = _plan.get("cards", [])
	if not cards.is_empty():
		var routes:= S.vbox(8)
		routes.custom_minimum_size.x = lw - 48
		routes.size.x = lw - 48
		routes.position = Vector2(24, 400)
		left.add_child(routes)
		routes.add_child(S.label(t("routes").to_upper(), 11, S.FAINT, 700, 2))
		for c in cards:
			var line:= _route_line(c)
			routes.add_child(line)
			_hits.append({"kind": "route", "route": str(c.route), "node": line})
		routes.resized.connect(_pin_routes.bind(routes, 92.0 + 210.0))

	_scroll_box = Control.new()
	_scroll_box.position = Vector2(lw, 0)
	_scroll_box.size = Vector2(W - lw, H)
	_scroll_box.clip_contents = true
	_scroll_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path.add_child(_scroll_box)
	_content = Control.new()
	_content.size = Vector2(W - lw, 4000)
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll_box.add_child(_content)
	var head:= S.label((t("path_of") % str(_girl.get("name", ""))).to_upper(), 11, S.FAINT, 700, 2)
	head.position = Vector2(34, 32)
	_content.add_child(head)
	_canvas = Canvas.new()
	_canvas.size = _content.size
	_canvas.node_scale = 0.9
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(_canvas)
	for plan_lane in _plan.get("lanes", []):
		var lane:= _new_lane(plan_lane, Vector2(14, 74), 286.0)
		_fill_lane(lane)
	_avatar = S.round_texture(_texture(str(_girl.get("avatar", ""))), 46.0)
	_avatar.modulate.a = 0.0
	_content.add_child(_avatar)

func _new_lane(plan_lane: Dictionary, pos: Vector2, width: float) -> Dictionary:
	var v:= S.vbox(22 if phone else 16)
	v.position = pos
	v.custom_minimum_size.x = width
	v.size.x = width
	_content.add_child(v)
	var parent_ctrl: Control = null
	var parent_lane:= int(plan_lane.get("parent_lane", -1))
	if parent_lane >= 0 and parent_lane < _lanes.size():
		var pl: Dictionary = _lanes[parent_lane]

		var pr:= int(plan_lane.get("parent_row", -1))
		if pr >= 0 and pr < (pl.plan_map as Array).size(): parent_ctrl = (pl.plan_map[pr] as Dictionary).row
	var lane:= {"box": v, "col": 0 if parent_lane < 0 else -1, "plan": plan_lane, "rows": [], "plan_map": [], "width": width,
		"kind": str(plan_lane.get("kind", TRUNK)), "parent_row": parent_ctrl, "opt_index": int(plan_lane.get("option", -1)),
		"closed": bool(plan_lane.get("closed", false)), "index": _lanes.size()}
	_lanes.append(lane)
	if parent_lane >= 0:
		_hits.append({"kind": "lane", "lane": lane.index, "node": v})
	return lane

func _gutter() -> float:
	return 92.0 if phone else 58.0

func _node_x() -> float:
	return 50.0 if phone else 28.0

func _fill_lane(lane: Dictionary) -> void:
	for pr in (lane.plan as Dictionary).get("rows", []):
		var row: Dictionary = pr
		match str(row.kind):
			"route": _route_row(lane, row)
			"step": _step_row(lane, row)
			"fork", "fork_closed":
				_fork_row(lane, row)
				if str(row.kind) == "fork": _band_row(lane, row)
			"end", "end_empty": _end_row(lane, row)

func _add_row(lane: Dictionary, content: Control, kind: String, plan_row: Dictionary, anchor: float, extra: Dictionary = {}) -> Dictionary:
	var m:= MarginContainer.new()
	m.set_meta("path_row", true)
	m.add_theme_constant_override("margin_left", int(_gutter()))
	m.add_theme_constant_override("margin_right", 16 if phone else 14)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(content)
	(lane.box as Control).add_child(m)
	var ck:= str(plan_row.get("color_kind", lane.kind))
	var row:= {"row": m, "lane": lane, "kind": kind, "anchor": anchor, "color": S.route_color(ck), "plan": plan_row,
		"lit": bool(plan_row.get("lit", false)), "closed": bool(plan_row.get("closed", false)),
		"here": bool(plan_row.get("here", false)), "tier": 0, "at": -1.0, "index": _rows.size()}
	row.merge(extra, true)
	(lane.rows as Array).append(row)
	if kind != "band": (lane.plan_map as Array).append(row)
	_rows.append(row)
	return row

func _route_row(lane: Dictionary, pr: Dictionary) -> void:
	var c:= S.route_color(str(pr.color_kind))
	var closed:= bool(pr.closed)
	var v:= S.vbox(3)
	var top:= S.hbox(8)
	v.add_child(top)
	top.add_child(S.one_line(S.label(str(pr.name).to_upper(), 13 if phone else 12, S.GHOST if closed else c.lightened(0.3), 700, 2)))
	var meta:= HFlowContainer.new()
	meta.add_theme_constant_override("h_separation", 8)
	meta.add_theme_constant_override("v_separation", 4)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(meta)
	if int(pr.steps_total) > 0:
		meta.add_child(S.label(t("steps") % [int(pr.steps_done), int(pr.steps_total)], 12, S.FAINT, 600))
		var cam:= S.hbox(5)
		cam.add_child(G.make("camera", 12, S.FAINT))
		cam.add_child(S.label("%d / %d" % [int(pr.photos_unlocked), int(pr.photos_total)], 12, S.FAINT, 600))
		meta.add_child(cam)
	if closed:
		meta.add_child(S.label("· " + t("route_closed"), 12, S.GHOST, 600))
	elif int(pr.tier) > 0:
		meta.add_child(_tier_pill(int(pr.tier), 11))
	_add_row(lane, v, "route", pr, 9.0)

func _step_kind(pr: Dictionary) -> String:
	var s: Dictionary = pr.step
	if bool(pr.here): return "current"
	match str(s.get("status", "")):
		"done": return "done"
		"locked": return "tier"
		"closed", "skipped": return "closed"
	return "todo"

func _step_row(lane: Dictionary, pr: Dictionary) -> void:
	var s: Dictionary = pr.step
	var kind:= _step_kind(pr)
	var c:= S.route_color(str(pr.color_kind))
	var closed:= bool(pr.closed) or kind == "closed"
	var v:= S.vbox(6)
	var title_size:= 16 if phone else 14
	var photos_total:= int(s.get("photos_total", 0))
	var photos_open:= int(s.get("photos_unlocked", 0))
	var tier:= int(s.get("tier", 0))
	var row: Dictionary = {}
	match kind:
		"done":
			v.add_child(_title_line(S.wrap(S.label(str(s.get("title", "")), title_size, S.DIM if closed else S.INK, 600), 2), s))
			var meta:= S.hbox(10)
			v.add_child(meta)
			if photos_total > 0:
				var cam:= S.hbox(5)
				cam.add_child(G.make("camera", 13, S.FAINT))
				var full:= photos_open >= photos_total
				cam.add_child(S.label("%d / %d" % [photos_open, photos_total], 12, S.DIM if full else S.WARM, 600))
				meta.add_child(cam)
				var tsz:= Vector2(30, 40)
				meta.add_child(_thumb_row(s, tsz, mini(4, _thumbs_that_fit(tsz.x, 5.0, 70.0)), 6))
			row = _add_row(lane, v, "done", pr, 11.0 if phone else 10.0)
		"current":
			var status:= str(s.get("status", ""))
			var p:= S.panel(Color(c, 0.09), 22, 16, 14, Color(c, 0.55))
			var pv:= S.vbox(6)
			p.add_child(pv)
			var eye:= HFlowContainer.new()
			eye.add_theme_constant_override("h_separation", 8)
			eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pv.add_child(eye)
			eye.add_child(S.label(t("here").to_upper(), 13 if phone else 11, c.lightened(0.4), 700, 2))
			if status == "locked":
				eye.add_child(_tier_pill(tier, 13 if phone else 11))
			else:
				eye.add_child(S.label("·", 13 if phone else 11, S.FAINT))
				eye.add_child(S.label((t("waiting") if status == "waiting" else t("in_progress")).to_upper(), 13 if phone else 11, S.FAINT, 700, 2))
			pv.add_child(_title_line(S.wrap(S.label(str(s.get("title", "")), 22 if phone else 18, S.INK, 700), 2), s))
			if status == "locked":
				pv.add_child(S.wrap(S.label(t("reserved_here"), 13, S.DIM, 600), 2))
			for line in _wait_lines(s):
				pv.add_child(S.wrap(S.label(line, 13, S.DIM, 600), 3))
			if photos_total > 0:
				var cam:= S.hbox(6)
				cam.add_child(G.make("camera", 14, S.DIM))
				cam.add_child(S.label(t("photos_of") % [photos_open, photos_total], 13, S.INK, 600))
				pv.add_child(cam)
				pv.add_child(S.spacer(2))
				var tsz:= Vector2(62, 82) if phone else Vector2(34, 46)
				pv.add_child(_thumb_row(s, tsz, _thumbs_that_fit(tsz.x, 10.0 if phone else 7.0, 32.0), 10 if phone else 7))
			v.add_child(p)
			row = _add_row(lane, v, "current", pr, 26.0, {"tier": tier if status == "locked" else 0})
		_:
			var locked:= kind == "tier"
			var col:= S.GHOST if closed else (S.DIM if not locked else Color(S.DIM, 0.85))

			v.add_child(_title_line(S.wrap(S.label(str(s.get("title", "")), title_size, col, 600), 2), s))
			var meta:= HFlowContainer.new()
			meta.add_theme_constant_override("h_separation", 8)
			meta.add_theme_constant_override("v_separation", 4)
			meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(meta)
			if locked: meta.add_child(_tier_pill(tier, 13 if phone else 11))
			if str(s.get("status", "")) == "skipped":
				var tag:= S.panel(Color(1, 1, 1, 0.06), 99, 8, 2)
				tag.add_child(S.label(t("skipped"), 11, S.FAINT, 700))
				meta.add_child(tag)
			var cam:= S.hbox(5)
			cam.add_child(G.make("camera", 13, S.GHOST if closed else S.FAINT))
			cam.add_child(S.label(t("photos_n") % photos_total, 12, S.GHOST if closed else S.FAINT, 600))
			meta.add_child(cam)
			if _only_on_step_fork(s) and str(s.get("status", "")) != "skipped" and kind != "closed":
				var tag:= S.panel(Color(1, 1, 1, 0.05), 99, 8, 2)
				tag.add_child(S.label(t("only_on"), 11, S.FAINT, 700))
				meta.add_child(tag)

			var by_line:= _closed_by_line(s)
			if not by_line.is_empty():
				v.add_child(S.wrap(S.label(by_line, 12, S.FAINT, 600), 3))
			row = _add_row(lane, v, "tier" if locked else ("closed" if closed else "todo"), pr, 11.0 if phone else 10.0, {"tier": tier})

	if not row.is_empty() and zoomable_step(s):
		_hits.append({"kind": "step", "step": str(s.get("id", "")), "node": row.row})

func _title_line(title: Label, s: Dictionary) -> Control:
	if not zoomable_step(s): return title
	var h:= S.hbox(8)
	h.add_child(title)
	var c:= S.FAINT
	if bool(s.get("subpaths", false)):
		var chip:= S.panel(Color(1, 1, 1, 0.06), 99, 7, 2, Color(1, 1, 1, 0.08))
		chip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var cr:= S.hbox(4)
		chip.add_child(cr)
		cr.add_child(G.make("fork", 12, S.DIM))

		if phone: cr.add_child(S.label(t("zoom_chip"), 11, S.DIM, 700))
		h.add_child(chip)
	else:
		var chev:= G.make("chevron_right", 14, c)
		chev.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(chev)
	return h

static func zoomable_step(s: Dictionary) -> bool:
	return bool(s.get("subpaths", false)) or int(s.get("photos_total", 0)) > 0

func _wait_lines(s: Dictionary) -> Array:
	var out: Array = []
	var waits: Variant = s.get("waits", [])
	if not (waits is Array): return out
	for raw in waits:
		if not (raw is Dictionary): continue
		var w: Dictionary = raw
		match str(w.get("kind", "")):
			"prologue": out.append(t("wait_prologue"))
			"girl":
				var titles: PackedStringArray = []
				for st in w.get("steps", []):
					if st is Dictionary and not str(st.get("title", "")).is_empty(): titles.append("« %s »" % str(st.title))
				var line:= t("wait_girl") % str(w.get("name", ""))
				if not titles.is_empty(): line += " : " + ", ".join(titles)
				out.append(line)
			_: out.append(t("wait_story"))
	return out

func _only_on_step_fork(s: Dictionary) -> bool:
	var only: Variant = s.get("only_on", {})
	if not (only is Dictionary) or (only as Dictionary).is_empty(): return false
	for f in _girl.get("forks", []):
		if str((f as Dictionary).get("id", "")) == str(only.get("fork", "")):
			return str(f.get("kind", "route")) == "step"
	return false

func _closed_by_line(s: Dictionary) -> String:
	var by: Variant = s.get("closed_by", [])
	if by is Dictionary: by = [by]
	if not (by is Array) or (by as Array).is_empty(): return ""
	var names: PackedStringArray = []
	for raw in by:
		if raw is Dictionary and str(raw.get("kind", "")) == "girl" and not str(raw.get("name", "")).is_empty():
			names.append(str(raw.name))
	if names.is_empty(): return t("ending_blocked")
	return t("closed_by") % " / ".join(names)

func _thumbs_that_fit(w: float, gap: float, reserved: float) -> int:
	var lane_w:= W if phone else 286.0
	var avail:= lane_w - _gutter() - (16.0 if phone else 14.0) - reserved - 34.0
	return clampi(int(floor((avail + gap) / (w + gap))), 1, 6)

func _thumb_row(s: Dictionary, sz: Vector2, max_n: int, radius: float) -> HBoxContainer:
	var h:= S.hbox(5 if sz.x < 40 else 8)
	var photos: Array = s.get("photos", [])
	var n:= mini(photos.size(), max_n)
	for i in n:
		var ph: Dictionary = photos[i]
		if str(ph.get("state", "")) == "unlocked" and not str(ph.get("path", "")).is_empty():
			h.add_child(_thumb(str(ph.path), sz, radius))
		else:
			h.add_child(_glass_tile(sz, radius, str(ph.get("state", "")) == "locked"))
	if photos.size() > max_n:
		h.add_child(S.label("+%d" % (photos.size() - max_n), 12, S.FAINT, 700))
	return h

func _thumb(path: String, sz: Vector2, radius: float) -> Control:
	var holder:= Control.new()
	holder.custom_minimum_size = sz
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc:= _accent
	holder.draw.connect( func() -> void:
		holder.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.12), int(radius)), Rect2(Vector2.ZERO, sz))

		if holder.has_meta("missing"):
			holder.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.16), int(radius), Color(1, 1, 1, 0.1)), Rect2(Vector2.ZERO, sz))
			var gl:= minf(sz.x, sz.y) * 0.42
			G.draw_glyph(holder, "camera", Rect2((sz - Vector2(gl, gl)) * 0.5, Vector2(gl, gl)), Color(1, 1, 1, 0.35), maxf(1.2, gl / 9.0)))
	var tr:= TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tr.size = sz
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	S.rounded(tr, sz, radius)
	holder.add_child(tr)
	_lazy.append({"node": tr, "path": path})
	return holder

func _glass_tile(sz: Vector2, radius: float, locked: bool) -> Control:
	var c:= Control.new()
	c.custom_minimum_size = sz
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var acc:= _accent
	c.draw.connect( func() -> void:
		c.draw_style_box(S.box(S.NIGHT_2.lerp(acc, 0.16), int(radius), Color(1, 1, 1, 0.1)), Rect2(Vector2.ZERO, sz))
		S.draw_glow(c, sz * Vector2(0.35, 0.3), minf(sz.x, sz.y) * 0.45, Color(acc, 0.22))
		S.draw_glow(c, sz * Vector2(0.7, 0.75), minf(sz.x, sz.y) * 0.4, Color(Color("ff5fa2"), 0.12))
		var gl:= minf(sz.x, sz.y) * 0.42
		G.draw_glyph(c, "lock" if locked else "camera", Rect2((sz - Vector2(gl, gl)) * 0.5, Vector2(gl, gl)), Color(1, 1, 1, 0.35), maxf(1.2, gl / 9.0)))
	return c

func _end_row(lane: Dictionary, pr: Dictionary) -> void:
	var empty:= str(pr.kind) == "end_empty"
	var c:= S.route_color(str(pr.color_kind))
	var v:= S.vbox(3)
	if empty:
		v.add_child(S.label(str(pr.get("name", "")), 15 if phone else 14, S.DIM, 700))
		v.add_child(S.wrap(S.label(t("end_unwritten"), 12, S.FAINT, 600), 2))
	else:
		v.add_child(S.wrap(S.label(t("end_written"), 15 if phone else 13, S.GHOST if bool(pr.closed) else c.lightened(0.3), 700), 2))
	_add_row(lane, v, "end_empty" if empty else "end", pr, 12.0)

func _fork_row(lane: Dictionary, pr: Dictionary) -> void:
	var options: Array = pr.options
	var c:= S.route_color(str(pr.color_kind))
	var v:= S.vbox(8)
	if str(pr.kind) == "fork_closed":
		v.add_child(S.wrap(S.label(t("junction") % options.size(), 13 if phone else 12, S.GHOST, 600), 2))
		_add_row(lane, v, "fork_closed", pr, 9.0)
		return
	var here:= bool(pr.here)
	var taken:= bool(pr.taken)
	var reached:= bool(pr.reached)
	var p:= S.panel(Color(c, 0.08) if here else Color(1, 1, 1, 0.045), 22, 14 if phone else 12, 14 if phone else 12,
		Color(c, 0.55) if here else Color(1, 1, 1, 0.1))
	var pv:= S.vbox(8)
	p.add_child(pv)
	v.add_child(p)
	var eyebrow:= t("your_choice") if taken else t("choice_ahead")
	if here: eyebrow = t("here") + " · " + t("choice_ahead")
	pv.add_child(S.wrap(S.label(eyebrow.to_upper(), 11, S.CHOICE if taken or here else S.DIM, 700, 2), 2))
	if bool(pr.get("missed", false)):
		pv.add_child(S.wrap(S.label(t("missed"), 13, S.DIM, 600), 3))
	if not reached:
		var n:= 0
		var seen:= {}
		for o in options:
			for tg in o.targets:
				if not seen.has(str(tg.route)):
					seen[str(tg.route)] = true
					n += 1
		pv.add_child(S.label(t("routes_n") % n if n > 1 else t("choices_n") % options.size(), 13, S.FAINT, 600))
	var opts: Array = []
	for o in options:
		var orow:= _option_row(o, pr)
		pv.add_child(orow)
		opts.append(orow)
		_hits.append({"kind": "option", "fork": str(pr.fork), "index": int(o.index), "node": orow})
	_add_row(lane, v, "fork", pr, 22.0 if phone else 20.0, {"opts": opts})

const BAND_TOP:= 16.0
const BRANCH_PILL_HEIGHT:= 44.0

func _band_gap() -> float:
	return 50.0 if phone else 48.0

func _band_row(lane: Dictionary, pr: Dictionary) -> void:
	var options: Array = pr.options
	var with_lane:= options.filter( func(o): return bool(o.lane))
	if with_lane.is_empty(): return

	var by_route:= {}
	for o in with_lane:
		var key:= _route_key(o)
		if not by_route.has(key) or int(o.index) == int(pr.focus): by_route[key] = int(o.index)
	var others: Array = []
	var focused: Dictionary = {}
	for o in with_lane:
		if int(by_route[_route_key(o)]) != int(o.index): continue
		if int(o.index) == int(pr.focus): focused = o
		else: others.append(o)
	if others.is_empty(): return
	var gap:= _band_gap()
	var band:= Control.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.custom_minimum_size = Vector2(0, BAND_TOP + gap * (others.size() + (1 if not focused.is_empty() else 0)) + 6.0)
	var pills: Array = []
	var infos: Array = []
	for o in others:
		var pill:= _branch_pill(o, pr, false)
		band.add_child(pill)
		pills.append(pill)
		infos.append(_branch_info(o, pr))
		_hits.append({"kind": "option", "fork": str(pr.fork), "index": int(o.index), "node": pill})
	var focus_pill: Control = null
	if not focused.is_empty():
		focus_pill = _branch_pill(focused, pr, true)
		band.add_child(focus_pill)
	_place_band_pills(pills, focus_pill)
	var focused_taken:= not focused.is_empty() and bool(focused.taken)
	var row:= {"kind": "band", "fork": str(pr.fork), "color_kind": str(pr.color_kind), "closed": bool(pr.closed),
		"lit": bool(pr.lit) and focused_taken, "here": false}
	_add_row(lane, band, "band", row, 6.0, {"pills": pills, "infos": infos, "others": others,
		"focus_pill": focus_pill, "focus_info": _branch_info(focused, pr) if not focused.is_empty() else {}})

func _route_key(o: Dictionary) -> String:
	return ",".join((o.targets as Array).map( func(tg): return str(tg.route)))

func _place_band_pills(pills: Array, focus_pill: Control) -> void:
	var gap:= _band_gap()
	var all:= pills.duplicate()
	if focus_pill != null: all.append(focus_pill)
	for k in all.size():
		var c:= all[k] as Control
		c.reset_size()
		c.position = Vector2(10.0, BAND_TOP + gap * (k + 0.5) - c.size.y * 0.5)

func _branch_info(o: Dictionary, pr: Dictionary) -> Dictionary:
	var color:= S.FAINT
	var state:= ""
	for tg in o.targets:
		if str(tg.note) != "": continue
		color = S.route_color(str(tg.color_kind))
		state = str(tg.get("state", ""))
		break
	var dim:= bool(pr.closed) or state == "closed" or (bool(pr.taken) and not bool(o.taken))
	return {"color": color, "state": state, "dim": dim, "index": int(o.index)}

func _branch_pill(o: Dictionary, pr: Dictionary, focused: bool) -> Control:
	var info:= _branch_info(o, pr)
	var color: Color = info.color
	var names: PackedStringArray = []
	var steps:= 0
	var tier:= 0
	for tg in o.targets:
		if str(tg.note) != "": continue
		names.append(str(tg.name))
		steps += int(tg.steps)
		tier = maxi(tier, int(tg.tier))
	var pill:= S.panel(S.NIGHT_2.lerp(color, 0.2 if focused else 0.08), 99, 11, 6, Color(color, 0.8 if focused else 0.4))
	pill.set_meta("branch_pill", true)
	pill.custom_minimum_size.y = BRANCH_PILL_HEIGHT
	var h:= S.hbox(6)
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_child(h)
	if bool(o.taken):
		h.add_child(G.make("check", 13, color.lightened(0.4)))
	else:
		h.add_child(G.make("dot", 11, color))
	var fs:= 14 if phone else 13
	h.add_child(S.label(" · ".join(names), fs, color.lightened(0.45) if not bool(info.dim) else Color(color.lightened(0.3), 0.75), 700))
	if steps > 0: h.add_child(S.label(t("steps_n") % steps, fs - 2, S.FAINT, 600))
	if tier > 0 and not bool(info.dim): h.add_child(G.make("lock", fs - 1, S.tier_color(tier).lightened(0.3)))
	if phone and not focused and not bool(pr.taken) and not bool(pr.closed): h.add_child(G.make("chevron_right", fs, S.FAINT))
	return pill

func _option_row(o: Dictionary, pr: Dictionary) -> Control:
	var targets: Array = o.targets
	var reached:= bool(pr.reached)
	var is_taken:= bool(o.taken)
	var fork_taken:= bool(pr.taken)
	var focused:= int(pr.focus) == int(o.index) and not fork_taken and bool(o.lane)
	var main:= S.route_color(str(targets[0].color_kind)) if not targets.is_empty() else S.FAINT
	var bg:= Color(main, 0.14) if is_taken else (Color(main, 0.07) if focused else Color(1, 1, 1, 0.03))
	var border:= Color(main, 0.6) if is_taken else (Color(main, 0.35) if focused else Color(1, 1, 1, 0.08))
	var p:= S.panel(bg, 14, 12, 10, border)
	var h:= S.hbox(10)
	p.add_child(h)
	if reached:
		var mark:= Control.new()
		mark.custom_minimum_size = Vector2(22, 22)
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect( func() -> void:
			if is_taken:
				mark.draw_circle(Vector2(11, 11), 10, main, true, -1.0, true)
				G.draw_glyph(mark, "check", Rect2(4, 4, 14, 14), S.NIGHT, 2.0)
			else:
				mark.draw_arc(Vector2(11, 11), 9, 0, TAU, 32, Color(S.FAINT, 0.7), 1.6, true))
		h.add_child(mark)
	var v:= S.vbox(4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)

	if o.has("label"):
		v.add_child(S.wrap(S.label("« %s »" % str(o.label).trim_prefix("« ").trim_suffix(" »"), 15 if phone else 13,
			S.INK if is_taken or not fork_taken else S.DIM, 600), 3))
	var rr:= HFlowContainer.new()
	rr.add_theme_constant_override("h_separation", 8)
	rr.add_theme_constant_override("v_separation", 4)
	rr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(rr)
	var arrow:= S.hbox(6)
	if reached: arrow.add_child(G.make("arrow_right", 13, S.FAINT))
	var steps:= 0
	var photos:= 0
	var tier:= 0
	if targets.is_empty():
		var what:= t("same_route")
		if bool(o.ends): what = t("no_follow")
		elif int(o.get("skips", 0)) > 0: what = (t("skips_one") if int(o.skips) == 1 else t("skips_n") % int(o.skips))
		arrow.add_child(S.label(what, 13, S.FAINT, 600))
	rr.add_child(arrow)

	var first:= true
	for tg in targets:
		var rc:= S.route_color(str(tg.color_kind))
		var dim:= str(tg.note) != "" or (fork_taken and not is_taken)
		var piece: HBoxContainer = arrow if first else S.hbox(6)
		first = false
		piece.add_child(G.make("dot", 11, rc if not dim else Color(rc, 0.55)))
		piece.add_child(S.label(str(tg.name), 13, rc.lightened(0.35) if not dim else Color(rc.lightened(0.2), 0.7), 700))
		if str(tg.note) == "unwritten": piece.add_child(S.label("· " + t("route_unwritten"), 12, S.FAINT, 600))
		elif str(tg.note) == "elsewhere": piece.add_child(S.label("· " + t("elsewhere"), 12, S.FAINT, 600))
		else:
			steps += int(tg.steps)
			photos += int(tg.photos)
			tier = maxi(tier, int(tg.tier))
		if piece != arrow: rr.add_child(piece)
	if steps > 0:
		var meta:= S.hbox(5)
		meta.add_child(S.label(t("steps_n") % steps, 12, S.FAINT, 600))
		meta.add_child(S.label("·", 12, S.GHOST))
		meta.add_child(G.make("camera", 12, S.FAINT))
		meta.add_child(S.label(str(photos), 12, S.FAINT, 600))
		rr.add_child(meta)
	if tier > 0: rr.add_child(_tier_pill(tier, 11))
	if fork_taken and not is_taken:

		var tag:= S.panel(Color(1, 1, 1, 0.06), 99, 8, 2)
		tag.add_child(S.label(t("not_taken"), 11, S.FAINT, 700))
		rr.add_child(tag)
	elif not fork_taken and bool(o.lane):
		h.add_child(G.make("chevron_right", 16, S.FAINT))
	return p

func _row_top(r: Dictionary) -> float:
	return ((r.lane as Dictionary).box as Control).position.y + (r.row as Control).position.y

func _row_info(ctrl: Control) -> Dictionary:
	for r in _rows:
		if r.row == ctrl: return r
	return {}

func _pos_in_content(ctrl: Control) -> Vector2:
	var p:= Vector2.ZERO
	var n: Node = ctrl
	while n != null and n != _content:
		if n is Control:
			var c:= n as Control

			p += Vector2(0.0, c.position.y) if c.has_meta("path_row") else c.position
		n = n.get_parent()
	return p

func _option_anchor(r: Dictionary, index: int) -> Vector2:
	var opts: Array = r.get("opts", [])
	if index < 0 or index >= opts.size(): return Vector2.ZERO
	var ctrl:= opts[index] as Control
	var pos:= _pos_in_content(ctrl)
	return Vector2(pos.x + ctrl.size.x + 4.0, pos.y + ctrl.size.y * 0.5)

func _row_point(lane: Dictionary, r: Dictionary) -> Vector2:
	return Vector2((lane.box as Control).position.x + _node_x(), _row_top(r) + float(r.anchor))

func _band_of(fork_row: Dictionary) -> Dictionary:
	var rows: Array = (fork_row.lane as Dictionary).rows
	var i:= _index_in(rows, fork_row)
	if i >= 0 and i + 1 < rows.size() and str(rows[i + 1].kind) == "band": return rows[i + 1]
	return {}

func _index_in(rows: Array, row: Dictionary) -> int:
	for j in rows.size():
		if is_same(rows[j], row): return j
	return -1

func _geometry() -> void:

	var col_w:= 336.0
	var col_bottoms:= {}
	for lane in _lanes:
		if lane.parent_row == null: continue
		var pr:= _row_info(lane.parent_row)
		if pr.is_empty(): continue
		var start_y: float = _row_top(pr) + (pr.row as Control).size.y + 40.0
		var band:= _band_of(pr)
		if not band.is_empty(): start_y = _row_top(band) + (band.row as Control).size.y + 30.0
		var col:= 1
		while col_bottoms.has(col) and float(col_bottoms[col]) > start_y - 20.0: col += 1
		lane.col = col
		(lane.box as Control).position = Vector2(14 + col * col_w, start_y)
		col_bottoms[col] = start_y + (lane.box as Control).size.y

	if not phone:
		for r in _rows:
			if str(r.kind) != "band": continue
			var fork_row: Dictionary = r.lane.rows[_index_in(r.lane.rows, r) - 1]
			var order: Array = []
			for k in (r.pills as Array).size():
				var lane_k:= _lane_for(fork_row, int((r.infos as Array)[k].index))
				order.append({"k": k, "col": int(lane_k.col) if not lane_k.is_empty() else 0})
			order.sort_custom( func(a, b): return int(a.col) > int(b.col))
			var pills: Array = []
			var infos: Array = []
			for e in order:
				pills.append(r.pills[int(e.k)])
				infos.append(r.infos[int(e.k)])
			r.pills = pills
			r.infos = infos
			_place_band_pills(pills, r.focus_pill)
	_canvas.paths.clear()
	_canvas.nodes.clear()
	_canvas.beacon = {}
	_lit_total = 0.0
	_beacon_y = -1.0
	_reveal_top = 1000000000.0
	var bottom:= 0.0
	_lanes_w = 0.0
	for lane in _lanes:
		var box:= lane.box as Control
		_lanes_w = maxf(_lanes_w, box.position.x + box.size.x)
		var rows: Array = lane.rows
		if rows.is_empty(): continue
		var main:= int(lane.col) == 0
		var at: Array = []
		var last_lit:= -1
		for i in rows.size():
			var r: Dictionary = rows[i]
			at.append(_row_point(lane, r))
			if main and bool(r.lit): last_lit = i
			bottom = maxf(bottom, _row_top(r) + (r.row as Control).size.y)
		if main: _reveal_top = minf(_reveal_top, (at[0] as Vector2).y - 40.0)

		if lane.parent_row != null:
			var pr:= _row_info(lane.parent_row)
			if not pr.is_empty() and _band_of(pr).is_empty():

				var from:= _row_point(pr.lane, pr)
				var oc:= _option_anchor(pr, int(lane.opt_index))
				var conn: PackedVector2Array
				if oc != Vector2.ZERO:
					conn = _bezier_h(oc, at[0])
					from = oc
				else:
					conn = _branch_curve(from, _row_top(pr) + (pr.row as Control).size.y + 10.0, at[0])
				_canvas.paths.append({"pts": conn, "cum": Canvas.measure(conn), "color": (rows[0] as Dictionary).color,
					"style": "branch", "dim": bool(lane.closed), "start_y": from.y})

		var lit:= PackedVector2Array()
		var groups: Array = []
		for i in range(1, at.size()):
			var r: Dictionary = rows[i]
			var prev: Dictionary = rows[i - 1]

			var seg:= _segment(at[i - 1], at[i], i, false) if str(r.kind) != "band" and str(prev.kind) != "band"\
			else PackedVector2Array([at[i - 1], at[i]])
			var style:= "branch"
			if main:
				if i <= last_lit:
					lit.append_array(seg if lit.is_empty() else seg.slice(1))
					continue
				style = "closed" if bool(r.closed) else "ahead"
			var dim:= not main and (bool(lane.closed) or bool(r.closed))
			if groups.is_empty() or str(groups[-1].style) != style or not (groups[-1].color as Color).is_equal_approx(r.color) or bool(groups[-1].dim) != dim:
				groups.append({"style": style, "color": r.color, "pts": seg, "dim": dim})
			else:

				var grown: PackedVector2Array = groups[-1].pts
				grown.append_array(seg.slice(1))
				groups[-1].pts = grown
		if lit.size() > 1:
			var lit_cum:= Canvas.measure(lit)
			_canvas.paths.append({"pts": lit, "cum": lit_cum, "color": (rows[last_lit] as Dictionary).color, "style": "lit", "motes": true})
			_lit_total = maxf(_lit_total, lit_cum[lit_cum.size() - 1])
		for gr in groups:
			var pts: PackedVector2Array = gr.pts
			if pts.size() > 1:
				_canvas.paths.append({"pts": pts, "cum": Canvas.measure(pts), "color": gr.color, "style": gr.style,
					"dim": gr.dim, "start_y": pts[0].y})

		for i in rows.size():
			var r: Dictionary = rows[i]
			var has_band:= str(r.kind) == "fork" and not _band_of(r).is_empty()
			if bool(r.here) and main:
				_avatar.position = (at[i] as Vector2) - _avatar.size * 0.5
				_avatar_x = _avatar.position.x
				_canvas.beacon = {"pos": at[i], "color": (r.color as Color).lerp(Color.WHITE, 0.15), "alpha": 1.0}
				_beacon_y = (at[i] as Vector2).y
				continue
			if has_band: continue
			var nc: Color = r.color
			if bool(r.closed) or ( not main and bool(lane.closed)): nc = S.GHOST
			var nk:= "fork" if str(r.kind) == "band" else str(r.kind)
			_canvas.nodes.append({"pos": at[i], "kind": nk, "color": nc, "tier": int(r.tier)})

		for i in rows.size():
			var r: Dictionary = rows[i]
			if str(r.kind) == "band": _band_branches(lane, rows, at, i)
			if str(r.kind) == "fork": _fork_extras(rows, at, i)
	if _swap_from >= 0 and _swap_from < _rows.size():
		var sr: Dictionary = _rows[_swap_from]
		_swap_y = _row_top(sr) + (sr.row as Control).size.y

	_content_h = bottom + 180.0
	_content.size.y = _content_h
	_content.size.x = maxf(_content.size.x, _lanes_w + 20.0)
	_canvas.size = _content.size

func _lane_for(fork_row: Dictionary, option_index: int) -> Dictionary:
	for l in _lanes:
		if l.parent_row == fork_row.row and int(l.opt_index) == option_index: return l
	return {}

func _band_branches(lane: Dictionary, rows: Array, at: Array, i: int) -> void:
	var r: Dictionary = rows[i]
	var node: Vector2 = at[i]
	var fork_row: Dictionary = rows[i - 1] if i > 0 else {}
	var pills: Array = r.pills
	for k in pills.size():
		var c:= pills[k] as Control
		var info: Dictionary = (r.infos as Array)[k]
		var p:= _pos_in_content(c)
		var y:= p.y + c.size.y * 0.5
		var end:= Vector2(p.x - 4.0, y)
		var bend:= Vector2(node.x + 30.0, y)
		var pts:= PackedVector2Array()
		var c1:= node + Vector2(12.0, (y - node.y) * 0.3)
		var c2:= bend - Vector2(16.0, 0.0)
		for q in 21:
			var tt:= q / 20.0
			var u:= 1.0 - tt
			pts.append(node * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + bend * tt * tt * tt)
		pts.append(end)
		_canvas.paths.append({"pts": pts, "cum": Canvas.measure(pts), "color": info.color, "style": "branch",
			"dim": bool(info.dim), "start_y": node.y})
		if phone or fork_row.is_empty(): continue
		var target:= _lane_for(fork_row, int(info.index))
		if target.is_empty() or (target.rows as Array).is_empty(): continue
		var first: Vector2 = _row_point(target, target.rows[0])
		var from:= Vector2(p.x + c.size.x + 4.0, y)
		var corner:= Vector2(first.x - 26.0, y)
		var run:= PackedVector2Array([from, corner])
		var d1:= corner + Vector2(20.0, 0.0)
		var d2:= first - Vector2(0.0, maxf(20.0, (first.y - y) * 0.5))
		for q in range(1, 21):
			var tt:= q / 20.0
			var u:= 1.0 - tt
			run.append(corner * u * u * u + d1 * 3.0 * u * u * tt + d2 * 3.0 * u * tt * tt + first * tt * tt * tt)
		_canvas.paths.append({"pts": run, "cum": Canvas.measure(run), "color": info.color, "style": "branch",
			"dim": bool(info.dim), "start_y": node.y})
	var fp: Control = r.focus_pill
	if fp != null:
		var p:= _pos_in_content(fp)
		var y:= p.y + fp.size.y * 0.5
		var tick:= PackedVector2Array([Vector2(node.x, y), Vector2(p.x - 4.0, y)])
		var finfo: Dictionary = r.focus_info
		_canvas.paths.append({"pts": tick, "cum": Canvas.measure(tick), "color": finfo.get("color", r.color), "style": "branch",
			"dim": false, "start_y": node.y})

func _fork_extras(rows: Array, at: Array, i: int) -> void:
	var r: Dictionary = rows[i]
	var pr: Dictionary = r.plan
	var from: Vector2 = at[i]

	if i + 1 < rows.size() and str((rows[i + 1] as Dictionary).kind) == "band": from = at[i + 1]
	var taken:= bool(pr.taken)
	for o in pr.options:

		var skip: Array = o.get("skip_ids", [])
		if skip.is_empty(): continue
		var land:= -1
		var seen_skip:= false
		for j in range(i + 1, rows.size()):
			var rj: Dictionary = rows[j]
			if str((rj.plan as Dictionary).get("kind", "")) != "step": continue
			if skip.has(str((rj.plan as Dictionary).step.get("id", ""))):
				seen_skip = true
				continue
			if seen_skip:
				land = j
				break
		if land < 0: continue

		var to: Vector2 = at[land] - Vector2(0.0, 52.0 if bool((rows[land] as Dictionary).here) else 30.0)
		_canvas.nodes.append({"pos": to, "kind": "junction", "color": r.color, "tier": 0})

		var bulge:= (_gutter() - _node_x()) * (0.5 if phone else 0.72)
		var by:= PackedVector2Array()
		for k in 33:
			var tt:= k / 32.0
			var u:= 1.0 - tt
			var c1:= from + Vector2(bulge * 1.33, (to.y - from.y) * 0.2)
			var c2:= to + Vector2(bulge * 1.33, - (to.y - from.y) * 0.2)
			by.append(from * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + to * tt * tt * tt)
		_canvas.paths.append({"pts": by, "cum": Canvas.measure(by), "color": r.color, "style": "branch",
			"dim": taken and not bool(o.taken), "start_y": from.y})

func _branch_curve(from: Vector2, under: float, to: Vector2) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var down:= Vector2(from.x, maxf(from.y + 4.0, under))
	for k in 6: out.append(from.lerp(down, k / 5.0))
	var c1:= down + Vector2(0, 46)
	var c2:= to - Vector2(0, maxf(40.0, (to.y - down.y) * 0.5))
	for k in range(1, 29):
		var tt:= k / 28.0
		var u:= 1.0 - tt
		out.append(down * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + to * tt * tt * tt)
	return out

func _segment(a: Vector2, b: Vector2, i: int, curved: bool) -> PackedVector2Array:
	if curved or absf(a.x - b.x) > 2.0: return _bezier(a, b, true)
	return _wiggle(a, b, i)

func _bezier_h(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var c1:= a + Vector2(maxf(30.0, (b.x - a.x) * 0.9), 0)
	var c2:= b - Vector2(0, maxf(30.0, (b.y - a.y) * 0.6))
	for k in 25:
		var tt:= k / 24.0
		var u:= 1.0 - tt
		out.append(a * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + b * tt * tt * tt)
	return out

func _wiggle(a: Vector2, b: Vector2, i: int) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var amp:= (9.0 if phone else 6.0) * (1.0 if i % 2 == 0 else -1.0)
	var mid:= (a + b) * 0.5 + Vector2(amp, 0)
	for k in 13:
		var tt:= k / 12.0
		out.append(a.lerp(mid, tt).lerp(mid.lerp(b, tt), tt))
	return out

func _bezier(a: Vector2, b: Vector2, down_first: bool) -> PackedVector2Array:
	var out:= PackedVector2Array()
	var c1:= a + Vector2(0, (b.y - a.y) * 0.55) if down_first else a + Vector2(0, 60)
	var c2:= b - Vector2(0, (b.y - a.y) * 0.45) if down_first else b + Vector2(40, -60)
	for k in 25:
		var tt:= k / 24.0
		var u:= 1.0 - tt
		out.append(a * u * u * u + c1 * 3.0 * u * u * tt + c2 * 3.0 * u * tt * tt + b * tt * tt * tt)
	return out

func _closest_arc(pts: PackedVector2Array, cum: PackedFloat32Array, p: Vector2) -> float:
	var best:= 0.0
	var bd:= 1000000000.0
	for i in pts.size():
		var d:= pts[i].distance_squared_to(p)
		if d < bd:
			bd = d
			best = cum[i]
	return best

func _process(delta: float) -> void:
	if not frozen:
		clock += delta
		_advance(delta)
	if RevisionBus.revision(RevisionBus.STORY_PATH) != _bus_seen:
		_bus_seen = RevisionBus.revision(RevisionBus.STORY_PATH)
		if is_visible_in_tree(): call_deferred("_sync", false)
	apply_frame()

func _advance(delta: float) -> void:
	if _menu_run:
		menu_in = minf(1.0, menu_in + delta / 0.75)
		if menu_in >= 1.0: _menu_run = false
	if _open_dir > 0:
		open_p = minf(1.0, open_p + delta / 0.6)
		if open_p >= 0.85 and not _unfold_run and unfold < 1.0: _unfold_run = true
		if open_p >= 1.0: _open_dir = 0
	elif _open_dir < 0:
		open_p = maxf(0.0, open_p - delta / 0.4)
		if open_p <= 0.0: _close_path_now()
	if _unfold_run:
		unfold = minf(1.0, unfold + delta / 0.9)
		if unfold >= 1.0: _unfold_run = false
	if _swap_run:
		swap_p = minf(1.0, swap_p + delta / 0.45)
		if swap_p >= 1.0: _swap_run = false
	if _zoom_dir > 0:
		zoom_p = minf(1.0, zoom_p + delta / ZOOM_IN)
		if zoom_p >= ZOOM_GROW_AT and not _zoom_unfold_run and _zoom != null and _zoom.unfold < 1.0: _zoom_unfold_run = true
		if zoom_p >= 1.0: _zoom_dir = 0
	elif _zoom_dir < 0:
		zoom_p = maxf(0.0, zoom_p - delta / ZOOM_OUT)
		if zoom_p <= 0.0: _close_zoom_now()
	if _zoom_unfold_run and _zoom != null:
		_zoom.unfold = minf(1.0, _zoom.unfold + delta / ZOOM_GROW)
		if _zoom.unfold >= 1.0: _zoom_unfold_run = false
	if not _press and absf(_zoom_swipe) > 0.01:
		_zoom_swipe = lerpf(_zoom_swipe, 0.0, 1.0 - exp( - delta * 12.0))
		if absf(_zoom_swipe) < 0.5: _zoom_swipe = 0.0

	if not _press:
		if _scroll_goal >= 0.0:
			var cur:= _cur_scroll()
			var nxt:= lerpf(cur, _scroll_goal, 1.0 - exp( - delta * 9.0))
			if absf(nxt - _scroll_goal) < 0.5:
				nxt = _scroll_goal
				_scroll_goal = -1.0
			_set_scroll(nxt)
		elif _vel.length() > 4.0:
			_set_scroll(_cur_scroll() - _vel.y * delta)
			if screen == "path" and not phone and not zoom_active(): scroll_x = clampf(scroll_x - _vel.x * delta, 0.0, _max_scroll_x())
			_vel *= exp( - delta * 4.5)
	if _zoom != null:
		_zoom.clock = clock
		_zoom.load_thumbs(2)
	else:
		_load_visible_thumbs()

func _cur_scroll() -> float:
	if zoom_active(): return _zoom.scroll
	return scroll if screen == "path" else _menu_scroll

func _max_scroll() -> float:
	if zoom_active(): return _zoom.max_scroll()
	if screen == "path": return maxf(0.0, _content_h - H)
	return maxf(0.0, _menu_height - H)

func _max_scroll_x() -> float:
	if _scroll_box == null or phone: return 0.0
	return maxf(0.0, _lanes_w + 20.0 - _scroll_box.size.x)

func _set_scroll(value: float) -> void:
	if zoom_active(): _zoom.scroll = clampf(value, 0.0, _max_scroll())
	elif screen == "path": scroll = clampf(value, 0.0, _max_scroll())
	else: _menu_scroll = clampf(value, 0.0, _max_scroll())

func _scroll_to(y: float) -> void:
	_vel = Vector2.ZERO
	if frozen:
		_set_scroll(y)
		return
	_scroll_goal = clampf(y, 0.0, _max_scroll())

func apply_frame() -> void:
	if _stage == null: return
	_bg.queue_redraw()
	_apply_menu()
	if screen == "path" and _path != null:
		if _geom_dirty > 0:
			_geom_dirty -= 1
			if _geom_dirty == 0:
				_geometry()
				_geom_sig = _lanes_signature()
				scroll = clampf(scroll, 0.0, _max_scroll())
		elif _lanes_signature() != _geom_sig:

			_geometry()
			_geom_sig = _lanes_signature()
		_apply_path()
		_apply_zoom()
	elif _flyer != null:
		_flyer.visible = false
	_apply_kb_ring()

func _lanes_signature() -> float:
	var sig:= 0.0
	for l in _lanes: sig += ((l.box as Control).size.y + 1.0) * (1.0 + float(l.index) * 0.001)
	return sig

func _apply_menu() -> void:
	if _menu == null: return
	var out:= open_p if screen == "path" else 0.0
	_menu.visible = out < 0.999
	if not _menu.visible: return
	_menu_body.position.y = - _menu_scroll
	var hk:= S.ease_out(menu_in / 0.45)
	_menu_header.modulate.a = hk * (1.0 - smoothstep(0.0, 0.45, out))
	_menu_header.position.y = (1.0 - hk) * -14.0
	for i in _cards.size():
		var c: Dictionary = _cards[i]
		var k:= S.ease_back((menu_in * 0.75 - 0.08 - 0.06 * i) / 0.42)
		var k2:= S.ease_out((menu_in * 0.75 - 0.16 - 0.06 * i) / 0.42)
		var hov:= hover_index == i and not phone and screen == "menu"
		var lift:= -8.0 if hov else 0.0
		var leaving:= out if i != _girl_index else 0.0
		(c.slot as Control).position.y = float(c.base_y) + (1.0 - k) * 40.0 + lift + leaving * 30.0
		(c.slot as Control).modulate.a = clampf(k * 1.3, 0.0, 1.0) * (1.0 - smoothstep(0.0, 0.4, out))
		var breath:= 1.0 + 0.012 * sin(clock * TAU / 4.5 + i * 1.1)
		(c.portrait as Control).scale = Vector2(breath, breath) * (1.03 if hov else 1.0)
		(c.portrait as Control).position.y = (1.0 - k2) * 26.0

		(c.portrait as Control).self_modulate.a = 0.0 if (screen == "path" and i == _girl_index) else 1.0
		(c.light as Control).queue_redraw()
		(c.edge as Control).queue_redraw()
		if c.hint != null: (c.hint as Control).modulate.a = 1.0 if hov else 0.0

func _apply_path() -> void:
	var p:= open_p
	_path.modulate.a = smoothstep(0.3, 0.85, p)
	if _content != null:
		_content.position = Vector2( - scroll_x, - scroll)
	if _canvas != null:

		var reveal_y:= 1000000000.0
		if unfold < 1.0: reveal_y = _reveal_top + (H * 1.15 + scroll) * S.ease_in_out(unfold)
		_canvas.reveal = reveal_y
		_canvas.ahead_alpha = smoothstep(0.0, 0.35, unfold)
		_canvas.time = clock
		_canvas.visible_y = Vector2(scroll, scroll + H)
		if not _canvas.beacon.is_empty():
			_canvas.beacon.alpha = 1.0 if unfold >= 1.0 else smoothstep(_beacon_y - 10.0, _beacon_y + 80.0, reveal_y)
		var swap:= S.ease_out(swap_p)
		var sliding:= _swap_from >= 0 and swap < 1.0
		var swap_dx:= _swap_dir * W * 0.55 * (1.0 - swap)
		_canvas.swap_y = _swap_y if sliding else 1000000000.0
		_canvas.swap_dx = swap_dx
		_canvas.swap_alpha = swap if sliding else 1.0
		_canvas.queue_redraw()
		for r in _rows:
			var top:= _row_top(r)
			var a:= 1.0 if unfold >= 1.0 else clampf((reveal_y - top) / 70.0, 0.0, 1.0)
			if bool(r.lane.closed) and int(r.lane.col) != 0: a *= 0.78
			var dx:= (1.0 - a) * 10.0 if unfold < 1.0 else 0.0

			if sliding and (int(r.index) > _swap_from or int(r.lane.col) != 0) and str(r.kind) != "band":
				a *= swap
				dx += swap_dx
			(r.row as Control).modulate.a = a
			(r.row as Control).position.x = dx
		if _avatar != null:
			_avatar.modulate.a = (1.0 if unfold >= 1.0 else smoothstep(_beacon_y - 10.0, _beacon_y + 80.0, reveal_y)) * (swap if sliding and _beacon_y > _swap_y else 1.0)
			_avatar.position.x = _avatar_x + (swap_dx if sliding and _beacon_y > _swap_y else 0.0)
	_apply_here_pill()
	if _sticky != null:
		(_sticky.get_node("Bg") as Control).modulate.a = smoothstep(30.0, 90.0, scroll)
		(_sticky.get_node("Mini") as Control).modulate.a = smoothstep(150.0, 220.0, scroll)
	if _hero_portrait != null:
		_hero_portrait.self_modulate.a = 1.0 if p >= 1.0 else 0.0
	_apply_flyer()

func _apply_here_pill() -> void:
	if _content == null or _beacon_y < 0.0: return
	if _here_pill == null:
		var p:= S.panel(Color(S.NIGHT_2.lerp(_accent, 0.12), 1.0), 99, 8, 6, Color(_accent, 0.6))
		var sb:= p.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.shadow_color = Color(0, 0, 0, 0.55)
			sb.shadow_size = 14
			sb.shadow_offset = Vector2(0, 4)
		var h:= S.hbox(9)
		p.add_child(h)
		h.add_child(S.round_texture(_texture(str(_girl.get("avatar", ""))), 30.0))
		h.add_child(S.label(t("here"), 14, S.INK, 700))
		var arrow:= G.make("chevron_down", 16, _accent.lightened(0.3))
		arrow.name = "Arrow"
		h.add_child(arrow)
		var host: Control = _path if phone else _scroll_box
		host.add_child(p)
		_here_pill = p
		_hits.append({"kind": "pill", "node": p})
	_here_pill.reset_size()
	var host_size: Vector2 = (_here_pill.get_parent() as Control).size
	if phone:

		_here_pill.position = Vector2(host_size.x - _here_pill.size.x - 16.0, host_size.y - _here_pill.size.y - 24.0)
	else:

		_here_pill.position = Vector2(host_size.x - _here_pill.size.x - 24.0, host_size.y - _here_pill.size.y - 22.0)
	var y:= _beacon_y - scroll
	var off:= y < 60.0 or y > H - 60.0
	var arrow = _here_pill.find_child("Arrow", true, false)
	if arrow != null:
		var want:= "chevron_up" if y < 60.0 else "chevron_down"
		if arrow.kind != want:
			arrow.kind = want
			arrow.queue_redraw()
	_here_pill.modulate.a = (1.0 if off else 0.0) * smoothstep(0.85, 1.0, unfold) * smoothstep(0.9, 1.0, open_p)
	_here_pill.visible = _here_pill.modulate.a > 0.01

func _apply_flyer() -> void:
	if screen != "path" or open_p >= 1.0 or _girl_index < 0 or _girl_index >= _cards.size() or _hero_portrait == null:
		if _flyer != null: _flyer.visible = false
		return
	if _flyer == null:
		_flyer = TextureRect.new()
		_flyer.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_flyer.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		_flyer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh:= Shader.new()
		sh.code = "shader_type canvas_item;\nvoid fragment(){ vec4 c = texture(TEXTURE, UV); c.a *= smoothstep(1.0, 0.72, UV.y); COLOR = c * COLOR; }"
		var m:= ShaderMaterial.new()
		m.shader = sh
		_flyer.material = m
		_stage.add_child(_flyer)
	_stage.move_child(_flyer, _stage.get_child_count() - 1)
	var c: Dictionary = _cards[_girl_index]
	_flyer.texture = (c.portrait as TextureRect).texture
	_flyer.visible = true
	var from:= _logical_rect(c.portrait as Control)
	var to:= _logical_rect(_hero_portrait)
	var k:= S.ease_in_out(open_p / 0.85)
	_flyer.position = from.position.lerp(to.position, k)
	_flyer.size = from.size.lerp(to.size, k)

func _load_visible_thumbs() -> void:
	if _lazy.is_empty() or screen != "path" or _scroll_box == null: return
	var box:= _logical_rect(_scroll_box)
	var view:= box.grow(box.size.y * 0.5)
	var budget:= 2
	var i:= 0
	while i < _lazy.size() and budget > 0:
		var item: Dictionary = _lazy[i]
		var node:= item.node as TextureRect
		if not is_instance_valid(node):
			_lazy.remove_at(i)
			continue
		if node.is_visible_in_tree() and view.intersects(_logical_rect(node)):
			var tex:= _texture(str(item.path))
			node.texture = tex
			if tex == null and node.get_parent() is Control:
				(node.get_parent() as Control).set_meta("missing", true)
				(node.get_parent() as Control).queue_redraw()
			_lazy.remove_at(i)
			budget -= 1
			continue
		i += 1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if _handle_key(event): accept_event()
		return
	if event is InputEventMouseButton:
		var mb:= event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_kb_index = -1
				_press = true
				_dragging = false
				_drag_axis = ""
				_press_pos = _logical(mb.position)
				_last_pos = _press_pos
				_vel = Vector2.ZERO
				_scroll_goal = -1.0
			else:
				var was_drag:= _dragging
				_press = false
				_dragging = false

				if was_drag and _drag_axis == "x" and zoom_active() and _zoom_swipe > 70.0: close_zoom(true)
				if not was_drag: _tap(_logical(mb.position))
			accept_event()
		elif mb.pressed and mb.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]:
			var down:= mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or mb.button_index == MOUSE_BUTTON_WHEEL_RIGHT
			var step:= 90.0 * maxf(1.0, mb.factor) * (1.0 if down else -1.0)
			var sideways:= mb.shift_pressed or mb.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
			if sideways and screen == "path" and not phone and not zoom_active():
				scroll_x = clampf(scroll_x + step, 0.0, _max_scroll_x())
			else:
				var base:= _scroll_goal if _scroll_goal >= 0.0 else _cur_scroll()
				_scroll_goal = clampf(base + step, 0.0, _max_scroll())
			accept_event()
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_XBUTTON1 and zoom_active():

			close_zoom(true)
			accept_event()
	elif event is InputEventMouseMotion:
		var mm:= event as InputEventMouseMotion
		if _press:
			var at:= _logical(mm.position)
			var d:= at - _last_pos
			if not _dragging and at.distance_to(_press_pos) > 10.0:
				_dragging = true
				var total:= at - _press_pos
				_drag_axis = "x" if absf(total.x) > absf(total.y) * 1.4 and ((screen == "path" and not phone) or zoom_active()) else "y"
			if _dragging:
				if _drag_axis == "x" and zoom_active():

					_zoom_swipe = maxf(0.0, at.x - _press_pos.x)
				elif _drag_axis == "x":
					scroll_x = clampf(scroll_x - d.x, 0.0, _max_scroll_x())
				else:
					_set_scroll(_cur_scroll() - d.y)
				var dt:= maxf(0.001, get_process_delta_time())
				_vel = _vel.lerp(Vector2(d.x if _drag_axis == "x" else 0.0, d.y if _drag_axis == "y" else 0.0) / dt, 0.35)
			_last_pos = at
		else:
			_hover(_logical(mm.position))
		accept_event()

func _logical(local: Vector2) -> Vector2:
	return local * (W / size.x) if size.x > 1.0 else local

func _logical_rect(node: Control) -> Rect2:
	if node == null or _stage == null: return Rect2()
	return (_stage.get_global_transform().affine_inverse() * node.get_global_transform()) * Rect2(Vector2.ZERO, node.size)

func tap_point(node: Control, where: Vector2 = Vector2(0.5, 0.5)) -> Vector2:
	var r:= _logical_rect(node)
	return get_global_transform_with_canvas() * ((r.position + r.size * where) * (size.x / W))

func _hit_at(gp: Vector2) -> Dictionary:
	for i in range(_hits.size() - 1, -1, -1):
		var h: Dictionary = _hits[i]
		var node:= h.node as Control
		if not is_instance_valid(node) or not node.is_visible_in_tree(): continue
		if node.modulate.a < 0.05 and str(h.kind) == "pill": continue
		if str(h.kind) == "girl" and screen != "menu": continue
		if str(h.kind) != "girl" and screen != "path": continue
		var rect:= _logical_rect(node)
		if str(h.kind) == "back": rect = rect.grow(8.0)
		if rect.has_point(gp): return h
	return {}

func _hover(gp: Vector2) -> void:
	if zoom_active():
		var zh: Dictionary = _zoom.hit_at(gp)
		if zh.is_empty() and str(_hit_at(gp).get("kind", "")) == "back": zh = {"kind": "back"}
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not zh.is_empty() else Control.CURSOR_ARROW
		_set_hover_tooltip(str(zh.get("kind", "")))
		return
	var h:= _hit_at(gp)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not h.is_empty() else Control.CURSOR_ARROW
	_set_hover_tooltip(str(h.get("kind", "")))
	var idx:= int(h.index) if str(h.get("kind", "")) == "girl" else -1
	if idx != hover_index: hover_index = idx

func _set_hover_tooltip(kind: String) -> void:
	var text:= t("back") if kind == "back" else ""
	if tooltip_text != text: tooltip_text = text

func _tap(gp: Vector2) -> void:
	if zoom_active():
		if _zoom_dir != 0: return
		var zh: Dictionary = _zoom.hit_at(gp)
		match str(zh.get("kind", "")):
			"back": close_zoom(true)
			"photo": open_photo(str(zh.media_id))
			_:

				if str(_hit_at(gp).get("kind", "")) == "back": close_zoom(true)
		return
	var h:= _hit_at(gp)
	if h.is_empty(): return
	match str(h.kind):
		"girl":
			if screen == "menu" and _open_dir == 0: open_girl(int(h.index), true)
		"back": go_back(true)
		"option":
			var pr:= {}
			for r in _rows:
				if str(r.kind) == "fork" and str((r.plan as Dictionary).get("fork", "")) == str(h.fork): pr = r.plan
			var options: Array = pr.get("options", [])
			var idx:= int(h.index)
			if idx >= 0 and idx < options.size() and bool(options[idx].lane) and idx != int(pr.get("focus", -1)):
				focus_option(str(h.fork), idx)
		"route": focus_route(str(h.route))
		"step":
			if _open_dir == 0: open_zoom(str(h.step), true)
		"lane":
			var lane: Dictionary = _lanes[int(h.lane)] if int(h.lane) < _lanes.size() else {}
			if lane.is_empty() or lane.parent_row == null: return
			var pr:= _row_info(lane.parent_row)
			if not pr.is_empty(): focus_option(str((pr.plan as Dictionary).get("fork", "")), int(lane.opt_index))
		"pill":
			_scroll_to(maxf(0.0, _beacon_y - H * 0.45))

func zoom_active() -> bool:
	return _zoom != null and screen == "path"

func zoom_view() -> Control:
	return _zoom

func zoom_step() -> String:
	return _zoom_step

func open_zoom(step_id: String, animated: bool = true) -> bool:
	if screen != "path" or _open_dir != 0 or _zoom != null or engine == null: return false
	var r:= _step_row_of(step_id)
	if r.is_empty(): return false
	var data:= PathServiceScript.zoom(engine, step_id)
	if not _zoomable(data): return false
	_zoom_step = step_id
	_kb_index = -1
	zoom_opens += 1
	_vel = Vector2.ZERO
	_scroll_goal = -1.0
	_make_zoom(data, r)
	_capture_zoom_origin(r)
	if animated and not frozen:
		zoom_p = 0.0
		_zoom_dir = 1
		_zoom.unfold = 0.0
		_zoom_unfold_run = false
	else:
		zoom_p = 1.0
		_zoom_dir = 0
		_zoom.unfold = 1.0
	return true

func close_zoom(animated: bool = true) -> void:
	if _zoom == null: return
	_kb_index = -1
	if animated and not frozen:

		var r:= _step_row_of(_zoom_step)
		if not r.is_empty(): _capture_zoom_origin(r)
		_zoom_dir = -1
		_zoom_unfold_run = false
		_vel = Vector2.ZERO
		_scroll_goal = -1.0
	else:
		_close_zoom_now()

func _zoomable(data: Dictionary) -> bool:
	if data.is_empty(): return false
	if bool(data.get("subpaths", false)) and int(data.get("choices_total", 0)) > 0: return true
	return int(data.get("photos_total", 0)) > 0

func _close_zoom_now() -> void:
	_kb_index = -1
	if _zoom_origin_label != null and is_instance_valid(_zoom_origin_label): _zoom_origin_label.self_modulate.a = 1.0
	_zoom_origin_label = null
	if _zoom != null and is_instance_valid(_zoom): _zoom.queue_free()
	_zoom = null
	_zoom_step = ""
	zoom_p = 0.0
	_zoom_dir = 0
	_zoom_unfold_run = false
	_zoom_swipe = 0.0
	if _zoom_lens != null: _zoom_lens.visible = false
	if _zoom_flyer != null: _zoom_flyer.visible = false
	if _content != null:
		_content.scale = Vector2.ONE
		_content.modulate.a = 1.0
		_content.visible = true
	if _sticky != null: _sticky.modulate.a = 1.0
	if _left_back != null and is_instance_valid(_left_back): _left_back.modulate.a = 1.0
	if _bg != null: _bg.visible = true

func _forget_zoom() -> void:
	_zoom = null
	_zoom_lens = null
	_zoom_flyer = null
	_zoom_origin_label = null
	_zoom_step = ""
	zoom_p = 0.0
	_zoom_dir = 0

func _refresh_zoom(relayout: bool) -> void:
	if _zoom == null: return
	var r:= _step_row_of(_zoom_step)
	if r.is_empty():
		_close_zoom_now()
		return
	var data:= PathServiceScript.zoom(engine, _zoom_step)
	if data.is_empty():
		_close_zoom_now()
		return
	var keep: float = _zoom.scroll
	if relayout or str(data) != str(_zoom.data):
		_zoom.data = data
		_zoom.step = (r.plan as Dictionary).step
		_zoom.phone = phone
		var area:= _zoom_area()
		_zoom.position = area.position
		_zoom.build(area.size)
		_zoom.scroll = keep
		_zoom.unfold = 1.0 if _zoom_dir == 0 else _zoom.unfold
	_capture_zoom_origin(r)

func _zoom_area() -> Rect2:
	if phone: return Rect2(0, 0, W, H)
	var lw:= _left_width()
	return Rect2(lw, 0, W - lw, H)

func _make_zoom(data: Dictionary, r: Dictionary) -> void:
	var area:= _zoom_area()
	if _zoom_lens == null:
		_zoom_lens = Control.new()
		_zoom_lens.name = "ZoomLens"
		_zoom_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_zoom_lens.clip_contents = true
		_zoom_lens.draw.connect(_draw_lens)
		_stage.add_child(_zoom_lens)
	_stage.move_child(_zoom_lens, _stage.get_child_count() - 1)
	var pr: Dictionary = r.plan
	var s: Dictionary = pr.step
	_zoom = ZoomScript.new()
	_zoom.name = "Zoom"
	_zoom.phone = phone
	_zoom.data = data
	_zoom.step = s
	_zoom.color = r.color
	_zoom.accent = _accent
	_zoom.girl_name = str(_girl.get("name", ""))
	_zoom.route_name = _route_name_of(str(pr.get("route", "")))
	_zoom.tier = int(s.get("tier", 0)) if str(s.get("status", "")) == "locked" else 0
	_zoom.avatar = _texture(str(_girl.get("avatar", "")))
	_zoom.texts = t
	_zoom.tier_text = _tier_text
	_zoom.fork_target = _fork_target
	_zoom.rect_of = _logical_rect
	_zoom.position = area.position
	_stage.add_child(_zoom)
	_zoom.build(area.size)

func _step_row_of(step_id: String) -> Dictionary:
	var best: Dictionary = {}
	for r in _rows:
		var pr: Dictionary = r.plan
		if str(pr.get("kind", "")) != "step": continue
		if str((pr.step as Dictionary).get("id", "")) != step_id: continue
		if best.is_empty() or int(r.lane.col) == 0: best = r
	return best

func _route_name_of(route_id: String) -> String:
	if not bool(_plan.get("has_forks", false)): return ""
	for c in _plan.get("cards", []):
		if (c.get("members", []) as Array).has(route_id): return str(c.name)
	return ""

func _fork_target(fork_id: String, index: int) -> Dictionary:
	for f in _girl.get("forks", []):
		if str((f as Dictionary).get("id", "")) != fork_id: continue
		var options: Array = f.get("options", [])
		if index < 0 or index >= options.size(): return {}
		var route:= str((options[index] as Dictionary).get("route", ""))
		for rr in _girl.get("routes", []):
			if str((rr as Dictionary).get("id", "")) == route:
				return {"name": str(rr.get("name", "")), "color_kind": str(rr.get("kind", route))}
	return {}

func _content_to_stage(p: Vector2) -> Vector2:
	var origin:= Vector2.ZERO
	if _scroll_box != null and _scroll_box != _path: origin = _scroll_box.position
	return origin + Vector2( - scroll_x, - scroll) + p

func _capture_zoom_origin(r: Dictionary) -> void:
	var row:= r.row as Control
	var lane_box:= (r.lane as Dictionary).box as Control
	var top:= _pos_in_content(row)
	var x0:= lane_box.position.x + _node_x() - 24.0
	var rect:= Rect2(Vector2(x0, top.y - 8.0), Vector2(lane_box.position.x + row.size.x - x0, row.size.y + 16.0))
	_zoom_focus = rect.get_center()
	_zoom_from = Rect2(_content_to_stage(rect.position), rect.size)
	if _zoom_origin_label != null and is_instance_valid(_zoom_origin_label): _zoom_origin_label.self_modulate.a = 1.0
	_zoom_origin_label = null
	var title:= str(((r.plan as Dictionary).step as Dictionary).get("title", ""))
	for l in row.find_children("*", "Label", true, false):
		if (l as Label).text == title:
			_zoom_origin_label = l
			break
	_zoom_title_from = Rect2()
	if _zoom_origin_label != null:
		_zoom_title_from = Rect2(_content_to_stage(_pos_in_content(_zoom_origin_label)), _zoom_origin_label.size)
		_zoom_title_size = float(_zoom_origin_label.get_theme_font_size("font_size"))
		_zoom_origin_label.self_modulate.a = 0.0

func _apply_zoom() -> void:
	if _zoom == null:
		if _zoom_lens != null: _zoom_lens.visible = false
		if _zoom_flyer != null: _zoom_flyer.visible = false
		return
	var p:= zoom_p
	var e:= S.ease_in_out(clampf(p / 0.72, 0.0, 1.0))
	var area:= _zoom_area()
	var dx:= _zoom_swipe * 0.35
	if _content != null:

		_content.pivot_offset = _zoom_focus
		var sc:= 1.0 + 0.28 * e
		_content.scale = Vector2(sc, sc)
		_content.modulate.a = 1.0 - smoothstep(0.0, 0.55, p)
		_content.visible = p < 0.999
	if _sticky != null: _sticky.modulate.a = 1.0 - smoothstep(0.0, 0.35, p)

	if _left_back != null and is_instance_valid(_left_back): _left_back.modulate.a = 1.0 - smoothstep(0.0, 0.4, p)
	if _here_pill != null:
		_here_pill.modulate.a *= 1.0 - smoothstep(0.0, 0.3, p)
		_here_pill.visible = _here_pill.modulate.a > 0.01
	_bg.visible = not (phone and p >= 0.999)
	_zoom_lens.visible = true
	_zoom_lens.position = area.position + Vector2(dx, 0)
	_zoom_lens.size = area.size
	_zoom_lens.queue_redraw()
	_zoom.position = area.position + Vector2(dx, 0)
	_zoom.modulate.a = smoothstep(0.3, 0.75, p)
	var title: Label = _zoom.title_label()
	if title != null: title.self_modulate.a = smoothstep(0.86, 1.0, p) if _zoom_title_from.size.x > 0.0 else 1.0
	_zoom.apply_frame()

	if _zoom_flyer == null:
		_zoom_flyer = S.label("", 24, S.INK, 700)
		_zoom_flyer.name = "ZoomTitleFlyer"
		_stage.add_child(_zoom_flyer)
	var show:= p > 0.001 and p < 0.999 and title != null and _zoom_title_from.size.x > 0.0
	_zoom_flyer.visible = show
	if show:
		_stage.move_child(_zoom_flyer, _stage.get_child_count() - 1)
		var to:= _logical_rect(title)
		var fs:= float(title.get_theme_font_size("font_size"))
		_zoom_flyer.text = title.text
		_zoom_flyer.add_theme_font_size_override("font_size", int(fs))
		var k:= S.ease_in_out(clampf(p / 0.86, 0.0, 1.0))
		var sc:= lerpf(_zoom_title_size / maxf(1.0, fs), 1.0, k)
		_zoom_flyer.scale = Vector2(sc, sc)
		_zoom_flyer.position = _zoom_title_from.position.lerp(to.position, k)
		_zoom_flyer.modulate.a = 1.0 - smoothstep(0.86, 1.0, p)

func _draw_lens() -> void:
	if _zoom == null: return
	var p:= zoom_p
	var e:= S.ease_in_out(clampf(p / 0.72, 0.0, 1.0))
	var area:= _zoom_area()
	var from:= Rect2(_zoom_from.position - area.position, _zoom_from.size)
	var rect:= Rect2(from.position.lerp(Vector2.ZERO, e), from.size.lerp(area.size, e))
	var c: Color = _zoom.color
	var a:= smoothstep(0.0, 0.18, p)
	if _lens_box == null:
		_lens_box = StyleBoxFlat.new()
		_lens_box.anti_aliasing = true
		_lens_box.corner_detail = 10
	_lens_box.bg_color = Color(S.NIGHT_2.lerp(c, 0.12).lerp(S.NIGHT, e), a)
	_lens_box.set_corner_radius_all(int(roundf(lerpf(22.0, 0.0, e))))
	_lens_box.border_color = Color(c, 0.85 * (1.0 - e) * a)
	_lens_box.set_border_width_all(2 if e < 0.98 else 0)
	_zoom_lens.draw_style_box(_lens_box, rect)
	S.draw_glow(_zoom_lens, rect.position + Vector2(rect.size.x * 0.84, minf(110.0, rect.size.y * 0.3)), lerpf(60.0, 460.0, e), Color(c, 0.24 * a))
	S.draw_glow(_zoom_lens, rect.position + Vector2(rect.size.x * 0.08, rect.size.y * 0.6), lerpf(40.0, 380.0, e), Color(_accent, 0.09 * a))

	if p < 0.8 and _zoom_dir >= 0:
		var k:= p / 0.8
		var center:= _content_to_stage(_zoom_focus) - area.position
		_zoom_lens.draw_arc(center, lerpf(40.0, maxf(area.size.x, area.size.y), S.ease_out(k)), 0, TAU, 72,
			Color(c.lightened(0.35), 0.5 * (1.0 - k)), 2.0, true)

func open_photo(media_id: String) -> void:
	if engine == null or _zoom == null: return
	var viewer: MediaViewer = MediaViewerScript.new()
	get_tree().root.add_child(viewer)
	viewer.open(engine, media_id, _zoom.media_items())
	_viewer = viewer

func _unhandled_key_input(event: InputEvent) -> void:
	if _handle_key(event): get_viewport().set_input_as_handled()

func _handle_key(event: InputEvent) -> bool:
	if not is_visible_in_tree(): return false
	if _viewer != null and is_instance_valid(_viewer): return false
	if event.is_action_pressed("ui_cancel"):
		if zoom_active():
			close_zoom(true)
			return true
		return false
	if zoom_active() and _zoom_dir != 0: return false
	for action in ["ui_down", "ui_right", "ui_focus_next"]:
		if event.is_action_pressed(action):
			_kb_move(1)
			return true
	for action in ["ui_up", "ui_left", "ui_focus_prev"]:
		if event.is_action_pressed(action):
			_kb_move(-1)
			return true
	if event.is_action_pressed("ui_accept"):
		return _kb_activate()
	return false

func _kb_targets() -> Array:
	var out: Array = []
	if zoom_active():
		if _zoom == null: return out
		for h in _zoom.kb_hits():
			var r:= _logical_rect(h.node as Control)
			out.append({"hit": h, "rect": r})
		return out
	for h in _hits:
		var node:= h.node as Control
		if not is_instance_valid(node) or not node.is_visible_in_tree(): continue
		if node.modulate.a < 0.05 and str(h.kind) == "pill": continue
		if str(h.kind) == "lane": continue
		if str(h.kind) == "girl" and screen != "menu": continue
		if str(h.kind) != "girl" and screen != "path": continue
		out.append({"hit": h, "rect": _logical_rect(node)})
	out.sort_custom( func(a: Dictionary, b: Dictionary) -> bool:
		var ay:= int(floor((a.rect as Rect2).position.y / 12.0))
		var by:= int(floor((b.rect as Rect2).position.y / 12.0))
		if ay != by: return ay < by
		return (a.rect as Rect2).position.x < (b.rect as Rect2).position.x)
	return out

func _kb_move(step: int) -> void:
	var targets:= _kb_targets()
	if targets.is_empty():
		_kb_index = -1
		return
	if _kb_index < 0 or _kb_index >= targets.size():
		_kb_index = 0 if step > 0 else targets.size() - 1
	else:
		_kb_index = posmod(_kb_index + step, targets.size())

func _kb_activate() -> bool:
	var targets:= _kb_targets()
	if targets.is_empty():
		_kb_index = -1
		return false
	if _kb_index < 0 or _kb_index >= targets.size(): _kb_index = 0
	var r: Rect2 = targets[_kb_index].rect
	_tap(r.position + r.size * 0.5)
	return true

func _apply_kb_ring() -> void:
	if _kb_ring == null or _stage == null: return
	var targets:= _kb_targets() if _kb_index >= 0 else []
	if _kb_index >= targets.size(): _kb_index = -1
	var show:= _kb_index >= 0 and _kb_index < targets.size()
	_kb_ring.visible = show
	if not show: return
	var r: Rect2 = (targets[_kb_index].rect as Rect2).grow(4.0)
	_kb_ring.position = r.position
	_kb_ring.size = r.size
	if _kb_ring.get_index() != _stage.get_child_count() - 1:
		_stage.move_child(_kb_ring, _stage.get_child_count() - 1)
	_kb_ring.queue_redraw()

func _draw_kb_ring() -> void:
	if _kb_ring == null: return
	var box:= S.box(Color(S.WARM, 0.08), 14, Color(S.WARM, 0.95), 2)
	_kb_ring.draw_style_box(box, Rect2(Vector2.ZERO, _kb_ring.size))

func row_y_of_kind(kind: String, index: int = 0) -> float:
	var n:= 0
	for r in _rows:
		if str(r.kind) == kind and int(r.lane.col) == 0:
			if n == index: return _row_top(r)
			n += 1
	return -1.0

func row_y_where(pred: Callable) -> float:
	for r in _rows:
		if int(r.lane.col) == 0 and bool(pred.call(r)): return _row_top(r)
	return -1.0

func beacon_y() -> float:
	return _beacon_y

func content_height() -> float:
	return _content_h

func max_scroll() -> float:
	return _max_scroll()

func girls() -> Array:
	return _girls

func plan() -> Dictionary:
	return _plan

func load_visible_thumbs_now() -> void:
	for i in 64: _load_visible_thumbs()

func set_menu_scroll(value: float) -> void:
	_menu_scroll = clampf(value, 0.0, _max_scroll())
