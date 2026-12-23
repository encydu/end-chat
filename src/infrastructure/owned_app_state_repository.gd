class_name OwnedAppStateRepository
extends RefCounted

const TextCatalogScript = preload("res://src/services/text_catalog.gd")

const Wallet = preload("res://src/domain/wallet_state.gd")
const CryptoStateScript = preload("res://src/domain/crypto_state.gd")
const Browser = preload("res://src/domain/browser_state.gd")
const Freelance = preload("res://src/domain/freelance_state.gd")
const SecondLineProfile = preload("res://src/domain/second_line_profile.gd")
const Livestream = preload("res://src/domain/livestream_state.gd")
const PackageShiftStateScript = preload("res://src/domain/package_shift_state.gd")

func snapshot() -> Dictionary:
	var directory:= _device_directory()
	return {
		"wallet": Wallet.get_save_data(),
		"crypto": CryptoStateScript.get_save_data(),
		"browser": Browser.get_save_data(),
		"freelance": Freelance.get_save_data(),
		"second_line": SecondLineProfile.get_save_data(),
		"livestream": Livestream.get_save_data(),
		"package_shifts": PackageShiftStateScript.get_save_data(),
		"contacts": directory.create_snapshot() if directory != null else {},
	}

func restore(data: Dictionary) -> void:
	Wallet.load_save_data(data.get("wallet", {}))
	CryptoStateScript.load_save_data(data.get("crypto", {}))
	Browser.load_save_data(data.get("browser", {}))
	Freelance.load_save_data(data.get("freelance", {}))
	SecondLineProfile.load_save_data(data.get("second_line", {}))
	Livestream.load_save_data(data.get("livestream", {}))
	PackageShiftStateScript.load_save_data(data.get("package_shifts", {}))
	_restore_contacts(data.get("contacts", {}))
	seed_if_empty()

func reset() -> void:
	Wallet.load_save_data({})
	CryptoStateScript.load_save_data({})
	Browser.load_save_data({})
	Freelance.load_save_data({})
	SecondLineProfile.load_save_data({})
	Livestream.load_save_data({})
	PackageShiftStateScript.reset()
	_restore_contacts({})
	seed_if_empty()

func _restore_contacts(data: Dictionary) -> void:
	var directory:= _device_directory()
	if directory != null:
		directory.restore_snapshot(data)

func _device_directory() -> Node:
	var loop:= Engine.get_main_loop()
	return (loop as SceneTree).root.get_node_or_null("DeviceDirectory") if loop is SceneTree else null

func seed_if_empty() -> void:
	var existing: Dictionary = Wallet.get_save_data().get("mc_main", {})
	# Seed a fresh wallet, and also repair one that was created empty
	# (balance 0, no transactions) before seeding could run. A wallet the
	# player actually spent down has transactions and is left alone.
	if not existing.is_empty() and not (float(existing.get("balance", 0.0)) == 0.0 and (existing.get("transactions", []) as Array).is_empty()):
		return
	Wallet.load_save_data({
		"mc_main": {
			"balance": 1240.6,
			"currency": "€",
			"holder": "Jhon",
			"transactions": [
				{"label": _seed_text("wallet.seed.transfer", "Transfer"), "counterparty": _seed_text("wallet.seed.salary", "Salary"), "amount": 1850.0, "time": _seed_text("wallet.seed.day_1", "1 August"), "category": "income"},
				{"label": _seed_text("wallet.seed.rent", "Rent"), "counterparty": "Résidence Ambar", "amount": -620.0, "time": _seed_text("wallet.seed.day_1", "1 August"), "category": "bills"},
				{"label": _seed_text("wallet.seed.groceries", "Groceries"), "counterparty": _seed_text("wallet.seed.supermarket", "Supermarket"), "amount": -74.3, "time": _seed_text("wallet.seed.day_2", "2 August"), "category": "food"},
				{"label": _seed_text("wallet.seed.subscription", "Subscription"), "counterparty": _seed_text("wallet.seed.mobile_plan", "Mobile plan"), "amount": -29.9, "time": _seed_text("wallet.seed.day_2", "2 August"), "category": "bills"},
				{"label": _seed_text("wallet.seed.coffee", "Coffee"), "counterparty": _seed_text("wallet.seed.corner_cafe", "Corner café"), "amount": -4.2, "time": _seed_text("wallet.seed.day_3", "3 August"), "category": "food"},
			],
		}
	})

static func _seed_text(key: String, fallback: String) -> String:
	return TextCatalogScript.ui_text(key, fallback)
