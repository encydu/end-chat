extends RefCounted

# Builder daftar paket & panel isi KeyholeScreen (dipindah dari keyhole_screen.gd, perilaku sama).
# Semua fungsi statis menerima host (KeyholeScreen) sebagai parameter pertama.

const KeyholeFeedScript = preload("res://src/apps/keyhole_feed.gd")

static func _packet_button(host, packet: Dictionary, compact_tab: bool) -> Button:
	var id:= str(packet.get("id", ""))
	var selected = id == host._selected
	var state = host._packet_state(packet)
	var button:= Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var border_color = host.AMBER if selected else host.BORDER_SOFT
	var bg = Color("5b34c7") if selected else host.ELEVATED
	button.add_theme_stylebox_override("normal", host._box(bg, host._i(18), host._i(12), host._i(10), border_color, 2 if selected else 1))
	button.add_theme_stylebox_override("hover", host._box(Color("453173"), host._i(18), host._i(12), host._i(10), host.AMBER_DIM))
	button.add_theme_stylebox_override("pressed", host._box(Color("241842"), host._i(18), host._i(12), host._i(10), host.AMBER))
	button.custom_minimum_size.y = host._s(62.0 if compact_tab else 76.0)
	# Desktop sempit (504 px): tiga tab berbagi ~149 px; rapatkan inset & tile
	# agar judul "Messages" (97 px @20) tidak terpotong (butuh >= 97 px).
	var tight = compact_tab and not host.phone_layout and host._is_narrow()
	var edge = host._i(8) if tight else host._i(10)
	var col:= VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = edge
	col.offset_right = - edge
	col.offset_top = host._i(6)
	col.offset_bottom = - host._i(6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(col)
	var top_row:= HBoxContainer.new()
	top_row.add_theme_constant_override("separation", host._i(4) if tight else host._i(6))
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top_row)
	var icon_name:= str(KeyholeStyle.PACKET_ICONS.get(str(packet.get("app", "")), "key-round"))
	var tile:= PanelContainer.new()
	var tile_px:= 26.0 if tight else (30.0 if compact_tab else 40.0)
	tile.custom_minimum_size = Vector2(host._s(tile_px), host._s(tile_px))
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", host._box(KeyholeStyle.app_color(str(packet.get("app", ""))), host._i(tile_px * 0.32), host._i(5), host._i(5)))
	var tile_icon = KeyholeStyle.icon_rect(icon_name, host._s(tile_px * 0.55), Color.WHITE)
	tile_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_child(tile_icon)
	top_row.add_child(tile)
	var text_col:= VBoxContainer.new()
	text_col.add_theme_constant_override("separation", host._i(1))
	text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(text_col)
	var title:= Label.new()
	title.text = str(packet.get("title", id))
	title.add_theme_font_size_override("font_size", host._fs(15, 20))
	title.add_theme_color_override("font_color", host.TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.clip_text = true
	title.custom_minimum_size.x = 0
	text_col.add_child(title)
	if not compact_tab:
		var sub:= Label.new()
		sub.text = str(packet.get("subtitle", ""))
		sub.clip_text = true
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.add_theme_font_size_override("font_size", host._fs(11, 14))
		sub.add_theme_color_override("font_color", Color("e6dcff") if selected else host.MUTED)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_child(sub)
		var badge_wrap:= PanelContainer.new()
		badge_wrap.add_theme_stylebox_override("panel", host._box(state["bg"], host._i(9), host._i(7), host._i(2), state["color"]))
		badge_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_wrap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		badge_wrap.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		badge_wrap.offset_left = - host._i(6)
		badge_wrap.offset_top = host._i(6)
		badge_wrap.offset_right = - host._i(6)
		button.add_child(badge_wrap)
		var badge:= Label.new()
		badge.text = str(state["label"])
		badge.add_theme_font_size_override("font_size", host._fs(9, 13))
		badge.add_theme_color_override("font_color", state["color"])
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_wrap.add_child(badge)
	else:
		var sub:= Label.new()
		sub.text = str(state["label"])
		sub.add_theme_font_size_override("font_size", host._fs(9, 13))
		sub.add_theme_color_override("font_color", state["color"])
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.add_child(sub)
	if selected and not compact_tab:
		var accent:= ColorRect.new()
		accent.color = Color.WHITE
		accent.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		accent.offset_left = host._i(5)
		accent.offset_right = host._i(9)
		accent.offset_top = host._i(14)
		accent.offset_bottom = -host._i(14)
		accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(accent)
	button.pressed.connect(func() -> void: host._select_packet(id))
	return button

static func _build_packet_tabs(host, parent: BoxContainer) -> void:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", host._i(8))
	parent.add_child(row)
	for packet in host._packets:
		row.add_child(host._packet_button(packet, true))

static func _build_packet_list(host, parent: BoxContainer) -> void:
	var label:= Label.new()
	label.text = host._t("keyhole.packets", "PACKETS")
	label.add_theme_font_size_override("font_size", host._fs(11, 14))
	label.add_theme_color_override("font_color", host.AMBER)
	parent.add_child(label)
	for packet in host._packets:
		parent.add_child(host._packet_button(packet, false))
	host._build_activity_card(parent)
	var spring:= Control.new()
	spring.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(spring)
	if host._packets.is_empty():
		var empty:= Label.new()
		empty.text = host._t("keyhole.no_packets", "Nothing here yet.")
		empty.add_theme_font_size_override("font_size", host._fs(11, 14))
		empty.add_theme_color_override("font_color", host.MUTED)
		parent.add_child(empty)

static func _empty_state(host, title: String, desc: String, detail: String, with_sync: bool) -> Control:
	var center:= CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", host._i(10))
	col.custom_minimum_size.x = host._s(300.0)
	center.add_child(col)
	var mark_holder:= CenterContainer.new()
	col.add_child(mark_holder)
	mark_holder.add_child(host._big_mark(72.0))
	var t:= Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", host._fs(17, 20))
	t.add_theme_color_override("font_color", host.TEXT)
	col.add_child(t)
	if not desc.is_empty():
		var d:= Label.new()
		d.text = desc
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_font_size_override("font_size", host._fs(12, 16))
		d.add_theme_color_override("font_color", host.MUTED)
		col.add_child(d)
	if not detail.is_empty():
		var dd:= Label.new()
		dd.text = detail
		dd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dd.add_theme_font_size_override("font_size", host._fs(11, 14))
		dd.add_theme_color_override("font_color", host.AMBER_DIM)
		col.add_child(dd)
	if with_sync:
		var sync:= Button.new()
		sync.text = host._t("keyhole.sync", "Sync")
		sync.focus_mode = Control.FOCUS_NONE
		sync.custom_minimum_size = Vector2(host._s(160.0), host._s(46.0))
		sync.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sync.add_theme_font_size_override("font_size", host._fs(14, 16))
		sync.add_theme_color_override("font_color", Color("f7f4ff"))
		sync.add_theme_color_override("font_hover_color", Color("f7f4ff"))
		sync.add_theme_stylebox_override("normal", host._box(host.AMBER_DIM, host._i(23), host._i(16), host._i(10)))
		sync.add_theme_stylebox_override("hover", host._box(host.AMBER_DIM.lightened(0.14), host._i(23), host._i(16), host._i(10)))
		sync.add_theme_stylebox_override("pressed", host._box(host.AMBER_DIM.darkened(0.14), host._i(23), host._i(16), host._i(10)))
		KeyholeStyle.apply_icon(sync, "refresh-cw", host._i(15), Color("f7f4ff"))
		sync.pressed.connect(func() -> void: host._start_puzzle(host._selected_packet()))
		col.add_child(sync)
		var note:= Label.new()
		note.text = host._t("keyhole.sync_note", "Passcode required · Suspicion may rise")
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", host._fs(10, 14))
		note.add_theme_color_override("font_color", host.MUTED)
		col.add_child(note)
	return center

static func _build_content_panel(host, parent: BoxContainer, narrow: bool) -> void:
	var panel:= PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", host._box(Color("100a1e"), host._i(24), host._i(22), host._i(20), host.BORDER, 2))
	parent.add_child(panel)
	var outer:= VBoxContainer.new()
	outer.add_theme_constant_override("separation", host._i(12))
	panel.add_child(outer)
	var packet = host._selected_packet()
	if packet.is_empty():
		outer.add_child(host._scroll_wrap(host._empty_state(host._t("keyhole.empty_content", "Select a packet to read."), "", "", false)))
		return
	var state = host._packet_state(packet)
	var head:= HBoxContainer.new()
	head.add_theme_constant_override("separation", host._i(13))
	outer.add_child(head)
	var tile:= PanelContainer.new()
	tile.custom_minimum_size = Vector2(host._s(50.0), host._s(50.0))
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_theme_stylebox_override("panel", host._box(KeyholeStyle.app_color(str(packet.get("app", ""))), host._i(15), host._i(9), host._i(9)))
	var tile_icon = KeyholeStyle.icon_rect(str(KeyholeStyle.PACKET_ICONS.get(str(packet.get("app", "")), "key-round")), host._s(27.0), Color.WHITE)
	tile_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.add_child(tile_icon)
	head.add_child(tile)
	var titles:= VBoxContainer.new()
	titles.add_theme_constant_override("separation", host._i(1))
	titles.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(titles)
	var title:= Label.new()
	title.text = str(packet.get("title", ""))
	title.add_theme_font_size_override("font_size", host._fs(24, 26))
	title.add_theme_color_override("font_color", host.TEXT)
	titles.add_child(title)
	var subtitle:= Label.new()
	subtitle.text = str(packet.get("subtitle", ""))
	subtitle.add_theme_font_size_override("font_size", host._fs(13, 16))
	subtitle.add_theme_color_override("font_color", host.MUTED)
	titles.add_child(subtitle)
	var head_spring:= Control.new()
	head_spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(head_spring)
	var badge_wrap:= PanelContainer.new()
	badge_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_wrap.add_theme_stylebox_override("panel", host._box(state["bg"], host._i(11), host._i(10), host._i(4), state["color"]))
	head.add_child(badge_wrap)
	var badge:= Label.new()
	badge.text = str(state["label"])
	badge.add_theme_font_size_override("font_size", host._fs(10, 13))
	badge.add_theme_color_override("font_color", state["color"])
	badge_wrap.add_child(badge)
	# Banner gelap dibuang: tidak terbaca dan memakan ruang isi.
	var line:= ColorRect.new()
	line.color = host.BORDER
	line.custom_minimum_size.y = 2
	outer.add_child(line)
	if not host._is_available(packet):
		outer.add_child(host._scroll_wrap(host._empty_state(host._t("keyhole.locked_title", "Nothing here yet"), host._t("keyhole.locked_until", "Nothing has reached this app yet."), "", false)))
		return
	if not host._is_unlocked(packet):
		var body = host._empty_state(
			host._t("keyhole.new_packet_title", "New packet available"),
			host._t("keyhole.sync_hint", "Sync to fetch the latest data"),
			str(packet.get("subtitle", "")),
			true
		)
		outer.add_child(host._scroll_wrap(body))
		return
	# Flag read ditandai lebih awal di _rebuild() lewat engine.raise_flag agar
	# badge status & penghitung "Paket terbaca" ikut terbarui dalam build yang sama.
	host._mount_entries(outer, packet)
	host._state_sync_button(outer, packet)

static func _mount_entries(host, outer: VBoxContainer, packet: Dictionary) -> void:
	var inset:= PanelContainer.new()
	inset.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Desktop sempit: beri tinggi minimum agar daftar pesan tetap terbaca
	# (halaman yang menggulir), bukan menyusut jadi garis tipis.
	if not host.phone_layout and host._is_narrow():
		inset.custom_minimum_size.y = host._s(300.0)
	inset.add_theme_stylebox_override("panel", host._box(Color("1d1436"), host._i(20), host._i(18), host._i(16), host.BORDER_SOFT))
	outer.add_child(inset)
	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	inset.add_child(scroll)
	var content_box:= VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", host._i(10))
	scroll.add_child(content_box)
	for entry in packet.get("entries", []):
		if entry is Dictionary:
			KeyholeFeedScript.render(content_box, entry, Callable(host, "_s"), Callable(host, "_fi"), host._bubble_max())
	KeyholeFeedScript.render(content_box, {"type": "divider", "label": host._t("keyhole.pack_end", "— akhir paket —")}, Callable(host, "_s"), Callable(host, "_fi"), host._bubble_max())
	var composer:= PanelContainer.new()
	composer.add_theme_stylebox_override("panel", host._box(Color("241842"), host._i(22), host._i(16), host._i(11), host.BORDER))
	outer.add_child(composer)
	var crow:= HBoxContainer.new()
	crow.add_theme_constant_override("separation", host._i(9))
	composer.add_child(crow)
	crow.add_child(KeyholeStyle.icon_rect("lock-keyhole", host._s(16.0), host.AMBER))
	var ctext:= Label.new()
	ctext.text = host._t("keyhole.readonly_note", "Mirror hanya-baca — tidak bisa membalas dari sini")
	ctext.add_theme_font_size_override("font_size", host._fs(12, 16))
	ctext.add_theme_color_override("font_color", host.MUTED)
	# Desktop native sempit (504 px): catatan bisa melewati baris composer.
	if not host.phone_layout:
		ctext.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ctext.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crow.add_child(ctext)
