class_name KeyholeScreen
extends Control

const TextCatalog = preload("res://src/services/text_catalog.gd")
const KeyholeFeedScript = preload("res://src/apps/keyhole_feed.gd")
const KeyholePuzzleScript = preload("res://src/apps/keyhole_puzzle.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const KeyholeWidgets = preload("res://src/apps/keyhole_screen_parts/keyhole_screen_widgets.gd")
const KeyholePackets = preload("res://src/apps/keyhole_screen_parts/keyhole_screen_packets.gd")

# Palet mengikuti chat utama: ungu gelap + aksen violet.
const BG:= Color("090610")
const PANEL:= Color("1a1230")
const ELEVATED:= Color("2a1e4d")
const CARD:= Color("3a2a63")
const BORDER:= Color("513d8a")
const BORDER_SOFT:= Color("3d2c6b")
const AMBER:= Color("c4a8ff")
const AMBER_SOFT:= Color("3d2a6e")
const AMBER_DIM:= Color("8b5cff")
const TEXT:= Color("f5f1ff")
const MUTED:= Color("b3a8d4")
const DANGER:= Color("ff6b73")
const OK_COLOR:= Color("3ddc84")
const WARN:= Color("ffb86c")

const PHONE_UI_SCALE:= 1.95
const DESIGN_HEIGHT:= 900.0

var engine: StoryEngine
var phone_layout:= false

var _built:= false
var _phase:= "idle"
var _packets: Array = []
var _selected:= ""
var _margin: MarginContainer
var _root: BoxContainer
var _suspicion_label: Label
var _suspicion_bar: ProgressBar
var _status_pill: PanelContainer
var _status_label: Label
var _battery_label: Label
var _content_box: VBoxContainer
var _puzzle: KeyholePuzzle
var _scale_step:= 0
var _width_step:= -1
var _battery:= 68
var _icon_tex: Texture2D

func _init() -> void:
	# Desktop native: root stretch off, 1 px physical = 1 px UI (pola PR #29).
	set_meta("desktop_native_layout", true)

# Ukuran desain desktop native (root stretch mati => design px == physical px).
# Tiap pasangan: px desain phone -> floor desktop native (judul 26, heading 20,
# body/tombol 16, caption 14, badge 13). Phone tetap memakai px aslinya.
func _fs(phone_px: int, native_px: int) -> int:
	return _i(float(native_px if not phone_layout else phone_px))

# Isi feed memakai callable sendiri supaya teks bubble ikut floor native
# (caption 12/13 -> 14, body 15 -> 16).
func _fi(value: float) -> int:
	var px:= value
	if not phone_layout:
		match int(round(value)):
			12: px = 14.0
			13: px = 14.0
			15: px = 16.0
	return _i(px)

func setup(value: StoryEngine) -> void:
	engine = value
	if engine != null and not engine.changed.is_connected(_on_engine_changed):
		engine.changed.connect(_on_engine_changed)
	_load_packets()
	if ResourceLoader.exists("res://assets/ui/icons/keyhole.png"):
		_icon_tex = TextureProvider.load_texture("res://assets/ui/icons/keyhole.png")
	_build()
	_rebuild()

func _load_packets() -> Array:
	_packets = []
	var story_id:= "lucia_pilihan_sendiri"
	if engine != null and engine.repository != null:
		story_id = str(engine.repository.story.get("id", story_id))
	var path:= "res://content/stories/%s/keyhole.json" % story_id
	if not FileAccess.file_exists(path):
		return _packets
	var file:= FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _packets
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary and (parsed as Dictionary).get("packets") is Array:
		for raw in (parsed as Dictionary)["packets"]:
			if raw is Dictionary:
				_packets.append(raw)
	return _packets

func set_compact_layout(enabled: bool) -> void:
	if phone_layout == enabled: return
	phone_layout = enabled
	if _built:
		_rebuild()

func _notification(what: int) -> void:
	if what != NOTIFICATION_VISIBILITY_CHANGED or not _built: return
	if not is_visible_in_tree(): return
	_rebuild()

func _ui_scale() -> float:
	var by_height:= clampf(size.y / DESIGN_HEIGHT, 1.0, 2.1) if size.y > 0.0 else 1.0
	return maxf(by_height, PHONE_UI_SCALE) if phone_layout else maxf(by_height, 1.0)

func _on_resized() -> void:
	var step:= roundi(_ui_scale() * 10.0)
	var wstep:= int(round(size.x / 40.0))
	if not _built or (step == _scale_step and wstep == _width_step): return
	_scale_step = step
	_width_step = wstep
	if _phase == "puzzle": return
	call_deferred("_rebuild")

# Desktop native: dua kolom hanya kalau sisi desain cukup lebar; di bawah itu
# tumpuk satu kolom supaya lebar minimum kartu tidak melewati host.
func _is_narrow() -> bool:
	if phone_layout: return true
	var u:= maxf(_ui_scale(), 0.1)
	return size.x > 0.0 and size.x / u < 900.0

# Lebar maksimum gelembung dalam satuan desain (dikali _s() oleh feed).
# Dikurangi dari lebar host supaya rantai min-width (margin, padding panel,
# inset, avatar, padding bubble) muat tanpa overflow horizontal.
func _bubble_max() -> float:
	if phone_layout:
		return 300.0
	var u:= maxf(_ui_scale(), 0.1)
	var w_design:= size.x / u
	if w_design <= 0.0:
		return 560.0
	if _is_narrow():
		return clampf(w_design - 214.0, 160.0, 560.0)
	return clampf(w_design - 594.0, 160.0, 560.0)

func _s(value: float) -> float:
	return value * _ui_scale()

func _i(value: float) -> int:
	return maxi(int(round(float(value) * _ui_scale())), 1)

func _box(color: Color, radius: float, pad_x: float, pad_y: float, border: Color = Color(0, 0, 0, 0), border_width: int = 1) -> StyleBoxFlat:
	return KeyholeWidgets._box(color, radius, pad_x, pad_y, border, border_width)

func _flag(name: String) -> bool:
	return engine != null and bool(engine.flags.get(name, false))

func _available_flag(packet: Dictionary) -> String:
	return str(packet.get("available_flag", "keyhole_packet_%s_available" % str(packet.get("id", ""))))

func _unlocked_flag(packet: Dictionary) -> String:
	return "keyhole_packet_%s_unlocked" % str(packet.get("id", ""))

func _read_flag(packet: Dictionary) -> String:
	return str(packet.get("read_flag", "keyhole_packet_%s_read" % str(packet.get("id", ""))))

func _is_available(packet: Dictionary) -> bool:
	return _flag(_available_flag(packet))

func _is_unlocked(packet: Dictionary) -> bool:
	return _flag(_unlocked_flag(packet))

func _is_read(packet: Dictionary) -> bool:
	return _flag(_read_flag(packet))

func _hint_flag(packet: Dictionary) -> String:
	return "keyhole_hint_%s" % str(packet.get("id", ""))

func _mark_read(packet: Dictionary) -> void:
	if engine == null or packet.is_empty(): return
	if not _is_available(packet) or not _is_unlocked(packet) or _is_read(packet): return
	engine.raise_flag(_read_flag(packet))

func _suspicion() -> int:
	if engine == null: return 0
	return int(engine.variables.get("keyhole_suspicion", 0))

func _suspicion_word() -> String:
	var value:= _suspicion()
	if value >= 85: return _t("keyhole.danger", "Danger")
	if value >= 60: return _t("keyhole.suspicious", "Suspicious")
	if value >= 30: return _t("keyhole.uneasy", "Uneasy")
	return _t("keyhole.calm", "Calm")

func _suspicion_color() -> Color:
	var value:= _suspicion()
	if value >= 85: return DANGER
	if value >= 60: return WARN
	if value >= 30: return Color("ffd28a")
	return OK_COLOR

func _add_suspicion(amount: int) -> void:
	if engine == null: return
	var value:= clampi(_suspicion() + amount, 0, 100)
	engine.variables["keyhole_suspicion"] = value
	for pair in [[30, "keyhole_suspicion_30"], [60, "keyhole_suspicion_60"], [85, "keyhole_suspicion_85"], [100, "keyhole_caught"]]:
		if value >= int(pair[0]) and not _flag(str(pair[1])):
			engine.raise_flag(str(pair[1]))
	engine.changed.emit()

func _on_engine_changed() -> void:
	if not _built: return
	if _phase == "puzzle":
		_refresh_status()
		return
	if _phase == "failed": return
	if _phase == "solving": return
	if is_visible_in_tree():
		_sync.call_deferred()

func _sync() -> void:
	if not _built or not is_visible_in_tree(): return
	_rebuild()

func _build() -> void:
	_built = true
	theme = KeyholeStyle.build_theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_on_resized)
	var bg:= ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	# Latar polos pekat: art koridor + shade membuat semua panel menyatu.
	var strip:= ColorRect.new()
	strip.color = AMBER_DIM
	strip.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	strip.offset_bottom = 3
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(strip)
	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_margin)

