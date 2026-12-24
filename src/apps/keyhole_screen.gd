class_name KeyholeScreen
extends Control

const TextCatalog = preload("res://src/services/text_catalog.gd")
const KeyholeFeedScript = preload("res://src/apps/keyhole_feed.gd")
const KeyholePuzzleScript = preload("res://src/apps/keyhole_puzzle.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")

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
	var box:= StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	if border.a > 0.0:
		box.set_border_width_all(border_width)
		box.border_color = border
	if radius >= 12.0:
		box.shadow_color = Color(0, 0, 0, 0.35)
		box.shadow_size = int(radius * 0.45)
		box.shadow_offset = Vector2(0, 3)
	return box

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
	var holder:= PanelContainer.new()
	holder.custom_minimum_size = Vector2(_s(size_px), _s(size_px))
	holder.add_theme_stylebox_override("panel", _box(AMBER_SOFT, _i(size_px * 0.5), _i(6), _i(6), AMBER_DIM))
	var icon:= KeyholeStyle.art_rect("keyhole_icon", _s(size_px * 0.92))
	icon.custom_minimum_size = Vector2(_s(size_px * 0.92), _s(size_px * 0.92))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(icon)
	return holder

func _build_top_header(parent: BoxContainer) -> void:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(10))
	parent.add_child(row)
	row.add_child(_mark(46.0))
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", -_i(2))
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	var title:= Label.new()
	title.text = _t("keyhole.title", "KEYHOLE")
	title.add_theme_font_size_override("font_size", _fs(25, 26))
	title.add_theme_color_override("font_color", TEXT)
	col.add_child(title)
	var sub_row:= HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", _i(5))
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sub_row)
	var dot:= PanelContainer.new()
	dot.custom_minimum_size = Vector2(_s(7.0), _s(7.0))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_stylebox_override("panel", _box(OK_COLOR, _i(4), 0, 0))
	sub_row.add_child(dot)
	var sub:= Label.new()
	sub.text = _t("keyhole.subtitle", "Mirror · Lucia's phone")
	sub.add_theme_font_size_override("font_size", _fs(11, 14))
	sub.add_theme_color_override("font_color", MUTED)
	sub_row.add_child(sub)
	var spring:= Control.new()
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spring)
	var battery_row:= HBoxContainer.new()
	battery_row.add_theme_constant_override("separation", _i(4))
	battery_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(battery_row)
	battery_row.add_child(KeyholeStyle.icon_rect("battery-medium", _s(14.0), MUTED))
	_battery_label = Label.new()
	_battery_label.text = "%d%%" % _battery
	_battery_label.add_theme_font_override("font", KeyholeStyle.mono("medium"))
	_battery_label.add_theme_font_size_override("font_size", _fs(10, 14))
	_battery_label.add_theme_color_override("font_color", MUTED)
	battery_row.add_child(_battery_label)

func _build_status_card(parent: BoxContainer) -> void:
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color("120b24"), _i(18), _i(14), _i(12), BORDER))
	parent.add_child(card)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", _i(6))
	card.add_child(col)
	var top:= HBoxContainer.new()
	top.add_theme_constant_override("separation", _i(6))
	col.add_child(top)
	top.add_child(KeyholeStyle.icon_rect("eye", _s(14.0), MUTED))
	_suspicion_label = Label.new()
	_suspicion_label.add_theme_font_size_override("font_size", _fs(13, 16))
	top.add_child(_suspicion_label)
	var spring:= Control.new()
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spring)
	# Desktop: pill status di baris sendiri karena teks terpanjang (fr 265 px
	# @14) tidak muat di samping label kecurigaan pada sidebar 350 px. Phone
	# tetap satu baris seperti semula supaya tata letaknya tidak bergeser.
	_status_pill = PanelContainer.new()
	if phone_layout:
		top.add_child(_status_pill)
	else:
		var pill_row:= HBoxContainer.new()
		pill_row.alignment = BoxContainer.ALIGNMENT_END
		col.add_child(pill_row)
		_status_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
		pill_row.add_child(_status_pill)
	_status_label = Label.new()
	_status_label.add_theme_font_size_override("font_size", _fs(10, 13))
	_status_pill.add_child(_status_label)
	_suspicion_bar = ProgressBar.new()
	_suspicion_bar.min_value = 0
	_suspicion_bar.max_value = 100
	_suspicion_bar.show_percentage = false
	_suspicion_bar.custom_minimum_size.y = _s(8.0)
	_suspicion_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_suspicion_bar)
	_refresh_status(true)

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
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", _i(8))
	parent.add_child(row)
	for packet in _packets:
		row.add_child(_packet_button(packet, true))

