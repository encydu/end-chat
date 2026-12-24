extends Node
# B5 read-only legibility/overflow probe for the 0.64 group apps owned by writer B5:
# wallet (src/apps/wallet_screen.gd) and mail (src/apps/mail_screen.gd).
# Emulates the desktop shell slot (cs 0.64, host = catalog window minus frame/title/gutters)
# in two root-stretch states:
#   --root=stretch : project root stretch active (viewport 1600x1000, canvas_items/expand):
#                    root factor = min(win.x/1600, win.y/1000) (0.825 at 1320x960, 0.768 at 1366x768)
#   --root=off     : root.content_scale_mode = CONTENT_SCALE_MODE_DISABLED (principal decision, Opsi A)
# phone_compact always renders the 1080x2144 phone canvas (root stretch does not apply there).
# Writes only to --out=<dir>.

var tree: SceneTree
var win: Window

const SCREENS := {
	"wallet": preload("res://src/apps/wallet_screen.tscn"),
	"mail": preload("res://src/apps/mail_screen.tscn"),
}
const APP_TITLES := {"wallet": "Wallet", "mail": "Mail"}

const WalletState = preload("res://src/domain/wallet_state.gd")
const CryptoState = preload("res://src/domain/crypto_state.gd")
const FreelanceState = preload("res://src/domain/freelance_state.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const LOCALES := ["id", "en", "es", "fr", "pt_br"]
const APPS := ["wallet", "mail"]

# Emulated desktop scenarios (physical window size chosen by the desktop shell).
# cs = shell content scale override for the 0.64 group (os_window.gd, not owned by B5).
const SCENARIOS := {
	"desktop_default": {"screen": Vector2(1320, 960), "cs": 0.64, "phone": false},
	"desktop_min": {"screen": Vector2(1320, 960), "cs": 0.64, "phone": false},
	"screen_1366x768": {"screen": Vector2(1366, 768), "cs": 0.64, "phone": false},
	"phone_compact": {"screen": Vector2(1080, 2144), "cs": 1.0, "phone": true},
}
# catalog default / min window sizes (os_app_catalog.gd).
const WINDOW_DEFAULT := {"wallet": Vector2(1280, 860), "mail": Vector2(1240, 860)}
const WINDOW_MIN := {"wallet": Vector2(880, 620), "mail": Vector2(720, 600)}
const ROOT_BASE := Vector2(1600.0, 1000.0)
const PHONE_RATIO := 500.0 / 1080.0  # preview window 500x1000 over 1080x2144 canvas
const MAX_LOGICAL := {"wallet": 3200.0, "mail": 3200.0}
const TARGETS := {"judul_layar": 20.0, "heading": 16.0, "body": 13.0, "caption": 11.0, "tombol": 13.0, "badge": 11.0}
const IDEALS := {"judul_layar": 22.0, "heading": 18.0, "body": 14.0, "caption": 12.0, "tombol": 14.0, "badge": 12.0}
const ROLE_ORDER := ["judul_layar", "heading", "body", "caption", "tombol", "badge"]

var out_dir := ""
var mode := "measure"
var root_mode := "off"
var arg_app := ""
var arg_scenario := ""
var arg_locale := ""
var arg_state := ""
var arg_shot := ""
var stage: Control
var slot: Control
var current_screen: Control
var current_app := ""
var rows: Array = []
var dev_id := "mc_main"
var root_factor := 1.0
var stage_logical := Vector2.ZERO

func _ready() -> void:
	tree = get_tree()
	win = tree.root
	for arg in OS.get_cmdline_user_args():
		var key := arg.get_slice("=", 0).trim_prefix("--")
		var value := arg.get_slice("=", 1)
		match key:
			"out": out_dir = value
			"mode": mode = value
			"root": root_mode = value
			"app": arg_app = value
			"scenario": arg_scenario = value
			"locale": arg_locale = value
			"state": arg_state = value
			"shot": arg_shot = value
	if out_dir.is_empty():
		out_dir = ProjectSettings.globalize_path("user://b5-out")
	DirAccess.make_dir_recursive_absolute(out_dir)
	call_deferred("_run")

func _run() -> void:
	var dd := win.get_node_or_null("DeviceDirectory")
	if dd != null:
		dev_id = str(dd.current_device_id())
		print("B5 dev=", dev_id, " root=", root_mode)
	_seed_state()
	Engine.time_scale = 10.0
	if mode == "measure":
		print("B5 measure start root=", root_mode)
		var apps: Array = APPS if arg_app.is_empty() else [arg_app]
		var scenarios: Array = SCENARIOS.keys() if arg_scenario.is_empty() else [arg_scenario]
		var locales: Array = LOCALES if arg_locale.is_empty() else [arg_locale]
		for scenario in scenarios:
			await _setup_stage(scenario, false)
			for app in apps:
				for locale in locales:
					await _measure_app(app, scenario, locale)
		_save_rows()
		_print_digest()
		print("B5 measure done rows=", rows.size())
	elif mode == "shots":
		print("B5 shots start root=", root_mode)
		var scenarios: Array = SCENARIOS.keys() if arg_scenario.is_empty() else [arg_scenario]
		for scenario in scenarios:
			await _run_shots(scenario)
		print("B5 shots done root=", root_mode)
	elif mode == "shot":
		await _do_shot(arg_app, arg_scenario, arg_locale if not arg_locale.is_empty() else "id", arg_state if not arg_state.is_empty() else "default", arg_shot)
		print("B5 shot done")
	Engine.time_scale = 1.0
	await tree.process_frame
	tree.quit(0)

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

	FreelanceState.publish(dev_id)
	FreelanceState.advance(dev_id)
	var fstate: Dictionary = FreelanceState._device_state(dev_id)
	for i in range(3):
		FreelanceState._spawn_request(fstate, dev_id)
	var inbox: Array = FreelanceState.get_inbox(dev_id)
	print("B5 inbox jobs=", inbox.size())
	if not inbox.is_empty():
		var target: Dictionary = inbox[0]
		target["company"] = long_company
		target["first_name"] = long_first
		target["last_name"] = long_last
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
	print("B5 accepted job=", accepted_id)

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
	root_factor = 1.0
	if phone:
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		win.content_scale_size = Vector2i(1080, 2144)
		win.size = Vector2i(500, 1000) if visual else Vector2i(1080, 2144)
		root_factor = 1.0
		stage_logical = Vector2(1080, 2144)
	elif root_mode == "stretch":
		# "sebelum": project root stretch active (canvas_items / expand, base 1600x1000)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = Vector2i(int(ROOT_BASE.x), int(ROOT_BASE.y))
		win.size = Vector2i(int(screen_size.x), int(screen_size.y))
		root_factor = minf(screen_size.x / ROOT_BASE.x, screen_size.y / ROOT_BASE.y)
		stage_logical = Vector2(screen_size.x / root_factor, screen_size.y / root_factor)
	else:
		# "sesudah": desktop root stretch disabled (principal decision, Opsi A)
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		win.content_scale_size = Vector2i.ZERO
		win.size = Vector2i(int(screen_size.x), int(screen_size.y))
		root_factor = 1.0
		stage_logical = screen_size

	stage = Control.new()
	stage.name = "B5Stage"
	win.add_child(stage)
	stage.position = Vector2.ZERO
	stage.size = stage_logical
	if visual:
		var bg := ColorRect.new()
		bg.name = "B5Backdrop"
		bg.color = Color(0.07, 0.055, 0.12, 1.0)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stage.add_child(bg)
	wait_frames(2)

# host metrics computed in the coordinate space the desktop shell actually uses
# (stage_logical = viewport logical size: screen/root_factor with stretch, screen px with root off)
func _host_metrics(app: String, scenario: String) -> Dictionary:
	var cfg: Dictionary = SCENARIOS[scenario]
	var phone: bool = cfg.phone
	if phone:
		var logical := Vector2(1080.0, 1920.0)
		return {"frame": Rect2(Vector2.ZERO, Vector2(1080, 2144)), "host": Rect2(0, 96, 1080, 1920), "cs": 1.0, "logical": logical, "phone": true, "eff_ratio": PHONE_RATIO}
	var work := Vector2(stage_logical.x, stage_logical.y - 42.0 - 94.0)  # top bar 42, dock reserve 94 (defaults)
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
	return {"frame": Rect2(Vector2(24, 42), win_size), "host": Rect2(Vector2(24 + 8, 42 + 45), host), "cs": cs, "logical": logical, "phone": false, "eff_ratio": cs * root_factor}

func _build_slot_for(app: String, scenario: String, visual: bool) -> Dictionary:
	if slot != null and is_instance_valid(slot):
		if slot.get_parent() != null:
			slot.get_parent().remove_child(slot)
		slot.queue_free()
	slot = null
	var m := _host_metrics(app, scenario)
	var logical: Vector2 = m.logical
	slot = Control.new()
	slot.name = "B5Slot"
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
			var frame_panel := Panel.new()
			frame_panel.name = "B5WindowFrame"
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
			host_panel.name = "B5ContentHost"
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
	return m

func _make_screen(app: String, scenario: String, visual: bool) -> Control:
	if current_screen != null and is_instance_valid(current_screen):
		if current_screen.get_parent() != null:
			current_screen.get_parent().remove_child(current_screen)
		current_screen.queue_free()
		current_screen = null
	if slot != null:
		for child in slot.get_children():
			slot.remove_child(child)
			child.queue_free()
	await tree.process_frame
	var cfg: Dictionary = SCENARIOS[scenario]
	var phone: bool = cfg.phone
	Engine.set_meta("ec_phone_mode", phone)
	var screen: Control = SCREENS[app].instantiate()
	screen.name = "%s_B5" % app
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

# ---------------------------------------------------------------- app state prep
func _prepare_state(screen: Control, app: String, state: String, scenario: String) -> void:
	if app == "mail":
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

func _is_narrow_mail(screen: Control) -> bool:
	var val: Variant = screen.get("_narrow")
	return val != null and bool(val)

func _measure_app(app: String, scenario: String, locale: String) -> void:
	UiPreferences.set_language_id(locale)
	print("B5 m root=", root_mode, " ", scenario, " ", app, " ", locale, " rf=", "%.4f" % root_factor)
	_build_slot_for(app, scenario, false)
	var screen := await _make_screen(app, scenario, false)
	await _prepare_state(screen, app, "detail", scenario)
	if screen.has_method("set_process"):
		screen.set_process(false)
	await settle(2)
	_collect(screen, app, scenario, locale, "detail")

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
	var anc_names: Array = []
	var parent: Node = c.get_parent()
	var in_scroll := false
	var guard := 0
	while parent != null and parent != c and guard < 40:
		if parent is Control:
			var nm := str(parent.name)
			if nm.ends_with("_B5"):
				break
			if not nm.begins_with("@") and not nm.begins_with("B5"):
				anc_names.append(nm)
		if parent is ScrollContainer:
			in_scroll = true
		parent = parent.get_parent()
		guard += 1
	var type_name := str(c.get_class())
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
		"%.1f" % fs, "%.4f" % eff_ratio, "%.2f" % eff_px, "%.1f" % single_w, "%.1f" % w, "%.1f" % h, "%.1f" % min_size.x, "%.1f" % min_size.y,
		"%.1f" % parent_w, "%d" % autowrap, "1" if clip else "0", "%d" % overrun,
		"%d" % int(d["line_count"]), "%d" % int(d["vis_lines"]), "1" if in_scroll else "0",
		"%.1f" % rect.position.x, "%.1f" % rect.end.x, "%.1f" % rect.position.y, "%.1f" % rect.end.y,
		"1" if overflows_text else "0", "1" if truncated_text else "0", "1" if min_gt_size else "0",
		"1" if out_parent_x else "0", "1" if out_screen_x else "0", "1" if out_screen_y else "0",
		"1" if vertical_squeeze else "0", "1" if v_truncated else "0",
		"1" if btn_text_over else "0", "%.1f" % btn_need,
	])