func refresh() -> void:
	_rebuild()

func _rebuild() -> void:
	if not _built or _margin == null: return
	_scale_step = roundi(_ui_scale() * 10.0)
	_width_step = int(round(size.x / 40.0))
	var pad:= _i(20)
	_margin.add_theme_constant_override("margin_left", pad)
	_margin.add_theme_constant_override("margin_right", pad)
	_margin.add_theme_constant_override("margin_top", pad)
	_margin.add_theme_constant_override("margin_bottom", pad)
	for child in _margin.get_children():
		_margin.remove_child(child)
		child.queue_free()
	_pick_default_selected()
	_mark_read(_selected_packet())
	var narrow:= _is_narrow()
	if narrow:
		var col:= VBoxContainer.new()
		col.add_theme_constant_override("separation", _i(14))
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Host sempit desktop (< 900 px, mis. 504x527): satu kolom dan seluruh
		# halaman digulir vertikal supaya panel pesan tidak terjepit ke sisa
		# tinggi setelah header, kartu status, dan tab paket. Phone tetap
		# seperti semula (kanvas 1080x2144 sudah memuat semuanya).
		if phone_layout:
			_margin.add_child(col)
		else:
			var page_scroll:= ScrollContainer.new()
			page_scroll.name = "NarrowScroll"
			page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			page_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
			page_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
			page_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
			_margin.add_child(page_scroll)
			page_scroll.add_child(col)
		_root = col
		_build_top_header(col)
		_build_status_card(col)
		_build_packet_tabs(col)
		_build_content_panel(col, true)
	else:
		var row:= HBoxContainer.new()
		row.add_theme_constant_override("separation", _i(18))
		_margin.add_child(row)
		_root = row
		var sidebar:= PanelContainer.new()
		sidebar.custom_minimum_size.x = _s(350.0)
		sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sidebar.add_theme_stylebox_override("panel", _box(PANEL, _i(24), _i(18), _i(18), BORDER, 2))
		row.add_child(sidebar)
		# Sidebar bisa digulir vertikal: di host pendek (964x555) daftar paket,
		# kartu aktivitas dan kartu Lucia tidak lagi mendorong panel keluar layar.
		var side_scroll:= ScrollContainer.new()
		side_scroll.name = "SidebarScroll"
		side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		side_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		side_scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		sidebar.add_child(side_scroll)
		var side_col:= VBoxContainer.new()
		side_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		side_col.add_theme_constant_override("separation", _i(12))
		side_scroll.add_child(side_col)
		_build_top_header(side_col)
		_build_status_card(side_col)
		_build_packet_list(side_col)
		_build_side_tip(side_col)
		_build_content_panel(row, false)

