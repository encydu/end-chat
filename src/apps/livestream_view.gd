extends PanelContainer

signal closed
signal event_occurred(event: Dictionary)

const Store = preload("res://src/domain/livestream_state.gd")
const Session = preload("res://src/domain/livestream_session.gd")
const Wallet = preload("res://src/domain/wallet_state.gd")
const Preferences = preload("res://src/services/ui_preferences.gd")
const Context = preload("res://src/services/story_context.gd")
const STRINGS:= {
	"back": ["Retour", "Back", "Volver", "Voltar", "Kembali"],
	"confidence": ["Envie de Vera", "Vera's desire", "Ganas de Vera", "Vontade da Vera", "Keinginan Vera"],
	"viewers": ["spectateurs", "viewers", "espectadores", "espectadores", "penonton"],
	"balance": ["Solde", "Balance", "Saldo", "Saldo", "Saldo"],
	"donate": ["Donner", "Donate", "Donar", "Doar", "Donasi"],
	"ended": ["Le direct est terminé.", "The stream has ended.", "El directo ha terminado.", "A transmissão terminou.", "Siarannya sudah selesai."],
	"reply": ["Choisis un commentaire", "Choose a comment", "Elige un comentario", "Escolha um comentário", "Pilih komentar"],
	"cooldown": ["Prochain don dans %d s", "Next donation in %d s", "Próxima donación en %d s", "Próxima doação em %d s", "Donasi berikutnya dalam %d dtk"],
	"insufficient_funds": ["Solde insuffisant.", "Insufficient funds.", "Saldo insuficiente.", "Saldo insuficiente.", "Saldo tidak cukup."],
	"card_frozen": ["Ta carte est bloquée.", "Your card is frozen.", "Tu tarjeta está bloqueada.", "Seu cartão está bloqueado.", "Kartumu dibekukan."],
	"limit_reached": ["Plafond de paiement atteint.", "Payment limit reached.", "Límite de pago alcanzado.", "Limite de pagamento atingido.", "Batas pembayaran tercapai."],
	"invalid_amount": ["Montant invalide.", "Invalid amount.", "Importe no válido.", "Valor inválido.", "Nominal tidak valid."],
	"payment_in_progress": ["Paiement déjà en cours.", "Payment already in progress.", "Pago ya en curso.", "Pagamento já em andamento.", "Pembayaran sedang diproses."],
	"payment_unavailable": ["Paiement indisponible.", "Payment unavailable.", "Pago no disponible.", "Pagamento indisponível.", "Pembayaran tidak tersedia."],
	"contactless_disabled": ["Paiement sans contact désactivé.", "Contactless payment is off.", "Pago sin contacto desactivado.", "Pagamento por aproximação desativado.", "Pembayaran tanpa kontak dinonaktifkan."],
	"contactless_limit": ["Plafond sans contact dépassé.", "Contactless limit exceeded.", "Límite sin contacto superado.", "Limite por aproximação excedido.", "Batas pembayaran tanpa kontak terlampaui."],
	"unavailable": ["Direct indisponible.", "Stream unavailable.", "Directo no disponible.", "Transmissão indisponível.", "Siaran tidak tersedia."],
	"viewer": ["Un spectateur", "A viewer", "Un espectador", "Um espectador", "Seorang penonton"],
	"donation": ["%s a donné %d %s", "%s donated %d %s", "%s donó %d %s", "%s doou %d %s", "%s memberi %d %s"],
	"live": ["EN DIRECT", "LIVE", "EN DIRECTO", "AO VIVO", "LANGSUNG"],
	"chat_title": ["CHAT DU STREAM", "STREAM CHAT", "CHAT DEL DIRECTO", "CHAT DA LIVE", "OBROLAN SIARAN"],
	"your_comment": ["Ton commentaire", "Your comment", "Tu comentario", "Seu comentário", "Komentarmu"],
	"support": ["Soutenir la chaîne", "Support the channel", "Apoyar el canal", "Apoiar o canal", "Dukung salurannya"],
}

const BG:= Color("0e0e10")
const SURFACE:= Color("18181b")
const ELEVATED:= Color("1f1f23")
const LINE:= Color("2f2f35")
const PURPLE:= Color("9147ff")
const PURPLE_SOFT:= Color(0.569, 0.278, 1.0, 0.22)
const LIVE_RED:= Color("eb0400")
const INK:= Color("efeff1")
const MUTED:= Color("adadb8")
const GOLD:= Color("f5c542")

