extends SceneTree

# Legibility + overflow probe for NovaCasino (roulette + blackjack) and the Playtest
# quest selector (tester_jump_screen).
#
# Headless. It emulates the desktop shell pane geometry from
# `src/shell/desktop/os_window.gd` (`_apply_content_scale` / `_layout_pane`):
#   - native screens (meta `desktop_native_layout`): content scale 1.0
#   - other screens: content scale clamp(host.y / 1920, 0.30, 0.62)
# and the project root stretch (`project.godot`: canvas_items 1600x1000, aspect expand).
#
# `--baseline=1` reproduces the pre-change behaviour for comparison: root stretch
# active (canvas_items 1600x1000 on a screen-sized root) and every screen treated as
# non-native. `--baseline=0` (default) is the after-change world: root stretch
# disabled for desktop and native screens at content scale 1.0.
#
# Usage:
#   godot --headless --path . --script res://tools/probe_casino_playtest_legibility.gd -- \
#       --apps=novacasino,playtest --scenarios=default,min,1366,phone \
#       --locales=id,en,es,fr,pt_br --baseline=0 --out=probe.json --details=1

const RepoScript = preload("res://src/domain/story_repository.gd")
const EngineScript = preload("res://src/domain/story_engine.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")
const NovaCoinScript = preload("res://src/services/nova_coin.gd")
const NovaCasinoScript = preload("res://src/services/nova_casino.gd")
const NovaBlackjackScript = preload("res://src/services/nova_blackjack.gd")
const NovaCasinoScreenScript = preload("res://src/apps/nova_casino_screen.gd")
const TesterJumpScreenScript = preload("res://src/apps/tester_jump_screen.gd")

const SHELL_DESIGN_HEIGHT:= 1920.0
const SHELL_SCALE_MIN:= 0.3
const SHELL_SCALE_MAX:= 0.62
const ROOT_DESIGN:= Vector2(1600, 1000)
const TOP_H:= 42.0
const DOCK_RESERVE:= 94.0
const TITLE_H:= 44.0
const GUTTER:= 7.0
const PHONE_HOME:= Vector2i(500, 1000)
const PHONE_DESIGN:= Vector2i(1080, 2144)
const PREVIEW_PHONE_RATIO:= 500.0 / 1080.0

const APPS:= {
	"novacasino": {
		"size": Vector2(1020, 940), "min": Vector2(560, 640),
		"views": ["lobby", "roulette", "roulette_bets", "blackjack_idle", "blackjack_playing", "blackjack_split", "blackjack_result"],
	},
	"playtest": {
		"size": Vector2(900, 920), "min": Vector2(520, 620),
		"views": ["selector"],
	},
}
const LOCALES:= ["id", "en", "es", "fr", "pt_br"]
const SCENARIOS:= ["default", "min", "1366", "phone"]
const TOL:= 2.0

var _opt:= {"apps": "novacasino,playtest", "baseline": "0", "scenarios": "", "locales": "", "views": "", "out": "", "details": "1", "native": ""}
var _engine_svc = null
var _coin = null
var _casino_svc = null
var _blackjack_svc = null
var _rows: Array = []
var _metas: Array = []
var _agg: Dictionary = {}
var _totals:= {"scenarios": 0, "below": 0, "severe": 0, "below12": 0, "overflow": 0, "btn_over": 0, "clipped": 0}

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var kv:= arg.substr(2).split("=", true, 1)
			var key:= kv[0]
			if _opt.has(key):
				_opt[key] = kv[1] if kv.size() > 1 else "1"
	call_deferred("_run")

func _list(value: String) -> Array:
	var out: Array = []
	for item in value.split(",", false):
		out.append(item.strip_edges())
	return out