func _pick_default_selected() -> void:
	if not _selected.is_empty():
		for packet in _packets:
			if str(packet.get("id", "")) == _selected: return
		_selected = ""
	if _selected.is_empty() and not _packets.is_empty():
		_selected = str(_packets[0].get("id", ""))

func _selected_packet() -> Dictionary:
	for packet in _packets:
		if str(packet.get("id", "")) == _selected: return packet
	return {}

func _mark(size_px: float = 34.0) -> Control:
	return KeyholeWidgets._mark(self, size_px)

func _build_top_header(parent: BoxContainer) -> void:
	KeyholeWidgets._build_top_header(self, parent)

func _build_status_card(parent: BoxContainer) -> void:
	KeyholeWidgets._build_status_card(self, parent)

func _refresh_status(full: bool = false) -> void:
	var color:= _suspicion_color()
	var value:= _suspicion()
	if _suspicion_label != null and is_instance_valid(_suspicion_label):
		_suspicion_label.text = "%s · %s" % [_t("keyhole.suspicion", "Suspicion"), _suspicion_word()]
		_suspicion_label.add_theme_color_override("font_color", color)
	if _suspicion_bar != null and is_instance_valid(_suspicion_bar):
		_suspicion_bar.value = value
		_suspicion_bar.add_theme_stylebox_override("background", _box(Color("34265c"), _i(4), 0, 0))
		_suspicion_bar.add_theme_stylebox_override("fill", _box(color, _i(4), 0, 0))
	if _status_pill != null and is_instance_valid(_status_pill):
		var fresh:= _has_new_packet()
		_status_pill.add_theme_stylebox_override("panel", _box(AMBER_SOFT if fresh else ELEVATED, _i(11), _i(8), _i(4), AMBER_DIM if fresh else BORDER))
	if _status_label != null and is_instance_valid(_status_label):
		var fresh:= _has_new_packet()
		_status_label.text = _status_text()
		_status_label.add_theme_color_override("font_color", AMBER if fresh else MUTED)
	if full:
		pass

