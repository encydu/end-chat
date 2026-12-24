class_name GhostlinkScreen
extends Control

const TextCatalog = preload("res://src/services/text_catalog.gd")
const StoryContextScript = preload("res://src/services/story_context.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const MediaViewerScript = preload("res://src/ui/overlays/media_viewer.gd")

const GhostlinkFeedScript = preload("res://src/apps/ghostlink_feed.gd")

const BG:= GhostlinkFeedScript.BG
const PANEL:= GhostlinkFeedScript.PANEL
const LINE:= GhostlinkFeedScript.LINE
const PHOSPHOR:= GhostlinkFeedScript.PHOSPHOR
const PHOSPHOR_DIM:= GhostlinkFeedScript.PHOSPHOR_DIM
const ALERT:= GhostlinkFeedScript.ALERT
const THEM:= GhostlinkFeedScript.THEM
const HER:= GhostlinkFeedScript.HER

const PHONE_UI_SCALE:= 1.95
const DESIGN_HEIGHT:= 900.0

const FLAG_TARGET:= "yuna_ghostlink_target"
const FLAG_USED:= "yuna_ghostlink_used"
const FLAG_READ:= "yuna_ghostlink_read"
const FLAG_PARTY_THREAD:= "yuna_ghostlink_party_thread"
const FLAG_PARTY_READ:= "yuna_ghostlink_party_read"
const FLAG_PARTY_REFUSED:= "yuna_party_mc_refused"
const GHOST_BLOCK:= "CH_GHOST_YUNA_MAX"

const SEGMENTS:= [
	{"block": GHOST_BLOCK, "available": FLAG_USED, "read": FLAG_READ, "live": false},
	{"block": "CH_GHOST_YUNA_MAX_PARTY_OUI", "by_flag": {FLAG_PARTY_REFUSED: "CH_GHOST_YUNA_MAX_PARTY_NON"},
		"available": FLAG_PARTY_THREAD, "read": FLAG_PARTY_READ, "live": true},
]

const ANTONIO_TARGET:= "lina_antonio_ghostlink_target"
const ANTONIO_USED:= "lina_antonio_ghostlink_used"
const ANTONIO_READ:= "lina_antonio_ghostlink_read"
const ANTONIO_LINA_CONFRONT:= "lina_antonio_ghostlink_lina_confront"
const LINA_USED:= "lina_antonio_ghostlink_lina_used"
const ANTONIO_LINA_CONFRONT_READ:= "lina_antonio_ghostlink_lina_confront_read"
const ANTONIO_LINA_PHOTOS:= "lina_antonio_ghostlink_lina_photos"
const ANTONIO_LINA_PHOTOS_READ:= "lina_antonio_ghostlink_lina_photos_read"
const ANTONIO_LINA_DECISION:= "lina_antonio_ghostlink_lina_decision"
const ANTONIO_LINA_DECISION_READ:= "lina_antonio_ghostlink_lina_decision_read"
const ANTONIO_ROUTE_NTR:= "lina_route_ntr"

const ANTONIO_LINA_J32:= "lina_antonio_ghostlink_lina_j32"
const ANTONIO_LINA_J32_READ:= "lina_antonio_ghostlink_lina_j32_read"

const VINCENT_TARGET:= "vincent_ghostlink_target"
const VINCENT_USED:= "vincent_ghostlink_used"
const VINCENT_READ:= "vincent_ghostlink_read"

const VINCENT_CINE:= "vincent_ghostlink_cine"
const VINCENT_CINE_READ:= "vincent_ghostlink_cine_read"
const VINCENT_NUIT:= "vincent_ghostlink_nuit"
const VINCENT_NUIT_READ:= "vincent_ghostlink_nuit_read"

const TARGETS:= [
	{"id": "yuna", "profile": "yuna_phone", "other": "Max",
		"target": FLAG_TARGET, "used": FLAG_USED, "read": FLAG_READ, "segments": SEGMENTS},
	{"id": "antonio", "profile": "antonio_phone", "other": "Rafa",
		"target": ANTONIO_TARGET, "used": ANTONIO_USED, "read": ANTONIO_READ,
		"segments": [{"block": "CH_GHOST_ANTONIO_RAFA", "available": ANTONIO_USED, "read": ANTONIO_READ, "live": false},

			{"block": "CH_GHOST_ANTONIO_RAFA_CN_Q3_S07", "available": "ghost_antonio_rafa_cn_q3_s07_available", "read": "ghost_antonio_rafa_cn_q3_s07_read", "live": true},
			{"block": "CH_GHOST_ANTONIO_RAFA_CN_Q4_S08", "available": "ghost_antonio_rafa_cn_q4_s08_available", "read": "ghost_antonio_rafa_cn_q4_s08_read", "live": true},
			{"block": "CH_GHOST_ANTONIO_RAFA_CN_Q4_S11", "available": "ghost_antonio_rafa_cn_q4_s11_available", "read": "ghost_antonio_rafa_cn_q4_s11_read", "live": true},
		]},
	{"id": "lina", "profile": "lina_phone", "other": "Antonio",
		"target": ANTONIO_LINA_CONFRONT, "used": LINA_USED, "read": ANTONIO_LINA_CONFRONT_READ,
		"segments": [
			{"block": "CH_GHOST_ANTONIO_LINA_CONFRONT", "available": LINA_USED,
				"read": ANTONIO_LINA_CONFRONT_READ, "live": true},
			{"block": "CH_GHOST_ANTONIO_LINA_PHOTOS", "available": ANTONIO_LINA_PHOTOS,
				"read": ANTONIO_LINA_PHOTOS_READ, "live": true},
			{"block": "CH_GHOST_ANTONIO_LINA_NTS", "by_flag": {ANTONIO_ROUTE_NTR: "CH_GHOST_ANTONIO_LINA_NTR"},
				"available": ANTONIO_LINA_DECISION, "read": ANTONIO_LINA_DECISION_READ, "live": true},
			{"block": "CH_GHOST_ANTONIO_LINA_J32", "available": ANTONIO_LINA_J32,
				"read": ANTONIO_LINA_J32_READ, "live": true},

			{"block": "CH_GHOST_LINA_ANTONIO_CN_Q2_S06", "available": "ghost_lina_antonio_cn_q2_s06_available", "read": "ghost_lina_antonio_cn_q2_s06_read", "live": true},
			{"block": "CH_GHOST_LINA_ANTONIO_CN_Q3_S03", "available": "ghost_lina_antonio_cn_q3_s03_available", "read": "ghost_lina_antonio_cn_q3_s03_read", "live": true},
			{"block": "CH_GHOST_LINA_ANTONIO_CN_Q4_S03", "available": "ghost_lina_antonio_cn_q4_s03_available", "read": "ghost_lina_antonio_cn_q4_s03_read", "live": true},
			{"block": "CH_GHOST_LINA_ANTONIO_CN_Q4_S06", "available": "ghost_lina_antonio_cn_q4_s06_available", "read": "ghost_lina_antonio_cn_q4_s06_read", "live": true},
			{"block": "CH_GHOST_LINA_ANTONIO_CN_Q4_S10", "available": "ghost_lina_antonio_cn_q4_s10_available", "read": "ghost_lina_antonio_cn_q4_s10_read", "live": true},
			{"block": "CH_GHOST_LINA_ANTONIO_CN_Q5_S02", "available": "ghost_lina_antonio_cn_q5_s02_available", "read": "ghost_lina_antonio_cn_q5_s02_read", "live": true},
		]},
	{"id": "vincent", "profile": "vincent_phone", "other": "Lina", "feed": "tonight",
		"target": VINCENT_TARGET, "used": VINCENT_USED, "read": VINCENT_READ,
		"segments": [
			{"block": "CH_GHOST_VINCENT_LINA", "available": VINCENT_USED, "read": VINCENT_READ, "live": false},
			{"block": "CH_GHOST_VINCENT_LINA_CINE", "available": VINCENT_CINE, "read": VINCENT_CINE_READ, "live": true},
			{"block": "CH_GHOST_VINCENT_LINA_NUIT", "available": VINCENT_NUIT, "read": VINCENT_NUIT_READ, "live": true},
		]},

	{"id": "laura", "profile": "laura_phone", "other": "Lui", "feed": "tonight",
		"target": "laura_dom_ghostlink_target", "used": "laura_dom_ghostlink_used", "read": "ghost_laura_mec_q3_s04_read",
		"segments": [
			{"block": "CH_GHOST_LAURA_MEC_Q3_S04", "available": "ghost_laura_mec_q3_s04_available", "read": "ghost_laura_mec_q3_s04_read", "live": true},

			{"block": "CH_GHOST_LAURA_MEC_D_Q1_S06", "available": "ghost_laura_mec_d_q1_s06_available", "read": "ghost_laura_mec_d_q1_s06_read", "live": true},
			{"block": "CH_GHOST_LAURA_MEC_D_Q2_S04", "available": "ghost_laura_mec_d_q2_s04_available", "read": "ghost_laura_mec_d_q2_s04_read", "live": true},
			{"block": "CH_GHOST_LAURA_MEC_D_Q2_L1905", "available": "ghost_laura_mec_d_q2_l1905_available", "read": "ghost_laura_mec_d_q2_l1905_read", "live": true},
			{"block": "CH_GHOST_LAURA_MEC_D_Q2_L1921_LAURA_DOM_DEDANS", "available": "ghost_laura_mec_d_q2_l1921_laura_dom_dedans_available", "read": "ghost_laura_mec_d_q2_l1921_laura_dom_dedans_read", "live": true},
			{"block": "CH_GHOST_LAURA_MEC_D_Q2_L1921_LAURA_DOM_DEHORS", "available": "ghost_laura_mec_d_q2_l1921_laura_dom_dehors_available", "read": "ghost_laura_mec_d_q2_l1921_laura_dom_dehors_read", "live": true},
			{"block": "CH_GHOST_LAURA_MEC_D_Q3_S04", "available": "ghost_laura_mec_d_q3_s04_available", "read": "ghost_laura_mec_d_q3_s04_read", "live": true},
		]},

	{"id": "ruth", "profile": "ruth_phone", "other": "NieR", "feed": "tonight",
		"target": "lnr_ghostlink_target", "used": "lnr_ghostlink_used", "read": "lnr_ghostlink_read",
		"segments": [
			{"block": "CH_GHOST_RUTH_NIER", "available": "lnr_ghostlink_used", "read": "lnr_ghostlink_read", "live": false},
		]},
]

const TARGET_PROFILE:= "yuna_phone"
const TARGET_OTHER:= "Max"

const FILL_SECONDS:= 8.0
const CODE_SECONDS:= 4.0
const BAR_CELLS:= 34
const NOISE:= "01<>#$%&*+=?@/\\|_-~^ABCDEF0123456789"

const CODE_LINES:= [
	"ghostlink --attach %s --mode passive",
	"[ok] handshake 4a:91:c2:0e:77:3b",
	"scanning carriers ............ 6 found",
	"binding sim slot 1 ........... ok",
	"probe im-sync/2 .............. ok",
	"decrypt thread index ......... 1 of 1",
	"pulling messages ............. 114",
	"resolving contacts ........... 2",
	"peer #1 ...................... %s",
	"peer #2 ...................... %s",
	"rebuilding timeline .......... 4 days",
	"stripping read receipts ...... kept",
	"mirror ready. no trace left.",
]

var engine: StoryEngine
var phone_layout:= false

var _built:= false
var _phase:= ""
var _elapsed:= 0.0
var _code_shown:= 0
var _root: VBoxContainer
var _bar: Label
var _percent: Label
var _console: VBoxContainer
var _console_scroll: ScrollContainer
var _feed_scroll: ScrollContainer
var _feed: VBoxContainer
var _next: Button
var _scale_step:= 0

var _entries: Array = []
var _cursor:= 0
var _segment_start:= 0
var _current_read:= ""

var _shown_key:= ""

var _chosen:= ""

func _init() -> void:
	# Desktop native: root stretch off, 1 px physical = 1 px UI (pola PR #29).
	set_meta("desktop_native_layout", true)

# Floor huruf desktop native (root stretch mati => design px == physical px):
# judul 24 -> 26, heading 20, body 15/16 -> 16/17, tombol 15 -> 16.
# Phone tetap memakai px aslinya.
const NATIVE_FONT:= {15: 16, 16: 17, 24: 26}

func _fs(phone_px: int, native_px: int) -> int:
	return _i(native_px if not phone_layout else phone_px)

func _font_px(size: int) -> int:
	if phone_layout:
		return _i(size)
	return _i(int(NATIVE_FONT.get(size, size)))

func setup(value: StoryEngine) -> void:
	engine = value
	if engine != null and not engine.changed.is_connected(_on_engine_changed):
		engine.changed.connect(_on_engine_changed)
	_build()

func _on_engine_changed() -> void:
	if not _built or _phase == "hacking" or _phase == "code": return
	call_deferred("_sync")

func _sync() -> void:
	if not _built or _phase == "hacking" or _phase == "code": return
	if _wanted_key() != _shown_key: _rebuild()

func set_compact_layout(enabled: bool) -> void:
	if phone_layout == enabled: return
	phone_layout = enabled
	if not _built: return
	_rebuild()

func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or not _built: return
	if not is_visible_in_tree(): return
	if _phase == "hacking" or _phase == "code": return
	if _wanted_key() != _shown_key: _rebuild()

func _ui_scale() -> float:
	var by_height:= clampf(size.y / DESIGN_HEIGHT, 1.0, 2.1) if size.y > 0.0 else 1.0
	return maxf(by_height, PHONE_UI_SCALE) if phone_layout else by_height

func _on_resized() -> void:
	var step:= roundi(_ui_scale() * 10.0)
	if not _built or step == _scale_step: return
	if _phase == "hacking" or _phase == "code": return
	_scale_step = step
	call_deferred("_rebuild")

func _s(value: float) -> float:
	return value * _ui_scale()

func _i(value: int) -> int:
	return int(round(float(value) * _ui_scale()))

func get_max_logical_width() -> float:
	return 3600.0

func _mono() -> SystemFont:
	var font:= SystemFont.new()
	font.font_names = PackedStringArray(["Menlo", "Consolas", "DejaVu Sans Mono", "monospace"])
	return font

func _flag(name: String) -> bool:
	return engine != null and bool(engine.flags.get(name, false))

func _designated() -> Array:
	var out: Array = []
	for target in TARGETS:
		if _flag(str(target["target"])): out.append(target)
	return out

func _active() -> Dictionary:
	var designated:= _designated()
	if designated.is_empty(): return {}
	for target in designated:
		if str(target["id"]) == _chosen: return target
	for i in range(designated.size() - 1, -1, -1):
		if not _flag(str((designated[i] as Dictionary)["used"])): return designated[i]
	return designated[designated.size() - 1]

func _active_segments() -> Array:
	var target:= _active()
	return target.get("segments", []) if not target.is_empty() else []

func _other() -> String:
	var target:= _active()
	return str(target.get("other", "?")) if not target.is_empty() else "?"

func _from_target(entry: Dictionary) -> bool:
	return str(entry.get("sender", "")) == str(_active().get("profile", ""))

func _sender_name(entry: Dictionary) -> String:
	if _from_target(entry): return _target_name()
	if engine != null and engine.repository != null:
		var profile:= engine.repository.get_profile(str(entry.get("sender", "")))
		if not profile.is_empty(): return TextCatalog.content_field(profile, "name", _other())
	return _other()

func _wanted_phase() -> String:
	var target:= _active()
	if target.is_empty(): return ""
	if _flag(str(target["used"])): return "feed"
	return "target"

func _wanted_key() -> String:
	var key:= _wanted_phase() + "|" + str(_active().get("id", ""))
	for target in TARGETS:
		key += "|" + str(int(_flag(str(target["target"]))))
		for segment in target["segments"]:
			key += ":%d%d" % [int(_flag(str(segment["available"]))), int(_flag(str(segment["read"])))]
	return key

func _target_name() -> String:
	if engine == null: return "?"
	var target:= _active()
	if target.is_empty(): return "?"

	return TextCatalog.content_field(engine.repository.get_profile(str(target["profile"])), "name", "?")

func _target_label(target: Dictionary) -> String:
	if engine == null: return "?"
	return TextCatalog.content_field(engine.repository.get_profile(str(target["profile"])), "name", "?")

func _rebuild() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_built = false
	_bar = null
	_percent = null
	_console = null
	_console_scroll = null
	_feed_scroll = null
	_build()

func _build() -> void:
	if _built: return
	_built = true
	_phase = _wanted_phase()
	_elapsed = 0.0
	_code_shown = 0
	_scale_step = roundi(_ui_scale() * 10.0)
	set_process(false)
	if not resized.is_connected(_on_resized):
		resized.connect(_on_resized)

	var backdrop:= ColorRect.new()
	backdrop.color = BG
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	var margin:= UiKit.pad(self, _i(20), _i(18), _i(20), _i(18))
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root = UiKit.column(margin, _i(12), true)

	_build_header()
	match _phase:
		"feed": _build_feed()
		"target": _build_target()
		_: _build_idle()
	_shown_key = _wanted_key()

func _build_header() -> void:
	var row:= UiKit.row(_root, _i(10))
	var title:= Label.new()
	title.text = "GHOSTLINK"
	title.add_theme_font_override("font", _mono())
	title.add_theme_font_size_override("font_size", _i(28))
	title.add_theme_color_override("font_color", PHOSPHOR)
	row.add_child(title)
	var tag:= Label.new()
	tag.name = "BuildTag"
	tag.text = "PRIVATE BUILD · v0.1"
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tag.add_theme_font_override("font", _mono())
	tag.add_theme_font_size_override("font_size", _i(14))
	tag.add_theme_color_override("font_color", PHOSPHOR_DIM)
	row.add_child(tag)
	var rule:= ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(0.0, maxf(_s(1.0), 1.0))
	_root.add_child(rule)
	_build_selector()

func _build_selector() -> void:
	var designated:= _designated()
	if designated.size() < 2: return
	var row:= UiKit.row(_root, _i(8))
	row.name = "Targets"
	var active:= str(_active().get("id", ""))
	for target in designated:
		var id:= str(target["id"])
		var button:= Button.new()
		button.name = "Target_" + id
		button.text = "> " + _target_label(target).to_upper()
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_override("font", _mono())
		button.add_theme_font_size_override("font_size", _fs(15, 16))
		var face:= StyleBoxFlat.new()
		face.bg_color = Color(PHOSPHOR, 0.22 if id == active else 0.06)
		face.set_corner_radius_all(int(_s(6.0)))
		face.set_border_width_all(maxi(int(_s(1.0)), 1))
		face.border_color = PHOSPHOR if id == active else PHOSPHOR_DIM
		face.content_margin_left = _s(10.0)
		face.content_margin_right = _s(10.0)
		button.add_theme_stylebox_override("normal", face)
		button.add_theme_stylebox_override("hover", face)
		button.add_theme_stylebox_override("pressed", face)
		button.add_theme_color_override("font_color", PHOSPHOR if id == active else PHOSPHOR_DIM)
		button.add_theme_color_override("font_hover_color", Color.WHITE)
		button.pressed.connect(_choose.bind(id))
		row.add_child(button)

func _choose(id: String) -> void:
	if id == _chosen: return
	_chosen = id
	_rebuild()

func _card() -> VBoxContainer:
	var card:= PanelContainer.new()
	card.name = "Card"
	var style:= StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(int(_s(12.0)))
	style.set_border_width_all(maxi(int(_s(1.0)), 1))
	style.border_color = LINE
	style.set_content_margin_all(_s(18.0))
	card.add_theme_stylebox_override("panel", style)
	_root.add_child(card)
	return UiKit.column(card, _i(10), true)

func _line(parent: Node, text: String, size: int, color: Color, wrap: bool = false) -> Label:
	var label:= Label.new()
	label.text = text
	label.add_theme_font_override("font", _mono())
	label.add_theme_font_size_override("font_size", _font_px(size))
	label.add_theme_color_override("font_color", color)
	# Bungkus hanya di desktop native: di host sempit (504 px) judul feed
	# panjang bisa melewati kartu. Phone tetap seperti semula.
	if wrap and not phone_layout:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _build_idle() -> void:
	var column:= _card()
	_line(column, "> NO TARGET SELECTED", 22, PHOSPHOR)
	var hint:= Label.new()
	hint.text = _t("ghostlink.waiting", "Targets will show up here once Ruth grants access.")
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(_s(420.0), 0.0)
	hint.add_theme_font_override("font", _mono())
	hint.add_theme_font_size_override("font_size", _fs(15, 17))
	hint.add_theme_color_override("font_color", PHOSPHOR_DIM)
	column.add_child(hint)

func _build_target() -> void:
	var column:= _card()
	_line(column, _t("ghostlink.target", "TARGET") + " : " + _target_name().to_upper(), 26, PHOSPHOR)
	_line(column, "> " + _t("ghostlink.thread_found", "thread found") + " : %s ↔ %s" % [_target_name().to_upper(), _other().to_upper()], 17, PHOSPHOR_DIM, true)
	var live_target:= str(_active().get("id", "")) == "lina"
	var recency:= _t("ghostlink.just_now", "just now") if live_target else _t("ghostlink.three_hours", "3 hours ago")
	_line(column, "> " + _t("ghostlink.last_message", "last message") + " : " + recency, 17, PHOSPHOR_DIM, true)
	var gap:= Control.new()
	gap.custom_minimum_size = Vector2(0.0, _s(6.0))
	column.add_child(gap)
	var hack:= Button.new()
	hack.name = "Hack"
	hack.text = _t("ghostlink.hack", "HACK")
	hack.custom_minimum_size = Vector2(_s(230.0), _s(52.0))
	hack.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hack.focus_mode = Control.FOCUS_NONE
	hack.add_theme_font_override("font", _mono())
	hack.add_theme_font_size_override("font_size", _i(20))
	var face:= StyleBoxFlat.new()
	face.bg_color = Color(PHOSPHOR, 0.14)
	face.set_corner_radius_all(int(_s(8.0)))
	face.set_border_width_all(maxi(int(_s(1.0)), 1))
	face.border_color = PHOSPHOR
	hack.add_theme_stylebox_override("normal", face)
	var hover:= face.duplicate()
	hover.bg_color = Color(PHOSPHOR, 0.28)
	hack.add_theme_stylebox_override("hover", hover)
	hack.add_theme_stylebox_override("pressed", hover)
	hack.add_theme_color_override("font_color", PHOSPHOR)
	hack.add_theme_color_override("font_hover_color", Color.WHITE)
	hack.pressed.connect(_start_hack)
	column.add_child(hack)

func _start_hack() -> void:
	_phase = "hacking"
	_elapsed = 0.0
	_code_shown = 0
	for child in _root.get_children():
		if (child as Node).name == "Card":
			_root.remove_child(child)
			child.queue_free()
	var column:= _card()
	_line(column, "> ghostlink --attach %s" % _target_name().to_lower(), 16, PHOSPHOR_DIM)
	_percent = _line(column, _t("ghostlink.breaking", "BREAKING IN") + "  0%", 24, PHOSPHOR)
	_percent.name = "Percent"
	_bar = _line(column, "[%s]" % " ".repeat(BAR_CELLS), 20, PHOSPHOR)
	_bar.name = "Bar"
	_console_scroll = UiKit.scroll(column)
	_console_scroll.name = "ConsoleScroll"
	_console_scroll.custom_minimum_size = Vector2(0.0, _s(190.0))
	_console_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_console = VBoxContainer.new()
	_console.name = "Console"
	_console.add_theme_constant_override("separation", _i(2))
	_console_scroll.add_child(_console)
	set_process(true)

func _process(delta: float) -> void:
	if _phase == "hacking":
		_elapsed += delta
		var ratio:= clampf(_elapsed / FILL_SECONDS, 0.0, 1.0)
		_paint_bar(ratio)
		if ratio >= 1.0:
			_phase = "code"
			_elapsed = 0.0
			_percent.text = _t("ghostlink.granted", "ACCESS GRANTED") + "  100%"
			_percent.add_theme_color_override("font_color", PHOSPHOR)
		return
	if _phase == "code":
		_elapsed += delta
		var wanted:= int(floor(_elapsed / (CODE_SECONDS / float(CODE_LINES.size()))))
		while _code_shown < mini(wanted, CODE_LINES.size()):
			_print_code(_code_shown)
			_code_shown += 1
		if _elapsed >= CODE_SECONDS:
			set_process(false)
			_open_feed()
		return

func _paint_bar(ratio: float) -> void:
	if _bar == null or not is_instance_valid(_bar): return
	var full:= int(floor(ratio * float(BAR_CELLS)))
	var text:= "█".repeat(full)
	if full < BAR_CELLS:
		text += NOISE[randi() % NOISE.length()]
		text += "·".repeat(maxi(BAR_CELLS - full - 1, 0))
	_bar.text = "[%s]" % text
	if _percent != null and is_instance_valid(_percent):
		_percent.text = "%s  %d%%" % [_t("ghostlink.breaking", "BREAKING IN"), int(round(ratio * 100.0))]

func _print_code(index: int) -> void:
	if _console == null or not is_instance_valid(_console): return
	var raw:= str(CODE_LINES[index])
	var filled:= raw
	var holes:= raw.count("%s")
	if holes == 1:
		filled = raw % _target_name().to_lower()
	elif holes == 2:
		filled = raw % [_target_name(), _other()]
	_line(_console, filled, 15, PHOSPHOR_DIM if index % 3 != 0 else PHOSPHOR)
	call_deferred("_scroll_console")

func _scroll_console(retry:= true) -> void:
	if _console_scroll == null or not is_instance_valid(_console_scroll): return
	_console_scroll.scroll_vertical = int(_console_scroll.get_v_scroll_bar().max_value)
	await _again(retry, "_scroll_console")

func _open_feed() -> void:
	var target:= _active()
	if engine != null and not target.is_empty() and not _flag(str(target["used"])):
		engine.raise_flag(str(target["used"]))
	_rebuild()

func _build_feed() -> void:
	var header:= _card()
	_line(header, _t("ghostlink.target", "TARGET") + " : " + _target_name().to_upper(), 24, PHOSPHOR)
	_line(header, "> " + _t("ghostlink.thread_found", "thread found") + " : %s ↔ %s" % [_target_name().to_upper(), _other().to_upper()], 16, PHOSPHOR_DIM, true)
	var feed_title:= _t("ghostlink.hacked_thread", "HACKED THREAD — history · excerpts · 4 days")
	if str(_active().get("id", "")) == "lina": feed_title = _t("ghostlink.live_thread", "NEW MESSAGES — tonight · live")
	elif str(_active().get("feed", "")) == "tonight": feed_title = _t("ghostlink.hacked_tonight", "HACKED THREAD — tonight · excerpts")
	_line(header, "> " + feed_title, 16, ALERT, true)

	_entries = []
	_segment_start = -1
	_current_read = ""
	var live_unread:= false
	for segment in _active_segments():
		if not _flag(str(segment["available"])): continue
		var read:= _flag(str(segment["read"]))
		if not read and _segment_start < 0:
			_segment_start = _entries.size()
			_current_read = str(segment["read"])
			live_unread = bool(segment.get("live", false))
		if bool(segment.get("live", false)):
			_entries.append({"kind": "ghost_live"})
		_entries.append_array(_segment_steps(segment))
	if _segment_start < 0: _segment_start = _entries.size()
	if live_unread:
		_line(header, "> " + _t("ghostlink.last_message", "last message") + " : " + _t("ghostlink.just_now", "just now"), 16, ALERT, true)

	_feed_scroll = UiKit.scroll(_root)
	_feed_scroll.name = "FeedScroll"
	_feed_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_feed_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_feed = VBoxContainer.new()
	_feed.name = "Feed"
	_feed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feed.add_theme_constant_override("separation", _i(6))
	_feed_scroll.add_child(_feed)

	_cursor = 0

	while _cursor < _segment_start:
		_render(_entries[_cursor])
		_cursor += 1

	if _cursor < _entries.size():
		_reveal_next()

	_next = Button.new()
	_next.name = "Next"
	_next.custom_minimum_size = Vector2(0.0, _s(48.0))
	_next.focus_mode = Control.FOCUS_NONE
	_next.add_theme_font_override("font", _mono())
	_next.add_theme_font_size_override("font_size", _i(17))
	var next_face:= StyleBoxFlat.new()
	next_face.bg_color = Color(PHOSPHOR, 0.18)
	next_face.set_corner_radius_all(int(_s(8.0)))
	next_face.set_border_width_all(maxi(int(_s(1.0)), 1))
	next_face.border_color = PHOSPHOR
	_next.add_theme_stylebox_override("normal", next_face)
	var next_hover:= next_face.duplicate()
	next_hover.bg_color = Color(PHOSPHOR, 0.3)
	_next.add_theme_stylebox_override("hover", next_hover)
	_next.add_theme_stylebox_override("pressed", next_hover)
	_next.add_theme_color_override("font_color", PHOSPHOR)
	_next.add_theme_color_override("font_hover_color", Color.WHITE)
	_next.pressed.connect(_on_next)
	_root.add_child(_next)
	_refresh_next()

func _on_next() -> void:
	if _cursor < _entries.size():
		_reveal_next()
		_refresh_next()
		call_deferred("_scroll_feed")
		return
	_close_feed()

func _reveal_next() -> void:
	while _cursor < _entries.size():
		var entry: Dictionary = _entries[_cursor]
		_cursor += 1
		_render(entry)
		if _is_beat(entry):
			break
	if not _messages_left():
		while _cursor < _entries.size():
			_render(_entries[_cursor])
			_cursor += 1

func _is_beat(entry: Dictionary) -> bool:
	var kind:= str(entry.get("kind", ""))
	return kind == "message" or kind == "image"

func _messages_left() -> bool:
	for index in range(_cursor, _entries.size()):
		if _is_beat(_entries[index]):
			return true
	return false

func _render(entry: Dictionary) -> void:
	_painter().render(_feed, entry)

func _painter() -> GhostlinkFeed:
	var painter: GhostlinkFeed = GhostlinkFeedScript.new()
	painter.ui_scale = _ui_scale()
	painter.native_design = not phone_layout
	painter.target_profile = str(_active().get("profile", ""))
	painter.name_of = _sender_name
	painter.localize = _localized
	painter.repository = engine.repository if engine != null else null
	painter.open_media = _open_media
	painter.unlock_media = func(media_id: String) -> void:
		if engine != null: engine.unlock_media(media_id)
	return painter

func _scroll_feed(retry:= true) -> void:
	if _feed_scroll == null or not is_instance_valid(_feed_scroll): return
	_feed_scroll.scroll_vertical = int(_feed_scroll.get_v_scroll_bar().max_value)
	await _again(retry, "_scroll_feed")

func _again(retry: bool, method: String) -> void:
	if not retry or not is_inside_tree(): return
	await get_tree().process_frame
	if is_inside_tree(): call(method, false)

func _refresh_next() -> void:
	if _next == null or not is_instance_valid(_next): return
	if _current_read.is_empty() or _flag(_current_read):
		_next.text = _t("ghostlink.archived", "Archived")
		_next.disabled = true
		return
	if _cursor < _entries.size():
		_next.text = "%s   %d / %d" % [_t("ghostlink.next", "> Next message"), _shown_messages(), _total_messages()]
	else:
		_next.text = _t("ghostlink.close_feed", "Close the thread")

func _total_messages() -> int:
	var total:= 0
	for index in range(_segment_start, _entries.size()):
		if _is_beat(_entries[index]):
			total += 1
	return total

func _shown_messages() -> int:
	var shown:= 0
	for index in range(_segment_start, mini(_cursor, _entries.size())):
		if _is_beat(_entries[index]):
			shown += 1
	return shown

func _close_feed() -> void:
	if engine != null and not _current_read.is_empty() and not _flag(_current_read):
		engine.raise_flag(_current_read)
	_shown_key = _wanted_key()
	_refresh_next()

func _segment_steps(segment: Dictionary) -> Array:
	if engine == null or engine.repository == null: return []
	var block:= str(segment["block"])
	var by_flag: Dictionary = segment.get("by_flag", {})
	for flag in by_flag:
		if _flag(str(flag)):
			block = str(by_flag[flag])
			break
	return engine.repository.get_block(block)

var external_media_opener: Callable = Callable()

func _open_media(media_id: String) -> void:
	if engine == null or not is_inside_tree(): return
	if not phone_layout and external_media_opener.is_valid() and bool(external_media_opener.call(media_id)): return
	var viewer: MediaViewer = MediaViewerScript.new()
	get_tree().root.add_child(viewer)
	viewer.open(engine, media_id, engine.unlocked_media.duplicate())

func _localized(entry: Dictionary, field: String) -> String:
	var text:= TextCatalog.content_field(entry, field, "")
	if engine != null: text = text.replace("{player}", engine.player_first_name)
	return text

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
