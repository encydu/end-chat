class_name OsAppAppearance
extends Node




const COLORS: = {
	"0e0a17": "140d21", "0f0a1c": "140d21", "0e0a1b": "140d21", 
	"0b0b0d": "140d21", "111114": "140d21", "140e21": "1b122b", 
	"181819": "140d21", "18181a": "140d21", 
	"212225": "231631", "1b1c1f": "140d21", 
	"120e1c": "140d21", "12141c": "140d21", "0b0810": "140d21", 
	"0d0913": "140d21", "17121f": "20152f", "140f24": "20152f", 
	"1b1e2a": "281c3b", "151319": "140d21", "a9adc4": "bcb0d1", 
	"151518": "20152f", "1a1330": "281c3b", "1b1430": "281c3b", 
	"1a1428": "281c3b", "1d1531": "231631", "181128": "221731", 
	"161027": "1f142d", "241a42": "38244e", "241a3f": "38244e", 
	"241b3b": "302044", "232326": "2c1d3e", "2c2149": "3b2851", 
	"303036": "3b2851", "3a3a42": "4c3565", "2a2a2e": "3e2a56", 
	"332552": "4c3565", "322551": "48305f", "34343a": "4c3565", 
	"4a4a52": "654883", "35353a": "4c3565", 
	"7c4dff": "9563f5", "5b34c7": "6b3bc8", "a882ff": "c7aaff", 
	"ede9f7": "f5efff", "f2eefc": "f5efff", "f4f0f7": "f5efff", 
	"9c93b8": "bcb0d1", "a49bb0": "bcb0d1", "98989f": "bcb0d1", 
	"6f6690": "9181aa", "6b637a": "9181aa", "8e8e98": "ac98c6", 
}

var _root: Control
var _tracked: Dictionary = {}
var _pending: Dictionary = {}
var _applying: = false
var palette_only: = false
var seasonal_only: = false
var skip_shells: = false
var excluded_roots: Array[Node] = []

func attach(screen: Control) -> void :
	detach()
	_root = screen
	DesktopAppearanceSettings.events.changed.connect(_palette_changed)
	get_tree().node_added.connect(_on_node_added)
	_track_branch(screen)
	_flush()

func detach() -> void :
	if DesktopAppearanceSettings.events.changed.is_connected(_palette_changed):
		DesktopAppearanceSettings.events.changed.disconnect(_palette_changed)
	if is_inside_tree() and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	_applying = true
	for record in _tracked.values():
		var control: Control = record.node.get_ref()
		if not is_instance_valid(control): continue
		var callback: Callable = record.callback
		if control.theme_changed.is_connected(callback): control.theme_changed.disconnect(callback)
		if control.tree_exiting.is_connected(record.exiting): control.tree_exiting.disconnect(record.exiting)
		for property in record.original:

			if control.get(property) == record.applied.get(property):
				control.set(property, record.original[property])
		if control is ChatWallpaper:
			control._wash = null
			control.queue_redraw()
	_tracked.clear()
	_pending.clear()
	_root = null
	_applying = false
	set_process(false)

func _exit_tree() -> void :
	detach()

func _on_node_added(node: Node) -> void :
	if _root != null and (node == _root or _root.is_ancestor_of(node)) and not _excluded(node):
		_track_branch(node)

func _excluded(node: Node) -> bool:
	for branch in excluded_roots:
		if is_instance_valid(branch) and (node == branch or branch.is_ancestor_of(node)): return true
	var current: = node
	while current != null:
		if skip_shells and current != _root and (current is OsDesktopShell or current is PhoneShell or current is DesktopSurface): return true
		if current.has_meta("desktop_keep_palette"): return true
		if current == _root: break
		current = current.get_parent()
	return false

func _palette_changed() -> void :
	if is_instance_valid(_root): attach(_root)

func _track_branch(node: Node) -> void :
	if _excluded(node): return
	if node is Control:
		var id: = node.get_instance_id()
		if not _tracked.has(id):
			var callback: = _queue.bind(id)
			var exiting: = _forget.bind(id)
			_tracked[id] = {"node": weakref(node), "original": {}, "applied": {}, "callback": callback, "exiting": exiting}
			node.theme_changed.connect(callback)
			node.tree_exiting.connect(exiting)
			_queue(id)
	for child in node.get_children(true): _track_branch(child)

func _forget(id: int) -> void :
	if not _tracked.has(id): return
	var record: Dictionary = _tracked[id]
	var control: Control = record.node.get_ref()
	if is_instance_valid(control):
		control.theme_changed.disconnect(record.callback)
		control.tree_exiting.disconnect(record.exiting)
		for property in record.original:
			if control.get(property) == record.applied.get(property):
				control.set(property, record.original[property])
	_tracked.erase(id)
	_pending.erase(id)

