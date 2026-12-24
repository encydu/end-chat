class_name TwerchScreen
extends PanelContainer

const TextCatalog = preload("res://src/services/text_catalog.gd")
const TextureProvider = preload("res://src/services/texture_provider.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const AVATAR_ROOT:= "res://assets/ui/twerch/"
const VERA_FLAG:= "vera_twerch_live"

const VERA_SUBSCRIBED_FLAG:= "vera_twerch_subscribed"

const BG:= Color("0e0e10")
const SURFACE:= Color("18181b")
const ELEVATED:= Color("1f1f23")
const INK:= Color("efeff1")
const MUTED:= Color("adadb8")
const FAINT:= Color("6a6a72")
const PURPLE:= Color("9147ff")
const PURPLE_DIM:= Color(0.569, 0.278, 1.0, 0.18)
const LIVE:= Color("eb0400")

const STREAMERS:= [
	{"id": "vera", "name": "vera.exe", "category": "clover", "viewers": 12, "followers": 0, "female": true, "flag": VERA_FLAG,
		"title": {"fr": "première fois ici soyez gentils 😭", "en": "first time here be nice 😭", "es": "primera vez aquí sed buenos 😭", "pt_br": "primeira vez aqui sejam gentis 😭", "id": "pertama kali di sini, tolong baik-baik 😭"}},
	{"id": "nyxx_plays", "name": "nyxx_plays", "category": "clover", "viewers": 2314, "followers": 17200, "female": true,
		"title": {"fr": "Ranked jusqu'à Diamant, pas de pause 😤", "en": "Ranked until Diamond, no breaks 😤", "es": "Ranked hasta Diamante, sin pausas 😤", "pt_br": "Ranqueada até Diamante, sem pausa 😤", "id": "Ranked sampai Diamond, tanpa jeda 😤"}},
	{"id": "kael_onfire", "name": "KaelOnFire", "category": "speedrun", "viewers": 8904, "followers": 64500, "female": false,
		"title": {"fr": "Speedrun any% — record du monde ce soir ?", "en": "Any% speedrun — world record tonight?", "es": "Speedrun any% — ¿récord mundial esta noche?", "pt_br": "Speedrun any% — recorde mundial hoje?", "id": "Speedrun any% — rekor dunia malam ini?"}},
	{"id": "lilou_exe", "name": "lilou.exe", "category": "chat", "viewers": 412, "followers": 3100, "female": true,
		"title": {"fr": "Papotage & chill 🍵 viens raconter ta journée", "en": "Chatting & chill 🍵 come tell me about your day", "es": "Charla & chill 🍵 ven a contarme tu día", "pt_br": "Papo & chill 🍵 vem contar seu dia", "id": "Ngobrol & santai 🍵 ceritakan harimu"}},
	{"id": "dr_zeppo", "name": "DrZeppo", "category": "horror", "viewers": 1087, "followers": 9800, "female": false,
		"title": {"fr": "Soirée frissons : on joue dans le noir", "en": "Scare night: playing in the dark", "es": "Noche de sustos: jugamos a oscuras", "pt_br": "Noite de sustos: jogando no escuro", "id": "Malam seram: main dalam gelap"}},
	{"id": "sora_cosplay", "name": "sora_cosplay", "category": "cosplay", "viewers": 1956, "followers": 12600, "female": true,
		"title": {"fr": "Essayage cosplay en direct ✨ vous choisissez", "en": "Live cosplay try-on ✨ you choose", "es": "Probando cosplays en directo ✨ vosotros elegís", "pt_br": "Provando cosplay ao vivo ✨ vocês escolhem", "id": "Coba cosplay langsung ✨ kalian yang pilih"}},
	{"id": "benjito", "name": "Benjito", "category": "retro", "viewers": 233, "followers": 1200, "female": false,
		"title": {"fr": "Retro night : la console de mon père", "en": "Retro night: my dad's console", "es": "Noche retro: la consola de mi padre", "pt_br": "Noite retrô: o console do meu pai", "id": "Malam retro: konsol ayahku"}},
	{"id": "mochi_bun", "name": "mochi.bun", "category": "clover", "viewers": 38, "followers": 206, "female": true,
		"title": {"fr": "je débute sur CloverWatch, soyez gentils 🥺", "en": "CloverWatch beginner, be nice 🥺", "es": "empiezo en CloverWatch, sed buenos 🥺", "pt_br": "começando no CloverWatch, sejam gentis 🥺", "id": "baru mulai di CloverWatch, tolong baik-baik 🥺"}},
	{"id": "tommy_gunz", "name": "T0mmyGunz", "category": "fps", "viewers": 5410, "followers": 41300, "female": false,
		"title": {"fr": "Soirée FPS avec les abonnés — rejoignez la game", "en": "FPS night with subs — join the game", "es": "Noche de FPS con los subs — entrad a la partida", "pt_br": "Noite de FPS com os subs — entra na partida", "id": "Malam FPS bareng subscriber — ikut main"}},
	{"id": "ambre_live", "name": "Ambre_Live", "category": "art", "viewers": 689, "followers": 5700, "female": true,
		"title": {"fr": "Je dessine vos persos 🎨 commandes ouvertes", "en": "Drawing your characters 🎨 requests open", "es": "Dibujo vuestros personajes 🎨 peticiones abiertas", "pt_br": "Desenhando seus personagens 🎨 pedidos abertos", "id": "Aku gambar karaktermu 🎨 pesanan dibuka"}},
	{"id": "yannick_irl", "name": "Yannick_IRL", "category": "irl", "viewers": 143, "followers": 870, "female": false,
		"title": {"fr": "Balade en ville, caméra à l'épaule", "en": "City walk, camera on the shoulder", "es": "Paseo por la ciudad, cámara al hombro", "pt_br": "Rolê pela cidade, câmera no ombro", "id": "Jalan-jalan kota, kamera di bahu"}},
]

var _engine: StoryEngine
var _scale:= 1.0
var _compact:= false
var _built:= false

var _subscribed: Dictionary = {}
var _cards: Dictionary = {}
var _notice: Label
var _notice_timer: SceneTreeTimer
var _notice_callback:= Callable()

func setup(engine: StoryEngine = null) -> void:
	_engine = engine
	if not _built: _build()
	else: _render()

func refresh() -> void:
	if not _built: _build()
	else: _render()

func set_compact_layout(compact: bool) -> void:
	_compact = compact
	_scale = 1.6 if compact else 1.0
	if _built: _render()

func _ready() -> void:
	if not _built: _build()

func visible_streamers() -> Array:
	var out:= []
	for raw in STREAMERS:
		var s: Dictionary = raw
		var flag:= str(s.get("flag", ""))
		if flag.is_empty() or (_engine != null and bool(_engine.flags.get(flag, false))):
			out.append(s)
	return out

func card_count() -> int:
	return _cards.size()

func is_subscribed(streamer_id: String) -> bool:
	if streamer_id == "vera" and _engine != null:
		return bool(_engine.flags.get(VERA_SUBSCRIBED_FLAG, false))
	return bool(_subscribed.get(streamer_id, false))

func toggle_subscribe(streamer_id: String) -> void:
	if streamer_id == "vera":
		if _engine == null or is_subscribed("vera"): return
		_engine.raise_flag(VERA_SUBSCRIBED_FLAG)
		_render()
		return
	_subscribed[streamer_id] = not is_subscribed(streamer_id)
	var button: Variant = _cards.get(streamer_id)
	if button is Button and is_instance_valid(button): _style_subscribe(button, streamer_id)

func _build() -> void:
	_built = true
	add_theme_stylebox_override("panel", UiKit.card_style(BG, 0))
	clip_contents = true
	_render()

func _render() -> void:
	_cancel_notice_timer()
	UiKit.clear(self)
	_cards.clear()
	var root:= UiKit.column(self, 0)
	root.add_child(_build_topbar())

	var scroll:= UiKit.scroll(root)
	var margin:= UiKit.pad(scroll, _px(20), _px(16), _px(20), _px(24))
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var streamers:= visible_streamers()
	if _compact:
		var column:= UiKit.column(margin, _px(14))
		column.add_child(_section_title(_t("twerch.live_now", "Live now")))
		_notice = _build_notice()
		column.add_child(_notice)
		for s in streamers: column.add_child(_build_card(s))
	else:
		var split:= UiKit.row(margin, _px(22), true)
		split.alignment = BoxContainer.ALIGNMENT_BEGIN
		split.add_child(_build_sidebar(streamers))
		var main:= UiKit.column(null, _px(12))
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.add_child(main)
		main.add_child(_section_title(_t("twerch.live_now", "Live now")))
		_notice = _build_notice()
		main.add_child(_notice)
		var grid:= UiKit.grid(main, 2, _px(14), _px(14))
		for s in streamers: grid.add_child(_build_card(s))

func _build_topbar() -> Control:
	var bar:= PanelContainer.new()
	bar.add_theme_stylebox_override("panel", UiKit.card_style(SURFACE, 0))
	var pad:= UiKit.pad(bar, _px(18), _px(10), _px(18), _px(10))
	var row:= UiKit.row(pad, _px(14), true, true)
	row.add_child(_logo_mark())
	var word:= UiKit.plain_label("Twerch", _px(20), INK)
	word.add_theme_font_size_override("font_size", _px(20))
	row.add_child(word)

	var search:= PanelContainer.new()
	search.add_theme_stylebox_override("panel", UiKit.card_style(ELEVATED, _px(8)))
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.custom_minimum_size = Vector2(0, _px(34))
	var search_pad:= UiKit.pad(search, _px(12), 0, _px(12), 0)
	var search_label:= UiKit.plain_label("🔍  " + _t("twerch.search", "Search"), _px(13), FAINT)
	search_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	search_pad.add_child(search_label)
	row.add_child(search)

	if not _compact:
		var tagline:= UiKit.plain_label(_t("twerch.tagline", "Watch. Chat. Support."), _px(13), MUTED)
		row.add_child(tagline)
	return bar

func _logo_mark() -> Control:
	var mark:= PanelContainer.new()
	mark.add_theme_stylebox_override("panel", UiKit.card_style(PURPLE, _px(8)))
	mark.custom_minimum_size = Vector2(_px(30), _px(30))
	var glyph:= UiKit.centered_label("▶", _px(13), INK)
	glyph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_child(glyph)
	return mark

func _section_title(text: String) -> Control:
	var row:= UiKit.row(null, _px(8), false, true)
	var dot:= _live_dot()
	row.add_child(dot)
	row.add_child(UiKit.plain_label(text, _px(17), INK))
	return row

func _live_dot() -> Control:
	var dot:= PanelContainer.new()
	dot.add_theme_stylebox_override("panel", UiKit.card_style(LIVE, _px(5)))
	dot.custom_minimum_size = Vector2(_px(10), _px(10))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return dot

func _build_notice() -> Label:
	var label:= UiKit.wrapped_label("", _px(12), MUTED)
	label.visible = false
	return label

func _build_sidebar(streamers: Array) -> Control:
	var side:= UiKit.column(null, _px(10))
	side.custom_minimum_size = Vector2(_px(240), 0)
	side.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var title:= UiKit.plain_label(_t("twerch.recommended", "Recommended channels").to_upper(), _px(11), MUTED)
	side.add_child(title)
	for raw in streamers:
		var s: Dictionary = raw
		var row:= UiKit.row(side, _px(8), true, true)
		row.add_child(_avatar(s, _px(30), _px(8)))
		var text:= UiKit.column(null, 0)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var name:= UiKit.plain_label(str(s.get("name", "")), _px(13), INK)
		name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text.add_child(name)
		var cat:= UiKit.plain_label(_category(str(s.get("category", ""))), _px(11), MUTED)
		text.add_child(cat)
		var count:= UiKit.row(null, _px(5), false, true)
		count.add_child(_live_dot())
		count.add_child(UiKit.plain_label(_compact_number(int(s.get("viewers", 0))), _px(13), MUTED))
		row.add_child(count)
	return side

func _build_card(s: Dictionary) -> Control:
	var id:= str(s.get("id", ""))
	var card:= PanelContainer.new()
	card.name = "Card_%s" % id
	card.add_theme_stylebox_override("panel", UiKit.card_style(SURFACE, _px(12)))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column:= UiKit.column(card, 0)

	var thumb:= _avatar(s, _px(200), _px(12), true)
	var overlay:= Control.new()
	overlay.custom_minimum_size = Vector2(0, _px(200))
	overlay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	thumb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(thumb)
	var badge:= _chip(_t("twerch.live", "LIVE"), LIVE, INK)
	badge.position = Vector2(_px(10), _px(10))
	overlay.add_child(badge)
	var viewers:= _chip(_t("twerch.viewers", "{n} viewers").replace("{n}", _compact_number(int(s.get("viewers", 0)))), Color(0, 0, 0, 0.65), INK)
	viewers.anchor_top = 1.0
	viewers.anchor_bottom = 1.0
	viewers.offset_left = _px(10)
	viewers.offset_right = _px(10)
	viewers.offset_top = -_px(44)
	viewers.offset_bottom = -_px(10)
	viewers.grow_horizontal = Control.GROW_DIRECTION_END
	viewers.grow_vertical = Control.GROW_DIRECTION_BEGIN
	overlay.add_child(viewers)
	var watch:= Button.new()
	watch.flat = true
	watch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	watch.pressed.connect( func() -> void: _say(_t("twerch.unavailable", "Playback isn't available in this version.")))
	overlay.add_child(watch)
	column.add_child(overlay)

	var body:= UiKit.pad(column, _px(12), _px(10), _px(12), _px(12))
	var lines:= UiKit.column(body, _px(8))
	var head:= UiKit.row(lines, _px(10), true)
	head.add_child(_avatar(s, _px(36), _px(18)))
	var text:= UiKit.column(null, _px(2))
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(text)
	text.add_child(UiKit.plain_label(str(s.get("name", "")), _px(14), INK))
	var title:= UiKit.wrapped_label(_stream_title(s), _px(13), MUTED)
	# 4 lines: the old cap of 2 silently dropped the 3rd line (fr/pt_br at the minimum
	# window); anything longer is still trimmed with an ellipsis, never dropped silently.
	title.max_lines_visible = 4
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.add_child(title)
	text.add_child(UiKit.plain_label(_category(str(s.get("category", ""))), _px(11), PURPLE))

	var foot:= UiKit.row(lines, _px(10), true, true)
	var count:= int(s.get("followers", 0))
	if id == "vera" and is_subscribed("vera"): count += 1
	var followers:= UiKit.plain_label(_t("twerch.followers", "{n} followers").replace("{n}", _compact_number(count)), _px(13), MUTED)
	followers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(followers)
	var subscribe:= UiKit.sized_button("", Vector2(_px(116), _px(32)), _px(13), Control.SIZE_SHRINK_END)
	subscribe.name = "Subscribe_%s" % id
	subscribe.pressed.connect( func() -> void: toggle_subscribe(id))
	_style_subscribe(subscribe, id)
	foot.add_child(subscribe)
	_cards[id] = subscribe
	return card

func _style_subscribe(button: Button, id: String) -> void:
	var on:= is_subscribed(id)
	button.text = _t("twerch.subscribed", "Subscribed ✓") if on else _t("twerch.subscribe", "Subscribe")
	var style:= UiKit.card_style(PURPLE_DIM if on else PURPLE, _px(6))
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	button.add_theme_color_override("font_focus_color", Color.WHITE)

func _chip(text: String, background: Color, ink: Color) -> Control:
	var chip:= PanelContainer.new()
	chip.add_theme_stylebox_override("panel", UiKit.card_style(background, _px(4)))
	var pad:= UiKit.pad(chip, _px(7), _px(3), _px(7), _px(3))
	var label:= UiKit.plain_label(text, _px(11), ink)
	pad.add_child(label)
	return chip

func _avatar(s: Dictionary, side: int, radius: int, cover: bool = false) -> Control:
	var texture:= TextureProvider.load_texture(AVATAR_ROOT + str(s.get("id", "")) + ".png")
	var frame:= PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UiKit.card_style(ELEVATED, radius))
	frame.clip_contents = true
	if cover:
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.custom_minimum_size = Vector2(0, side)
	else:
		frame.custom_minimum_size = Vector2(side, side)
		frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if texture != null:
		var image:= TextureRect.new()
		image.texture = texture
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		frame.add_child(image)
	else:
		var initial:= UiKit.centered_label(str(s.get("name", "?")).substr(0, 1).to_upper(), int(side * 0.4), FAINT)
		initial.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		frame.add_child(initial)
	return frame

