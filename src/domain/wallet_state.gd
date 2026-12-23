class_name WalletState

const CONTACTLESS_LIMIT:= 50.0

const TextCatalogScript = preload("res://src/services/text_catalog.gd")
const StoryContext = preload("res://src/services/story_context.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const UiPreferencesScript = preload("res://src/services/ui_preferences.gd")

const DEFAULT_CURRENCY:= "€"
const MAX_TRANSACTIONS:= 200
const NUMBER_SEPARATORS:= {
	"en": {"thousands": ",", "decimal": "."},
	"id": {"thousands": ".", "decimal": ","},
	"fr": {"thousands": "\u00a0", "decimal": ","},
	"es": {"thousands": ".", "decimal": ","},
	"pt_br": {"thousands": ".", "decimal": ","},
}

const CYCLE_SECONDS:= 300.0

const CATEGORIES:= {
	"income": {"label": "Income", "color": Color(0.322, 0.729, 0.353, 1.0), "keywords": ["salaire", "salary", "paie", "payslip", "prime", "bonus", "remboursement", "refund", "revenu", "payout", "wage"]},
	"transfer": {"label": "Transfers", "color": Color(0.541, 0.627, 1.0, 1.0), "keywords": ["virement", "transfer", "envoi", "sent"]},
	"food": {"label": "Food", "color": Color(1.0, 0.706, 0.329, 1.0), "keywords": ["course", "supermarch", "supermarket", "restaurant", "resto", "cafe", "café", "coffee", "grocer", "food", "pizza", "boulanger", "bakery", "lunch", "dinner", "takeaway"]},
	"shopping": {"label": "Shopping", "color": Color(1.0, 0.431, 0.608, 1.0), "keywords": ["achat", "shopping", "boutique", "magasin", "amazon", "vetement", "vêtement", "clothes", "clothing", "store"]},
	"transport": {"label": "Transport", "color": Color(0.302, 0.816, 0.78, 1.0), "keywords": ["taxi", "uber", "metro", "métro", "subway", "train", "essence", "carburant", "fuel", "petrol", "bus", "transport"]},
	"fun": {"label": "Going out", "color": Color(0.702, 0.573, 0.941, 1.0), "keywords": ["bar", "cinema", "cinéma", "movie", "concert", "sortie", "jeu", "game", "club", "night out"]},
	"bills": {"label": "Bills", "color": Color(1.0, 0.839, 0.4, 1.0), "keywords": ["loyer", "rent", "facture", "bill", "abonnement", "subscription", "electricite", "électricité", "electricity", "internet", "telephone", "téléphone", "phone plan", "mobile plan", "assurance", "insurance", "utilities"]},
	"crypto": {"label": "Crypto", "color": Color(0.376, 0.804, 1.0, 1.0), "keywords": ["crypto", "achat crypto", "vente crypto", "btq", "etr", "dgx", "slr", "nmb", "vtx"]},
	"savings": {"label": "Savings", "color": Color(0.188, 0.69, 0.78, 1.0), "keywords": ["epargne", "épargne", "cagnotte", "saving", "vault"]},
	"other": {"label": "Other", "color": Color(0.604, 0.616, 0.647, 1.0), "keywords": []},
}
const CATEGORY_ORDER:= ["income", "transfer", "food", "shopping", "transport", "fun", "bills", "crypto", "savings", "other"]

static var _state_by_device: Dictionary = {}

static func get_revision() -> int:
	return RevisionBus.revision(RevisionBus.WALLET)

static func _touch() -> void:
	RevisionBus.bump(RevisionBus.WALLET)

static func get_balance(device_id: String) -> float:
	return float(_device_state(device_id).get("balance", 0.0))

static func set_balance(device_id: String, amount: float) -> void:
	var state:= _device_state(device_id)
	state["balance"] = _round_amount(amount)
	_state_by_device[_clean_id(device_id)] = state
	_touch()

static func get_currency(device_id: String) -> String:
	var currency:= str(_device_state(device_id).get("currency", DEFAULT_CURRENCY)).strip_edges()
	return currency if not currency.is_empty() else DEFAULT_CURRENCY

static func get_holder_name(device_id: String) -> String:
	return str(_device_state(device_id).get("holder", "")).strip_edges()

static func get_transactions(device_id: String) -> Array:
	var raw_transactions = _device_state(device_id).get("transactions", [])
	if typeof(raw_transactions) != TYPE_ARRAY:
		return []

	var transactions:= []
	for raw_transaction in raw_transactions:
		if typeof(raw_transaction) == TYPE_DICTIONARY:
			transactions.append(_normalize_transaction(raw_transaction))
	return transactions

static func can_afford(device_id: String, amount: float) -> bool:
	return get_balance(device_id) >= _round_amount(amount)

static func credit(device_id: String, amount: float, label: String, counterparty: String = "", time_label: String = "", category: String = "") -> float:
	return _apply_transaction(device_id, absf(amount), label, counterparty, time_label, category)

static func debit(device_id: String, amount: float, label: String, counterparty: String = "", time_label: String = "", category: String = "") -> float:
	return _apply_transaction(device_id, - absf(amount), label, counterparty, time_label, category)

static func get_category_ids() -> Array:
	return CATEGORY_ORDER.duplicate()

static func get_category(category_id: String) -> Dictionary:
	var category: Dictionary = CATEGORIES.get(category_id, CATEGORIES["other"]).duplicate(true)
	category["id"] = category_id if CATEGORIES.has(category_id) else "other"
	return category

static func get_category_label(category_id: String) -> String:
	var category:= get_category(category_id)
	var id:= str(category.get("id", "other"))
	return TextCatalogScript.ui_text("wallet.category.%s" % id, str(category.get("label", "Other")))

static func get_category_color(category_id: String) -> Color:
	return get_category(category_id).get("color", CATEGORIES["other"]["color"])

static func categorize(label: String, counterparty: String, amount: float) -> String:
	var words:= ("%s %s" % [label, counterparty]).to_lower().split(" ", false)
	var haystack:= ("%s %s" % [label, counterparty]).to_lower()
	for category_id in CATEGORY_ORDER:
		for raw_keyword in CATEGORIES[category_id].get("keywords", []):
			var keyword:= str(raw_keyword)

			if keyword.contains(" "):
				if haystack.contains(keyword):
					return category_id
				continue
			for word in words:
				if str(word).begins_with(keyword):
					return category_id
	return "income" if amount >= 0.0 else "other"

static func get_card(device_id: String) -> Dictionary:
	return _device_state(device_id).get("card", {}).duplicate(true)

static func is_card_frozen(device_id: String) -> bool:
	return bool(get_card(device_id).get("frozen", false))

static func set_card_frozen(device_id: String, frozen: bool) -> void:
	if frozen and not is_card_frozen(device_id):
		AchievementsScript.bump("wallet_card_frozen")
	_patch_card(device_id, {"frozen": frozen})

static func is_contactless_enabled(device_id: String) -> bool:
	return bool(get_card(device_id).get("contactless", true))

static func set_contactless_enabled(device_id: String, enabled: bool) -> void:
	_patch_card(device_id, {"contactless": enabled})

static func get_card_limit(device_id: String) -> float:
	return float(get_card(device_id).get("limit", 0.0))

static func set_card_limit(device_id: String, limit: float) -> void:
	_patch_card(device_id, {"limit": maxf(limit, 0.0)})

static func get_card_spent(device_id: String) -> float:
	_refresh_card_cycle(device_id)
	return float(get_card(device_id).get("spent", 0.0))

static func reset_card_spent(device_id: String) -> void:
	_patch_card(device_id, {"spent": 0.0, "cycle_start": Time.get_unix_time_from_system()})

static func get_card_number(device_id: String) -> String:
	return str(get_card(device_id).get("number", ""))

static func pay(device_id: String, amount: float, label: String, counterparty: String = "", category: String = "", use_contactless: bool = false) -> Dictionary:
	var value:= _round_amount(absf(amount))
	if value <= 0.0:
		return {"ok": false, "reason": "invalid_amount"}
	if is_card_frozen(device_id):
		return {"ok": false, "reason": "card_frozen"}
	if use_contactless and not is_contactless_enabled(device_id):
		return {"ok": false, "reason": "contactless_disabled"}
	if use_contactless and value > CONTACTLESS_LIMIT:
		return {"ok": false, "reason": "contactless_limit"}
	if not can_afford(device_id, value):
		return {"ok": false, "reason": "insufficient_funds"}

	var limit:= get_card_limit(device_id)
	if limit > 0.0 and get_card_spent(device_id) + value > limit:
		return {"ok": false, "reason": "limit_reached"}

	debit(device_id, value, label, counterparty, "", category)
	_patch_card(device_id, {"spent": get_card_spent(device_id) + value})
	return {"ok": true, "reason": ""}

static func transfer(from_device_id: String, to_device_id: String, amount: float, note: String = "") -> Dictionary:
	var value:= _round_amount(absf(amount))
	var sender:= _clean_id(from_device_id)
	var receiver:= _clean_id(to_device_id)
	if sender.is_empty() or receiver.is_empty() or sender == receiver:
		return {"ok": false, "reason": "invalid_target"}
	if value <= 0.0:
		return {"ok": false, "reason": "invalid_amount"}
	if is_card_frozen(sender):
		return {"ok": false, "reason": "card_frozen"}
	if not can_afford(sender, value):
		return {"ok": false, "reason": "insufficient_funds"}

	var receiver_name:= _display_name(sender, receiver)
	var sender_name:= _display_name(receiver, sender)
	var label:= note.strip_edges()
	if label.is_empty():
		label = "Transfer"

	debit(sender, value, label, receiver_name, "", "transfer")
	credit(receiver, value, label, sender_name, "", "transfer")
	StoryContext.push_notification({
		"title": TextCatalogScript.ui_text("wallet.notify.transfer_sent", "Transfer sent"),
		"body": TextCatalogScript.ui_text("wallet.notify.transfer_sent_body", "%s to %s.") % [format_amount(value, get_currency(sender)), receiver_name],
		"app_id": "wallet",
	})
	return {"ok": true, "reason": ""}

static func _directory() -> Node:
	var loop:= Engine.get_main_loop()
	if loop is SceneTree and (loop as SceneTree).root != null:

		return (loop as SceneTree).root.get_node_or_null("DeviceDirectory")
	return null

static func get_transfer_targets(device_id: String) -> Array:
	var targets:= []
	var directory:= _directory()
	if directory == null:
		return targets
	for raw_target_id in directory.list_device_ids():
		var target_id:= str(raw_target_id)
		if target_id == _clean_id(device_id):
			continue

		targets.append({
			"device_id": target_id,
			"display_name": _display_name(device_id, target_id),
			"device_name": str(directory.device_display_name(target_id)),
		})
	return targets

static func _display_name(owner_device_id: String, other_device_id: String) -> String:
	var directory:= _directory()
	if directory == null:
		return other_device_id
	var display_name:= str(directory.resolve_contact_name(owner_device_id, other_device_id)).strip_edges()
	if display_name.is_empty() or display_name == "Unknown Number":
		return str(directory.device_display_name(other_device_id))
	return display_name

static func get_pots(device_id: String) -> Array:
	var raw = _device_state(device_id).get("pots", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func get_pots_total(device_id: String) -> float:
	var total:= 0.0
	for pot in get_pots(device_id):
		total += float(pot.get("balance", 0.0))
	return total

static func create_pot(device_id: String, name: String, goal: float) -> Dictionary:
	var state:= _device_state(device_id)
	if state.is_empty():
		return {}

	var clean_name:= name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Pot"

	var pot:= {
		"id": _make_id("pot"),
		"name": clean_name,
		"balance": 0.0,
		"goal": maxf(goal, 0.0),
		"created_at": Time.get_unix_time_from_system(),
	}
	var pots: Array = state.get("pots", [])
	pots.append(pot)
	state["pots"] = pots
	_state_by_device[_clean_id(device_id)] = state
	_touch()
	AchievementsScript.bump("wallet_pots_created")
	return pot.duplicate(true)

static func delete_pot(device_id: String, pot_id: String) -> bool:
	var state:= _device_state(device_id)
	var pots: Array = state.get("pots", [])
	for index in range(pots.size()):
		var pot: Dictionary = pots[index]
		if str(pot.get("id", "")) != pot_id:
			continue

		var balance:= float(pot.get("balance", 0.0))
		if balance > 0.0:
			credit(device_id, balance, "Pot closed", str(pot.get("name", "")), "", "savings")
		pots.remove_at(index)
		state["pots"] = pots
		_state_by_device[_clean_id(device_id)] = state
		_touch()
		return true
	return false

static func deposit_to_pot(device_id: String, pot_id: String, amount: float) -> Dictionary:
	var value:= _round_amount(absf(amount))
	if value <= 0.0:
		return {"ok": false, "reason": "invalid_amount"}
	if not can_afford(device_id, value):
		return {"ok": false, "reason": "insufficient_funds"}

	var pot:= _find_pot(device_id, pot_id)
	if pot.is_empty():
		return {"ok": false, "reason": "unknown_pot"}

	debit(device_id, value, "To the pot", str(pot.get("name", "")), "", "savings")
	_patch_pot(device_id, pot_id, float(pot.get("balance", 0.0)) + value)
	var goal:= float(pot.get("goal", 0.0))
	if goal > 0.0 and float(pot.get("balance", 0.0)) < goal and float(pot.get("balance", 0.0)) + value >= goal:
		AchievementsScript.bump("wallet_pot_goals_reached")
	return {"ok": true, "reason": ""}

static func withdraw_from_pot(device_id: String, pot_id: String, amount: float) -> Dictionary:
	var pot:= _find_pot(device_id, pot_id)
	if pot.is_empty():
		return {"ok": false, "reason": "unknown_pot"}

	var value:= _round_amount(minf(absf(amount), float(pot.get("balance", 0.0))))
	if value <= 0.0:
		return {"ok": false, "reason": "invalid_amount"}

	credit(device_id, value, "From the pot", str(pot.get("name", "")), "", "savings")
	_patch_pot(device_id, pot_id, float(pot.get("balance", 0.0)) - value)
	return {"ok": true, "reason": ""}

const CHEAT_KEY:= "cheat_total"

static func add_cheat(device_id: String, amount: float) -> void:
	var state:= _device_state(device_id)
	if state.is_empty() or amount <= 0.0:
		return
	state[CHEAT_KEY] = _round_amount(cheat_total_of(state) + amount)
	_state_by_device[_clean_id(device_id)] = state

static func get_cheat_total(device_id: String) -> float:
	return cheat_total_of(_device_state(device_id))

static func cheat_total_of(state: Dictionary) -> float:
	if state.has(CHEAT_KEY):
		return float(state.get(CHEAT_KEY, 0.0))
	var labels:= []
	for language_id in TextCatalogScript.get_language_ids():
		labels.append(TextCatalogScript.translate(TextCatalogScript.key_variants("wallet.cheat"), "Super pouvoir", str(language_id)))
	var total:= 0.0
	var raw = state.get("transactions", [])
	for transaction in raw if typeof(raw) == TYPE_ARRAY else []:
		if typeof(transaction) == TYPE_DICTIONARY and labels.has(str(transaction.get("label", ""))) and float(transaction.get("amount", 0.0)) > 0.0:
			total += float(transaction.get("amount", 0.0))
	return total

static func get_budgets(device_id: String) -> Dictionary:
	var raw = _device_state(device_id).get("budgets", {})
	return raw.duplicate(true) if typeof(raw) == TYPE_DICTIONARY else {}

static func set_budget(device_id: String, category_id: String, amount: float) -> void:
	var state:= _device_state(device_id)
	if state.is_empty():
		return

	var budgets: Dictionary = state.get("budgets", {})
	if amount <= 0.0:
		budgets.erase(category_id)
	else:
		budgets[category_id] = _round_amount(amount)
		AchievementsScript.bump("wallet_budgets_set")
	state["budgets"] = budgets
	_state_by_device[_clean_id(device_id)] = state
	_touch()

static func get_category_totals(device_id: String) -> Array:
	var totals:= {}
	for transaction in get_transactions(device_id):
		var amount:= float(transaction.get("amount", 0.0))
		if amount >= 0.0:
			continue

		var category_id:= str(transaction.get("category", "other"))
		totals[category_id] = float(totals.get(category_id, 0.0)) + absf(amount)

	var rows:= []
	for category_id in totals.keys():
		rows.append({
			"category": str(category_id),
			"label": get_category_label(str(category_id)),
			"color": get_category_color(str(category_id)),
			"amount": float(totals[category_id]),
		})
	rows.sort_custom( func(left, right) -> bool:
		return float(left.get("amount", 0.0)) > float(right.get("amount", 0.0))
	)
	return rows

static func get_category_spent(device_id: String, category_id: String) -> float:
	for row in get_category_totals(device_id):
		if str(row.get("category", "")) == category_id:
			return float(row.get("amount", 0.0))
	return 0.0

static func get_totals(device_id: String) -> Dictionary:
	var received:= 0.0
	var spent:= 0.0
	for transaction in get_transactions(device_id):
		var amount:= float(transaction.get("amount", 0.0))
		if amount >= 0.0:
			received += amount
		else:
			spent += absf(amount)
	return {"in": received, "out": spent, "net": received - spent}

static func get_balance_history(device_id: String, max_points: int = 40) -> Array:
	var transactions:= get_transactions(device_id)
	var balance:= get_balance(device_id)
	var points:= [balance]
	for transaction in transactions:
		balance -= float(transaction.get("amount", 0.0))
		points.append(balance)
		if points.size() >= max_points:
			break

	points.reverse()
	return points

static func get_subscriptions(device_id: String) -> Array:
	var raw = _device_state(device_id).get("subscriptions", [])
	return raw.duplicate(true) if typeof(raw) == TYPE_ARRAY else []

static func add_subscription(device_id: String, label: String, amount: float, category_id: String = "bills") -> Dictionary:
	var state:= _device_state(device_id)
	var value:= _round_amount(absf(amount))
	if state.is_empty() or value <= 0.0:
		return {}

	var clean_label:= label.strip_edges()
	if clean_label.is_empty():
		clean_label = "Subscription"

	var subscription:= {
		"id": _make_id("sub"),
		"label": clean_label,
		"amount": value,
		"category": category_id if CATEGORIES.has(category_id) else "bills",
		"next_charge": Time.get_unix_time_from_system() + CYCLE_SECONDS,
		"charges": 0,
		"active": true,
	}
	var subscriptions: Array = state.get("subscriptions", [])
	subscriptions.append(subscription)
	state["subscriptions"] = subscriptions
	_state_by_device[_clean_id(device_id)] = state
	_touch()
	return subscription.duplicate(true)

static func cancel_subscription(device_id: String, subscription_id: String) -> bool:
	var state:= _device_state(device_id)
	var subscriptions: Array = state.get("subscriptions", [])
	for index in range(subscriptions.size()):
		var subscription: Dictionary = subscriptions[index]
		if str(subscription.get("id", "")) != subscription_id:
			continue

		subscriptions.remove_at(index)
		state["subscriptions"] = subscriptions
		_state_by_device[_clean_id(device_id)] = state
		_touch()
		return true
	return false

static func process_due_payments(device_id: String) -> int:
	var state:= _device_state(device_id)
	if state.is_empty():
		return 0

	var subscriptions: Array = state.get("subscriptions", [])
	if subscriptions.is_empty():
		return 0

	var now:= Time.get_unix_time_from_system()
	var charged:= 0
	for index in range(subscriptions.size()):
		var subscription: Dictionary = subscriptions[index]
		if not bool(subscription.get("active", true)):
			continue

		var next_charge:= float(subscription.get("next_charge", 0.0))

		if next_charge <= 0.0 or now < next_charge:
			continue

		var amount:= float(subscription.get("amount", 0.0))
		if amount <= 0.0 or not can_afford(device_id, amount):
			continue
		debit(
			device_id,
			amount,
			str(subscription.get("label", "Subscription")),
			"Direct debit",
			"",
			str(subscription.get("category", "bills"))
		)
		subscription["next_charge"] = now + CYCLE_SECONDS
		subscription["charges"] = int(subscription.get("charges", 0)) + 1
		subscriptions[index] = subscription
		charged += 1
		StoryContext.push_notification({
			"title": TextCatalogScript.ui_text("wallet.notify.direct_debit", "Direct debit"),
			"body": "%s · %s" % [str(subscription.get("label", "")), format_amount(amount, get_currency(device_id))],
			"app_id": "wallet",
		})

	if charged > 0:
		state["subscriptions"] = subscriptions
		_state_by_device[_clean_id(device_id)] = state
		_touch()
	return charged

static func format_amount(amount: float, currency: String = DEFAULT_CURRENCY) -> String:
	var rounded:= _round_amount(amount)
	var sign_prefix:= "-" if rounded < 0.0 else ""
	return "%s%s%s" % [sign_prefix, currency, _format_number(absf(rounded))]

static func format_signed_amount(amount: float, currency: String = DEFAULT_CURRENCY) -> String:
	var rounded:= _round_amount(amount)
	var sign_prefix:= "+" if rounded >= 0.0 else "-"
	return "%s%s%s" % [sign_prefix, currency, _format_number(absf(rounded))]

static func _number_separators() -> Dictionary:
	var language:= UiPreferencesScript.get_language_id()
	return NUMBER_SEPARATORS.get(language, NUMBER_SEPARATORS.get("en", {"thousands": ",", "decimal": "."}))

static func _format_number(amount: float) -> String:
	var text:= "%.2f" % absf(amount)
	var parts:= text.split(".")
	var integer_part:= parts[0]
	var decimals:= parts[1] if parts.size() > 1 else "00"
	var separators:= _number_separators()
	var thousands_separator:= str(separators.get("thousands", ","))
	var decimal_separator:= str(separators.get("decimal", "."))

	var grouped:= ""
	var digits_written:= 0
	for index in range(integer_part.length() - 1, -1, -1):
		if digits_written > 0 and digits_written % 3 == 0:
			grouped = thousands_separator + grouped
		grouped = integer_part[index] + grouped
		digits_written += 1

	return "%s%s%s" % [grouped, decimal_separator, decimals]

static func get_save_data() -> Dictionary:
	return DeviceStateStore.export_table(_state_by_device)

static func load_save_data(data: Dictionary) -> void:
	_state_by_device = DeviceStateStore.import_table(data)
	_touch()

static func restore_devices(device_ids: Array, state_by_phone: Dictionary) -> void:
	_state_by_device = DeviceStateStore.restore_devices(_state_by_device, device_ids, state_by_phone)
	_touch()

static func forget_devices(device_ids: Array) -> void:
	_state_by_device = DeviceStateStore.forget_devices(_state_by_device, device_ids)
	_touch()

static func _apply_transaction(device_id: String, signed_amount: float, label: String, counterparty: String, time_label: String, category: String = "") -> float:
	var clean_device_id:= _clean_id(device_id)
	if clean_device_id.is_empty():
		return 0.0

	var state:= _device_state(clean_device_id)
	var amount:= _round_amount(signed_amount)
	state["balance"] = _round_amount(float(state.get("balance", 0.0)) + amount)

	var clean_label:= _fallback_label(label, amount)
	var clean_category:= category.strip_edges()
	if clean_category.is_empty() or not CATEGORIES.has(clean_category):
		clean_category = categorize(clean_label, counterparty, amount)

	var raw_transactions = state.get("transactions", [])
	var transactions: Array = raw_transactions if typeof(raw_transactions) == TYPE_ARRAY else []
	transactions.push_front({
		"id": _make_id("tx"),
		"label": clean_label,
		"counterparty": counterparty.strip_edges(),
		"amount": amount,
		"time": time_label.strip_edges(),
		"timestamp": Time.get_unix_time_from_system(),
		"category": clean_category,
	})
	while transactions.size() > MAX_TRANSACTIONS:
		transactions.pop_back()
	state["transactions"] = transactions

	_state_by_device[clean_device_id] = state
	_touch()
	return float(state["balance"])

static func _normalize_transaction(transaction: Dictionary) -> Dictionary:
	var normalized:= transaction.duplicate(true)
	var amount:= float(normalized.get("amount", 0.0))
	if str(normalized.get("id", "")).strip_edges().is_empty():
		normalized["id"] = "tx_%d" % abs(str(normalized).hash())
	var category:= str(normalized.get("category", "")).strip_edges()
	if category.is_empty() or not CATEGORIES.has(category):
		normalized["category"] = categorize(str(normalized.get("label", "")), str(normalized.get("counterparty", "")), amount)
	return normalized

static func _fallback_label(label: String, amount: float) -> String:
	var clean_label:= label.strip_edges()
	if not clean_label.is_empty():
		return clean_label
	return "Received" if amount >= 0.0 else "Payment"

static func _patch_card(device_id: String, patch: Dictionary) -> void:
	var state:= _device_state(device_id)
	if state.is_empty():
		return

	var card: Dictionary = state.get("card", {})
	for key in patch.keys():
		card[str(key)] = patch[key]
	state["card"] = card
	_state_by_device[_clean_id(device_id)] = state
	_touch()

static func _refresh_card_cycle(device_id: String) -> void:
	var state:= _device_state(device_id)
	if state.is_empty():
		return

	var card: Dictionary = state.get("card", {})
	var cycle_start:= float(card.get("cycle_start", 0.0))
	var now:= Time.get_unix_time_from_system()
	if cycle_start > 0.0 and now - cycle_start < CYCLE_SECONDS:
		return

	card["cycle_start"] = now
	card["spent"] = 0.0
	state["card"] = card
	_state_by_device[_clean_id(device_id)] = state

static func _find_pot(device_id: String, pot_id: String) -> Dictionary:
	for pot in get_pots(device_id):
		if str(pot.get("id", "")) == pot_id:
			return pot
	return {}

static func _patch_pot(device_id: String, pot_id: String, balance: float) -> void:
	var state:= _device_state(device_id)
	var pots: Array = state.get("pots", [])
	for index in range(pots.size()):
		var pot: Dictionary = pots[index]
		if str(pot.get("id", "")) != pot_id:
			continue

		pot["balance"] = _round_amount(maxf(balance, 0.0))
		pots[index] = pot
		state["pots"] = pots
		_state_by_device[_clean_id(device_id)] = state
		_touch()
		return

static func _device_state(device_id: String) -> Dictionary:
	var clean_device_id:= _clean_id(device_id)
	if clean_device_id.is_empty():
		return {}

	if not _state_by_device.has(clean_device_id):
		var directory:= _directory()
		var phone: Dictionary = directory.find_device(clean_device_id) if directory != null else {}
		var raw_wallet = phone.get("wallet", {})
		var wallet: Dictionary = raw_wallet if typeof(raw_wallet) == TYPE_DICTIONARY else {}
		_state_by_device[clean_device_id] = wallet.duplicate(true)

	var state: Dictionary = _state_by_device.get(clean_device_id, {})
	if not state.has("balance"):
		state["balance"] = 0.0
	if not state.has("transactions") or typeof(state.get("transactions")) != TYPE_ARRAY:
		state["transactions"] = []
	if not state.has("currency"):
		state["currency"] = DEFAULT_CURRENCY
	if not state.has("card") or typeof(state.get("card")) != TYPE_DICTIONARY:
		state["card"] = {
			"frozen": false,
			"contactless": true,
			"limit": 0.0,
			"spent": 0.0,
			"cycle_start": Time.get_unix_time_from_system(),

			"number": "%04d" % (abs(clean_device_id.hash()) % 10000),
		}
	if not state.has("pots") or typeof(state.get("pots")) != TYPE_ARRAY:
		state["pots"] = []
	if not state.has("budgets") or typeof(state.get("budgets")) != TYPE_DICTIONARY:
		state["budgets"] = {}
	if not state.has("subscriptions") or typeof(state.get("subscriptions")) != TYPE_ARRAY:
		state["subscriptions"] = []
	_state_by_device[clean_device_id] = state
	return state

static func _make_id(prefix: String) -> String:
	return "%s_%d_%d" % [prefix, int(Time.get_unix_time_from_system() * 1000.0), randi_range(100, 999)]

static func _round_amount(amount: float) -> float:
	return snappedf(amount, 0.01)

const SECOND_LINE_OWNER:= {"mc_second": "mc_main"}

static func _clean_id(device_id: String) -> String:
	var clean:= device_id.strip_edges()
	return str(SECOND_LINE_OWNER.get(clean, clean))
