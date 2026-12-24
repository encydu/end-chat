extends SceneTree
## NovaShop legibility + PullSheet overflow probe (Fase B / writer B4).
##
## Run with Godot 4.7.2, isolated APPDATA:
##   scan (headless):
##     godot --headless --path <worktree> -s tools/probe_novashop_legibility.gd -- \
##       --mode=scan --all=1 --stretch=off --out=<json>
##   screenshot (windowed):
##     godot --path <worktree> -s tools/probe_novashop_legibility.gd -- \
##       --mode=shot --scenario=default --locale=fr --view=space --stretch=off --shot=<png>
##
## Desktop root stretch (project.godot: viewport 1600x1000, canvas_items, expand):
##   --stretch=on   emulates the current project: root CANVAS_ITEMS 1600x1000 EXPAND
##                  at the physical screen size (1320x960 -> x0.8250, 1366x768 -> x0.7683).
##                  This is the "before" measurement (root stretch active).
##   --stretch=off  mirrors Opsi A: root.content_scale_mode = CONTENT_SCALE_MODE_DISABLED,
##                  1 design px = 1 physical px. This is the "after" measurement.
## Phone always uses the compact canvas (1080x2144) previewed at 500x1000, as before.
##
## Effective size = font_size * shell content scale (1.0 for the native NovaShop screen)
## * root stretch factor. Targets (captain, Fase B): title >=20, heading >=16,
## body >=13, button >=13, caption/badge >=11.

