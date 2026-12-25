extends RefCounted

# Builder widget & kartu samping KeyholeScreen (dipindah dari keyhole_screen.gd, perilaku sama).
# Semua fungsi statis menerima host (KeyholeScreen) sebagai parameter pertama.

static func _box(color: Color, radius: float, pad_x: float, pad_y: float, border: Color = Color(0, 0, 0, 0), border_width: int = 1) -> StyleBoxFlat:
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

static func _mark(host, size_px: float = 34.0) -> Control:
	var holder:= PanelContainer.new()
	holder.custom_minimum_size = Vector2(host._s(size_px), host._s(size_px))
	holder.add_theme_stylebox_override("panel", host._box(host.AMBER_SOFT, host._i(size_px * 0.5), host._i(6), host._i(6), host.AMBER_DIM))
	var icon = KeyholeStyle.art_rect("keyhole_icon", host._s(size_px * 0.92))
	icon.custom_minimum_size = Vector2(host._s(size_px * 0.92), host._s(size_px * 0.92))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(icon)
	return holder

static func _big_mark(host, size_px: float) -> Control:
	var holder:= PanelContainer.new()
	holder.custom_minimum_size = Vector2(host._s(size_px), host._s(size_px))
	holder.add_theme_stylebox_override("panel", host._box(host.ELEVATED, host._i(size_px * 0.5), host._i(10), host._i(10), host.BORDER))
	var icon = KeyholeStyle.art_rect("keyhole_icon", host._s(size_px * 0.92))
	icon.custom_minimum_size = Vector2(host._s(size_px * 0.92), host._s(size_px * 0.92))
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	holder.add_child(icon)
	return holder

# Bungkus empty state dalam scroll vertikal: di host pendek (504x527) kolom
# "New packet available" + Sync lebih tinggi dari panel; tanpa scroll teks
# tergambar di luar jendela.
static func _scroll_wrap(host, content: Control) -> ScrollContainer:
	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	scroll.add_child(content)
	return scroll

static func _build_top_header(host, parent: BoxContainer) -> void:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", host._i(10))
	parent.add_child(row)
	row.add_child(host._mark(46.0))
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", -host._i(2))
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	var title:= Label.new()
	title.text = host._t("keyhole.title", "KEYHOLE")
	title.add_theme_font_size_override("font_size", host._fs(25, 26))
	title.add_theme_color_override("font_color", host.TEXT)
	col.add_child(title)
	var sub_row:= HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", host._i(5))
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(sub_row)
	var dot:= PanelContainer.new()
	dot.custom_minimum_size = Vector2(host._s(7.0), host._s(7.0))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.add_theme_stylebox_override("panel", host._box(host.OK_COLOR, host._i(4), 0, 0))
	sub_row.add_child(dot)
	var sub:= Label.new()
	sub.text = host._t("keyhole.subtitle", "Mirror · Lucia's phone")
	sub.add_theme_font_size_override("font_size", host._fs(11, 14))
	sub.add_theme_color_override("font_color", host.MUTED)
	sub_row.add_child(sub)
	var spring:= Control.new()
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spring)
	var battery_row:= HBoxContainer.new()
	battery_row.add_theme_constant_override("separation", host._i(4))
	battery_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(battery_row)
	battery_row.add_child(KeyholeStyle.icon_rect("battery-medium", host._s(14.0), host.MUTED))
	host._battery_label = Label.new()
	host._battery_label.text = "%d%%" % host._battery
	host._battery_label.add_theme_font_override("font", KeyholeStyle.mono("medium"))
	host._battery_label.add_theme_font_size_override("font_size", host._fs(10, 14))
	host._battery_label.add_theme_color_override("font_color", host.MUTED)
	battery_row.add_child(host._battery_label)

static func _build_status_card(host, parent: BoxContainer) -> void:
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", host._box(Color("120b24"), host._i(18), host._i(14), host._i(12), host.BORDER))
	parent.add_child(card)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", host._i(6))
	card.add_child(col)
	var top:= HBoxContainer.new()
	top.add_theme_constant_override("separation", host._i(6))
	col.add_child(top)
	top.add_child(KeyholeStyle.icon_rect("eye", host._s(14.0), host.MUTED))
	host._suspicion_label = Label.new()
	host._suspicion_label.add_theme_font_size_override("font_size", host._fs(13, 16))
	top.add_child(host._suspicion_label)
	var spring:= Control.new()
	spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spring)
	# Desktop: pill status di baris sendiri karena teks terpanjang (fr 265 px
	# @14) tidak muat di samping label kecurigaan pada sidebar 350 px. Phone
	# tetap satu baris seperti semula supaya tata letaknya tidak bergeser.
	host._status_pill = PanelContainer.new()
	if host.phone_layout:
		top.add_child(host._status_pill)
	else:
		var pill_row:= HBoxContainer.new()
		pill_row.alignment = BoxContainer.ALIGNMENT_END
		col.add_child(pill_row)
		host._status_pill.size_flags_horizontal = Control.SIZE_SHRINK_END
		pill_row.add_child(host._status_pill)
	host._status_label = Label.new()
	host._status_label.add_theme_font_size_override("font_size", host._fs(10, 13))
	host._status_pill.add_child(host._status_label)
	host._suspicion_bar = ProgressBar.new()
	host._suspicion_bar.min_value = 0
	host._suspicion_bar.max_value = 100
	host._suspicion_bar.show_percentage = false
	host._suspicion_bar.custom_minimum_size.y = host._s(8.0)
	host._suspicion_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(host._suspicion_bar)
	host._refresh_status(true)