func _build_packet_list(parent: BoxContainer) -> void:
	var label:= Label.new()
	label.text = _t("keyhole.packets", "PACKETS")
	label.add_theme_font_size_override("font_size", _fs(11, 14))
	label.add_theme_color_override("font_color", AMBER)
	parent.add_child(label)
	for packet in _packets:
		parent.add_child(_packet_button(packet, false))
	_build_activity_card(parent)
	var spring:= Control.new()
	spring.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(spring)
	if _packets.is_empty():
		var empty:= Label.new()
		empty.text = _t("keyhole.no_packets", "Nothing here yet.")
		empty.add_theme_font_size_override("font_size", _fs(11, 14))
		empty.add_theme_color_override("font_color", MUTED)
		parent.add_child(empty)

func _build_activity_card(parent: BoxContainer) -> void:
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color("120b24"), _i(18), _i(14), _i(12), BORDER_SOFT))
	parent.add_child(card)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", _i(8))
	card.add_child(col)
	var head:= Label.new()
	head.text = _t("keyhole.mirror_activity", "AKTIVITAS MIRROR")
	head.add_theme_font_size_override("font_size", _fs(10, 14))
	head.add_theme_color_override("font_color", AMBER)
	col.add_child(head)
	var activity_rows:= [
		[_t("keyhole.source", "Sumber"), _t("keyhole.source_value", "HP Lucia · 412")],
		[_t("keyhole.last_sync", "Sinkron terakhir"), _t("keyhole.just_now", "Baru saja")],
		[_t("keyhole.mode", "Mode"), _t("keyhole.mode_readonly", "Hanya-baca")]
	]
	for pair in activity_rows:
		var row:= HBoxContainer.new()
		col.add_child(row)
		var k:= Label.new()
		k.text = pair[0]
		k.add_theme_font_size_override("font_size", _fs(11, 14))
		k.add_theme_color_override("font_color", MUTED)
		row.add_child(k)
		var spring:= Control.new()
		spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spring)
		var v:= Label.new()
		v.text = pair[1]
		v.add_theme_font_size_override("font_size", _fs(11, 14))
		v.add_theme_color_override("font_color", Color("d8cff2"))
		row.add_child(v)