const HEADER := "scenario\tapp\tlocale\tstate\trole\tclass\tnode_name\tancestors\ttext\tfs_logical\teff_ratio\teff_px\tsingle_w\tw\th\tmin_w\tmin_h\tparent_w\tautowrap\tclip\toverrun\tline_count\tvis_lines\tin_scroll\tx0\tx1\ty0\ty1\tflag_text_overflow\tflag_truncated\tflag_min_gt_size\tflag_out_parent_x\tflag_out_screen_x\tflag_out_screen_y\tflag_v_squeeze\tflag_v_truncated\tflag_btn_text_over\tbtn_need_w"

func _save_rows() -> void:
	var path := out_dir + "/b5_nodes.tsv"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		print("B5 cannot open ", path)
		return
	f.store_string(HEADER + "\n")
	for r in rows:
		f.store_line("\t".join(PackedStringArray(r)))
	f.close()
	print("B5 wrote ", path, " rows=", rows.size())

# summary: per scenario/app/locale/role min eff_px + below-target counts + overflow counters
func _print_digest() -> void:
	var path := out_dir + "/b5_summary.tsv"
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string("root\tscenario\tapp\tlocale\trole\tcount\tmin_eff_px\tbelow_target\tbelow_target_px\tbelow_ideal\tbelow_ideal_px\tverdict\n")
	var groups := {}
	for r in rows:
		var key := "%s|%s|%s" % [r[0], r[1], r[2]]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(r)
	var keys := groups.keys()
	keys.sort()
	var hard_totals := {}
	for key in keys:
		var list: Array = groups[key]
		var parts: PackedStringArray = key.split("|")
		var scenario: String = parts[0]
		var app: String = parts[1]
		var locale: String = parts[2]
		var role_stats := {}
		var hard := 0
		var soft_y := 0
		var truncs := []
		for r in list:
			var role: String = r[4]
			var eff: float = float(r[11])
			if not role_stats.has(role):
				role_stats[role] = {"n": 0, "min": 1e9, "below": 0, "below_px": [], "below_i": 0, "below_i_px": []}
			var st: Dictionary = role_stats[role]
			st.n += 1
			st.min = minf(st.min, eff)
			var target: float = float(TARGETS.get(role, 0.0))
			var ideal: float = float(IDEALS.get(role, 0.0))
			if eff + 0.005 < target:
				st.below += 1
				st.below_px.append("%s=%.2f" % [str(r[8]).substr(0, 24), eff])
			if eff + 0.005 < ideal:
				st.below_i += 1
				st.below_i_px.append("%s=%.2f" % [str(r[8]).substr(0, 24), eff])
			# overflow flags (indexes: 28..36)
			var text_over: bool = r[28] == "1"
			var trunc: bool = r[29] == "1"
			var min_gt: bool = r[30] == "1"
			var out_px: bool = r[31] == "1"
			var out_sx: bool = r[32] == "1"
			var out_sy: bool = r[33] == "1"
			var v_sq: bool = r[34] == "1"
			var v_tr: bool = r[35] == "1"
			var btn_over: bool = r[36] == "1"
			var in_scroll: bool = r[23] == "1"
			if text_over or min_gt or out_px or out_sx or v_sq or v_tr or btn_over or (out_sy and not in_scroll):
				hard += 1
			elif out_sy and in_scroll:
				soft_y += 1
			if trunc:
				truncs.append("%s|%s|%s w=%s single=%s" % [role, str(r[6]), str(r[8]).substr(0, 40), str(r[13]), str(r[12])])
		var order: Array = ROLE_ORDER.duplicate()
		for role in role_stats.keys():
			if not order.has(role):
				order.append(role)
		for role in order:
			if not role_stats.has(role):
				continue
			var st2: Dictionary = role_stats[role]
			var verdict := "PASS"
			if st2.below > 0:
				verdict = "GAGAL"
			elif st2.below_i > 0:
				verdict = "PASS(di bawah ideal)"
			f.store_line("\t".join(PackedStringArray([
				root_mode, scenario, app, locale, role, str(st2.n), "%.2f" % st2.min,
				str(st2.below), ",".join(PackedStringArray(st2.below_px.slice(0, 8))),
				str(st2.below_i), ",".join(PackedStringArray(st2.below_i_px.slice(0, 8))),
				verdict,
			])))
		var hkey := "%s|%s|%s" % [scenario, app, locale]
		hard_totals[hkey] = {"hard": hard, "soft_y": soft_y, "trunc": truncs.size(), "truncs": truncs.slice(0, 8)}
	f.close()
	var of := FileAccess.open(out_dir + "/b5_overflow.tsv", FileAccess.WRITE)
	if of != null:
		of.store_string("root\tscenario\tapp\tlocale\thard_overflow\tsoft_out_y_in_scroll\ttruncated\titems\n")
		var okeys := hard_totals.keys()
		okeys.sort()
		for k in okeys:
			var v: Dictionary = hard_totals[k]
			var parts2: PackedStringArray = k.split("|")
			of.store_line("\t".join(PackedStringArray([root_mode, parts2[0], parts2[1], parts2[2], str(v.hard), str(v.soft_y), str(v.trunc), "; ".join(PackedStringArray(v.truncs))])))
		of.close()
	print("B5 summary written root=", root_mode, " out=", out_dir)

# ---------------------------------------------------------------- screenshots
func _run_shots(scenario: String) -> void:
	await _setup_stage(scenario, true)
	for locale in ["id", "en", "es", "fr", "pt_br"]:
		await _do_shot("wallet", scenario, locale, "default", "")
		await _do_shot("mail", scenario, locale, "detail", "")

func _do_shot(app: String, scenario: String, locale: String, state: String, wanted_name: String) -> void:
	UiPreferences.set_language_id(locale)
	await _setup_stage(scenario, true)
	_build_slot_for(app, scenario, true)
	var screen := await _make_screen(app, scenario, true)
	await _prepare_state(screen, app, state, scenario)
	if screen.has_method("set_process"):
		screen.set_process(false)
	await settle(6)
	await tree.process_frame
	await tree.process_frame
	var img := win.get_texture().get_image()
	var fname := wanted_name
	if fname.is_empty():
		fname = "b5_%s_%s_%s_%s.png" % [root_mode, app, scenario, locale]
	var path := out_dir + "/" + fname
	var err := img.save_png(path)
	print("B5 shot ", path, " err=", err, " size=", img.get_width(), "x", img.get_height())