static func _build_activity_card(host, parent: BoxContainer) -> void:
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", host._box(Color("120b24"), host._i(18), host._i(14), host._i(12), host.BORDER_SOFT))
	parent.add_child(card)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", host._i(8))
	card.add_child(col)
	var head:= Label.new()
	head.text = host._t("keyhole.mirror_activity", "AKTIVITAS MIRROR")
	head.add_theme_font_size_override("font_size", host._fs(10, 14))
	head.add_theme_color_override("font_color", host.AMBER)
	col.add_child(head)
	var activity_rows:= [
		[host._t("keyhole.source", "Sumber"), host._t("keyhole.source_value", "HP Lucia · 412")],
		[host._t("keyhole.last_sync", "Sinkron terakhir"), host._t("keyhole.just_now", "Baru saja")],
		[host._t("keyhole.mode", "Mode"), host._t("keyhole.mode_readonly", "Hanya-baca")]
	]
	for pair in activity_rows:
		var row:= HBoxContainer.new()
		col.add_child(row)
		var k:= Label.new()
		k.text = pair[0]
		k.add_theme_font_size_override("font_size", host._fs(11, 14))
		k.add_theme_color_override("font_color", host.MUTED)
		row.add_child(k)
		var spring:= Control.new()
		spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spring)
		var v:= Label.new()
		v.text = pair[1]
		v.add_theme_font_size_override("font_size", host._fs(11, 14))
		v.add_theme_color_override("font_color", Color("d8cff2"))
		row.add_child(v)

static func _build_side_tip(host, parent: BoxContainer) -> void:
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", host._box(Color("120b24"), host._i(18), host._i(14), host._i(14), host.BORDER))
	parent.add_child(card)
	var col:= VBoxContainer.new()
	col.add_theme_constant_override("separation", host._i(10))
	card.add_child(col)
	var head:= HBoxContainer.new()
	head.add_theme_constant_override("separation", host._i(11))
	col.add_child(head)
	var frame:= PanelContainer.new()
	frame.clip_contents = true
	frame.custom_minimum_size = Vector2(host._s(54.0), host._s(54.0))
	frame.add_theme_stylebox_override("panel", host._box(host.ELEVATED, host._i(14), 0, 0, host.AMBER))
	var profile:= TextureRect.new()
	if ResourceLoader.exists("res://content/stories/lucia_pilihan_sendiri/media/lucia_profile.png"):
		profile.texture = load("res://content/stories/lucia_pilihan_sendiri/media/lucia_profile.png")
	profile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	profile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	profile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(profile)
	head.add_child(frame)
	var who:= VBoxContainer.new()
	who.add_theme_constant_override("separation", host._i(1))
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(who)
	var name_label:= Label.new()
	name_label.text = host._t("keyhole.name_lucia", "Lucia")
	name_label.add_theme_font_size_override("font_size", host._fs(16, 20))
	name_label.add_theme_color_override("font_color", host.TEXT)
	who.add_child(name_label)
	var where:= Label.new()
	where.text = host._t("keyhole.unit_active", "Unit 412 · mirror aktif")
	where.add_theme_font_size_override("font_size", host._fs(11, 14))
	where.add_theme_color_override("font_color", host.MUTED)
	who.add_child(where)
	var line:= ColorRect.new()
	line.color = host.BORDER_SOFT
	line.custom_minimum_size.y = 1
	col.add_child(line)
	var read_count:= 0
	for packet in host._packets:
		if host._is_read(packet): read_count += 1
	var stats:= Label.new()
	stats.text = host._t("keyhole.packets_read", "Paket terbaca  %d / %d") % [read_count, host._packets.size()]
	stats.add_theme_font_size_override("font_size", host._fs(12, 14))
	stats.add_theme_color_override("font_color", Color("d8cff2"))
	col.add_child(stats)
	var tip:= Label.new()
	tip.text = host._t("keyhole.tap_open", "Unlocked packets open instantly.")
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", host._fs(11, 14))
	tip.add_theme_color_override("font_color", host.MUTED)
	col.add_child(tip)