const NAME_COLORS:= [Color("ff4a4a"), Color("1e90ff"), Color("00c853"), Color("ff7f50"), Color("9acd32"),
	Color("ff69b4"), Color("ffd700"), Color("00ced1"), Color("ba55d3"), Color("ff8c00"), Color("7fffd4"), Color("f08080")]

var _definition: Dictionary = {}
var _session
var _generation:= -1
var _sequence:= 0
var _built:= false
var _choice_key:= -2
var _title: Label
var _stats: Label
var _timer: Label
var _gauge: ProgressBar
var _gauge_label: Label
var _balance: Label
var _notice: Label
var _dialogue: Label
var _speaker: Label
var _bubble: Control
var _prompt: Label
var _choice_timer: Label
var _choice_bar: ProgressBar
var _choices: VBoxContainer
var _chat: RichTextLabel
var _split: BoxContainer
var _stage: AspectRatioContainer
var _background: TextureRect
var _sprite: TextureRect
var _donations: Array[Button] = []
var _options: Array[Button] = []
var _column: VBoxContainer
var _bottom: VBoxContainer
var _typed:= 0.0
var _stage_card: PanelContainer
var _notice_reason:= ""
var _notice_amount:= 0

var viewer_alerts:= true

func setup(definition: Dictionary) -> bool:
	_definition = definition.duplicate(true)
	if not _built: _build()
	_reconnect_session()
	_refresh()
	return _session != null

func _ready() -> void:
	if not _built: _build()
	resized.connect(_layout)
	_layout()

func set_visuals(background: Texture2D, sprite: Texture2D) -> void:
	if not _built: _build()
	_background.texture = background
	_sprite.texture = sprite

const SCREEN_LIGHT_SHADER:= "\nshader_type canvas_item;\nuniform vec3 glow = vec3(0.70, 0.82, 1.0);\nuniform float strength = 0.24;\nvoid fragment() {\n\tvec4 c = texture(TEXTURE, UV) * COLOR;\n\tfloat d = distance(UV, vec2(0.5, 0.32));\n\tfloat light = clamp(1.0 - d * 1.35, 0.0, 1.0);\n\tfloat flicker = 1.0 + 0.035 * sin(TIME * 2.3) + 0.02 * sin(TIME * 7.1);\n\tvec3 lit = mix(c.rgb, c.rgb * glow * 1.22, strength * light * flicker);\n\tlit += glow * 0.05 * light * flicker;\n\tlit *= mix(0.84, 1.0, light);\n\tCOLOR = vec4(lit, c.a);\n}\n"

func set_screen_light(on: bool) -> void:
	if not _built: _build()
	if not on:
		_sprite.material = null
		_background.modulate = Color.WHITE
		return

	_background.modulate = Color(0.52, 0.48, 0.62)
	var shader:= Shader.new()
	shader.code = SCREEN_LIGHT_SHADER
	var material:= ShaderMaterial.new()
	material.shader = shader
	_sprite.material = material

func set_dialogue(text: String) -> void:
	if not _built: _build()
	if text == _dialogue.text: return
	_dialogue.text = text
	_dialogue.visible_characters = 0
	_typed = 0.0
	_bubble.visible = not text.is_empty()

func set_speaker(name: String) -> void:
	if not _built: _build()
	_speaker.text = name

func append_chat(author: String, text: String, kind: String = "chat") -> void:
	if not _built: _build()
	match kind:
		"alert":
			_chat.push_color(GOLD)
			_chat.add_text("💸 ")
			_chat.push_bold()
			_chat.add_text(author)
			_chat.pop()
			_chat.add_text(" " + text)
			_chat.pop()
		"system":
			_chat.push_color(MUTED)
			_chat.add_text(text)
			_chat.pop()
		_:
			if kind == "mc":
				_chat.push_color(PURPLE)
				_chat.add_text("★ ")
				_chat.pop()
			_chat.push_color(PURPLE if kind == "mc" else name_color(author))
			_chat.push_bold()
			_chat.add_text(author)
			_chat.pop()
			_chat.pop()
			_chat.add_text(" : ")
			if kind == "request":
				_chat.push_color(GOLD)
				_chat.add_text(text.substr(0, text.find(")") + 1) + " ")
				_chat.pop()
				text = text.substr(text.find(")") + 2) if text.begins_with("(") else text
			_chat.push_color(INK)
			_chat.add_text(text)
			_chat.pop()
	_chat.newline()
	while _chat.get_paragraph_count() > Session.MAX_HISTORY: _chat.remove_paragraph(0)

