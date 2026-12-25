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
const MenuParts = preload("res://src/apps/path/path_screen_parts/menu_parts.gd")
const DetailParts = preload("res://src/apps/path/path_screen_parts/detail_parts.gd")
const RowParts = preload("res://src/apps/path/path_screen_parts/row_parts.gd")
const GeoParts = preload("res://src/apps/path/path_screen_parts/geometry_parts.gd")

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

func _build_menu() -> void: MenuParts._build_menu(self)

func _menu_slot_rect(i: int) -> Rect2: return MenuParts._menu_slot_rect(self, i)

func _update_card(i: int) -> void: MenuParts._update_card(self, i)

func _photo_pill(seen: int, total: int, big: bool = false) -> PanelContainer: return MenuParts._photo_pill(self, seen, total, big)

func _chip(text: String, color: Color, size_: int = 13, filled: bool = false) -> PanelContainer: return MenuParts._chip(self, text, color, size_, filled)

func _tier_pill(tier: int, size_: int = 12) -> PanelContainer: return MenuParts._tier_pill(self, tier, size_)

func _menu_card(i: int) -> Dictionary: return MenuParts._menu_card(self, i)

func _pin_above(col: Control) -> void: MenuParts._pin_above(self, col)

func _pin_routes(routes: Control, floor_y: float) -> void: MenuParts._pin_routes(self, routes, floor_y)

func _ending_text(g: Dictionary) -> String: return MenuParts._ending_text(self, g)

func _draw_card_light(light: Control, accent: Color, i: int) -> void: MenuParts._draw_card_light(self, light, accent, i)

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

func _here_card() -> Dictionary: return DetailParts._here_card(self)

func _hero_stats(col: VBoxContainer, horizontal: bool) -> void: DetailParts._hero_stats(self, col, horizontal)

func _stat_block(text: String) -> Control: return DetailParts._stat_block(self, text)

func _build_path_phone() -> void: DetailParts._build_path_phone(self)

func _portrait_rect(height: float) -> TextureRect: return DetailParts._portrait_rect(self, height)

func _back_button() -> Control: return DetailParts._back_button(self)

func _route_status_text(c: Dictionary) -> String: return DetailParts._route_status_text(self, c)

func _route_card(c: Dictionary, width: float) -> Control: return DetailParts._route_card(self, c, width)

func _route_line(c: Dictionary) -> Control: return DetailParts._route_line(self, c)

func _left_width() -> float: return DetailParts._left_width(self)

func _build_path_desktop() -> void: DetailParts._build_path_desktop(self)

func _new_lane(plan_lane: Dictionary, pos: Vector2, width: float) -> Dictionary: return RowParts._new_lane(self, plan_lane, pos, width)

func _gutter() -> float: return RowParts._gutter(self)

func _node_x() -> float: return RowParts._node_x(self)

func _fill_lane(lane: Dictionary) -> void: RowParts._fill_lane(self, lane)

func _add_row(lane: Dictionary, content: Control, kind: String, plan_row: Dictionary, anchor: float, extra: Dictionary = {}) -> Dictionary: return RowParts._add_row(self, lane, content, kind, plan_row, anchor, extra)

func _route_row(lane: Dictionary, pr: Dictionary) -> void: RowParts._route_row(self, lane, pr)

func _step_kind(pr: Dictionary) -> String: return RowParts._step_kind(self, pr)

func _step_row(lane: Dictionary, pr: Dictionary) -> void: RowParts._step_row(self, lane, pr)

func _title_line(title: Label, s: Dictionary) -> Control: return RowParts._title_line(self, title, s)

static func zoomable_step(s: Dictionary) -> bool: return RowParts.zoomable_step(s)

func _wait_lines(s: Dictionary) -> Array: return RowParts._wait_lines(self, s)

func _only_on_step_fork(s: Dictionary) -> bool: return RowParts._only_on_step_fork(self, s)