func _packet_button(packet: Dictionary, compact_tab: bool) -> Button:
	var id:= str(packet.get("id", ""))
	var selected:= id == _selected
	var state:= _packet_state(packet)
	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border_color:= AMBER if selected else BORDER_SOFT
	var bg:= Color("5b34c7") if selected else ELEVATED
	button.add_theme_stylebox_override("normal", _box(bg, _i(18), _i(12), _i(10), border_color, 2 if selected else 1))
	button.add_theme_stylebox_override("hover", _box(Color("453173"), _i(18), _i(12), _i(10), AMBER_DIM))
	button.add_theme_stylebox_override("pressed", _box(Color("241842"), _i(18), _i(12), _i(10), AMBER))
	button.custom_minimum_size.y = _s(62.0 if compact_tab else 76.0)
	# Desktop sempit (504 px): tiga tab berbagi ~149 px; rapatkan inset & tile
	# agar judul "Messages" (97 px @20) tidak terpotong (butuh >= 97 px).
	var tight:= compact_tab and not phone_layout and _is_narrow()
	var edge:= _i(8) if tight else _i(10)
	var col:= VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = edge
	col.offset_right = - edge
	col.offset_top = _i(6)
	col.offset_bottom = - _i(6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(col)
	var top_row:= HBoxContainer.new()
	top_row.add_theme_constant_override("separation", _i(4) if tight else _i(6))
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top_row)
	var icon_name:= str(KeyholeStyle.PACKET_ICONS.get(str(packet.get("app", "")), "key-round"))
	var tile:= PanelContainer.new()
	var tile_px:= 26.0 if tight else (30.0 if compact_tab else 40.0)
	tile.custom_minimum_size = Vector2(_s(tile_px), _s(tile_px))
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _box(KeyholeStyle.app_color(str(packet.get("app", ""))), _i(tile_px * 0.32), _i(5), _i(5)))
	var tile_icon:= KeyholeStyle.icon_rect(icon_name, _s(tile_px * 0.55), Color.WHITE)
	tile_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_child(tile_icon)
	top_row.add_child(tile)
	var text_col:= VBoxContainer.new()
	text_col.add_theme_constant_override("separation", _i(1))
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(text_col)
	var title:= Label.new()
	title.text = str(packet.get("title", id))
	title.add_theme_font_size_override("font_size", _fs(15, 20))
	title.add_theme_color_override("font_color", TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.clip_text = true
	title.custom_minimum_size.x = 0
	text_col.add_child(title)
	if not compact_tab:
		var sub:= Label.new()
		sub.text = str(packet.get("subtitle", ""))
		sub.clip_text = true
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.add_theme_font_size_override("font_size", _fs(11, 14))
		sub.add_theme_color_override("font_color", Color("e6dcff") if selected else MUTED)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_child(sub)
		var badge_wrap:= PanelContainer.new()
		badge_wrap.add_theme_stylebox_override("panel", _box(state["bg"], _i(9), _i(7), _i(2), state["color"]))
		badge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		badge_wrap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge_wrap.offset_left = - _i(6)
		badge_wrap.offset_top = _i(6)
		badge_wrap.offset_right = - _i(6)
		button.add_child(badge_wrap)
		var badge:= Label.new()
		badge.text = str(state["label"])
		badge.add_theme_font_size_override("font_size", _fs(9, 13))
		badge.add_theme_color_override("font_color", state["color"])
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_wrap.add_child(badge)
	else:
		var sub:= Label.new()
		sub.text = str(state["label"])
		sub.add_theme_font_size_override("font_size", _fs(9, 13))
		sub.add_theme_color_override("font_color", state["color"])
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_child(sub)
	if selected and not compact_tab:
		var accent:= ColorRect.new()
		accent.color = Color.WHITE
		accent.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		accent.offset_left = _i(5)
		accent.offset_right = _i(9)
		accent.offset_top = _i(14)
		accent.offset_bottom = -_i(14)
		accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(accent)
	button.pressed.connect(func() -> void: _select_packet(id))
	return button

func _build_side_tip(parent: BoxContainer) -> void:
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color("120b24"), _i(18), _i(14), _i(14), BORDER))
	parent.add_child(card)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", _i(10))
	card.add_child(col)
	var head:= HBoxContainer.new()
	head.add_theme_constant_override("separation", _i(11))
	col.add_child(head)
	var frame:= PanelContainer.new()
	frame.clip_contents = true
	frame.custom_minimum_size = Vector2(_s(54.0), _s(54.0))
	frame.add_theme_stylebox_override("panel", _box(ELEVATED, _i(14), 0, 0, AMBER))
	var profile:= TextureRect.new()
	if ResourceLoader.exists("res://content/stories/lucia_pilihan_sendiri/media/lucia_profile.png"):
		profile.texture = load("res://content/stories/lucia_pilihan_sendiri/media/lucia_profile.png")
	profile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	profile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	profile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(profile)
	head.add_child(frame)
	var who:= VBoxContainer.new()
	who.add_theme_constant_override("separation", _i(1))
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(who)
	var name_label:= Label.new()
	name_label.text = _t("keyhole.name_lucia", "Lucia")
	name_label.add_theme_font_size_override("font_size", _fs(16, 20))
	name_label.add_theme_color_override("font_color", TEXT)
	who.add_child(name_label)
	var where:= Label.new()
	where.text = _t("keyhole.unit_active", "Unit 412 · mirror aktif")
	where.add_theme_font_size_override("font_size", _fs(11, 14))
	where.add_theme_color_override("font_color", MUTED)
	who.add_child(where)
	var line:= ColorRect.new()
	line.color = BORDER_SOFT
	line.custom_minimum_size.y = 1
	col.add_child(line)
	var read_count:= 0
	for packet in _packets:
		if _is_read(packet): read_count += 1
	var stats:= Label.new()
	stats.text = _t("keyhole.packets_read", "Paket terbaca  %d / %d") % [read_count, _packets.size()]
	stats.add_theme_font_size_override("font_size", _fs(12, 14))
	stats.add_theme_color_override("font_color", Color("d8cff2"))
	col.add_child(stats)
	var tip:= Label.new()
	tip.text = _t("keyhole.tap_open", "Unlocked packets open instantly.")
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", _fs(11, 14))
	tip.add_theme_color_override("font_color", MUTED)
	col.add_child(tip)

