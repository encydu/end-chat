class_name SlutifyScreen
extends PanelContainer

const MusicPlayerScript = preload("res://src/services/music_player.gd")
const MusicLibraryScript = preload("res://src/domain/music_library.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

const BG:= Color("0d0913")
const SURFACE:= Color("17121f")
const ELEVATED:= Color("201928")
const INK:= Color("f4f0f7")
const MUTED:= Color("a49bb0")
const FAINT:= Color("8a8295")
const ACCENT:= Color("ff2e88")
const ACCENT_SOFT:= Color(1.0, 0.18, 0.533, 0.16)
const STROKE:= Color(1, 1, 1, 0.07)

# Below this width the now-playing card and the track list stack so both keep readable
# columns instead of squeezing the track rows into a few characters.
const STACK_BELOW:= 640.0
const ROW_TEXT_MIN:= 120.0
const LIST_MIN_WIDTH:= 244.0
const NOW_COLUMN_WIDTH:= 320.0

var _scale:= 1.0
var _compact:= false
var _built:= false
var _split: BoxContainer
var _now_column: VBoxContainer
var _cover: MusicCover
var _now_title: Label
var _now_artist: Label
var _seek: HSlider
var _seek_held:= false
var _elapsed: Label
var _total: Label
var _play_icon: OsIcon
var _play_button: Button
var _has_track:= false
var _shuffle_button: Button
var _repeat_button: Button
var _repeat_icon: OsIcon
var _volume: HSlider
var _list: VBoxContainer
var _list_scroll: ScrollContainer
var _list_panel: PanelContainer
var _empty: Control

var _rows: Dictionary = {}
var _shown_id:= ""

func setup(_engine: StoryEngine = null) -> void:
	if not _built: _build()
	refresh()

func set_compact_layout(compact: bool) -> void:
	_compact = compact
	_scale = 1.6 if compact else 1.0
	if _built: _rebuild()

func refresh() -> void:
	if not _built: _build()
	_refresh_now()
	_refresh_rows()

func _ready() -> void:
	if not _built: _build()
	var player:= MusicPlayerScript.instance()
	if player != null:

		player.refresh_library()
		if not player.changed.is_connected(refresh): player.changed.connect(refresh)
	refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_process()
	elif what == NOTIFICATION_RESIZED:
		_apply_layout()

func _update_process() -> void:
	set_process(_has_track and is_visible_in_tree())

func _process(_delta: float) -> void:
	var player:= MusicPlayerScript.instance()
	if player == null or _seek == null: return
	var total:= player.duration()
	if not _seek_held:
		_seek.max_value = maxf(total, 0.001)
		_seek.value = clampf(player.position(), 0.0, _seek.max_value)
	_elapsed.text = MusicPlayerScript.format_time(player.position())
	_total.text = MusicPlayerScript.format_time(total)

func _rebuild() -> void:
	for child in get_children(): child.queue_free()
	_rows.clear()
	_built = false
	_build()
	refresh()

func _build() -> void:
	_built = true
	add_theme_stylebox_override("panel", _panel(BG, 0))
	var outer:= ScrollContainer.new()
	outer.name = "PageScroll"
	outer.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(outer)
	var margin:= UiKit.pad_all(outer, int(round(20 * _scale)))
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var root:= UiKit.column(margin, int(round(16 * _scale)))
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL

	root.add_child(_build_header())

	_split = VBoxContainer.new() if _compact else HBoxContainer.new()
	_split.add_theme_constant_override("separation", int(round(16 * _scale)))
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(_split)

	_now_column = _build_now_playing()
	_split.add_child(_now_column)
	_split.add_child(_build_list())
	_apply_layout()

func _apply_layout() -> void:
	if _split == null: return
	var stacked:= _compact or size.x < STACK_BELOW
	if stacked != (_split is VBoxContainer):
		_reorient_split(stacked)
	if _now_column != null:
		_now_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL if stacked else Control.SIZE_FILL
		_now_column.custom_minimum_size = Vector2(0.0, 0.0) if stacked else Vector2(NOW_COLUMN_WIDTH * _scale, 0.0)
	if _list_panel != null:
		_list_panel.custom_minimum_size.x = 0.0 if stacked else LIST_MIN_WIDTH * _scale

# BoxContainer reads its orientation from the concrete HBox/VBox class, so swapping
# the two columns for rows means rebuilding the container around the same children.
func _reorient_split(stacked: bool) -> void:
	var board:= _split.get_parent() as Container
	if board == null: return
	var index:= _split.get_index()
	var next: BoxContainer = VBoxContainer.new() if stacked else HBoxContainer.new()
	next.add_theme_constant_override("separation", int(round(16 * _scale)))
	next.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for child in [_now_column, _list_panel]:
		if child == null or child.get_parent() != _split: continue
		_split.remove_child(child)
		next.add_child(child)
	board.remove_child(_split)
	_split.queue_free()
	board.add_child(next)
	board.move_child(next, index)
	_split = next

func _build_header() -> Control:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", int(round(12 * _scale)))

	var mark:= OsIcon.create("music", 28.0 * _scale, ACCENT)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(mark)

	var title:= UiKit.plain_label("Slutify", int(round(26 * _scale)), INK)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(title)

	var count:= MusicLibraryScript.size()
	var caption:= UiKit.plain_label(
		TextCatalog.ui_text("music.track_count", "%d tracks") % count if count != 1 else TextCatalog.ui_text("music.track_count_one", "%d track") % count,
		int(round(13 * _scale)), FAINT)
	caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	return row

func _build_now_playing() -> VBoxContainer:
	var card:= VBoxContainer.new()
	card.add_theme_constant_override("separation", int(round(14 * _scale)))
	if _compact:
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var panel:= PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel(SURFACE, int(round(16 * _scale))))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_child(panel)

	var inner:= UiKit.column(UiKit.pad_all(panel, int(round(16 * _scale))), int(round(12 * _scale)))

	var art_size:= (150.0 if _compact else 288.0) * (1.0 if not _compact else _scale)
	var art_holder:= CenterContainer.new()
	inner.add_child(art_holder)
	_cover = MusicCover.new()
	_cover.custom_minimum_size = Vector2(art_size, art_size)
	art_holder.add_child(_cover)

	_now_title = UiKit.centered_label("", int(round(19 * _scale)), INK)
	_now_title.clip_text = true
	_now_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inner.add_child(_now_title)

	_now_artist = UiKit.centered_label("", int(round(13 * _scale)), MUTED)
	_now_artist.clip_text = true
	_now_artist.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inner.add_child(_now_artist)

	_seek = _make_slider(0.0, 1.0, 0.01)
	_seek.drag_started.connect( func() -> void: _seek_held = true)
	_seek.drag_ended.connect( func(changed_value: bool) -> void:
		_seek_held = false
		if changed_value: _act( func(p: MusicPlayer) -> void: p.seek_to(_seek.value)))
	inner.add_child(_seek)

	var times:= HBoxContainer.new()
	inner.add_child(times)
	_elapsed = UiKit.plain_label("0:00", int(round(11 * _scale)), FAINT)
	times.add_child(_elapsed)
	times.add_child(UiKit.plain_label("", int(round(11 * _scale)), FAINT))
	times.get_child(1).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_total = UiKit.plain_label("0:00", int(round(11 * _scale)), FAINT)
	times.add_child(_total)

	var controls:= HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", int(round(10 * _scale)))
	inner.add_child(controls)

	_shuffle_button = _make_round("shuffle", TextCatalog.ui_text("music.shuffle", "Shuffle"), 0.82,
		func() -> void: _act( func(p: MusicPlayer) -> void: p.set_shuffle( not p.shuffle())))
	controls.add_child(_shuffle_button)
	controls.add_child(_make_round("previous", TextCatalog.ui_text("music.previous", "Previous"), 1.0,
		func() -> void: _act( func(p: MusicPlayer) -> void: p.previous())))
	_play_button = _make_round("play", TextCatalog.ui_text("music.play", "Play"), 1.35,
		func() -> void: _act( func(p: MusicPlayer) -> void: p.toggle()), true)
	_play_icon = _play_button.get_meta("icon") as OsIcon
	controls.add_child(_play_button)
	controls.add_child(_make_round("next", TextCatalog.ui_text("music.next", "Next"), 1.0,
		func() -> void: _act( func(p: MusicPlayer) -> void: p.next())))
	_repeat_button = _make_round("repeat", TextCatalog.ui_text("music.repeat", "Repeat"), 0.82,
		func() -> void: _act( func(p: MusicPlayer) -> void: p.cycle_repeat()))
	_repeat_icon = _repeat_button.get_meta("icon") as OsIcon
	controls.add_child(_repeat_button)

	var volume_row:= HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", int(round(8 * _scale)))
	inner.add_child(volume_row)
	volume_row.add_child(OsIcon.create("volume", 14.0 * _scale, FAINT))
	_volume = _make_slider(0.0, 1.0, 0.02)
	_volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume.value_changed.connect( func(value: float) -> void:
		var player:= MusicPlayerScript.instance()
		if player != null and not is_equal_approx(player.volume(), value): player.set_volume(value))
	volume_row.add_child(_volume)
	return card

