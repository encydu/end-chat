extends Node
var tree: SceneTree
var win: Window
# B6 READ-ONLY UI legibility & overflow probe (browser, crypto, wixel).
# Derived from the A4 audit probe; writes only to the audit output folder.
# ROOT MODES (kapten addendum root stretch):
#   --root=native   desktop: root.content_scale_mode = CONTENT_SCALE_MODE_DISABLED ("sesudah", PR root stretch)
#   --root=stretch  desktop: project root stretch stays active (x0.825 at 1320x960, x0.768 at 1366x768) ("sebelum")

const SCREENS := {
	"wallet": preload("res://src/apps/wallet_screen.tscn"),
	"mail": preload("res://src/apps/mail_screen.tscn"),
	"browser": preload("res://src/apps/browser_screen.tscn"),
	"crypto": preload("res://src/apps/crypto_screen.tscn"),
	"wixel": preload("res://src/apps/freelance_studio_screen.tscn"),
}
const APP_TITLES := {"wallet": "Wallet", "mail": "Mail", "browser": "Browser", "crypto": "Crypto", "wixel": "Wixel"}

const WalletState = preload("res://src/domain/wallet_state.gd")
const CryptoState = preload("res://src/domain/crypto_state.gd")
const FreelanceState = preload("res://src/domain/freelance_state.gd")
const BrowserState = preload("res://src/domain/browser_state.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const LOCALES := ["id", "en", "es", "fr", "pt_br"]
const APPS := ["browser", "crypto", "wixel"]
const BASE_VIEWPORT := Vector2(1600.0, 1000.0)
const ROLE_TARGET := {"judul_layar": 20.0, "heading": 16.0, "body": 13.0, "caption": 11.0, "tombol": 13.0, "badge": 11.0}

# Emulated desktop scenarios (host = window minus title bar 44, rounded-clip 2, gutters 7/7/7).
# cs is the shell override for these five apps: 0.64 (os_window.gd:524-525).
const SCENARIOS := {
	"desktop_default": {"screen": Vector2(1320, 960), "cs": 0.64, "phone": false},
	"desktop_min": {"screen": Vector2(1320, 960), "cs": 0.64, "phone": false},
	"screen_1366x768": {"screen": Vector2(1366, 768), "cs": 0.64, "phone": false},
	"phone_compact": {"screen": Vector2(1080, 2144), "cs": 1.0, "phone": true},
}
# catalog default / min window sizes (os_app_catalog.gd).
const WINDOW_DEFAULT := {
	"wallet": Vector2(1280, 860), "crypto": Vector2(1520, 920), "browser": Vector2(1380, 900),
	"mail": Vector2(1240, 860), "wixel": Vector2(1620, 940),
}
const WINDOW_MIN := {
	"wallet": Vector2(880, 620), "crypto": Vector2(940, 620), "browser": Vector2(900, 620),
	"mail": Vector2(720, 600), "wixel": Vector2(980, 640),
}
const PHONE_RATIO := 500.0 / 1080.0  # preview window 500x1000 over 1080x2144 canvas
const MAX_LOGICAL := {"wallet": 3200.0, "mail": 3200.0, "browser": 3600.0, "crypto": 3600.0, "wixel": 3600.0}

var out_dir := ""
var mode := "measure"
var arg_app := ""
var arg_scenario := ""
var arg_locale := ""
var arg_state := ""
var arg_shot := ""
var arg_pages := "home,results,fivurr,onezone"
var arg_pages_default := "home,results,fivurr,onezone"
var root_mode := "native"
var arg_tsv := "b6_probe_nodes.tsv"
var root_factor := 1.0
var scenario_root_factor := {}
var root_log = null
var stage: Control
var slot: Control
var current_screen: Control
var current_app := ""
var rows: Array = []
var icons := 0
var search_query := "boutique en ligne artisanale de vetements ethiques et accessoires recycles a Montreal"
var dev_id := "mc_main"

func _ready() -> void:
	tree = get_tree()
	win = tree.root
	for arg in OS.get_cmdline_user_args():
		var key := arg.get_slice("=", 0).trim_prefix("--")
		var value := arg.get_slice("=", 1)
		match key:
			"out": out_dir = value
			"mode": mode = value
			"app": arg_app = value
			"scenario": arg_scenario = value
			"locale": arg_locale = value
			"state": arg_state = value
			"shot": arg_shot = value
			"pages": arg_pages = value
			"root": root_mode = value
			"tsv": arg_tsv = value
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("user://a4-out")
	DirAccess.make_dir_recursive_absolute(out_dir)
	call_deferred("_run")

func _run() -> void:
	var dd := win.get_node_or_null("DeviceDirectory")
	if dd != null:
		dev_id = str(dd.current_device_id())
		print("A4 dev=", dev_id)
	_seed_state()

	if mode == "measure":
		print("A4 measure start")
		var apps: Array = APPS if arg_app.is_empty() else [arg_app]
		var scenarios: Array = SCENARIOS.keys() if arg_scenario.is_empty() else Array(arg_scenario.split(",", false))
		var locales: Array = LOCALES if arg_locale.is_empty() else Array(arg_locale.split(",", false))
		Engine.time_scale = 10.0
		print("B6 root_mode=", root_mode, " scenarios=", scenarios, " apps=", apps, " locales=", locales)
		for scenario in scenarios:
			await _setup_stage(scenario, false)
			for app in apps:
				for locale in locales:
					await _measure_app(app, scenario, locale)
		_save_rows()
		Engine.time_scale = 1.0
		print("A4 measure done rows=", rows.size())
	elif mode == "shots":
		print("A4 shots start")
		var scenarios: Array = SCENARIOS.keys() if arg_scenario.is_empty() else Array(arg_scenario.split(",", false))
		Engine.time_scale = 6.0
		for scenario in scenarios:
			await _setup_stage(scenario, true)
			await _run_shots(scenario)
		Engine.time_scale = 1.0
		print("A4 shots done")
	elif mode == "shot":
		await _setup_stage(arg_scenario, true)
		await _do_shot(arg_app, arg_scenario, arg_locale if not arg_locale.is_empty() else "id", arg_state if not arg_state.is_empty() else "default", arg_shot)
		print("A4 shot done")
	elif mode == "diag":
		await _diag()
	await tree.process_frame
	tree.quit(0)

# ---------------------------------------------------------------- diagnostic (min sizes)
func _diag() -> void:
	var scenario := arg_scenario if not arg_scenario.is_empty() else "desktop_min"
	var app := arg_app if not arg_app.is_empty() else "crypto"
	UiPreferences.set_language_id(arg_locale if not arg_locale.is_empty() else "id")
	await _setup_stage(scenario, false)
	await _build_slot_for(app, scenario, false)
	var screen := await _make_screen(app, scenario, false)
	await _prepare_state(screen, app, "default", scenario)
	await settle(4)
	var cfg: Dictionary = SCENARIOS[scenario]
	print("DIAG app=", app, " scenario=", scenario, " logical=", slot.size, " cs=", cfg.cs)
	print("DIAG screen size=", screen.size, " min=", screen.get_combined_minimum_size())
	_diag_walk(screen, 0)

func _diag_walk(node: Node, depth: int) -> void:
	if node is Control:
		var c: Control = node
		if depth <= 5:
			print("DIAG ", "  ".repeat(depth), c.get_class(), " ", c.name, " size=", c.size, " min=", c.get_combined_minimum_size(), " pos=", c.position, " gpos=", c.global_position)
	for child in node.get_children():
		if child is Control:
			_diag_walk(child, depth + 1)

# ---------------------------------------------------------------- state seeding
func _seed_state() -> void:
	var long_company := "Atelier Lumiere & Fils - Creation de sites vitrines et boutiques en ligne"
	var long_first := "Marie-Clementine"
	var long_last := "Delacroix-Vandenberghe"

	var wstate: Dictionary = WalletState._device_state(dev_id)
	wstate["currency"] = "EUR"
	wstate["holder"] = "Jhon Alexander Whitmore"
	WalletState._state_by_device[dev_id] = wstate
	WalletState.set_balance(dev_id, 48250.75)
	WalletState.credit(dev_id, 4200.0, "Fivurr payout", "Atelier Lumiere & Fils", "Aujourd'hui, 09:42", "income")
	WalletState.credit(dev_id, 128.5, "Remboursement commande", "Epicerie Generale du Coin", "Hier, 18:12", "food")
	WalletState.debit(dev_id, 84.2, "Bakery", "Boulangerie Martin & Associes", "Hier, 08:05", "food")
	WalletState.debit(dev_id, 1240.0, "Loyer mai", "Residence Les Tilleuls", "2 mai, 11:30", "bills")
	WalletState.debit(dev_id, 59.99, "Abonnement streaming", "NovaFlix International", "1 mai, 20:15", "fun")
	WalletState.credit(dev_id, 15000.0, "Virement salaire", "Studio Creatif Delacroix", "30 avril, 09:00", "income")
	WalletState.debit(dev_id, 349.9, "Achat materiel photo", "Photo Video Pro Supply", "29 avril, 16:44", "shopping")
	WalletState.debit(dev_id, 12.75, "Metro", "Regie des transports", "29 avril, 07:58", "transport")

	CryptoState.advance_market(dev_id)
	CryptoState.buy(dev_id, "bitqoin", 1800.0)
	CryptoState.buy(dev_id, "ethera", 950.0)
	CryptoState.buy(dev_id, "solara", 420.0)
	CryptoState.buy(dev_id, "dogex", 150.0)

	FreelanceState.publish(dev_id)
	FreelanceState.advance(dev_id)
	var fstate: Dictionary = FreelanceState._device_state(dev_id)
	for i in range(3):
		FreelanceState._spawn_request(fstate, dev_id)
	var inbox: Array = FreelanceState.get_inbox(dev_id)
	print("A4 inbox jobs=", inbox.size())
	if not inbox.is_empty():
		var target: Dictionary = inbox[0]
		target["company"] = long_company
		target["first_name"] = long_first
		target["last_name"] = long_last
	# accept one job for the Wixel studio
	var inbox2: Array = FreelanceState.get_inbox(dev_id)
	var accepted_id := -1
	for job in inbox2:
		var jid := int(job.get("id", -1))
		if jid >= 0 and FreelanceState.accept(dev_id, jid):
			accepted_id = jid
			job["company"] = long_company
			job["first_name"] = long_first
			job["last_name"] = long_last
			break
	print("A4 accepted job=", accepted_id)
	BrowserState.push_history(dev_id, "fivurr.com", "Fivurr")
	BrowserState.push_history(dev_id, "gogole.com", "Gogole")
	BrowserState.push_history(dev_id, search_query, "%s - Gogole" % search_query)

# ---------------------------------------------------------------- stage / emulation
func _clear_stage() -> void:
	if current_screen != null and is_instance_valid(current_screen):
		if current_screen.get_parent() != null:
			current_screen.get_parent().remove_child(current_screen)
		current_screen.queue_free()
	current_screen = null
	if stage != null and is_instance_valid(stage):
		if stage.get_parent() != null:
			stage.get_parent().remove_child(stage)
		stage.queue_free()
	stage = null
	slot = null

func _setup_stage(scenario: String, visual: bool) -> void:
	_clear_stage()
	await tree.process_frame
	var cfg: Dictionary = SCENARIOS[scenario]
	var screen_size: Vector2 = cfg.screen
	var phone: bool = cfg.phone
	if phone:
		win.content_scale_size = Vector2i(1080, 2144)
		win.size = Vector2i(500, 1000) if visual else Vector2i(1080, 2144)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root_factor = 1.0
	else:
		win.size = Vector2i(int(screen_size.x), int(screen_size.y))
		if root_mode == "stretch":
			# "sebelum": project root stretch stays active (canvas_items 1600x1000, aspect expand)
			win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			win.content_scale_size = Vector2i(int(BASE_VIEWPORT.x), int(BASE_VIEWPORT.y))
			win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
			root_factor = minf(float(screen_size.x) / BASE_VIEWPORT.x, float(screen_size.y) / BASE_VIEWPORT.y)
		else:
			# "sesudah": desktop root stretch disabled (kapten Opsi A)
			win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
			win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
			win.content_scale_size = Vector2i(0, 0)
			root_factor = 1.0
	scenario_root_factor[scenario] = root_factor

	stage = Control.new()
	stage.name = "A4Stage"
	win.add_child(stage)
	stage.position = Vector2.ZERO
	stage.size = screen_size / root_factor
	if visual:
		var bg := ColorRect.new()
		bg.name = "A4Backdrop"
		bg.color = Color(0.07, 0.055, 0.12, 1.0)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stage.add_child(bg)
	wait_frames(2)

func _host_metrics(app: String, scenario: String) -> Dictionary:
	var cfg: Dictionary = SCENARIOS[scenario]
	var screen_size: Vector2 = cfg.screen
	var phone: bool = cfg.phone
	if phone:
		var logical := Vector2(1080.0, 1920.0)
		return {"frame": Rect2(Vector2.ZERO, Vector2(1080, 2144)), "host": Rect2(0, 96, 1080, 1920), "cs": 1.0, "logical": logical, "phone": true, "eff_ratio": PHONE_RATIO}
	var work := Vector2(screen_size.x, screen_size.y - 42.0 - 94.0)  # top bar 42, dock reserve 94 (defaults)
	var avail := Vector2(work.x - 24.0, work.y - 24.0)
	var cat_min: Vector2 = WINDOW_MIN[app]
	var fit_min := Vector2(minf(cat_min.x, avail.x), minf(cat_min.y, avail.y))
	var desired: Vector2 = WINDOW_DEFAULT[app]
	var win_size := Vector2(
		clampf(desired.x, fit_min.x, avail.x),
		clampf(desired.y, fit_min.y, avail.y)
	)
	if scenario == "desktop_min":
		win_size = fit_min
	var host := Vector2(win_size.x - 16.0, win_size.y - 53.0)
	var cs: float = cfg.cs
	var logical := Vector2(minf(host.x / cs, float(MAX_LOGICAL.get(app, 2200.0))), host.y / cs)
	var frame := Rect2(Vector2(24, 42), win_size)
	var host_rect := Rect2(Vector2(24 + 8, 42 + 45), host)
	# map physical window pixels into root logical coordinates (root stretch factor)
	var rf := root_factor
	frame = Rect2(frame.position / rf, frame.size / rf)
	host_rect = Rect2(host_rect.position / rf, host_rect.size / rf)
	logical = logical / rf
	return {"frame": frame, "host": host_rect, "cs": cs, "logical": logical, "phone": false, "eff_ratio": cs * rf}

func _build_slot_for(app: String, scenario: String, visual: bool) -> Dictionary:
	if slot != null and is_instance_valid(slot):
		if slot.get_parent() != null:
			slot.get_parent().remove_child(slot)
		slot.queue_free()
	slot = null
	var m := _host_metrics(app, scenario)
	var logical: Vector2 = m.logical
	slot = Control.new()
	slot.name = "A4Slot"
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if visual:
		var frame: Rect2 = m.frame
		var host: Rect2 = m.host
		if bool(m.phone):
			slot.position = Vector2(0, 96)
			slot.scale = Vector2.ONE
			slot.size = logical
			stage.add_child(slot)
			slot.z_index = 2
		else:
			# window frame + title bar + content host imitation
			var frame_panel := Panel.new()
			frame_panel.name = "A4WindowFrame"
			frame_panel.position = frame.position
			frame_panel.size = frame.size
			var fsb := StyleBoxFlat.new()
			fsb.bg_color = Color(0.12, 0.11, 0.16, 1.0)
			fsb.set_corner_radius_all(12)
			fsb.border_color = Color(1, 1, 1, 0.14)
			fsb.set_border_width_all(1)
			frame_panel.add_theme_stylebox_override("panel", fsb)
			stage.add_child(frame_panel)
			var title_panel := Panel.new()
			title_panel.position = frame.position + Vector2(1, 1)
			title_panel.size = Vector2(frame.size.x - 2, 44)
			var tsb := StyleBoxFlat.new()
			tsb.bg_color = Color(0.15, 0.14, 0.2, 1.0)
			title_panel.add_theme_stylebox_override("panel", tsb)
			stage.add_child(title_panel)
			var title_label := Label.new()
			title_label.text = str(APP_TITLES[app])
			title_label.position = frame.position + Vector2(16, 10)
			title_label.add_theme_font_size_override("font_size", 14)
			title_label.add_theme_color_override("font_color", Color(0.86, 0.85, 0.93))
			stage.add_child(title_label)
			var host_panel := Panel.new()
			host_panel.name = "A4ContentHost"
			host_panel.position = host.position
			host_panel.size = host.size
			host_panel.clip_contents = true
			var hsb := StyleBoxFlat.new()
			hsb.bg_color = Color(0.094, 0.094, 0.098, 1.0)
			host_panel.add_theme_stylebox_override("panel", hsb)
			stage.add_child(host_panel)
			var cs: float = m.cs
			var logical_draw := logical * cs
			slot.position = Vector2((host.size.x - logical_draw.x) * 0.5, 0.0)
			slot.scale = Vector2(cs, cs)
			slot.size = logical
			slot.clip_contents = false
			host_panel.add_child(slot)
			host_panel.clip_contents = true
	else:
		slot.position = Vector2.ZERO
		slot.scale = Vector2(float(m.cs), float(m.cs))
		slot.size = logical
		stage.add_child(slot)
	# keep reference in metadata for screenshot runs
	m["slot_pos"] = slot.position
	return m

func _make_screen(app: String, scenario: String, visual: bool) -> Control:
	if current_screen != null and is_instance_valid(current_screen):
		if current_screen.get_parent() != null:
			current_screen.get_parent().remove_child(current_screen)
		current_screen.queue_free()
		current_screen = null
	# clear previous slot children
	if slot != null:
		for child in slot.get_children():
			slot.remove_child(child)
			child.queue_free()
	await tree.process_frame
	var cfg: Dictionary = SCENARIOS[scenario]
	var phone: bool = cfg.phone
	Engine.set_meta("ec_phone_mode", phone)
	var screen: Control = SCREENS[app].instantiate()
	screen.name = "%s_A4" % app
	slot.add_child(screen)
	screen.size = slot.size
	screen.position = Vector2.ZERO
	if screen.has_method("set_compact_layout"):
		screen.set_compact_layout(phone)
	if screen.has_method("setup"):
		screen.setup(null)
	elif screen.has_method("refresh"):
		screen.refresh()
	current_screen = screen
	current_app = app
	await settle(6)
	return screen

func settle(frames: int = 6) -> void:
	for i in range(frames):
		await tree.process_frame

func wait_frames(n: int) -> void:
	for i in range(n):
		await tree.process_frame

func _wait_real(seconds: float) -> void:
	await tree.create_timer(seconds).timeout

# ---------------------------------------------------------------- app states
func _prepare_state(screen: Control, app: String, state: String, scenario: String) -> void:
	var phone: bool = SCENARIOS[scenario].phone
	if app == "mail":
		# list is auto-selected on wide layouts; ensure the long-subject job is open
		var inbox: Array = FreelanceState.get_inbox(dev_id)
		if not inbox.is_empty():
			var jid := int(inbox[0].get("id", -1))
			if _is_narrow_mail(screen):
				screen.call("_select", jid)
				await settle(6)
			else:
				if int(screen.get("_selected_id")) != jid:
					screen.call("_select", jid)
					await settle(6)
	elif app == "browser":
		if state == "results":
			screen.call("open_url", search_query)
			await _wait_real(1.1)
			await settle(4)
		elif state == "fivurr":
			screen.call("open_url", "fivurr.com")
			await _wait_real(1.1)
			await settle(4)
		elif state == "onezone":
			screen.call("open_url", "onezone.com")
			await _wait_real(1.1)
			await settle(4)
		elif state == "kittycoffee":
			screen.call("open_url", "kittycoffee.fr")
			await _wait_real(1.1)
			await settle(4)
		elif state == "doubleline":
			screen.call("open_url", "doubleline.app")
			await _wait_real(1.1)
			await settle(4)
		elif state == "ghostlink":
			screen.call("open_url", "ghostlink.app")
			await _wait_real(1.1)
			await settle(4)
	elif app == "crypto":
		if state == "history":
			screen.call("_select_bottom_tab", "history")
			await settle(6)
		elif state == "positions":
			screen.call("_select_bottom_tab", "positions")
			await settle(6)
		elif state == "orders":
			screen.call("_select_bottom_tab", "orders")
			await settle(6)
		elif state == "alerts":
			screen.call("_select_bottom_tab", "alerts")
			await settle(6)
		elif state == "news":
			screen.call("_select_bottom_tab", "news")
			await settle(6)
		elif state == "drawer_markets":
			screen.call("_open_drawer")
			await settle(3)
		elif state == "drawer_positions":
			screen.call("_open_drawer")
			await settle(2)
			screen.call("_select_drawer_section", "book")
			await settle(6)
	elif app == "wixel":
		if state == "pane_brief":
			screen.call("_on_pane_pressed", "brief")
			await settle(6)
		elif state == "pane_picker":
			screen.call("_on_pane_pressed", "picker")
			await settle(6)
		elif state == "slot_colors":
			screen.call("_on_slot_pressed", "color_1")
			await settle(6)
		elif state == "slot_section":
			screen.call("_on_slot_pressed", "section")
			await settle(6)
		elif state == "slot_logo":
			screen.call("_on_slot_pressed", "logo")
			await settle(6)

func _is_narrow_mail(screen: Control) -> bool:
	var val: Variant = screen.get("_narrow")
	return val != null and bool(val)

func _states_for(app: String, scenario: String) -> Array:
	var phone: bool = SCENARIOS[scenario].phone
	match app:
		"wallet":
			return ["default"]
		"mail":
			return ["detail"]
		"browser":
			return arg_pages.split(",", false)
		"crypto":
			if phone:
				return ["default", "history", "drawer_markets"]
			return ["default", "history", "orders", "alerts", "news"]
		"wixel":
			if phone:
				return ["default", "pane_brief", "pane_picker", "slot_colors"]
			return ["default", "slot_colors", "slot_logo"]
	return ["default"]

func _measure_app(app: String, scenario: String, locale: String) -> void:
	UiPreferences.set_language_id(locale)
	print("A4 m ", scenario, " ", app, " ", locale)
	for state in _states_for(app, scenario):
		_build_slot_for(app, scenario, false)
		var screen := await _make_screen(app, scenario, false)
		await _prepare_state(screen, app, state, scenario)
		# freeze timers before measuring
		if screen.has_method("set_process"):
			screen.set_process(false)
		await settle(2)
		_collect(screen, app, scenario, locale, state)

func _states_fresh_screen(app: String) -> bool:
	return app == "browser" or app == "wixel" or app == "crypto"

# ---------------------------------------------------------------- measurement
func _collect(screen: Control, app: String, scenario: String, locale: String, state: String) -> void:
	var cfg: Dictionary = SCENARIOS[scenario]
	var eff_ratio: float = PHONE_RATIO if bool(cfg.phone) else float(cfg.cs) * root_factor
	var screen_size: Vector2 = screen.size
	var inv := screen.get_global_transform().affine_inverse()
	var labels: Array = []
	_walk(screen, labels)
	for d in labels:
		var c: Control = d["c"]
		var rel := inv * c.get_global_transform()
		var rsize := rel.basis_xform(c.size)
		d["rect"] = Rect2(rel.origin, rsize)
	# screen title: in the top-most text row of the screen, the largest non-button, non-badge label
	var top_y := 1e9
	for d in labels:
		if bool(d["is_button"]) or _is_badge_like(d):
			continue
		var r0: Rect2 = d["rect"]
		if r0.size.y > 1.0 and r0.position.y < top_y:
			top_y = r0.position.y
	var title_fs := 0.0
	var title_id := 0
	var title_end := 0.0
	for d in labels:
		if bool(d["is_button"]) or _is_badge_like(d):
			continue
		var r: Rect2 = d["rect"]
		if r.size.y > 1.0 and r.position.y <= top_y + 10.0:
			if float(d["fs"]) > title_fs or (is_equal_approx(float(d["fs"]), title_fs) and r.position.x < 1e8 and title_id == 0):
				title_fs = float(d["fs"])
				title_id = int(d["id"])
				title_end = r.end.y
	if title_id == 0:
		for d in labels:
			if bool(d["is_button"]) or _is_badge_like(d):
				continue
			if float(d["fs"]) > title_fs:
				title_fs = float(d["fs"])
				title_id = int(d["id"])
				title_end = d["rect"].end.y
	if title_fs <= 0.0:
		title_fs = 24.0
	var header_bottom := maxf(title_end + 18.0, 110.0)
	for d in labels:
		_emit_row(d, screen, app, scenario, locale, state, eff_ratio, title_fs, title_id, header_bottom, screen_size)

func _is_badge_like(d: Dictionary) -> bool:
	var t: String = str(d["text"]).strip_edges()
	if t.length() <= 2:
		return true
	var anc_lower := "|".join(d["anc"]).to_lower()
	for key in ["badge", "chip", "pill", "dot", "avatar", "ticker", "symbol", "icon_"]:
		if anc_lower.contains(key):
			return true
	return false
func _walk(node: Node, out: Array) -> void:
	for child in node.get_children():
		if child is Control:
			var c := child as Control
			if not c.is_visible_in_tree():
				continue
			if c.size.x <= 0.5 or c.size.y <= 0.5:
				_walk(c, out)
				continue
			var text := ""
			var is_button := false
			var is_rtl := false
			if c is Label:
				text = (c as Label).text
			elif c is Button:
				text = (c as Button).text
				is_button = true
			elif c is LinkButton:
				text = (c as LinkButton).text
				is_button = true
			elif c is RichTextLabel:
				text = (c as RichTextLabel).text
				is_rtl = true
			elif c is CheckButton or c is CheckBox or c is OptionButton:
				if c.has_method("get") and c.get("text") != null:
					text = str(c.get("text"))
					is_button = true
			if not text.strip_edges().is_empty():
				out.append(_describe(c, text, is_button, is_rtl))
			_walk(c, out)

func _describe(c: Control, text: String, is_button: bool, is_rtl: bool) -> Dictionary:
	var fs := 0
	var font: Font = null
	if is_rtl:
		fs = c.get_theme_font_size("normal_font_size")
		font = c.get_theme_font("normal_font")
	else:
		fs = c.get_theme_font_size("font_size")
		font = c.get_theme_font("font")
	var single_w := 0.0
	var font_h := 0.0
	var lines := text.split("\n")
	if font != null:
		for line in lines:
			single_w = maxf(single_w, font.get_string_size(String(line), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		font_h = font.get_height(fs)
	var autowrap := 0
	var clip := false
	var overrun := 0
	var line_count := 0
	var vis_lines := 0
	var sb_min := Vector2.ZERO
	if c is Label:
		var l := c as Label
		autowrap = int(l.autowrap_mode)
		clip = l.clip_text
		overrun = int(l.text_overrun_behavior)
		if l.has_method("get_line_count"):
			line_count = int(l.get_line_count())
		if l.has_method("get_visible_line_count"):
			vis_lines = int(l.get_visible_line_count())
	elif is_button:
		var b := c as BaseButton
		autowrap = int(b.autowrap_mode) if "autowrap_mode" in c else 0
		var cv: Variant = c.get("clip_text")
		clip = cv != null and bool(cv)
		var ov: Variant = c.get("text_overrun_behavior")
		overrun = int(ov) if ov != null else 0
		var sb: StyleBox = null
		if c is Button:
			sb = (c as Button).get_theme_stylebox("normal")
		if sb != null:
			sb_min = sb.get_minimum_size()
	elif is_rtl:
		var r := c as RichTextLabel
		clip = r.clip_contents
		if r.has_method("get_line_count"):
			line_count = int(r.get_line_count())
		if r.has_method("get_visible_line_count"):
			vis_lines = int(r.get_visible_line_count())
	# ancestors names (for role/badge hints and scroll detection)
	var anc_names: Array = []
	var parent: Node = c.get_parent()
	var in_scroll := false
	var guard := 0
	while parent != null and parent != c and guard < 40:
		if parent is Control:
			var nm := str(parent.name)
			if nm.ends_with("_A4"):
				break
			if not nm.begins_with("@") and not nm.begins_with("A4"):
				anc_names.append(nm)
		if parent is ScrollContainer:
			in_scroll = true
		parent = parent.get_parent()
		guard += 1
	var type_name := str(c.get_class())
	# geometry in screen-local logical coords
	var gt := c.get_global_transform()
	var parent_ctrl := c.get_parent() as Control
	var parent_rect := Rect2()
	var parent_size := Vector2.ZERO
	if parent_ctrl != null:
		parent_size = parent_ctrl.size
		parent_rect = Rect2(Vector2.ZERO, parent_ctrl.size)
		var rel := parent_ctrl.get_global_transform().affine_inverse() * gt
		var nsize := rel.basis_xform(c.size)
		var node_in_parent := Rect2(rel.origin, nsize)
		parent_rect = Rect2(Vector2.ZERO, parent_ctrl.size)
		return {
			"c": c, "text": text, "fs": float(fs), "font": font, "single_w": single_w, "font_h": font_h,
			"autowrap": autowrap, "clip": clip, "overrun": overrun, "line_count": line_count, "vis_lines": vis_lines,
			"sb_min": sb_min, "is_button": is_button, "is_rtl": is_rtl, "anc": anc_names, "in_scroll": in_scroll,
			"min_size": c.get_minimum_size(), "size": c.size,
			"rect": node_in_parent, "parent_size": parent_size, "parent_rect": parent_rect,
			"node_name": str(c.name), "type_name": type_name, "id": c.get_instance_id(),
		}
	return {}

func _emit_row(d: Dictionary, screen: Control, app: String, scenario: String, locale: String, state: String, eff_ratio: float, title_fs: float, title_id: int, header_bottom: float, screen_size: Vector2) -> void:
	var c: Control = d["c"]
	var gt := c.get_global_transform()
	var inv := screen.get_global_transform().affine_inverse()
	var rel := inv * gt
	var rsize := rel.basis_xform(c.size)
	var rect := Rect2(rel.origin, rsize)
	var fs: float = d["fs"]
	var single_w: float = d["single_w"]
	var w: float = d["size"].x
	var h: float = d["size"].y
	var min_size: Vector2 = d["min_size"]
	var parent_w: float = d["parent_size"].x
	var is_button: bool = d["is_button"]
	var clip: bool = d["clip"]
	var overrun: int = d["overrun"]
	var autowrap: int = d["autowrap"]
	var in_scroll: bool = d["in_scroll"]
	var anc: Array = d["anc"]
	var anc_join := "|".join(anc.slice(0, 6))
	var anc_lower := anc_join.to_lower()
	var node_name: String = d["node_name"]
	var text: String = d["text"]
	var short_text := text.replace("\n", "\\n").replace("\t", " ")
	if short_text.length() > 80:
		short_text = short_text.substr(0, 80)
	# role classification
	var role := "body"
	var badge_like := _is_badge_like(d)
	var in_header := rect.position.y < header_bottom
	if is_button:
		role = "tombol"
	elif badge_like:
		role = "badge"
	elif int(d["id"]) == title_id:
		role = "judul_layar"
	elif in_header:
		if fs >= title_fs * 0.85:
			role = "heading"
		else:
			role = "caption"
	elif fs >= 30.0 or anc_lower.contains("title") or anc_lower.contains("heading"):
		role = "heading"
	elif fs >= 24.0:
		role = "body"
	else:
		role = "caption"

	var eff_px := fs * eff_ratio
	var needed_h: float = float(d["font_h"]) * maxf(1.0, float(text.split("\n").size()))
	var overflows_text := single_w > w + 1.5 and autowrap == 0 and not clip and overrun == 0
	var truncated_text := single_w > w + 1.5 and (clip or overrun != 0)
	var min_gt_size := min_size.x > w + 1.5
	var parent_ctrl_in := c.get_parent() as Control
	var out_parent_x := false
	if parent_ctrl_in != null:
		var relp := parent_ctrl_in.get_global_transform().affine_inverse() * gt
		var in_parent := Rect2(relp.origin, relp.basis_xform(c.size))
		out_parent_x = in_parent.position.x < -1.5 or in_parent.end.x > parent_ctrl_in.size.x + 1.5
	var out_screen_x := rect.position.x < -1.5 or rect.end.x > screen_size.x + 1.5
	var out_screen_y := rect.end.y > screen_size.y + 2.0 or rect.position.y < -2.0
	var vertical_squeeze := needed_h > h + 2.0 and not in_scroll
	var v_truncated := int(d["vis_lines"]) > 0 and int(d["line_count"]) > int(d["vis_lines"])
	var btn_text_over := false
	var btn_need := 0.0
	if is_button:
		btn_need = single_w + float(d["sb_min"].x)
		btn_text_over = btn_need > w + 1.5
	rows.append([
		scenario, app, locale, state, role, str(d["type_name"]), node_name, anc_join, short_text,
		"%.1f" % fs, "%.2f" % eff_px, "%.1f" % single_w, "%.1f" % w, "%.1f" % h, "%.1f" % min_size.x, "%.1f" % min_size.y,
		"%.1f" % parent_w, "%d" % autowrap, "1" if clip else "0", "%d" % overrun,
		"%d" % int(d["line_count"]), "%d" % int(d["vis_lines"]), "1" if bool(d["in_scroll"]) else "0",
		"%.1f" % rect.position.x, "%.1f" % rect.end.x, "%.1f" % rect.position.y, "%.1f" % rect.end.y,
		"1" if overflows_text else "0", "1" if truncated_text else "0", "1" if min_gt_size else "0",
		"1" if out_parent_x else "0", "1" if out_screen_x else "0", "1" if out_screen_y else "0",
		"1" if vertical_squeeze else "0", "1" if v_truncated else "0",
		"1" if btn_text_over else "0", "%.1f" % btn_need,
	])
func _save_rows() -> void:
	var header := "scenario\tapp\tlocale\tstate\trole\tclass\tnode_name\tancestors\ttext\tfs_logical\teff_px\tsingle_w\tw\th\tmin_w\tmin_h\tparent_w\tautowrap\tclip\toverrun\tline_count\tvis_lines\tin_scroll\tx0\tx1\ty0\ty1\tflag_text_overflow\tflag_truncated\tflag_min_gt_size\tflag_out_parent_x\tflag_out_screen_x\tflag_out_screen_y\tflag_v_squeeze\tflag_v_truncated\tflag_btn_text_over\tbtn_need_w\n"
	var path := out_dir + "/" + arg_tsv
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("A4 cannot open ", path)
		return
	f.store_string(header)
	for r in rows:
		f.store_line("\t".join(PackedStringArray(r)))
	f.close()
	print("A4 wrote ", path, " rows=", rows.size())
	_write_role_summary()

func _write_role_summary() -> void:
	var groups := {}
	for r in rows:
		var key := "%s\t%s\t%s" % [str(r[0]), str(r[1]), str(r[4])]
		var eff := float(r[10])
		var target := float(ROLE_TARGET.get(str(r[4]), 11.0))
		if not groups.has(key):
			groups[key] = {"min": eff, "below": 0, "total": 0, "target": target, "worst": ""}
		var g: Dictionary = groups[key]
		g.total = int(g.total) + 1
		if eff < float(g.min):
			g.min = eff
			g.worst = "%s/%s '%s' fs=%s" % [str(r[2]), str(r[3]), str(r[8]), str(r[9])]
		if eff + 0.01 < target:
			g.below = int(g.below) + 1
	var path := out_dir + "/b6_role_table.txt"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	var factors: Array = []
	var fkeys: Array = scenario_root_factor.keys()
	fkeys.sort()
	for fk in fkeys:
		factors.append("%s:%.4f" % [str(fk), float(scenario_root_factor[fk])])
	f.store_line("root_mode=%s scenario_root_factor=%s" % [root_mode, " ".join(factors)])
	f.store_line("scenario\tapp\trole\tmin_eff_px\ttarget\tbelow\ttotal\tverdict\tworst_node")
	var keys := groups.keys()
	keys.sort()
	var verdicts := {}
	for key in keys:
		var g: Dictionary = groups[key]
		var verdict := "PASS" if int(g.below) == 0 else "GAGAL"
		f.store_line("%s\t%.2f\t%.0f\t%d\t%d\t%s\t%s" % [str(key), float(g.min), float(g.target), int(g.below), int(g.total), verdict, str(g.worst)])
		var sk := str(key).split("\t")
		var av := "%s|%s" % [sk[0], sk[1]]
		if verdict != "PASS":
			verdicts[av] = "GAGAL"
		elif not verdicts.has(av):
			verdicts[av] = "PASS"
	f.close()
	print("B6 role table ", path)
	for av in verdicts.keys():
		print("B6 verdict ", av, " ", verdicts[av])

# ---------------------------------------------------------------- screenshots
func _run_shots(scenario: String) -> void:
	var jobs: Array = []
	match scenario:
		"desktop_default":
			jobs = [
				["browser", "results", "id"], ["browser", "results", "fr"], ["browser", "fivurr", "id"],
				["crypto", "default", "id"], ["crypto", "history", "id"], ["crypto", "default", "fr"],
				["crypto", "alerts", "id"], ["crypto", "orders", "es"], ["crypto", "alerts", "pt_br"],
				["wixel", "default", "id"], ["wixel", "default", "fr"],
			]
		"desktop_min":
			jobs = [
				["browser", "results", "id"], ["browser", "results", "fr"], ["browser", "fivurr", "id"],
				["crypto", "default", "id"], ["crypto", "alerts", "id"], ["crypto", "default", "fr"], ["crypto", "alerts", "es"], ["crypto", "positions", "pt_br"],
				["wixel", "default", "id"], ["wixel", "pane_brief", "id"], ["wixel", "slot_colors", "fr"],
			]
		"screen_1366x768":
			jobs = [
				["browser", "results", "id"],
				["crypto", "default", "id"], ["crypto", "alerts", "en"],
				["wixel", "default", "id"],
			]
		"phone_compact":
			jobs = [
				["browser", "results", "id"], ["browser", "fivurr", "id"], ["browser", "results", "fr"],
				["crypto", "default", "id"], ["crypto", "history", "id"], ["crypto", "drawer_markets", "fr"], ["crypto", "alerts", "es"],
				["wixel", "default", "id"], ["wixel", "pane_picker", "id"],
			]
	for job in jobs:
		await _do_shot(str(job[0]), scenario, str(job[2]), str(job[1]), "")

func _do_shot(app: String, scenario: String, locale: String, state: String, wanted_name: String) -> void:
	UiPreferences.set_language_id(locale)
	await _setup_stage(scenario, true)
	_build_slot_for(app, scenario, true)
	var screen := await _make_screen(app, scenario, true)
	await _prepare_state(screen, app, state, scenario)
	# make sure browser home rendered when default
	if app == "browser" and state == "default":
		await _prepare_state(screen, app, "home", scenario)
	if app == "mail" and state == "default":
		await _prepare_state(screen, app, "detail", scenario)
	if app == "wixel" and state == "default":
		await settle(8)
	await settle(6)
	await tree.process_frame
	await tree.process_frame
	var img := win.get_texture().get_image()
	var fname := wanted_name
	if fname.is_empty():
		var state_part := "" if state == "default" else "_" + state
		fname = "b6_%s_%s%s_%s.png" % [app, scenario, state_part, locale]
	var path := out_dir + "/" + fname
	var err := img.save_png(path)
	print("A4 shot ", path, " err=", err, " size=", img.get_width(), "x", img.get_height())
	# also dump a quick layout line for evidence
	if current_screen != null:
		print("A4 shot screen size=", current_screen.size, " root=", win.size, " content_scale=", win.content_scale_size)