func _queue(id: int) -> void :
	if _applying: return
	_pending[id] = true
	set_process(true)

func _process(_delta: float) -> void :
	_flush()

func _flush() -> void :
	_applying = true
	for id in _pending:
		var control: Control = _tracked[id].node.get_ref()
		if not is_instance_valid(control):
			_tracked.erase(id)
			continue
		if _root != null and (control == _root or _root.is_ancestor_of(control)):
			_apply(control, _tracked[id])
	_pending.clear()
	_applying = false
	set_process(false)

func _put(control: Control, record: Dictionary, property: String, value: Variant) -> void :
	var current: Variant = control.get(property)
	if current == value: return
	if not record.applied.has(property) or current != record.applied[property]:
		record.original[property] = current
	record.applied[property] = value
	control.set(property, value)

static func color(value: Color) -> Color:
	var hex: = value.to_html(false)
	return DesktopAppearanceSettings.color(Color(Color(COLORS[hex]), value.a) if COLORS.has(hex) else value)

func _color(value: Color) -> Color:
	if seasonal_only: return HalloweenTheme.color(value) if HalloweenTheme.enabled() else value
	return DesktopAppearanceSettings.color(value) if palette_only else color(value)

func _background(value: Color) -> Color:
	if seasonal_only:
		var mapped: = _color(value)
		if mapped != value and value.a >= 0.5:
			while mapped.srgb_to_linear().get_luminance() > 0.18: mapped = mapped.darkened(0.05)
		return mapped
	var hex: = value.to_html(false)
	var base: = Color(Color(COLORS[hex]), value.a) if not palette_only and COLORS.has(hex) else value
	return DesktopAppearanceSettings.background_color(base)

func _apply(control: Control, record: Dictionary) -> void :
	if seasonal_only and not HalloweenTheme.enabled(): return
	if control is TextureRect:
		_put(control, record, "texture", HalloweenTheme.texture(control.texture))
	elif control is Button:
		_put(control, record, "icon", HalloweenTheme.texture(control.icon))
	for property in control.get_property_list():
		var key: String = property.name
		if key.begins_with("theme_override_colors/"):
			var original: Variant = control.get(key)
			if original is Color: _put(control, record, key, _color(original))
		elif key.begins_with("theme_override_styles/"):
			var style: Variant = control.get(key)
			if style is StyleBoxFlat:
				var bg: = _background(style.bg_color)
				var border: = _color(style.border_color)
				if bg != style.bg_color or border != style.border_color:
					var copy: = style.duplicate() as StyleBoxFlat
					copy.bg_color = bg
					copy.border_color = border
					_put(control, record, key, copy)
	if control is ColorRect or control is ChatTail or control is OsIcon or control is PhoneGlyph:
		_put(control, record, "color", _color(control.color))
	if control is ChatWallpaper and HalloweenTheme.enabled():
		_put(control, record, "base", Color("171115"))
		_put(control, record, "glow", Color("513021"))
		control._wash = null
		control.queue_redraw()
	if palette_only: return
	if control is BaseButton:
		_put(control, record, "mouse_default_cursor_shape", Control.CURSOR_POINTING_HAND)

		if not control.disabled:
			_put(control, record, "focus_mode", Control.FOCUS_ALL)
		var focus: = OsTheme.flat(Color.TRANSPARENT, 8, 2, OsTheme.ACCENT_TEXT)
		_set_style(control, record, "focus", focus)
	if control is ScrollBar:
		var track: = OsTheme.flat(Color(1, 1, 1, 0.025), 4)
		track.content_margin_left = 7
		track.content_margin_top = 7
		_set_style(control, record, "scroll", track)
		_set_style(control, record, "grabber", OsTheme.flat(Color("60447f"), 4))
		_set_style(control, record, "grabber_highlight", OsTheme.flat(Color("9370b5"), 4))
		_set_style(control, record, "grabber_pressed", OsTheme.flat(OsTheme.ACCENT_TEXT, 4))
	if control is ChatWallpaper:
		_put(control, record, "base", color(Color("160d25")))
		_put(control, record, "glow", color(Color("39205b")))
		control._wash = null
		control.queue_redraw()

func _set_style(control: Control, record: Dictionary, key: String, style: StyleBoxFlat) -> void :
	style.bg_color = _background(style.bg_color)
	style.border_color = _color(style.border_color)
	var property: = "theme_override_styles/" + key

	if record.applied.has(property) and control.get(property) == record.applied[property]: return
	_put(control, record, property, style)