const CoinScript = preload("res://src/services/nova_coin.gd")
const ShopScript = preload("res://src/services/nova_shop.gd")
const ScreenScript = preload("res://src/apps/nova_shop_screen.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const CATALOG := {"size": Vector2(1180, 900), "min": Vector2(640, 620)}
const LOCALES := ["id", "en", "es", "fr", "pt_br"]
const SCENARIOS := ["default", "min", "1366", "phone"]
const VIEWS := ["home", "space", "lucia"]
const TOP_H := 42.0
const DOCK_RESERVE := 94.0
const TITLE_H := 44.0
const GUTTER := 7.0
const PHONE_DESIGN := Vector2(1080, 2144)
const PHONE_PREVIEW := Vector2(500, 1000)
const PREVIEW_RATIO := 500.0 / 1080.0
const BASE_VIEWPORT := Vector2(1600, 1000)
const RAIL_W := 256.0
const SHEET_MARGIN := 16.0

var opt := {"mode": "scan", "scenario": "default", "locale": "id", "view": "space", "stretch": "off",
	"out": "", "shot": "", "all": "0", "locales": "", "scenarios": "", "views": "", "free": "0"}
var coin = null
var shop = null
var rows: Array = []
var findings: Array = []
var sheet_checks: Array = []
var meta_rows: Array = []
var _run_factor := 1.0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--"):
			var kv := arg.substr(2).split("=", true, 1)
			var key := kv[0]
			var value := kv[1] if kv.size() > 1 else "1"
			if opt.has(key):
				opt[key] = value
	call_deferred("_run")

func _run() -> void:
	await process_frame
	_services()
	if str(opt["mode"]) == "shot":
		await _shot()
	elif str(opt["mode"]) == "resize":
		await _resize_test()
	else:
		await _scan()
	quit()

func _services() -> void:
	UiPreferences.set_language_id("id")
	coin = CoinScript.new()
	coin.name = "ProbeCoin"
	root.add_child(coin)
	coin.balance = 12500
	coin.linked = true
	coin.holder = "probe"
	shop = ShopScript.new()
	shop.name = "ProbeShop"
	shop.coin = coin
	root.add_child(shop)
	shop.balance = coin.balance
	shop.linked = true
	shop.reachable = true
	shop.free_available = str(opt["free"]) == "1"

func _geom(scenario: String) -> Dictionary:
	if scenario == "phone":
		return {"phone": true, "screen": PHONE_DESIGN, "window": PHONE_PREVIEW, "host": PHONE_DESIGN}
	var screen_size := Vector2(1320, 960)
	if scenario == "1366":
		screen_size = Vector2(1366, 768)
	var work_h: float = screen_size.y - TOP_H - DOCK_RESERVE
	var win := Vector2.ZERO
	if scenario == "min":
		win = CATALOG["min"]
	else:
		win = Vector2(
			clampf(CATALOG["size"].x, CATALOG["min"].x, screen_size.x - 24.0),
			clampf(CATALOG["size"].y, CATALOG["min"].y, work_h - 24.0))
	var host := Vector2(win.x - 2.0 - GUTTER * 2.0, win.y - 2.0 - TITLE_H - GUTTER)
	return {"phone": false, "window": win, "screen": screen_size, "host": host}

func _root_factor(geom: Dictionary) -> float:
	if bool(geom["phone"]) or str(opt["stretch"]) == "off":
		return 1.0
	var scr: Vector2 = geom["screen"]
	return minf(scr.x / BASE_VIEWPORT.x, scr.y / BASE_VIEWPORT.y)

func _configure_root(geom: Dictionary, render: bool) -> void:
	if bool(geom["phone"]):
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.content_scale_size = Vector2i(int(PHONE_DESIGN.x), int(PHONE_DESIGN.y))
		if render:
			root.size = Vector2i(int(PHONE_PREVIEW.x), int(PHONE_PREVIEW.y))
		return
	if str(opt["stretch"]) == "off":
		# Opsi A: desktop root stretch disabled, 1 design px = 1 physical px.
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		if render:
			var host: Vector2 = geom["host"]
			root.size = Vector2i(int(round(host.x)), int(round(host.y)))
		return
	# Before: project root stretch active (canvas_items, 1600x1000, expand) at screen size.
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	root.content_scale_size = Vector2i(int(BASE_VIEWPORT.x), int(BASE_VIEWPORT.y))
	if render:
		var scr: Vector2 = geom["screen"]
		root.size = Vector2i(int(round(scr.x)), int(round(scr.y)))

func _frames(count: int) -> void:
	for _i in range(count):
		await process_frame

func _attach(screen: Control, parent: Node, logical: Vector2, compact: bool) -> void:
	parent.add_child(screen)
	screen.size = logical
	screen.position = Vector2.ZERO
	screen.set("external_card_opener", Callable())
	screen.shop = shop
	screen.coin = coin
	screen.set_compact_layout(compact)
	screen.setup(null)
	screen.refresh()

func _build(scenario: String, locale: String, view: String) -> Dictionary:
	UiPreferences.set_language_id(locale)
	var geom := _geom(scenario)
	var phone: bool = bool(geom["phone"])
	_run_factor = _root_factor(geom)
	_configure_root(geom, false)
	var logical: Vector2 = geom["host"] if not phone else PHONE_DESIGN
	var holder := Control.new()
	holder.name = "ProbePhoneHolder" if phone else "ProbeDesktopSlot"
	holder.size = logical
	holder.position = Vector2.ZERO
	root.add_child(holder)
	var screen: Control = ScreenScript.new()
	_attach(screen, holder, logical, phone)
	await _prepare_view(screen, view)
	await _frames(8)
	var meta := {
		"scenario": scenario, "locale": locale, "view": view, "phone": phone,
		"stretch": "phone" if phone else str(opt["stretch"]),
		"window": geom["window"], "screen_size": geom["screen"], "host": geom["host"],
		"logical": logical, "content_scale": 1.0, "root_factor": _run_factor,
		"ui_scale": float(screen.call("_ui_scale")), "free": str(opt["free"]) == "1",
	}
	return {"screen": screen, "holder": holder, "meta": meta}

func _prepare_view(screen: Control, view: String) -> void:
	if view == "home":
		return
	screen.call("open_space", "lucia" if view == "lucia" else "all")
	await _frames(6)
	await create_timer(1.4).timeout
	await _frames(10)

# ---------------------------------------------------------------- scan

func _scan() -> void:
	var out_path: String = str(opt["out"])
	var all := str(opt["all"]) == "1"
	var scenarios: Array = (str(opt["scenarios"]).split(",", false) if str(opt["scenarios"]) != "" else SCENARIOS) if all else [str(opt["scenario"])]
	var locales: Array = (str(opt["locales"]).split(",", false) if str(opt["locales"]) != "" else LOCALES) if all else [str(opt["locale"])]
	var views: Array = (str(opt["views"]).split(",", false) if str(opt["views"]) != "" else VIEWS) if all else [str(opt["view"])]
	for scenario in scenarios:
		for locale in locales:
			for view in views:
				var built := await _build(str(scenario), str(locale), str(view))
				var screen: Control = built["screen"]
				var meta: Dictionary = built["meta"]
				meta_rows.append(meta)
				var ctx := {"meta": meta, "sheet_rect": null, "sheet": null, "in_sheet": false, "sheet_owner": null}
				_collect(screen, screen, null, false, ctx)
				_sheet_probe(screen, meta)
				built["holder"].queue_free()
				await _frames(2)
				print("B4_SCAN done ", scenario, " ", locale, " ", view, " rows=", rows.size(), " findings=", findings.size())
	var doc := {
		"tool": "tools/probe_novashop_legibility.gd",
		"stretch": str(opt["stretch"]), "free": str(opt["free"]) == "1",
		"rows": rows, "findings": findings, "sheet_checks": sheet_checks, "meta": meta_rows,
		"stats": _stats(),
	}
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(doc))
		f.close()
		print("B4_SCAN wrote ", out_path)
	print("B4_STATS ", JSON.stringify(doc["stats"]))