func _run() -> void:
	var apps: Array = _list(_opt["apps"])
	var locales: Array = _list(_opt["locales"]) if str(_opt["locales"]) != "" else LOCALES.duplicate()
	var scenarios: Array = _list(_opt["scenarios"]) if str(_opt["scenarios"]) != "" else SCENARIOS.duplicate()
	var baseline:= str(_opt["baseline"]) == "1"
	for app in apps:
		await _prepare_services(app)
		var views: Array = _list(_opt["views"]) if str(_opt["views"]) != "" else APPS[app]["views"].duplicate()
		for scenario in scenarios:
			for locale in locales:
				for view in views:
					await _run_scenario(app, scenario, locale, view, baseline)
		_teardown_services()
	print("TOTAL scenarios=%d below_target=%d severe=%d below12=%d overflow=%d btn_text_over=%d clipped=%d" % [
		int(_totals.scenarios), int(_totals.below), int(_totals.severe), int(_totals.below12), int(_totals.overflow), int(_totals.btn_over), int(_totals.clipped)])
	if str(_opt["out"]) != "":
		var doc:= {"options": _opt, "metas": _metas, "agg": _agg, "totals": _totals, "rows": _rows}
		var file:= FileAccess.open(str(_opt["out"]), FileAccess.WRITE)
		if file != null:
			file.store_string(JSON.stringify(doc))
			file.close()
			print("WROTE ", _opt["out"])
	quit(0)

# ---------------------------------------------------------------- services

func _prepare_services(app: String) -> void:
	_teardown_services()
	if app == "playtest":
		var repo: StoryRepository = RepoScript.new()
		repo.load_story("lucia_pilihan_sendiri")
		var built: StoryEngine = EngineScript.new(repo)
		_engine_svc = built
		Engine.set_meta("ec_story_engine", built)
		return
	_coin = NovaCoinScript.new()
	_coin.name = "ProbeCoin"
	root.add_child(_coin)
	_coin.balance = 12500
	_coin.linked = true
	_coin.holder = "probe"
	_casino_svc = NovaCasinoScript.new()
	_casino_svc.name = "ProbeCasino"
	_casino_svc.coin = _coin
	root.add_child(_casino_svc)
	_casino_svc.balance = _coin.balance
	_blackjack_svc = NovaBlackjackScript.new()
	_blackjack_svc.name = "ProbeBlackjack"
	_blackjack_svc.coin = _coin
	root.add_child(_blackjack_svc)
	_blackjack_svc.balance = _coin.balance

func _teardown_services() -> void:
	if _coin != null and is_instance_valid(_coin):
		_coin.queue_free()
	if _casino_svc != null and is_instance_valid(_casino_svc):
		_casino_svc.queue_free()
	if _blackjack_svc != null and is_instance_valid(_blackjack_svc):
		_blackjack_svc.queue_free()
	_coin = null
	_casino_svc = null
	_blackjack_svc = null
	_engine_svc = null

func _reset_services(app: String) -> void:
	if app == "novacasino":
		if _casino_svc != null:
			_casino_svc.history = []
			_casino_svc.spinning = false
			_casino_svc.balance = _coin.balance
		if _blackjack_svc != null:
			_blackjack_svc.hand = {}
			_blackjack_svc.history = []
			_blackjack_svc.busy = false
			_blackjack_svc.balance = _coin.balance

# ---------------------------------------------------------------- geometry

func _geom(app: String, scenario: String) -> Dictionary:
	var cat: Dictionary = APPS[app]
	if scenario == "phone":
		return {"phone": true, "screen": Vector2(PHONE_DESIGN), "window": Vector2(PHONE_HOME), "host": Vector2(PHONE_DESIGN)}
	var screen_size:= Vector2(1320, 960)
	if scenario == "1366":
		screen_size = Vector2(1366, 768)
	var work_h: float = screen_size.y - TOP_H - DOCK_RESERVE
	var desired: Vector2 = cat["size"]
	var minimum: Vector2 = cat["min"]
	var win:= Vector2.ZERO
	if scenario == "min":
		win = minimum
	else:
		win = Vector2(
			clampf(desired.x, minimum.x, screen_size.x - 24.0),
			clampf(desired.y, minimum.y, work_h - 24.0))
	var host:= Vector2(win.x - 2.0 - GUTTER * 2.0, win.y - 2.0 - TITLE_H - GUTTER)
	return {"phone": false, "screen": screen_size, "window": win, "host": host}

# ---------------------------------------------------------------- mounting

func _new_screen(app: String) -> Control:
	if app == "novacasino":
		return NovaCasinoScreenScript.new()
	return TesterJumpScreenScript.new()

func _attach(app: String, screen: Control, compact: bool) -> void:
	match app:
		"novacasino":
			screen.casino = _casino_svc
			screen.blackjack = _blackjack_svc
			screen.coin = _coin
			screen.set_compact_layout(compact)
			screen.setup(_engine_svc)
			screen.refresh()
		_:
			screen.set_compact_layout(compact)
			screen.setup(_engine_svc)
			screen.refresh()