func _build_list() -> Control:
	var panel:= PanelContainer.new()
	_list_panel = panel
	panel.add_theme_stylebox_override("panel", _panel(SURFACE, int(round(16 * _scale))))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _compact: panel.custom_minimum_size = Vector2(0.0, 320.0 * _scale)

	var column:= UiKit.column(UiKit.pad_all(panel, int(round(12 * _scale))), int(round(8 * _scale)))
	column.add_child(UiKit.plain_label(TextCatalog.ui_text("music.library", "Library"), int(round(13 * _scale)), MUTED))

	_list_scroll = UiKit.scroll(column)
	_list_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", int(round(4 * _scale)))
	_list_scroll.add_child(_list)

	_empty = _build_empty()
	column.add_child(_empty)
	return panel

func _build_empty() -> Control:
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", int(round(6 * _scale)))
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(UiKit.centered_label(TextCatalog.ui_text("music.empty_title", "The library is empty"), int(round(15 * _scale)), INK))
	var hint_text:= TextCatalog.ui_text("music.empty_hint", "Drop your audio files into the game's assets/audio/music folder, then restart it. mp3, ogg and wav are read. A file named “Artist - Title” shows both.")
	if not OS.has_feature("editor"): hint_text = TextCatalog.ui_text("music.empty_hint_short", "Add files in Slutify")
	var hint:= UiKit.wrapped_label(hint_text, int(round(12 * _scale)), FAINT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	return column

func _refresh_now() -> void:
	var player:= MusicPlayerScript.instance()
	var track: Dictionary = player.current() if player != null else {}
	var empty:= MusicLibraryScript.is_empty()

	_now_column.visible = not empty
	_empty.visible = empty
	if _list_scroll != null: _list_scroll.visible = not empty
	if empty:
		_has_track = false
		_update_process()
		return

	var id:= str(track.get("id", ""))
	_cover.track_id = id
	if track.is_empty():
		_now_title.text = TextCatalog.ui_text("music.nothing_playing", "Nothing playing")
		_now_artist.text = TextCatalog.ui_text("music.pick_a_track", "Pick a track in Slutify")
	else:
		_now_title.text = str(track.get("title", ""))
		var artist:= str(track.get("artist", ""))
		_now_artist.text = artist if not artist.is_empty() else TextCatalog.ui_text("music.unknown_artist", "Unknown artist")

	var playing:= player != null and player.is_playing()
	_play_icon.kind = "pause" if playing else "play"
	_play_button.tooltip_text = TextCatalog.ui_text("music.pause", "Pause") if playing else TextCatalog.ui_text("music.play", "Play")
	_seek.editable = not track.is_empty()
	if player != null:
		_shuffle_button.modulate = Color(1, 1, 1, 1.0 if player.shuffle() else 0.5)
		_repeat_icon.kind = "repeat_one" if player.repeat_mode() == MusicPlayerScript.Repeat.ONE else "repeat"
		_repeat_button.modulate = Color(1, 1, 1, 0.5 if player.repeat_mode() == MusicPlayerScript.Repeat.OFF else 1.0)
		if not _volume.has_focus(): _volume.set_value_no_signal(player.volume())
	_has_track = not track.is_empty()
	_update_process()

func _refresh_rows() -> void:
	var tracks:= MusicLibraryScript.tracks()
	if _rows.size() != tracks.size():
		UiKit.clear(_list)
		_rows.clear()

		_shown_id = ""
		for index in range(tracks.size()):
			var row:= _make_row(index, tracks[index])
			_list.add_child(row)
			_rows[str(tracks[index]["id"])] = row
	var player:= MusicPlayerScript.instance()
	var current_id: String = player.current_id() if player != null else ""
	if current_id == _shown_id: return
	_shown_id = current_id
	for id in _rows:
		var row: Button = _rows[id]
		var active:= str(id) == current_id
		row.add_theme_stylebox_override("normal", _panel(ACCENT_SOFT if active else Color(0, 0, 0, 0), int(round(9 * _scale))))
		var mark: Control = row.get_meta("mark")
		mark.visible = active
		var label: Label = row.get_meta("title")
		label.add_theme_color_override("font_color", ACCENT if active else INK)

func _make_row(index: int, track: Dictionary) -> Button:
	var button:= Button.new()
	var row_height:= 46.0
	if _compact: row_height = maxf(row_height, PhoneTheme.TOUCH_MIN / _scale)
	button.custom_minimum_size = Vector2(0.0, row_height * _scale)
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("focus", _focus_style(9 * _scale))
	button.add_theme_stylebox_override("normal", _panel(Color(0, 0, 0, 0), int(round(9 * _scale))))
	button.add_theme_stylebox_override("hover", _panel(ELEVATED, int(round(9 * _scale))))
	button.add_theme_stylebox_override("pressed", _panel(ELEVATED, int(round(9 * _scale))))
	var track_id:= str(track["id"])
	button.pressed.connect( func() -> void: _act( func(p: MusicPlayer) -> void: p.play_track(track_id)))

	var row:= HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", int(round(10 * _scale)))
	OsTheme.full_rect(row)
	row.offset_left = 10.0 * _scale
	row.offset_right = -10.0 * _scale
	button.add_child(row)

	var art:= MusicCover.new()
	art.track_id = track_id
	art.custom_minimum_size = Vector2(32.0 * _scale, 32.0 * _scale)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art)

	var text:= VBoxContainer.new()
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_theme_constant_override("separation", 0)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text.custom_minimum_size = Vector2(ROW_TEXT_MIN * _scale, 0.0)
	row.add_child(text)

	var title:= UiKit.plain_label(str(track["title"]), int(round(13 * _scale)), INK)
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(title)

	var artist:= str(track.get("artist", ""))
	var caption:= UiKit.plain_label(artist if not artist.is_empty() else TextCatalog.ui_text("music.unknown_artist", "Unknown artist"), int(round(13 * _scale)), FAINT)
	caption.clip_text = true
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(caption)

	var mark:= OsIcon.create("dot", 10.0 * _scale, ACCENT)
	mark.visible = false
	row.add_child(mark)

	var number:= UiKit.plain_label("%d" % (index + 1), int(round(13 * _scale)), FAINT)
	number.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(number)

	button.set_meta("mark", mark)
	button.set_meta("title", title)
	return button