func _stats() -> Dictionary:
	var out := {"runs": meta_rows.size(), "rows": 0, "findings": 0, "below": 0, "severe": 0,
		"sheet_rows": 0, "sheet_findings": 0, "flags": {}, "sheet_flags": {},
		"roles": {}, "sheet_checks_bad": 0}
	for row in rows:
		var r: Dictionary = row
		var m: Dictionary = r["meta"]
		out["rows"] = int(out["rows"]) + 1
		if bool(r["below_target"]):
			out["below"] = int(out["below"]) + 1
		if bool(r["severe"]):
			out["severe"] = int(out["severe"]) + 1
		var flags: Array = r["flags"]
		if not flags.is_empty():
			out["findings"] = int(out["findings"]) + 1
		for fl in flags:
			out["flags"][str(fl)] = int(out["flags"].get(str(fl), 0)) + 1
		if bool(r.get("in_sheet", false)):
			out["sheet_rows"] = int(out["sheet_rows"]) + 1
			if not flags.is_empty():
				out["sheet_findings"] = int(out["sheet_findings"]) + 1
			for fl in flags:
				out["sheet_flags"][str(fl)] = int(out["sheet_flags"].get(str(fl), 0)) + 1
		var scope := "phone" if bool(m["phone"]) else str(m["scenario"])
		var key := "%s|%s|%s" % [scope, str(m["locale"]), str(r["role"])]
		if not out["roles"].has(key):
			out["roles"][key] = {"count": 0, "below": 0, "severe": 0, "min_eff": 999.0, "max_eff": 0.0,
				"min_preview": 999.0, "max_preview": 0.0, "sheet": 0}
		var e: Dictionary = out["roles"][key]
		e["count"] = int(e["count"]) + 1
		e["min_eff"] = minf(float(e["min_eff"]), float(r["eff_px"]))
		e["max_eff"] = maxf(float(e["max_eff"]), float(r["eff_px"]))
		e["min_preview"] = minf(float(e["min_preview"]), float(r["eff_preview"]))
		e["max_preview"] = maxf(float(e["max_preview"]), float(r["eff_preview"]))
		if bool(r.get("in_sheet", false)):
			e["sheet"] = int(e["sheet"]) + 1
		if bool(r["below_target"]):
			e["below"] = int(e["below"]) + 1
		if bool(r["severe"]):
			e["severe"] = int(e["severe"]) + 1
	for c in sheet_checks:
		if not bool((c as Dictionary).get("ok", true)):
			out["sheet_checks_bad"] = int(out["sheet_checks_bad"]) + 1
	return out

func _rect_of(screen: Control, node: Control) -> Rect2:
	var inv := screen.get_global_transform().affine_inverse()
	var gr := node.get_global_rect()
	var p1: Vector2 = inv * gr.position
	var p2: Vector2 = inv * gr.end
	return Rect2(p1, p2 - p1)