func _ui_scale_of(screen: Control) -> float:
	if screen.has_method("_ui"):
		return float(screen.call("_ui"))
	if screen.has_method("_ui_scale"):
		return float(screen.call("_ui_scale"))
	return 1.0

func _frames(count: int) -> void:
	for _i in range(count):
		await process_frame

func _run_scenario(app: String, scenario: String, locale: String, view: String, baseline: bool) -> void:
	_reset_services(app)
	UiPreferences.set_language_id(locale)
	var geom:= _geom(app, scenario)
	var phone: bool = geom["phone"]
	var holder: Control
	var screen: Control = _new_screen(app)
	var cs:= 1.0
	var root_scale:= 1.0
	var logical:= Vector2.ZERO
	var native:= false
	if phone:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.content_scale_size = PHONE_DESIGN
		root.size = PHONE_HOME
		logical = Vector2(PHONE_DESIGN)
		root_scale = PREVIEW_PHONE_RATIO
		holder = Control.new()
		holder.name = "ProbePhone"
		root.add_child(holder)
		holder.add_child(screen)
		screen.position = Vector2.ZERO
		screen.size = logical
		_attach(app, screen, true)
	else:
		var host: Vector2 = geom["host"]
		if baseline:
			# Pre-change world: project root stretch active on a screen-sized root.
			root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			root.content_scale_size = Vector2i(ROOT_DESIGN)
			root.size = Vector2i(geom["screen"])
			root_scale = minf(float(geom["screen"].x) / ROOT_DESIGN.x, float(geom["screen"].y) / ROOT_DESIGN.y)
			cs = clampf(host.y / SHELL_DESIGN_HEIGHT, SHELL_SCALE_MIN, SHELL_SCALE_MAX)
			native = false
		else:
			root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
			root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
			root.size = Vector2i(host.round())
			root_scale = 1.0
			native = bool(screen.get_meta("desktop_native_layout", false))
			if str(_opt["native"]) != "":
				native = str(_opt["native"]) == "1"
			cs = 1.0 if native else clampf(host.y / SHELL_DESIGN_HEIGHT, SHELL_SCALE_MIN, SHELL_SCALE_MAX)
		var maxw:= 3600.0 if screen.has_method("get_max_logical_width") else 2200.0
		logical = Vector2(minf(host.x / cs, maxw), host.y / cs)
		holder = Control.new()
		holder.name = "ProbeSlot"
		holder.scale = Vector2(cs, cs)
		holder.size = logical
		root.add_child(holder)
		holder.add_child(screen)
		screen.position = Vector2.ZERO
		screen.size = logical
		_attach(app, screen, false)
	await _prepare_view(app, screen, view)
	await _frames(8)
	var meta:= {
		"app": app, "scenario": scenario, "locale": locale, "view": view, "baseline": baseline,
		"native": native, "content_scale": cs, "content_scale_mode": ("canvas_items" if baseline or phone else "disabled"),
		"root_scale": root_scale, "window": geom["window"], "screen": geom["screen"], "host": geom["host"],
		"logical": logical, "phone": phone, "ui_scale": _ui_scale_of(screen),
	}
	_metas.append(meta)
	var before_rows:= _rows.size()
	_collect(screen, screen, null, false, meta)
	_aggregate(meta, before_rows)
	holder.queue_free()
	await _frames(2)

func _prepare_view(app: String, screen: Control, view: String) -> void:
	if app != "novacasino" or view == "lobby":
		return
	if view == "roulette" or view == "roulette_bets":
		screen.call("_show_view", "roulette", false)
		if view == "roulette_bets":
			screen.set("_bets", {"straight:17": 50, "red": 100})
			screen.call("_refresh_board")
		await _frames(4)
		return
	if view.begins_with("blackjack"):
		screen.call("_show_view", "blackjack", false)
		await _frames(3)
		await _prepare_blackjack(screen, view)