func _has_new_packet() -> bool:
	for packet in _packets:
		if _is_available(packet) and not _is_unlocked(packet): return true
	return false

func _status_text() -> String:
	if _has_new_packet():
		return _t("keyhole.new_packet", "1 new packet · Sync to fetch")
	return _t("keyhole.status_quiet", "No new data")

func _packet_state(packet: Dictionary) -> Dictionary:
	if not _is_available(packet):
		return {"label": _t("keyhole.locked_short", "Locked"), "color": MUTED, "bg": Color("1a1428")}
	if not _is_unlocked(packet):
		return {"label": _t("keyhole.new", "NEW"), "color": AMBER, "bg": AMBER_SOFT}
	if _is_read(packet):
		return {"label": _t("keyhole.unlocked", "Read"), "color": OK_COLOR, "bg": Color("0f2a1e")}
	return {"label": _t("keyhole.ready", "Ready"), "color": OK_COLOR, "bg": Color("0f2a1e")}

func _build_packet_tabs(parent: BoxContainer) -> void:
	KeyholePackets._build_packet_tabs(self, parent)

func _build_packet_list(parent: BoxContainer) -> void:
	KeyholePackets._build_packet_list(self, parent)

func _build_activity_card(parent: BoxContainer) -> void:
	KeyholeWidgets._build_activity_card(self, parent)

func _packet_button(packet: Dictionary, compact_tab: bool) -> Button:
	return KeyholePackets._packet_button(self, packet, compact_tab)

func _build_side_tip(parent: BoxContainer) -> void:
	KeyholeWidgets._build_side_tip(self, parent)

func _select_packet(id: String) -> void:
	if id == _selected: return
	_selected = id
	_rebuild()

func _build_content_panel(parent: BoxContainer, narrow: bool) -> void:
	KeyholePackets._build_content_panel(self, parent, narrow)

func _state_sync_button(parent: VBoxContainer, packet: Dictionary) -> void:
	pass

func _mount_entries(outer: VBoxContainer, packet: Dictionary) -> void:
	KeyholePackets._mount_entries(self, outer, packet)

func _empty_state(title: String, desc: String, detail: String, with_sync: bool) -> Control:
	return KeyholePackets._empty_state(self, title, desc, detail, with_sync)

func _scroll_wrap(content: Control) -> ScrollContainer:
	return KeyholeWidgets._scroll_wrap(self, content)

func _big_mark(size_px: float) -> Control:
	return KeyholeWidgets._big_mark(self, size_px)

func _start_puzzle(packet: Dictionary) -> void:
	if packet.is_empty() or _puzzle != null: return
	if not _is_available(packet) or _is_unlocked(packet): return
	_phase = "puzzle"
	_puzzle = KeyholePuzzleScript.new()
	add_child(_puzzle)
	_puzzle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_puzzle.configure(packet, str(packet.get("title", "")), _ui_scale(), not phone_layout)
	if _flag(_hint_flag(packet)):
		_puzzle.mark_hint_taken(true)
	_puzzle.solved.connect(func() -> void: _on_puzzle_solved(packet))
	_puzzle.failed.connect(func() -> void: _on_puzzle_failed(packet))
	_puzzle.mistake.connect(func() -> void: _add_suspicion(5))
	_puzzle.hint_used.connect(func() -> void: _on_puzzle_hint_used(packet))
	_puzzle.cancelled.connect(_close_puzzle)

func _on_puzzle_hint_used(packet: Dictionary) -> void:
	if engine != null and not _flag(_hint_flag(packet)):
		engine.raise_flag(_hint_flag(packet))
	_add_suspicion(6)

func _on_puzzle_solved(packet: Dictionary) -> void:
	if engine == null: return
	engine.raise_flag(_unlocked_flag(packet))
	_phase = "solving"
	_close_puzzle()
	_add_suspicion(8)
	_phase = "idle"
	_rebuild()

func _on_puzzle_failed(_packet: Dictionary) -> void:
	if engine == null: return
	_phase = "failed"
	_add_suspicion(10)
	await get_tree().create_timer(1.3).timeout
	if not is_inside_tree(): return
	_close_puzzle()
	_phase = "idle"
	_rebuild()

func _close_puzzle() -> void:
	if _puzzle != null and is_instance_valid(_puzzle):
		_puzzle.queue_free()
	_puzzle = null
	if _phase == "puzzle" or _phase == "failed":
		_phase = "idle"

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)