func _find_sheet(screen: Control) -> Control:
	var stack: Array = [screen]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Control and str(n.name) == "PullSheet":
			return n as Control
		for ch in n.get_children():
			stack.append(ch)
	return null

func _collect(screen: Control, node: Node, parent_control: Control, in_sheet: bool, ctx: Dictionary) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node != screen and node is Control:
		var c := node as Control
		if c.modulate.a <= 0.0001:
			return
		if str(c.name) == "PullSheet":
			ctx["sheet"] = c
			ctx["sheet_rect"] = _rect_of(screen, c)
			in_sheet = true
	if node is Label or node is Button or node is RichTextLabel:
		_measure_node(screen, node as Control, parent_control, in_sheet, ctx)
	var next_parent := parent_control
	if node is Control and node != screen:
		next_parent = node as Control
	for child in node.get_children():
		_collect(screen, child, next_parent, in_sheet, ctx)

func _measure_node(screen: Control, node: Control, parent_control: Control, in_sheet: bool, ctx: Dictionary) -> void:
	var meta: Dictionary = ctx["meta"]
	var phone: bool = bool(meta["phone"])
	var ui_scale: float = float(meta["ui_scale"])
	var eff_factor: float = float(meta["root_factor"])
	var text := ""
	var kind := "Label"
	var fs := 16
	var f: Font = null
	var autowrap := 0
	var clip := false
	var overrun := 0
	if node is Label:
		var l := node as Label
		text = l.text
		fs = l.get_theme_font_size("font_size")
		f = l.get_theme_font("font")
		autowrap = int(l.autowrap_mode)
		clip = l.clip_text
		overrun = int(l.text_overrun_behavior)
	elif node is Button:
		kind = "Button"
		var b := node as Button
		text = b.text
		fs = b.get_theme_font_size("font_size")
		f = b.get_theme_font("font")
		clip = b.clip_text
		overrun = b.text_overrun_behavior
	else:
		kind = "RichTextLabel"
		var r := node as RichTextLabel
		text = r.text
		fs = r.get_theme_font_size("normal_font_size")
		f = r.get_theme_font("normal_font")
		autowrap = 1
	if text.is_empty():
		return
	var tw := 0.0
	if f != null:
		tw = f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var design := float(fs) / maxf(ui_scale, 0.001)
	var role := _role_of(node, design)
	var eff := float(fs) * eff_factor
	var eff_preview := eff * PREVIEW_RATIO if phone else eff
	var need := _target_for(role)
	var below := eff < need - 0.01
	var severe := eff < need * 0.75
	var flags: Array = []
	if below:
		flags.append("LOW_FONT")
	var size_x := node.size.x
	var min_x := node.get_minimum_size().x
	var lines := 0
	var vlines := 0
	if node is Label:
		var l2 := node as Label
		if l2.has_method("get_line_count"):
			lines = int(l2.call("get_line_count"))
		if l2.has_method("get_visible_line_count"):
			vlines = int(l2.call("get_visible_line_count"))
	var lr := _rect_of(screen, node)
	var sr := Rect2(Vector2.ZERO, screen.size)
	if lr.position.x < -1.5 or lr.end.x > sr.end.x + 1.5:
		flags.append("SCREEN_OUT_X")
	if lr.position.y < -1.5 or lr.end.y > sr.end.y + 1.5:
		flags.append("SCREEN_OUT_Y")
	if parent_control != null and parent_control != screen:
		var pr := _rect_of(screen, parent_control)
		if lr.position.x < pr.position.x - 1.5 or lr.end.x > pr.end.x + 1.5:
			flags.append("PARENT_OUT_X")
		if lr.position.y < pr.position.y - 1.5 or lr.end.y > pr.end.y + 1.5:
			flags.append("PARENT_OUT_Y")
	if in_sheet and ctx["sheet_rect"] != null:
		var sh: Rect2 = ctx["sheet_rect"]
		if lr.position.x < sh.position.x - 1.5 or lr.end.x > sh.end.x + 1.5:
			flags.append("SHEET_OUT_X")
		if lr.position.y < sh.position.y - 1.5 or lr.end.y > sh.end.y + 1.5:
			flags.append("SHEET_OUT_Y")
	if node is Button:
		if tw > 0.0:
			var sb := node.get_theme_stylebox("normal")
			var mw := sb.get_minimum_size().x if sb != null else 0.0
			if tw + mw > size_x + 1.0:
				flags.append("BTN_TEXT_OVERFLOW")
			if clip and tw + mw > size_x + 0.5:
				flags.append("BTN_CLIPPED")
		if min_x > size_x + 1.0:
			flags.append("BTN_MIN_OVER")
	else:
		if autowrap == 0:
			if tw > size_x + 1.0:
				flags.append("TEXT_OVERFLOW")
				if clip:
					flags.append("CLIPPED")
		else:
			if lines > 0 and vlines > 0 and lines > vlines:
				flags.append("CLIP_LINES")
			if size_x < 24.0:
				flags.append("WRAP_COLLAPSED")
	if node is Label and clip and tw > size_x + 0.5:
		if not flags.has("CLIPPED"):
			flags.append("CLIPPED")
	var row := {
		"kind": kind, "name": str(node.name), "path": str(screen.get_path_to(node)), "text": text.substr(0, 90),
		"role": role, "font_size": fs, "design_fs": design, "eff_px": eff, "eff_preview": eff_preview,
		"autowrap": autowrap, "clip": clip, "overrun": overrun, "min_x": min_x, "size_x": size_x, "text_w": tw,
		"lines": lines, "vlines": vlines, "rect": [lr.position.x, lr.position.y, lr.size.x, lr.size.y],
		"below_target": below, "severe": severe, "flags": flags, "in_sheet": in_sheet,
		"scenario": str(meta["scenario"]), "locale": str(meta["locale"]), "view": str(meta["view"]),
		"meta": meta,
	}
	rows.append(row)
	if not flags.is_empty():
		findings.append(row)