func _hand_view(mode: String) -> Dictionary:
	match mode:
		"blackjack_playing":
			return {"round": "probe1", "state": "playing", "active": 0, "stake": 50, "payout": 0, "balance": 12500,
				"hands": [{"cards": ["AS", "KH"], "bet": 50, "doubled": false, "split": false, "locked": false, "can": ["hit", "stand"]}],
				"dealer": {"cards": ["9S", "7H"], "hidden": 1}}
		"blackjack_split":
			return {"round": "probe2", "state": "playing", "active": 0, "stake": 100, "payout": 0, "balance": 12500,
				"hands": [
					{"cards": ["8S", "8H", "3D"], "bet": 50, "doubled": false, "split": true, "locked": false, "can": ["hit", "stand"]},
					{"cards": ["8C", "KH", "5S"], "bet": 50, "doubled": false, "split": true, "locked": true, "can": []}],
				"dealer": {"cards": ["9S", "7H"], "hidden": 1}}
		"blackjack_result":
			return {"round": "probe3", "state": "done", "active": 0, "stake": 100, "payout": 200, "balance": 12600,
				"hands": [
					{"cards": ["TS", "KH"], "bet": 50, "doubled": false, "split": true, "locked": false, "can": [], "outcome": "win", "bust": false},
					{"cards": ["8C", "7H", "9D"], "bet": 50, "doubled": false, "split": true, "locked": false, "can": [], "outcome": "win", "bust": false}],
				"dealer": {"cards": ["9S", "7H", "2D"], "hidden": 0}}
	return {}

func _prepare_blackjack(screen: Control, view: String) -> void:
	var bj = screen.get("blackjack")
	var table = screen.get("_blackjack_view")
	if bj == null or table == null:
		return
	var hv:= _hand_view(view)
	bj.hand = hv
	if not hv.is_empty():
		bj._refresh_hand()
	if table.has_method("_load_saved_state"):
		table.set("_state_loaded", true)
	table.set("_presenting", false)
	table.set("_bet", 65 if view == "blackjack_idle" else int(hv.get("stake", 0)))
	table.set("_notice", "")
	table.call("_sync_hands")
	if view == "blackjack_result":
		table.call("_announce", bj.hand)
	table.set("_presenting", false)
	table.call("_refresh_all")
	await _frames(4)
	table.call("_refresh_all")

# ---------------------------------------------------------------- measuring

func _local_rect(screen: Control, node: Control) -> Rect2:
	var inv:= screen.get_global_transform().affine_inverse()
	var gr:= node.get_global_rect()
	var p1: Vector2 = inv * gr.position
	var p2: Vector2 = inv * gr.end
	return Rect2(p1, p2 - p1)

func _in_scroll(node: Node) -> bool:
	var current:= node.get_parent()
	while current != null:
		if current is ScrollContainer:
			return true
		current = current.get_parent()
	return false

func _role_of(node: Control, design: float) -> String:
	if node is Button:
		return "button"
	var n:= str(node.name)
	var pn:= ""
	if node.get_parent() != null:
		pn = str(node.get_parent().name)
	if n.contains("Badge") or n.contains("badge") or pn.contains("HandBadge") or pn.contains("CoinBadge"):
		return "badge"
	if design >= 21.5:
		return "title"
	if design >= 16.5:
		return "heading"
	if design >= 12.4:
		return "body"
	return "caption"

func _target_for(role: String) -> float:
	# Wave B (B3) desktop floors: title 22, heading 17, body 13, button 14,
	# badge 16, caption/rules 12. A3's earlier probe floors were looser
	# (20/16/13/13/11); the wave-B numbers are the acceptance bar here.
	match role:
		"title": return 22.0
		"heading": return 17.0
		"body": return 13.0
		"button": return 14.0
		"badge": return 16.0
		_: return 12.0

func _collect(screen: Control, node: Node, parent_control: Control, in_scroll: bool, meta: Dictionary) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node != screen and node is Control:
		var c:= node as Control
		if c.modulate.a <= 0.001:
			return
	if node is Label or node is Button:
		_measure_node(screen, node as Control, parent_control, in_scroll, meta)
	var next_parent:= parent_control
	var next_scroll:= in_scroll
	if node is Control and node != screen:
		next_parent = node as Control
		if node is ScrollContainer:
			next_scroll = true
	for child in node.get_children():
		_collect(screen, child, next_parent, next_scroll, meta)

