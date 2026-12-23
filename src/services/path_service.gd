class_name PathService
extends RefCounted

const PathModelScript = preload("res://src/domain/path_model.gd")
const ContentAudienceScript = preload("res://src/services/content_audience.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")
const StoryLanguageScript = preload("res://src/services/story_language.gd")

static var last_analyse_ms:= 0.0
static var last_update_ms:= 0.0
static var last_rebuilt: Array[String] = []
static var last_zoom_ms:= 0.0
static var last_zoom_rebuilt:= false

static var _plan: Dictionary = {}
static var _plan_key:= ""
static var _views: Dictionary = {}
static var _zooms: Dictionary = {}
static var _model: Dictionary = {}
static var _revisions:= 0
static var _engine_ref: WeakRef = null
static var _listener: Listener = null
static var _dirty:= true
static var _bus_seen:= -1
static var _unlocked_seen:= ""
static var _language_seen:= ""

class Listener extends RefCounted:
	var heard:= true
	func on_changed() -> void:
		heard = true

static func model(engine: StoryEngine) -> Dictionary:
	if engine == null or engine.repository == null:
		return {"schema": PathModelScript.SCHEMA, "girls": [], "revision": _revisions}
	_attach(engine)
	var key:= _plan_key_of(engine.repository)
	if key != _plan_key:
		var started:= Time.get_ticks_usec()
		_plan = PathModelScript.analyse(engine.repository)
		_plan_key = key
		_views.clear()
		_zooms.clear()
		_dirty = true
		last_analyse_ms = float(Time.get_ticks_usec() - started) / 1000.0
	var language:= _language_key()
	if language != _language_seen:
		_views.clear()
		_zooms.clear()
		_language_seen = language
		_dirty = true
	if _listener != null and _listener.heard: _dirty = true
	if RevisionBus.revision(RevisionBus.STORY_PATH) != _bus_seen: _dirty = true
	if _unlocked_signature(engine) != _unlocked_seen: _dirty = true
	if not _dirty and not _model.is_empty():
		return _model
	_refresh(engine)
	return _model

static func girl(engine: StoryEngine, girl_id: String) -> Dictionary:
	for view in model(engine).get("girls", []):
		if str((view as Dictionary).get("id", "")) == girl_id: return view
	return {}

static func zoom(engine: StoryEngine, step_id: String) -> Dictionary:
	if engine == null or engine.repository == null: return {}
	model(engine)
	var step: Dictionary = _plan.get("step_index", {}).get(step_id, {})
	if step.is_empty(): return {}
	var started:= Time.get_ticks_usec()
	var unlocked:= {}
	for media_id in engine.unlocked_media: unlocked[media_id] = true
	var signature:= PathModelScript.zoom_signature(step, engine, unlocked)
	var cached: Dictionary = _zooms.get(step_id, {})
	last_zoom_rebuilt = cached.is_empty() or str(cached.signature) != signature
	if last_zoom_rebuilt:
		cached = {"signature": signature, "view": PathModelScript.step_zoom(_plan, step, engine, unlocked)}
		_zooms[step_id] = cached
	last_zoom_ms = float(Time.get_ticks_usec() - started) / 1000.0
	return cached.view

static func mark_dirty() -> void:
	_dirty = true

static func reset() -> void:
	_detach()
	_plan = {}
	_plan_key = ""
	_views.clear()
	_zooms.clear()
	_model = {}
	_dirty = true
	_bus_seen = -1
	_unlocked_seen = ""
	_language_seen = ""
	last_rebuilt.clear()

static func _refresh(engine: StoryEngine) -> void:
	var started:= Time.get_ticks_usec()
	var unlocked:= {}
	for media_id in engine.unlocked_media: unlocked[media_id] = true
	var girls: Array = []
	var rebuilt: Array[String] = []
	var dead_flags: Variant = null
	for plan_girl in _plan.get("girls", []):
		var girl_id:= str(plan_girl.id)
		var signature:= PathModelScript.girl_signature(_plan, plan_girl, engine, unlocked)
		var cached: Dictionary = _views.get(girl_id, {})
		if cached.is_empty() or str(cached.signature) != signature:
			_revisions += 1
			if dead_flags == null: dead_flags = PathModelScript.lost_flags(_plan, engine)
			var view:= PathModelScript.girl_view(_plan, plan_girl, engine, unlocked, dead_flags)
			view["revision"] = _revisions
			cached = {"signature": signature, "view": view}
			_views[girl_id] = cached
			rebuilt.append(girl_id)
		girls.append(cached.view)
	last_rebuilt = rebuilt
	last_update_ms = float(Time.get_ticks_usec() - started) / 1000.0
	if not rebuilt.is_empty() or _model.is_empty():
		_model = {
			"schema": PathModelScript.SCHEMA,
			"girls": girls,
			"revision": _revisions,
			"analyse_ms": last_analyse_ms,
			"zoom_plan_ms": float(_plan.get("zoom_ms", 0.0)),
			"update_ms": last_update_ms,
		}
		RevisionBus.bump(RevisionBus.STORY_PATH)
	_bus_seen = RevisionBus.revision(RevisionBus.STORY_PATH)
	_unlocked_seen = _unlocked_signature(engine)
	if _listener != null: _listener.heard = false
	_dirty = false

static func _attach(engine: StoryEngine) -> void:
	var current: StoryEngine = _engine_ref.get_ref() if _engine_ref != null else null
	if current == engine: return
	_detach()
	_engine_ref = weakref(engine)
	_listener = Listener.new()
	engine.changed.connect(_listener.on_changed)
	_dirty = true

static func _detach() -> void:
	var current: StoryEngine = _engine_ref.get_ref() if _engine_ref != null else null
	if current != null and _listener != null and current.changed.is_connected(_listener.on_changed):
		current.changed.disconnect(_listener.on_changed)
	_engine_ref = null
	_listener = null

static func _plan_key_of(repository: StoryRepository) -> String:
	var steps:= 0
	for quest in repository.quests: steps += ((quest as Dictionary).get("steps", []) as Array).size()
	var catalogue: Dictionary = ContentAudienceScript.table().get("catalogue", {})
	var listed:= 0
	for quest_id in catalogue: listed += (catalogue[quest_id] as Array).size()
	return "%d|%d|%d|%d|%d" % [repository.get_instance_id(), (repository.flow.get("blocks", {}) as Dictionary).size(),
		steps, repository.media.size(), listed]

static func _language_key() -> String:
	return "%s|%s" % [UiPreferencesScript.get_language_id(), StoryLanguageScript.active()]

static func _unlocked_signature(engine: StoryEngine) -> String:
	var ids:= PackedStringArray(engine.unlocked_media)
	ids.sort()
	return "|".join(ids)