func _role_of(node: Control, design: float) -> String:
	if node is Button:
		return "button"
	var n := str(node.name).to_lower()
	var pn := ""
	if node.get_parent() != null:
		pn = str(node.get_parent().name).to_lower()
	if n.contains("badge") or pn.contains("badge") or pn.contains("pill") or pn.contains("chip") or pn.contains("tag"):
		return "badge"
	if design >= 19.5:
		return "title"
	if design >= 14.5:
		return "heading"
	if design >= 12.4:
		return "body"
	return "caption"

func _target_for(role: String) -> float:
	match role:
		"title": return 20.0
		"heading": return 16.0
		"body": return 13.0
		"button": return 13.0
		_: return 11.0

## Geometry checks that a text-only scan cannot see: the whole PullSheet subtree
## (icon, coin glyphs, gems, buttons, wrapped labels) against the sheet rect and
## the sheet rect against the screen.
func _sheet_probe(screen: Control, meta: Dictionary) -> void:
	var phone: bool = bool(meta["phone"])
	var view := str(meta["view"])
	if view == "home":
		return
	var sheet := _find_sheet(screen)
	if sheet == null:
		sheet_checks.append({"scenario": meta["scenario"], "locale": meta["locale"], "view": view,
			"check": "sheet_present", "ok": false})
		return
	var sr := _rect_of(screen, sheet)
	var sc := Rect2(Vector2.ZERO, screen.size)
	var entry := {
		"scenario": meta["scenario"], "locale": meta["locale"], "view": view, "phone": phone,
		"sheet_rect": [sr.position.x, sr.position.y, sr.size.x, sr.size.y],
		"screen": [sc.size.x, sc.size.y],
		"expected_w": -1.0 if phone else sc.size.x - RAIL_W - SHEET_MARGIN * 2.0,
		"inside_x": sr.position.x >= -1.5 and sr.end.x <= sc.end.x + 1.5,
		"inside_y": sr.position.y >= -1.5 and sr.end.y <= sc.end.y + 1.5,
		"children_out": [], "narrow": false,
	}
	# The sheet column (PullSheet/VBox) is the only child of the PanelContainer.
	var col: Node = null
	for ch in sheet.get_children():
		if ch is VBoxContainer:
			col = ch
			break
	if col != null:
		# Stacked rows (window narrower than 760): Counts sits directly in the column.
		var counts: Node = col.find_child("Counts", true, false)
		if counts != null:
			entry["narrow"] = counts.get_parent() == col
		var buy: Node = col.find_child("PullButton", true, false)
		if buy != null and buy is Control:
			var br := _rect_of(screen, buy as Control)
			entry["buy_rect"] = [br.position.x, br.position.y, br.size.x, br.size.y]
		if counts != null and counts is Control:
			var cr := _rect_of(screen, counts as Control)
			entry["counts_rect"] = [cr.position.x, cr.position.y, cr.size.x, cr.size.y]
	var stack: Array = [sheet]
	var bad := 0
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch2 in n.get_children():
			stack.append(ch2)
		if n == sheet or not (n is Control):
			continue
		var ctrl := n as Control
		if not ctrl.is_visible_in_tree() or ctrl.modulate.a <= 0.0001:
			continue
		var r := _rect_of(screen, ctrl)
		if r.position.x < sr.position.x - 1.5 or r.end.x > sr.end.x + 1.5 or r.position.y < sr.position.y - 1.5 or r.end.y > sr.end.y + 1.5:
			bad += 1
			if entry["children_out"].size() < 8:
				entry["children_out"].append({"name": str(ctrl.name), "class": ctrl.get_class(),
					"rect": [r.position.x, r.position.y, r.size.x, r.size.y]})
	entry["children_out_count"] = bad
	var labels: Dictionary = {}
	var free_line := sheet.find_child("FreeLine", true, false)
	for key in ["SheetTitle", "SheetSub", "FreeText", "FreeStar"]:
		var found: Node = null
		if key == "FreeText" or key == "FreeStar":
			if free_line != null:
				found = free_line.find_child(key, false, false)
		else:
			found = sheet.find_child(key, true, false)
		if found != null and found is Label:
			var lab := found as Label
			var lr := _rect_of(screen, lab)
			labels[key] = {"text": lab.text, "visible": lab.is_visible_in_tree(),
				"rect": [lr.position.x, lr.position.y, lr.size.x, lr.size.y],
				"font_size": lab.get_theme_font_size("font_size"), "autowrap": int(lab.autowrap_mode),
				"clip_text": lab.clip_text, "lines": int(lab.call("get_line_count")), "vlines": int(lab.call("get_visible_line_count"))}
	entry["labels"] = labels
	entry["ok"] = bool(entry["inside_x"]) and bool(entry["inside_y"]) and bad == 0
	sheet_checks.append(entry)