func _act(action: Callable) -> void:
	var player:= MusicPlayerScript.instance()
	if player == null: return
	action.call(player)
	refresh()

func _make_slider(minimum: float, maximum: float, step: float) -> HSlider:
	var slider:= HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step
	slider.focus_mode = Control.FOCUS_ALL
	var slider_height:= 18.0
	if _compact: slider_height = maxf(slider_height, PhoneTheme.TOUCH_MIN / _scale)
	slider.custom_minimum_size = Vector2(0.0, slider_height * _scale)
	slider.add_theme_stylebox_override("focus", _focus_style(4))

	var groove:= _panel(Color(1, 1, 1, 0.14), 3)
	groove.set_content_margin_all(2.0 * _scale)
	var filled:= _panel(ACCENT, 3)
	filled.set_content_margin_all(2.0 * _scale)
	slider.add_theme_stylebox_override("slider", groove)
	slider.add_theme_stylebox_override("grabber_area", filled)
	slider.add_theme_stylebox_override("grabber_area_highlight", filled)
	return slider

func _make_round(icon_kind: String, tooltip: String, scale: float, action: Callable, filled: bool = false) -> Button:
	var button:= Button.new()
	var box:= 38.0 * scale
	if _compact: box = maxf(box, PhoneTheme.TOUCH_MIN / _scale)
	box *= _scale
	button.custom_minimum_size = Vector2(box, box)
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("focus", _focus_style(box * 0.5))
	var base:= ACCENT if filled else Color(1, 1, 1, 0.06)
	var hover:= ACCENT.lightened(0.12) if filled else Color(1, 1, 1, 0.14)
	button.add_theme_stylebox_override("normal", _panel(base, int(round(box * 0.5))))
	button.add_theme_stylebox_override("hover", _panel(hover, int(round(box * 0.5))))
	button.add_theme_stylebox_override("pressed", _panel(hover, int(round(box * 0.5))))
	button.pressed.connect(action)

	var icon:= OsIcon.create(icon_kind, box * 0.46, BG if filled else INK)
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(icon)
	button.set_meta("icon", icon)
	return button

func _focus_style(radius: float) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(int(round(radius)))
	return style

func _panel(color: Color, radius: int) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	if radius > 0 and color.a > 0.2:
		style.border_color = STROKE
		style.set_border_width_all(1)
	return style