func _say(text: String) -> void:
	if _notice == null or not is_instance_valid(_notice): return
	_notice.text = text
	_notice.visible = true
	var tree:= get_tree()
	if tree == null: return
	_cancel_notice_timer()
	var target:= _notice
	_notice_timer = tree.create_timer(2.5)
	_notice_callback = func() -> void:
		if is_instance_valid(target): target.visible = false
	_notice_timer.timeout.connect(_notice_callback)

func _cancel_notice_timer() -> void:
	if _notice_timer != null and _notice_callback.is_valid() and _notice_timer.timeout.is_connected(_notice_callback):
		_notice_timer.timeout.disconnect(_notice_callback)
	_notice_timer = null
	_notice_callback = Callable()

func _stream_title(s: Dictionary) -> String:
	var titles: Dictionary = s.get("title", {})
	var lang:= UiPreferences.get_language_id()
	return str(titles.get(lang, titles.get("en", titles.get("fr", ""))))

func _category(key: String) -> String:
	var fallback:= {"clover": "CloverWatch", "chat": "Papotage", "speedrun": "Speedrun", "horror": "Horreur",
		"cosplay": "Cosplay", "retro": "Rétro", "fps": "FPS", "art": "Art", "irl": "IRL"}
	return _t("twerch.cat." + key, str(fallback.get(key, key)))

static func _compact_number(n: int) -> String:
	var english:= UiPreferences.get_language_id() == "en"
	if n < 1000: return str(n)
	var value:= n / 1000.0
	var text:= ("%.1f" % value) if value < 100 else str(int(round(value)))
	if text.ends_with(".0"): text = text.substr(0, text.length() - 2)
	if english: return text + "K"
	return text.replace(".", ",") + " k"

func _t(key: String, fallback: String) -> String:
	return TextCatalog.ui_text(key, fallback)

func _px(value: int) -> int:
	return int(round(value * _scale))