func _closed_by_line(s: Dictionary) -> String: return RowParts._closed_by_line(self, s)

func _thumbs_that_fit(w: float, gap: float, reserved: float) -> int: return RowParts._thumbs_that_fit(self, w, gap, reserved)

func _thumb_row(s: Dictionary, sz: Vector2, max_n: int, radius: float) -> HBoxContainer: return RowParts._thumb_row(self, s, sz, max_n, radius)

func _thumb(path: String, sz: Vector2, radius: float) -> Control: return RowParts._thumb(self, path, sz, radius)

func _glass_tile(sz: Vector2, radius: float, locked: bool) -> Control: return RowParts._glass_tile(self, sz, radius, locked)

func _end_row(lane: Dictionary, pr: Dictionary) -> void: RowParts._end_row(self, lane, pr)

func _fork_row(lane: Dictionary, pr: Dictionary) -> void: RowParts._fork_row(self, lane, pr)

const BAND_TOP:= 16.0
const BRANCH_PILL_HEIGHT:= 44.0

func _band_gap() -> float: return RowParts._band_gap(self)

func _band_row(lane: Dictionary, pr: Dictionary) -> void: RowParts._band_row(self, lane, pr)

func _route_key(o: Dictionary) -> String: return RowParts._route_key(self, o)

func _place_band_pills(pills: Array, focus_pill: Control) -> void: RowParts._place_band_pills(self, pills, focus_pill)

func _branch_info(o: Dictionary, pr: Dictionary) -> Dictionary: return RowParts._branch_info(self, o, pr)

func _branch_pill(o: Dictionary, pr: Dictionary, focused: bool) -> Control: return RowParts._branch_pill(self, o, pr, focused)

func _option_row(o: Dictionary, pr: Dictionary) -> Control: return RowParts._option_row(self, o, pr)

func _row_top(r: Dictionary) -> float: return GeoParts._row_top(self, r)

func _row_info(ctrl: Control) -> Dictionary: return GeoParts._row_info(self, ctrl)

func _pos_in_content(ctrl: Control) -> Vector2: return GeoParts._pos_in_content(self, ctrl)

func _option_anchor(r: Dictionary, index: int) -> Vector2: return GeoParts._option_anchor(self, r, index)

func _row_point(lane: Dictionary, r: Dictionary) -> Vector2: return GeoParts._row_point(self, lane, r)

func _band_of(fork_row: Dictionary) -> Dictionary: return GeoParts._band_of(self, fork_row)

func _index_in(rows: Array, row: Dictionary) -> int: return GeoParts._index_in(self, rows, row)

func _geometry() -> void: GeoParts._geometry(self)

func _lane_for(fork_row: Dictionary, option_index: int) -> Dictionary: return GeoParts._lane_for(self, fork_row, option_index)

func _band_branches(lane: Dictionary, rows: Array, at: Array, i: int) -> void: GeoParts._band_branches(self, lane, rows, at, i)

func _fork_extras(rows: Array, at: Array, i: int) -> void: GeoParts._fork_extras(self, rows, at, i)

func _branch_curve(from: Vector2, under: float, to: Vector2) -> PackedVector2Array: return GeoParts._branch_curve(self, from, under, to)

func _segment(a: Vector2, b: Vector2, i: int, curved: bool) -> PackedVector2Array: return GeoParts._segment(self, a, b, i, curved)

func _bezier_h(a: Vector2, b: Vector2) -> PackedVector2Array: return GeoParts._bezier_h(self, a, b)

func _wiggle(a: Vector2, b: Vector2, i: int) -> PackedVector2Array: return GeoParts._wiggle(self, a, b, i)

func _bezier(a: Vector2, b: Vector2, down_first: bool) -> PackedVector2Array: return GeoParts._bezier(self, a, b, down_first)

func _closest_arc(pts: PackedVector2Array, cum: PackedFloat32Array, p: Vector2) -> float: return GeoParts._closest_arc(self, pts, cum, p)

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