static func name_color(author: String) -> Color:
	return NAME_COLORS[absi(author.hash()) % NAME_COLORS.size()]

func add_controls(node: Control) -> void:
	if not _built: _build()
	_bottom.add_child(node)

func session():
	return _session

func _process(delta: float) -> void:
	if _built and _dialogue.visible_characters >= 0 and _dialogue.visible_characters < _dialogue.text.length():
		_typed += delta * 45.0
		_dialogue.visible_characters = mini(int(_typed), _dialogue.text.length())
		if _dialogue.visible_characters >= _dialogue.text.length(): _dialogue.visible_characters = -1
	if not is_visible_in_tree() or _definition.is_empty(): return
	if _generation != Store.generation: _reconnect_session()
	if _session == null: return
	if not Context.is_story_held(): _session.advance(delta)
	for event in _session.events_after(_sequence):
		_show_event(event)
		_sequence = int(event.sequence)
		event_occurred.emit(event)
	_refresh()

func _reconnect_session() -> void:
	_generation = Store.generation
	_session = Store.open(_definition)
	_sequence = 0
	_choice_key = -2
	_chat.clear()
	if _session == null:
		show_notice("unavailable")
		return
	show_notice("")

	for event in _session.events_after(0):
		_show_event(event)
		_sequence = int(event.sequence)

func _build() -> void:
	_built = true
	add_theme_stylebox_override("panel", _box(BG, 0))

	var scroll:= ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	_column = column
	column.add_child(_build_header())

	_split = BoxContainer.new()
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_theme_constant_override("separation", 12)
	_split.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_split)

	_stage_card = PanelContainer.new()
	_stage_card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_stage_card.clip_contents = true
	_stage_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_card.size_flags_stretch_ratio = 1.0
	_split.add_child(_stage_card)
	_stage = AspectRatioContainer.new()
	_stage.ratio = 2.0 / 3.0
	_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage.custom_minimum_size = Vector2(0, 120)
	_stage_card.add_child(_stage)
	var frame:= PanelContainer.new()
	frame.add_theme_stylebox_override("panel", _box(Color.BLACK, 16, LINE))
	frame.clip_contents = true
	_stage.add_child(frame)
	var canvas:= Control.new()
	canvas.clip_contents = true
	frame.add_child(canvas)
	_background = TextureRect.new()
	_background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(_background)

	_sprite = _image(canvas)
	_sprite.anchor_top = 0.24
	_sprite.offset_top = 0
	canvas.add_child(_build_overlay_top())
	_build_bubble(canvas)
	canvas.add_child(_build_choices())

	var side:= VBoxContainer.new()
	side.add_theme_constant_override("separation", 10)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.size_flags_stretch_ratio = 0.9
	_split.add_child(side)
	var chat_card:= PanelContainer.new()
	chat_card.add_theme_stylebox_override("panel", _box(SURFACE, 12, LINE, 10))
	chat_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(chat_card)
	var chat_column:= VBoxContainer.new()
	chat_column.add_theme_constant_override("separation", 6)
	chat_card.add_child(chat_column)
	var chat_title:= _label(chat_column, 11, MUTED)
	chat_title.text = _t("chat_title")
	_chat = RichTextLabel.new()
	_chat.name = "LiveChat"
	_chat.bbcode_enabled = false
	_chat.scroll_following = true
	_chat.selection_enabled = false
	_chat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_chat.custom_minimum_size = Vector2(240, 120)
	_chat.add_theme_color_override("default_color", INK)
	_chat.add_theme_font_size_override("normal_font_size", 12)
	_chat.add_theme_font_size_override("bold_font_size", 12)
	chat_column.add_child(_chat)
	side.add_child(_build_support())
	_choices.hide()
	for button in _donations: button.disabled = true

func _build_header() -> Control:
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var back:= Button.new()
	back.text = "‹ " + _t("back")
	back.focus_mode = Control.FOCUS_ALL
	back.custom_minimum_size.y = 44
	_style_button(back, ELEVATED, INK)
	back.pressed.connect( func(): hide();closed.emit())
	row.add_child(back)
	_title = _label(row, 17, INK)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return row