func _measure_node(screen: Control, node: Control, parent_control: Control, in_scroll: bool, meta: Dictionary) -> void:
	var cs: float = meta["content_scale"]
	var root_scale: float = meta["root_scale"]
	var phone: bool = meta["phone"]
	var ui_scale: float = meta["ui_scale"]
	var text:= ""
	var kind:= "Label"
	var fs:= 16
	var font: Font = null
	var autowrap:= 0
	var clip:= false
	var overrun:= 0
	if node is Label:
		var l:= node as Label
		text = l.text
		fs = l.get_theme_font_size("font_size")
		font = l.get_theme_font("font")
		autowrap = int(l.autowrap_mode)
		clip = l.clip_text
		overrun = int(l.text_overrun_behavior)
	else:
		kind = "Button"
		var b:= node as Button
		text = b.text
		fs = b.get_theme_font_size("font_size")
		font = b.get_theme_font("font")
		autowrap = int(b.autowrap_mode)
		clip = b.clip_text
		overrun = int(b.text_overrun_behavior)
	if text.strip_edges().is_empty():
		return
	var tw:= 0.0
	if font != null:
		tw = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var design:= float(fs) / maxf(ui_scale, 0.001)
	var role:= _role_of(node, design)
	# Effective pixels: host/render pixels first (what A3 reported as "design x cs"),
	# then what the monitor shows once the project root stretch is applied.
	var eff:= float(fs) * (1.0 if phone else cs)
	var eff_window:= eff * root_scale
	var eff_preview:= float(fs) * PREVIEW_PHONE_RATIO if phone else eff_window
	var need:= _target_for(role)
	var below:= eff < need - 0.01
	var severe:= eff < need * 0.75
	var flags: Array = []
	if below:
		flags.append("LOW_FONT")
	var size_x:= node.size.x
	var min_x:= node.get_combined_minimum_size().x
	var lines:= 0
	var vlines:= 0
	if node is Label:
		var l2:= node as Label
		lines = int(l2.get_line_count())
		vlines = int(l2.get_visible_line_count())
	var lr:= _local_rect(screen, node)
	var sr:= Rect2(Vector2.ZERO, screen.size)
	if lr.position.x < -TOL or lr.end.x > sr.end.x + TOL:
		flags.append("SCREEN_OUT_X")
	if not in_scroll and (lr.position.y < -TOL or lr.end.y > sr.end.y + TOL):
		flags.append("SCREEN_OUT_Y")
	if parent_control != null and parent_control != screen and not (parent_control is ScrollContainer):
		var pr:= _local_rect(screen, parent_control)
		if lr.position.x < pr.position.x - TOL or lr.end.x > pr.end.x + TOL:
			flags.append("PARENT_OUT_X")
		if not in_scroll and (lr.position.y < pr.position.y - TOL or lr.end.y > pr.end.y + TOL):
			flags.append("PARENT_OUT_Y")
	var text_over:= false
	if node is Button:
		if tw > 0.0:
			var sb:= node.get_theme_stylebox("normal")
			var mw:= sb.get_minimum_size().x if sb != null else 0.0
			if autowrap != 0:
				var inner:= size_x - mw
				if inner <= 0.0 or font == null:
					flags.append("BTN_TEXT_OVERFLOW")
					text_over = true
				else:
					var wrapped:= font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, inner, fs)
					if wrapped.x > inner + 1.0 or wrapped.y > node.size.y + 1.0:
						flags.append("BTN_TEXT_OVERFLOW")
						text_over = true
			elif tw + mw > size_x + 1.0 or min_x > size_x + 1.0:
				flags.append("BTN_TEXT_OVERFLOW")
				text_over = true
			if clip and tw + mw > size_x + 0.5:
				flags.append("BTN_CLIPPED")
	else:
		if autowrap == 0:
			if tw > size_x + 1.0:
				flags.append("TEXT_OVERFLOW")
				text_over = true
				if clip:
					flags.append("CLIPPED")
		elif lines > 0 and vlines > 0 and lines > vlines:
			flags.append("CLIP_LINES")
			text_over = true
		if node.get_combined_minimum_size().y > node.size.y + 1.0 and vlines > 0 and lines > vlines:
			if not flags.has("CLIP_LINES"):
				flags.append("CLIP_LINES")
				text_over = true
	var row:= {
		"kind": kind, "name": str(node.name), "text": text.substr(0, 90),
		"role": role, "font_size": fs, "design_fs": design,
		"eff_px": eff, "eff_window_px": eff_window, "eff_preview_px": eff_preview,
		"autowrap": autowrap, "clip": clip, "overrun": overrun,
		"min_x": min_x, "size_x": size_x, "size_y": node.size.y, "text_w": tw,
		"lines": lines, "vlines": vlines, "rect": [lr.position.x, lr.position.y, lr.size.x, lr.size.y],
		"below_target": below, "severe": severe, "flags": flags,
		"app": meta["app"], "scenario": meta["scenario"], "locale": meta["locale"], "view": meta["view"],
		"baseline": meta["baseline"], "native": meta["native"], "content_scale": cs, "root_scale": root_scale,
		"phone": phone, "ui_scale": ui_scale,
	}
	_rows.append(row)
	if text_over:
		_totals.btn_over += 1
	if flags.has("CLIP_LINES") or flags.has("CLIPPED"):
		_totals.clipped += 1
	# Controls inside screen bounds (containers included).
	for node2 in _visible_controls(screen):
		_bounds_controls(screen, node2, meta)