# ---------------------------------------------------------------- screenshot

func _shot() -> void:
	var scenario: String = str(opt["scenario"])
	var locale: String = str(opt["locale"])
	var view: String = str(opt["view"])
	var shot_path: String = str(opt["shot"])
	UiPreferences.set_language_id(locale)
	var geom := _geom(scenario)
	var phone: bool = bool(geom["phone"])
	RenderingServer.set_default_clear_color(Color("0b0a12"))
	_configure_root(geom, true)
	root.position = Vector2i(0, 0)
	await _frames(3)
	_run_factor = _root_factor(geom)
	var logical: Vector2 = geom["host"] if not phone else PHONE_DESIGN
	var holder := Control.new()
	holder.name = "ProbePhoneHolder" if phone else "ProbeDesktopSlot"
	holder.size = logical
	holder.position = Vector2.ZERO
	holder.scale = Vector2.ONE
	root.add_child(holder)
	if not phone and str(opt["stretch"]) == "on":
		# The canvas holds the whole physical screen; fill it with the desktop ground.
		var bg := ColorRect.new()
		bg.color = Color("0b0a12")
		bg.position = Vector2.ZERO
		bg.size = Vector2(geom["screen"]) / maxf(_run_factor, 0.001)
		bg.z_index = -1
		root.add_child(bg)
	var screen: Control = ScreenScript.new()
	_attach(screen, holder, logical, phone)
	await _prepare_view(screen, view)
	await create_timer(1.1).timeout
	await _frames(6)
	var img := root.get_texture().get_image()
	if not phone and str(opt["stretch"]) == "on":
		# Crop to the physical client area the shell window occupies at 0.825/0.768.
		var pw := int(round(logical.x * _run_factor))
		var ph := int(round(logical.y * _run_factor))
		img = img.get_region(Rect2i(0, 0, mini(pw, img.get_width()), mini(ph, img.get_height())))
	var err := img.save_png(shot_path)
	print("B4_SHOT ", shot_path, " err=", err, " size=", img.get_width(), "x", img.get_height(),
		" logical=", logical, " factor=", _run_factor, " stretch=", str(opt["stretch"]), " locale=", locale, " view=", view)