func _build_overlay_top() -> Control:
	var top:= VBoxContainer.new()
	top.anchor_left = 0.0
	top.anchor_right = 1.0
	top.offset_left = 10
	top.offset_right = -10
	top.offset_top = 10
	top.add_theme_constant_override("separation", 6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(row)
	var live:= PanelContainer.new()
	live.add_theme_stylebox_override("panel", _box(LIVE_RED, 5, Color.TRANSPARENT, 4))
	_label(live, 11, Color.WHITE).text = "● " + _t("live")
	row.add_child(live)
	var viewers:= PanelContainer.new()
	viewers.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.55), 5, Color.TRANSPARENT, 4))
	_stats = _label(viewers, 11, Color.WHITE)
	row.add_child(viewers)
	var filler:= Control.new()
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(filler)
	var clock:= PanelContainer.new()
	clock.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.55), 5, Color.TRANSPARENT, 4))
	_timer = _label(clock, 11, Color.WHITE)
	row.add_child(clock)
	top.add_child(_build_gauge())
	return top

func _build_bubble(canvas: Control) -> void:
	_bubble = BubbleShape.new()
	_bubble.anchor_left = 0.05
	_bubble.anchor_right = 0.8
	_bubble.anchor_top = 0.115
	_bubble.anchor_bottom = 0.265
	_bubble.visible = false
	canvas.add_child(_bubble)
	var box:= VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	_bubble.add_child(box)
	(_bubble as BubbleShape).content = box
	_speaker = _label(box, 13, PURPLE)
	_speaker.text = "Vera"
	_dialogue = _label(box, 15, Color("1a1523"))
	_dialogue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dialogue.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dialogue.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING

	_bubble.resized.connect( func() -> void:
		var font:= clampi(int(_bubble.size.y / 7.0), 11, 24)
		_dialogue.add_theme_font_size_override("font_size", font)
		_speaker.add_theme_font_size_override("font_size", maxi(10, font - 3)))

func _build_gauge() -> Control:
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.5), 8, Color.TRANSPARENT, 6))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box:= VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)
	_gauge_label = _label(box, 11, Color.WHITE)
	var track:= Control.new()
	track.custom_minimum_size.y = 10
	box.add_child(track)
	_gauge = ProgressBar.new()
	_gauge.max_value = 100
	_gauge.show_percentage = false
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gauge.add_theme_stylebox_override("background", _box(Color(1, 1, 1, 0.15), 5))
	_gauge.add_theme_stylebox_override("fill", _box(PURPLE, 5))
	track.add_child(_gauge)

	for mark in [[0.6, "❤️"], [0.985, "✨"]]:
		var label:= _label(track, 11, Color.WHITE)
		label.text = str(mark[1])
		label.anchor_left = float(mark[0])
		label.anchor_right = float(mark[0])
		label.offset_left = -7
		label.offset_top = -4
	return card

func _build_choices() -> Control:
	_choices = VBoxContainer.new()
	_choices.anchor_left = 0.0
	_choices.anchor_right = 1.0
	_choices.anchor_top = 1.0
	_choices.anchor_bottom = 1.0
	_choices.offset_left = 10
	_choices.offset_right = -10
	_choices.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_choices.offset_bottom = -10
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color(0.07, 0.06, 0.1, 0.62), 12, Color(0.569, 0.278, 1.0, 0.8), 8))
	_choices.add_child(card)
	var box:= VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)
	card.add_child(box)
	var head:= HBoxContainer.new()
	box.add_child(head)
	var tag:= _label(head, 11, Color("c9a8ff"))
	tag.text = "✎ " + _t("your_comment")
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choice_timer = _label(head, 11, Color.WHITE)
	_prompt = _label(box, 12, Color.WHITE)
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_choice_bar = ProgressBar.new()
	_choice_bar.max_value = Session.RESPONSE_WINDOW
	_choice_bar.show_percentage = false
	_choice_bar.custom_minimum_size.y = 3
	_choice_bar.add_theme_stylebox_override("background", _box(Color(1, 1, 1, 0.15), 2))
	_choice_bar.add_theme_stylebox_override("fill", _box(PURPLE, 2))
	box.add_child(_choice_bar)
	for index in 3:
		var button:= Button.new()
		button.name = "LiveChoice%d" % index
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size.y = 44
		button.focus_mode = Control.FOCUS_ALL
		button.add_theme_font_size_override("font_size", 13)
		_style_button(button, Color(1, 1, 1, 0.12), Color.WHITE)
		button.pressed.connect(_choose.bind(button))
		box.add_child(button)
		_options.append(button)
	return _choices