func _visible_controls(screen: Control) -> Array:
	var out: Array = []
	var stack: Array = [screen]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is Control and n != screen and (n as Control).is_visible_in_tree():
			out.append(n)
	return out

func _bounds_controls(screen: Control, control: Control, meta: Dictionary) -> void:
	if not meta.has("_bounds_done"):
		meta["_bounds_done"] = {}
	var seen: Dictionary = meta["_bounds_done"]
	if seen.has(control):
		return
	seen[control] = true
	var row:= {
		"kind": "Control", "name": str(control.name), "text": "", "role": "container",
		"font_size": 0, "design_fs": 0.0, "eff_px": 0.0, "eff_window_px": 0.0, "eff_preview_px": 0.0,
		"autowrap": 0, "clip": bool(control.clip_contents), "overrun": 0,
		"min_x": control.get_combined_minimum_size().x, "size_x": control.size.x, "size_y": control.size.y, "text_w": 0.0,
		"lines": 0, "vlines": 0, "rect": [], "below_target": false, "severe": false, "flags": [],
		"app": meta["app"], "scenario": meta["scenario"], "locale": meta["locale"], "view": meta["view"],
		"baseline": meta["baseline"], "native": meta["native"], "content_scale": meta["content_scale"], "root_scale": meta["root_scale"],
		"phone": meta["phone"], "ui_scale": meta["ui_scale"],
	}
	var lr:= _local_rect(screen, control)
	row["rect"] = [lr.position.x, lr.position.y, lr.size.x, lr.size.y]
	var sr:= Rect2(Vector2.ZERO, screen.size)
	var scroll:= _scroll_ancestor(control)
	if lr.position.x < -TOL or lr.end.x > sr.end.x + TOL:
		row["flags"].append("SCREEN_OUT_X")
	if scroll == null and (lr.position.y < -TOL or lr.end.y > sr.end.y + TOL):
		row["flags"].append("SCREEN_OUT_Y")
	if scroll != null:
		var srect:= _local_rect(screen, scroll)
		if lr.position.x < srect.position.x - TOL or lr.end.x > srect.end.x + TOL:
			row["flags"].append("SCROLL_OUT_X")
	_rows.append(row)

func _scroll_ancestor(control: Control) -> ScrollContainer:
	var current:= control.get_parent()
	while current != null:
		if current is ScrollContainer:
			return current as ScrollContainer
		current = current.get_parent()
	return null

# ---------------------------------------------------------------- aggregate

const FLAG_KEYS:= ["SCREEN_OUT_X", "SCREEN_OUT_Y", "PARENT_OUT_X", "PARENT_OUT_Y", "SCROLL_OUT_X", "TEXT_OVERFLOW", "CLIPPED", "CLIP_LINES", "BTN_TEXT_OVERFLOW", "BTN_CLIPPED", "LOW_FONT"]

