class_name MusicMiniPlayer
extends VBoxContainer

const MusicPlayerScript = preload("res://src/services/music_player.gd")
const MusicLibraryScript = preload("res://src/domain/music_library.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

var _ink:= Color.WHITE
var _dim:= Color(1, 1, 1, 0.6)
var _faint:= Color(1, 1, 1, 0.35)
var _accent:= Color(1, 1, 1)
var _title_size:= 12
var _label_size:= 11
var _touch:= 26.0

var _title: Label
var _subtitle: Label
var _progress: ProgressBar
var _play_icon: OsIcon
var _play_button: Button
var _buttons: Array[Button] = []
var _has_track:= false

static func create(palette: Dictionary) -> MusicMiniPlayer:
	var player:= MusicMiniPlayer.new()
	player._ink = palette.get("ink", player._ink)
	player._dim = palette.get("dim", player._dim)
	player._faint = palette.get("faint", player._faint)
	player._accent = palette.get("accent", player._accent)
	player._title_size = int(palette.get("title_size", player._title_size))
	player._label_size = int(palette.get("label_size", player._label_size))
	player._touch = float(palette.get("touch", player._touch))
	return player

func _ready() -> void:
	add_theme_constant_override("separation", int(round(_touch * 0.22)))
	_build()
	var player:= MusicPlayerScript.instance()
	if player != null and not player.changed.is_connected(refresh):
		player.changed.connect(refresh)
	refresh()

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_process()

func _update_process() -> void:
	set_process(_has_track and is_visible_in_tree())

func _process(_delta: float) -> void:

	var player:= MusicPlayerScript.instance()
	if player == null or _progress == null: return
	var total:= player.duration()
	_progress.value = clampf(player.position() / total, 0.0, 1.0) if total > 0.0 else 0.0

func _build() -> void:
	var head:= HBoxContainer.new()
	head.add_theme_constant_override("separation", int(round(_touch * 0.3)))
	add_child(head)

	var glyph:= OsIcon.create("music", _touch * 0.62, _accent)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(glyph)

	var text:= VBoxContainer.new()
	text.add_theme_constant_override("separation", 1)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(text)

	_title = _clipped("", _title_size, _ink)
	text.add_child(_title)
	_subtitle = _clipped("", _label_size, _faint)
	text.add_child(_subtitle)

	_progress = ProgressBar.new()
	_progress.show_percentage = false
	_progress.min_value = 0.0
	_progress.max_value = 1.0
	_progress.custom_minimum_size = Vector2(0.0, maxf(_touch * 0.09, 3.0))
	_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress.add_theme_stylebox_override("background", _bar_style(Color(_ink, 0.14)))
	_progress.add_theme_stylebox_override("fill", _bar_style(_accent))
	add_child(_progress)

	var controls:= HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	controls.add_theme_constant_override("separation", int(round(_touch * 0.26)))
	add_child(controls)

	controls.add_child(_make_button("previous", TextCatalog.ui_text("music.previous", "Previous"), func() -> void: _act( func(p: MusicPlayer) -> void: p.previous())))
	_play_button = _make_button("play", TextCatalog.ui_text("music.play", "Play"), func() -> void: _act( func(p: MusicPlayer) -> void: p.toggle()), 1.18)
	_play_icon = _play_button.get_meta("icon") as OsIcon
	controls.add_child(_play_button)
	controls.add_child(_make_button("next", TextCatalog.ui_text("music.next", "Next"), func() -> void: _act( func(p: MusicPlayer) -> void: p.next())))

func refresh() -> void:
	if _title == null: return
	var player:= MusicPlayerScript.instance()
	var track: Dictionary = player.current() if player != null else {}
	var empty:= MusicLibraryScript.is_empty()

	if empty:
		_title.text = TextCatalog.ui_text("music.empty_short", "No tracks")
		_subtitle.text = TextCatalog.ui_text("music.empty_hint_short", "Add files in Slutify")
	elif track.is_empty():
		_title.text = TextCatalog.ui_text("music.nothing_playing", "Nothing playing")
		_subtitle.text = TextCatalog.ui_text("music.pick_a_track", "Pick a track in Slutify")
	else:
		_title.text = str(track.get("title", ""))
		var artist:= str(track.get("artist", ""))
		var known:= not artist.is_empty()
		_subtitle.text = artist if known else TextCatalog.ui_text("music.unknown_artist", "Unknown artist")
		_subtitle.add_theme_color_override("font_color", _dim if known else _faint)

	var playing:= player != null and player.is_playing()
	if _play_icon != null:
		_play_icon.kind = "pause" if playing else "play"
		_play_icon.color = _accent if playing else _ink
	_play_button.tooltip_text = TextCatalog.ui_text("music.pause", "Pause") if playing else TextCatalog.ui_text("music.play", "Play")
	_progress.visible = not track.is_empty()
	for button in _buttons:
		button.disabled = empty
		button.modulate.a = 0.45 if empty else 1.0
	_has_track = not track.is_empty()
	_update_process()

func _act(action: Callable) -> void:
	var player:= MusicPlayerScript.instance()
	if player == null: return
	action.call(player)
	refresh()

func _make_button(icon_kind: String, tooltip: String, action: Callable, scale: float = 1.0) -> Button:
	var button:= Button.new()
	var box:= _touch * scale
	button.custom_minimum_size = Vector2(box, box)
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_ALL
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", _round_style(Color(_ink, 0.06), box * 0.5))
	button.add_theme_stylebox_override("focus", _focus_style(box * 0.5))
	button.add_theme_stylebox_override("hover", _round_style(Color(_ink, 0.14), box * 0.5))
	button.add_theme_stylebox_override("pressed", _round_style(Color(_ink, 0.2), box * 0.5))
	button.add_theme_stylebox_override("disabled", _round_style(Color(_ink, 0.03), box * 0.5))
	button.pressed.connect(action)

	var icon:= OsIcon.create(icon_kind, box * 0.5, _ink)
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(icon)
	button.set_meta("icon", icon)
	_buttons.append(button)
	return button

func _clipped(text: String, font_size: int, color: Color) -> Label:
	var label:= Label.new()
	label.text = text
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _focus_style(radius: float) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = _accent
	style.set_border_width_all(2)
	style.set_corner_radius_all(int(round(radius)))
	return style

func _bar_style(color: Color) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	return style

func _round_style(color: Color, radius: float) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(int(round(radius)))
	return style