func _build_support() -> Control:
	var card:= PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(SURFACE, 10, LINE, 10))
	_bottom = VBoxContainer.new()
	_bottom.add_theme_constant_override("separation", 8)
	card.add_child(_bottom)
	var head:= HBoxContainer.new()
	_bottom.add_child(head)
	var title:= _label(head, 13, INK)
	title.text = "💜 " + _t("support")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_balance = _label(head, 12, MUTED)
	var donations:= HFlowContainer.new()
	donations.add_theme_constant_override("h_separation", 8)
	donations.add_theme_constant_override("v_separation", 8)
	_bottom.add_child(donations)
	for amount in Session.DONATIONS:
		var button:= Button.new()
		button.set_meta("amount", amount)
		button.name = "Donate%d" % amount
		button.focus_mode = Control.FOCUS_ALL
		button.custom_minimum_size = Vector2(96, 44)
		_style_button(button, PURPLE, Color.WHITE)
		button.pressed.connect(_donate.bind(amount))
		donations.add_child(button)
		_donations.append(button)
	_notice = _label(_bottom, 12, Color("ff8a80"))
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return card

func _layout() -> void:
	if not _built: return
	_split.vertical = size.x < 700
	_chat.custom_minimum_size.x = 0 if _split.vertical else 260

	_stage_card.custom_minimum_size = Vector2(0, size.x * 1.5) if _split.vertical else Vector2.ZERO
	_chat.custom_minimum_size.y = 200 if _split.vertical else 120

func _refresh() -> void:
	if _session == null: return
	var state: Dictionary = _session.state
	_title.text = str(_definition.get("channel", "Twerch"))
	var seconds:= maxi(0, ceili(Session.DURATION - float(state.elapsed)))
	_stats.text = "👁 %d" % int(state.viewers)
	_timer.text = "%02d:%02d" % [seconds / 60, seconds % 60]
	var icon:= " ✨" if int(state.confidence) >= 100 else (" ❤️" if int(state.confidence) >= 60 else "")
	_gauge_label.text = "💜 %s : %d / 100%s" % [_t("confidence"), int(state.confidence), icon]
	_gauge.value = int(state.confidence)
	var currency:= Wallet.get_currency("mc_main")
	_balance.text = "%s : %.2f %s" % [_t("balance"), Wallet.get_balance("mc_main"), currency]
	for button in _donations:
		var amount:= int(button.get_meta("amount"))
		button.text = "%s %d %s" % [_t("donate"), amount, currency]
		button.disabled = not _session.donation_reason(amount).is_empty()
	var active: Dictionary = state.active_round
	_choices.visible = not active.is_empty()
	if not active.is_empty():
		var left:= maxf(0.0, float(active.deadline) - float(state.elapsed))
		_choice_timer.text = "%d s" % ceili(left)
		_choice_bar.value = left
		if _choice_key != int(active.index):
			_choice_key = int(active.index)
			var round_data: Dictionary = _definition.rounds[_choice_key]
			_prompt.text = _localized(round_data.get("prompt", {}), _t("reply"))
			for index in 3:
				var option_index:= int(active.order[index])
				_options[index].text = "  " + _localized(round_data.options[option_index].text)
				_options[index].set_meta("round", _choice_key)
				_options[index].set_meta("option", option_index)
	if bool(state.ended):
		_notice_reason = "ended"
		_notice_amount = 0
		_apply_notice()
	elif float(state.next_donation) > float(state.elapsed):
		for button in _donations:
			button.tooltip_text = _t("cooldown") % ceili(float(state.next_donation) - float(state.elapsed))
		_refresh_notice()
	else:
		for button in _donations: button.tooltip_text = ""
		_refresh_notice()

func _refresh_notice() -> void:
	if not _notice_reason.is_empty():
		if _notice_reason == "cooldown":
			if _session == null or float(_session.state.elapsed) >= float(_session.state.next_donation):
				_notice_reason = ""
		elif _notice_donation_failure_resolved(_notice_reason, _notice_amount):
			_notice_reason = ""
	_apply_notice()

func _notice_donation_failure_resolved(reason: String, amount: int) -> bool:
	match reason:
		"insufficient_funds": return Wallet.can_afford("mc_main", amount)
		"card_frozen": return not Wallet.is_card_frozen("mc_main")
		"limit_reached":
			var limit:= Wallet.get_card_limit("mc_main")
			return limit <= 0.0 or Wallet.get_card_spent("mc_main") + amount <= limit
		"contactless_disabled": return Wallet.is_contactless_enabled("mc_main")
		"contactless_limit": return amount <= Wallet.CONTACTLESS_LIMIT
		"payment_in_progress": return true
		_: return false