func _aggregate(meta: Dictionary, from_row: int) -> void:
	var key:= "%s|%s|%s|%s" % [meta["app"], meta["scenario"], meta["locale"], meta["view"]]
	var entry:= {"nodes": 0, "labels": 0, "buttons": 0, "controls": 0, "below_target": 0, "severe": 0, "below12": 0,
		"roles": {}, "flags": {}, "min_eff": 9999.0, "samples": []}
	for i in range(from_row, _rows.size()):
		var r: Dictionary = _rows[i]
		if str(r["kind"]) == "Control":
			entry["controls"] += 1
		else:
			entry["nodes"] += 1
			if str(r["kind"]) == "Label": entry["labels"] += 1
			else: entry["buttons"] += 1
			var role:= str(r["role"])
			if not entry["roles"].has(role):
				entry["roles"][role] = {"count": 0, "min": 9999.0, "max": 0.0, "below": 0}
			var rr: Dictionary = entry["roles"][role]
			rr["count"] += 1
			rr["min"] = minf(float(rr["min"]), float(r["eff_px"]))
			rr["max"] = maxf(float(rr["max"]), float(r["eff_px"]))
			entry["min_eff"] = minf(float(entry["min_eff"]), float(r["eff_px"]))
			if bool(r["below_target"]):
				rr["below"] += 1
				entry["below_target"] += 1
				if entry["samples"].size() < 4:
					entry["samples"].append("%s=%s(%s)" % [role, str(r["text"]).substr(0, 24), str(r["name"])])
			if bool(r["severe"]):
				entry["severe"] += 1
			if float(r["eff_px"]) < 12.0:
				entry["below12"] += 1
		for flag in r["flags"]:
			entry["flags"][flag] = int(entry["flags"].get(flag, 0)) + 1
	_agg[key] = entry
	var f: Dictionary = entry["flags"]
	_totals.scenarios += 1
	_totals.below += int(entry["below_target"])
	_totals.severe += int(entry["severe"])
	_totals.below12 += int(entry["below12"])
	_totals.overflow += int(f.get("SCREEN_OUT_X", 0)) + int(f.get("SCREEN_OUT_Y", 0)) + int(f.get("PARENT_OUT_X", 0)) + int(f.get("PARENT_OUT_Y", 0)) + int(f.get("SCROLL_OUT_X", 0)) + int(f.get("TEXT_OVERFLOW", 0)) + int(f.get("BTN_TEXT_OVERFLOW", 0))
	_totals.clipped += int(f.get("CLIP_LINES", 0)) + int(f.get("CLIPPED", 0))
	_totals.btn_over += int(f.get("BTN_TEXT_OVERFLOW", 0))
	if str(_opt["details"]) == "0":
		return
	var role_bits: Array = []
	for role in ["title", "heading", "body", "caption", "badge", "button"]:
		if entry["roles"].has(role):
			var rr2: Dictionary = entry["roles"][role]
			role_bits.append("%s=%.2f-%.2f(%d,%dbelow)" % [role, float(rr2["min"]), float(rr2["max"]), int(rr2["count"]), int(rr2["below"])])
	var flag_bits: Array = []
	for fk in FLAG_KEYS:
		if f.has(fk):
			flag_bits.append("%s=%d" % [fk, int(f[fk])])
	print("AGG %s|%s|%s|%s native=%s cs=%.4f root=%.4f logical=%dx%d ui=%.3f nodes=%d(b%d/l%d/c%d) below=%d severe=%d below12=%d | %s | flags[%s]" % [
		meta["app"], meta["scenario"], meta["locale"], meta["view"], str(meta["native"]), meta["content_scale"], meta["root_scale"],
		int(round(meta["logical"].x)), int(round(meta["logical"].y)), meta["ui_scale"],
		int(entry["nodes"]), int(entry["buttons"]), int(entry["labels"]), int(entry["controls"]),
		int(entry["below_target"]), int(entry["severe"]), int(entry["below12"]),
		", ".join(role_bits), ", ".join(flag_bits)]);
	if str(_opt["details"]) == "2":
		for i in range(from_row, _rows.size()):
			var r2: Dictionary = _rows[i]
			if not r2["flags"].is_empty() or bool(r2["below_target"]):
				print("  ROW %s|%s|%s|%s kind=%s node=%s fs=%d eff=%.2f win=%.2f role=%s autowrap=%d clip=%s min_x=%.1f size=%.1fx%.1f text_w=%.1f lines=%d/%d flags=%s text='%s'" % [
					r2["app"], r2["scenario"], r2["locale"], r2["view"], r2["kind"], r2["name"], int(r2["font_size"]),
					float(r2["eff_px"]), float(r2["eff_window_px"]), r2["role"], int(r2["autowrap"]), str(r2["clip"]),
					float(r2["min_x"]), float(r2["size_x"]), float(r2["size_y"]), float(r2["text_w"]), int(r2["lines"]), int(r2["vlines"]),
					",".join(r2["flags"]), str(r2["text"]).substr(0, 44)])