# ---------------------------------------------------------------- resize

## Runtime resize test (after-only): one desktop screen instance, opened on the
## space view at the default window, then shrunk to the 640x620 minimum and
## grown back. Checks that the PullSheet follows the window across the 760px
## narrow threshold without a manual rebuild.
func _resize_test() -> void:
	var locale: String = str(opt["locale"])
	var view := "space"
	var geom := _geom("default")
	var logical: Vector2 = geom["host"]
	var small: Vector2 = _geom("min")["host"]
	_configure_root(geom, false)
	_run_factor = 1.0
	var holder := Control.new()
	holder.name = "ProbeDesktopSlot"
	holder.size = logical
	holder.position = Vector2.ZERO
	root.add_child(holder)
	var screen: Control = ScreenScript.new()
	_attach(screen, holder, logical, false)
	await _prepare_view(screen, view)
	await _frames(8)
	var out: Array = []
	var steps: Array = [["default", logical], ["min", small], ["back", logical], ["min2", small]]
	for raw in steps:
		var st: Array = raw
		var size_v: Vector2 = st[1]
		holder.size = size_v
		screen.size = size_v
		for _i in range(24):
			await process_frame
		var meta := {"scenario": str(st[0]), "locale": locale, "view": view, "phone": false,
			"stretch": "off", "window": size_v, "screen_size": size_v, "host": size_v,
			"logical": size_v, "content_scale": 1.0, "root_factor": 1.0,
			"ui_scale": float(screen.call("_ui_scale")), "free": str(opt["free"]) == "1"}
		var row_start := rows.size()
		var find_start := findings.size()
		var check_start := sheet_checks.size()
		var ctx := {"meta": meta, "sheet_rect": null, "sheet": null, "in_sheet": false, "sheet_owner": null}
		_collect(screen, screen, null, false, ctx)
		_sheet_probe(screen, meta)
		var step_findings: Array = findings.slice(find_start)
		var step_checks: Array = sheet_checks.slice(check_start)
		var sheet := _find_sheet(screen)
		var narrow_flag := false
		if sheet != null:
			var col: Node = null
			for ch in sheet.get_children():
				if ch is VBoxContainer:
					col = ch
					break
			if col != null:
				var counts: Node = col.find_child("Counts", true, false)
				narrow_flag = counts != null and counts.get_parent() == col
		out.append({"step": str(st[0]), "size": [size_v.x, size_v.y],
			"rows": rows.size() - row_start,
			"findings": step_findings.size(),
			"finding_flags": step_findings.map(func(r: Dictionary) -> String: return str(r["name"]) + ":" + "+".join(r["flags"])),
			"sheet_checks": step_checks,
			"narrow": narrow_flag,
			"sheet_key_empty": str(screen.get("_space_key")) == ""})
		print("B4_RESIZE ", str(st[0]), " size=", size_v, " rows=", rows.size() - row_start,
			" findings=", step_findings.size(), " narrow=", narrow_flag)
	holder.queue_free()
	await _frames(2)
	var doc := {"tool": "tools/probe_novashop_legibility.gd", "mode": "resize", "locale": locale,
		"steps": out, "stats": _stats()}
	var out_path: String = str(opt["out"])
	if not out_path.is_empty():
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(JSON.stringify(doc))
		f.close()
		print("B4_RESIZE wrote ", out_path)