func show_notice(reason: String, amount: int = 0) -> void:
	if not _built: _build()
	_notice_reason = reason
	_notice_amount = amount if not reason.is_empty() else 0
	_apply_notice()

func _apply_notice() -> void:
	if _notice == null: return
	if _notice_reason.is_empty():
		_notice.text = ""
		return
	if _notice_reason == "cooldown" and _session != null:
		_notice.text = _t("cooldown") % maxi(0, ceili(float(_session.state.next_donation) - float(_session.state.elapsed)))
		return
	_notice.text = _t(_notice_reason)

func _choose(button: Button) -> void:
	if _session == null or _generation != Store.generation or Context.is_story_held(): return
	_session.choose(int(button.get_meta("round")), int(button.get_meta("option")), Context.get_player_display_name())
	_refresh()

func _donate(amount: int) -> void:
	if _session == null or _generation != Store.generation or Context.is_story_held(): return
	var result:= Store.donate(str(_definition.id), amount)
	if bool(result.get("ok", false)):
		show_notice("")
	else:
		show_notice(str(result.get("reason", "unavailable")), amount)
	_refresh()

func _show_event(event: Dictionary) -> void:

	match str(event.kind):
		"chat":
			var comment: Dictionary = _definition.chatter[int(event.index)]
			append_chat(str(comment.get("author", "")), _localized(comment.text))
		"choice":
			append_chat(str(event.author), _localized(_definition.rounds[int(event.round)].options[int(event.option)].text), "mc")
		"donation":
			append_chat(Context.get_player_display_name(), _t("donation").replace("%s ", "") % [int(event.amount), Wallet.get_currency("mc_main")], "alert")
		"viewer_donation":
			if viewer_alerts:
				append_chat(_t("viewer"), _t("donation").replace("%s ", "") % [int(event.amount), Wallet.get_currency("mc_main")], "alert")
		"ended":
			append_chat("", _t("ended"), "system")

func _image(parent: Control) -> TextureRect:
	var image:= TextureRect.new()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	return image

func _label(parent: Node, font_size: int = 14, color: Color = INK) -> Label:
	var label:= Label.new()
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label

func _box(color: Color, radius: int, border: Color = Color.TRANSPARENT, pad: int = 0) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(pad)
	if border.a > 0.0:
		style.set_border_width_all(1)
		style.border_color = border
	return style

func _style_button(button: Button, color: Color, ink: Color) -> void:
	var normal:= _box(color, 8, Color.TRANSPARENT, 8)
	var hover:= _box(color.lightened(0.12), 8, Color.TRANSPARENT, 8)
	var disabled:= _box(color.darkened(0.45), 8, Color.TRANSPARENT, 8)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_color_override("font_color", ink)
	button.add_theme_color_override("font_hover_color", ink)
	button.add_theme_color_override("font_pressed_color", ink)
	button.add_theme_color_override("font_disabled_color", ink.darkened(0.4))

static func _t(key: String) -> String:
	var index:= ["fr", "en", "es", "pt_br", "id"].find(Preferences.get_language_id())
	var values: Array = STRINGS.get(key, STRINGS.unavailable)
	return str(values[maxi(0, index)])

static func _localized(data: Dictionary, fallback: String = "") -> String:
	return str(data.get(Preferences.get_language_id(), data.get("en", data.get("fr", fallback))))

class BubbleShape extends Control:
	const FILL:= Color(0.97, 0.96, 1.0, 0.95)
	const EDGE:= Color("9147ff")
	const TAIL:= 22.0
	const PAD:= 12.0
	var content: Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_ENTER_TREE:
			_place()
			queue_redraw()

	func _place() -> void:
		if content == null: return
		content.position = Vector2(PAD, PAD)
		content.size = Vector2(maxf(10.0, size.x - PAD * 2.0), maxf(10.0, size.y - TAIL - PAD * 2.0))

	func _draw() -> void:
		var body:= Rect2(Vector2.ZERO, Vector2(size.x, size.y - TAIL))
		var style:= StyleBoxFlat.new()
		style.bg_color = FILL
		style.set_corner_radius_all(14)
		style.set_border_width_all(2)
		style.border_color = EDGE
		draw_style_box(style, body)

		var x:= size.x * 0.55
		var tip:= PackedVector2Array([Vector2(x - 12, body.size.y - 2), Vector2(x + 14, size.y), Vector2(x + 12, body.size.y - 2)])
		draw_colored_polygon(tip, FILL)
		draw_polyline(PackedVector2Array([tip[0], tip[1], tip[2]]), EDGE, 2.0, true)