func _select_packet(id: String) -> void:
	if id == _selected: return
	_selected = id
	_rebuild()

func _build_content_panel(parent: BoxContainer, narrow: bool) -> void:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", _box(Color("100a1e"), _i(24), _i(22), _i(20), BORDER, 2))
	parent.add_child(panel)
	var outer:= VBoxContainer.new()
	outer.add_theme_constant_override("separation", _i(12))
	panel.add_child(outer)
	var packet:= _selected_packet()
	if packet.is_empty():
		outer.add_child(_scroll_wrap(_empty_state(_t("keyhole.empty_content", "Select a packet to read."), "", "", false)))
		return
	var state:= _packet_state(packet)
	var head:= HBoxContainer.new()
	head.add_theme_constant_override("separation", _i(13))
	outer.add_child(head)
	var tile:= PanelContainer.new()
	tile.custom_minimum_size = Vector2(_s(50.0), _s(50.0))
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", _box(KeyholeStyle.app_color(str(packet.get("app", ""))), _i(15), _i(9), _i(9)))
	var tile_icon:= KeyholeStyle.icon_rect(str(KeyholeStyle.PACKET_ICONS.get(str(packet.get("app", "")), "key-round")), _s(27.0), Color.WHITE)
	tile_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_child(tile_icon)
	head.add_child(tile)
	var titles:= VBoxContainer.new()
	titles.add_theme_constant_override("separation", _i(1))
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(titles)
	var title:= Label.new()
	title.text = str(packet.get("title", ""))
	title.add_theme_font_size_override("font_size", _fs(24, 26))
	title.add_theme_color_override("font_color", TEXT)
	titles.add_child(title)
	var subtitle:= Label.new()
	subtitle.text = str(packet.get("subtitle", ""))
	subtitle.add_theme_font_size_override("font_size", _fs(13, 16))
	subtitle.add_theme_color_override("font_color", MUTED)
	titles.add_child(subtitle)
	var head_spring:= Control.new()
	head_spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_spring)
	var badge_wrap:= PanelContainer.new()
	badge_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_wrap.add_theme_stylebox_override("panel", _box(state["bg"], _i(11), _i(10), _i(4), state["color"]))
	head.add_child(badge_wrap)
	var badge:= Label.new()
	badge.text = str(state["label"])
	badge.add_theme_font_size_override("font_size", _fs(10, 13))
	badge.add_theme_color_override("font_color", state["color"])
	badge_wrap.add_child(badge)
	# Banner gelap dibuang: tidak terbaca dan memakan ruang isi.
	var line:= ColorRect.new()
	line.color = BORDER
	line.custom_minimum_size.y = 2
	outer.add_child(line)
	if not _is_available(packet):
		outer.add_child(_scroll_wrap(_empty_state(_t("keyhole.locked_title", "Nothing here yet"), _t("keyhole.locked_until", "Nothing has reached this app yet."), "", false)))
		return
	if not _is_unlocked(packet):
		var body:= _empty_state(
			_t("keyhole.new_packet_title", "New packet available"),
			_t("keyhole.sync_hint", "Sync to fetch the latest data"),
			str(packet.get("subtitle", "")),
			true
		)
		outer.add_child(_scroll_wrap(body))
		return
	# Flag read ditandai lebih awal di _rebuild() lewat engine.raise_flag agar
	# badge status & penghitung "Paket terbaca" ikut terbarui dalam build yang sama.
	_mount_entries(outer, packet)
	_state_sync_button(outer, packet)

func _state_sync_button(parent: VBoxContainer, packet: Dictionary) -> void:
	pass

func _mount_entries(outer: VBoxContainer, packet: Dictionary) -> void:
	var inset:= PanelContainer.new()
	inset.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Desktop sempit: beri tinggi minimum agar daftar pesan tetap terbaca
	# (halaman yang menggulir), bukan menyusut jadi garis tipis.
	if not phone_layout and _is_narrow():
		inset.custom_minimum_size.y = _s(300.0)
	inset.add_theme_stylebox_override("panel", _box(Color("1d1436"), _i(20), _i(18), _i(16), BORDER_SOFT))
	outer.add_child(inset)
	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	inset.add_child(scroll)
	var content_box:= VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", _i(10))
	scroll.add_child(content_box)
	for entry in packet.get("entries", []):
		if entry is Dictionary:
			KeyholeFeedScript.render(content_box, entry, Callable(self, "_s"), Callable(self, "_fi"), _bubble_max())
	KeyholeFeedScript.render(content_box, {"type": "divider", "label": _t("keyhole.pack_end", "— akhir paket —")}, Callable(self, "_s"), Callable(self, "_fi"), _bubble_max())
	var composer:= PanelContainer.new()
	composer.add_theme_stylebox_override("panel", _box(Color("241842"), _i(22), _i(16), _i(11), BORDER))
	outer.add_child(composer)
	var crow:= HBoxContainer.new()
	crow.add_theme_constant_override("separation", _i(9))
	composer.add_child(crow)
	crow.add_child(KeyholeStyle.icon_rect("lock-keyhole", _s(16.0), AMBER))
	var ctext:= Label.new()
	ctext.text = _t("keyhole.readonly_note", "Mirror hanya-baca — tidak bisa membalas dari sini")
	ctext.add_theme_font_size_override("font_size", _fs(12, 16))
	ctext.add_theme_color_override("font_color", MUTED)
	# Desktop native sempit (504 px): catatan bisa melewati baris composer.
	if not phone_layout:
		ctext.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ctext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(ctext)

func _empty_state(title: String, desc: String, detail: String, with_sync: bool) -> Control:
	var center:= CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", _i(10))
	col.custom_minimum_size.x = _s(300.0)
	center.add_child(col)
	var mark_holder:= CenterContainer.new()
	col.add_child(mark_holder)
	mark_holder.add_child(_big_mark(72.0))
	var t:= Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", _fs(17, 20))
	t.add_theme_color_override("font_color", TEXT)
	col.add_child(t)
	if not desc.is_empty():
		var d:= Label.new()
		d.text = desc
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_font_size_override("font_size", _fs(12, 16))
		d.add_theme_color_override("font_color", MUTED)
		col.add_child(d)
	if not detail.is_empty():
		var dd:= Label.new()
		dd.text = detail
		dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dd.add_theme_font_size_override("font_size", _fs(11, 14))
		dd.add_theme_color_override("font_color", AMBER_DIM)
		col.add_child(dd)
	if with_sync:
		var sync:= Button.new()
		sync.text = _t("keyhole.sync", "Sync")
		sync.focus_mode = Control.FOCUS_NONE
		sync.custom_minimum_size = Vector2(_s(160.0), _s(46.0))
		sync.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sync.add_theme_font_size_override("font_size", _fs(14, 16))
		sync.add_theme_color_override("font_color", Color("f7f4ff"))
		sync.add_theme_color_override("font_hover_color", Color("f7f4ff"))
		sync.add_theme_stylebox_override("normal", _box(AMBER_DIM, _i(23), _i(16), _i(10)))
		sync.add_theme_stylebox_override("hover", _box(AMBER_DIM.lightened(0.14), _i(23), _i(16), _i(10)))
		sync.add_theme_stylebox_override("pressed", _box(AMBER_DIM.darkened(0.14), _i(23), _i(16), _i(10)))
		KeyholeStyle.apply_icon(sync, "refresh-cw", _i(15), Color("f7f4ff"))
		sync.pressed.connect(func() -> void: _start_puzzle(_selected_packet()))
		col.add_child(sync)
		var note:= Label.new()
		note.text = _t("keyhole.sync_note", "Passcode required · Suspicion may rise")
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", _fs(10, 14))
		note.add_theme_color_override("font_color", MUTED)
		col.add_child(note)
	return center

# Bungkus empty state dalam scroll vertikal: di host pendek (504x527) kolom
# "New packet available" + Sync lebih tinggi dari panel; tanpa scroll teks
# tergambar di luar jendela.
func _scroll_wrap(content: Control) -> ScrollContainer:
	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll.add_child(content)
	return scroll

func _big_mark(size_px: float) -> Control:
	var holder:= PanelContainer.new()
	holder.custom_minimum_size = Vector2(_s(size_px), _s(size_px))
	holder.add_theme_stylebox_override("panel", _box(ELEVATED, _i(size_px * 0.5), _i(10), _i(10), BORDER))
	var icon:= KeyholeStyle.art_rect("keyhole_icon", _s(size_px * 0.92))
	icon.custom_minimum_size = Vector2(_s(size_px * 0.92), _s(size_px * 0.92))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(icon)
	return holder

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
