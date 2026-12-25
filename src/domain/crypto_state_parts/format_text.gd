extends RefCounted
# R4: format angka + parser nominal + metadata/tampilan koin + tabel timeframe
# milik CryptoState, dipisah verbatim dari crypto_state.gd. CryptoState tetap
# punya delegator bernama sama, jadi pemanggil luar (layar, chart, probe) tidak
# berubah.

const CryptoState = preload("res://src/domain/crypto_state.gd")

static func format_price(price: float) -> String:

	if price >= 1000.0:
		return "%.0f" % price
	if price >= 1.0:
		return "%.2f" % price
	return "%.4f" % price

static func format_quantity(quantity: float) -> String:
	if quantity >= 1000.0:
		return "%.2f" % quantity
	if quantity >= 1.0:
		return "%.4f" % quantity
	return "%.6f" % quantity

static func format_compact(value: float) -> String:
	var magnitude:= absf(value)
	if magnitude >= 1000000000.0:
		return "%.2fB" % (value / 1000000000.0)
	if magnitude >= 1000000.0:
		return "%.2fM" % (value / 1000000.0)
	if magnitude >= 1000.0:
		return "%.1fK" % (value / 1000.0)
	return "%.2f" % value

# Parser nominal ramah locale untuk input pengguna (layar Crypto).
# - Dua jenis pemisah (mis. 1,240.60 / 1.240,60): pemisah terakhir = desimal, lainnya = ribuan.
# - Satu jenis pemisah: pola grup ribuan (1.000 / 1,000 / 24,680 / 1.234.567) = ribuan;
#   1-2 digit di belakang (0,5 / 24,68) = desimal; spasi selalu pemisah ribuan.
# - Input tidak valid (huruf, tanda minus, pemisah menggantung/ganda) menghasilkan 0.0.
static func parse_amount_text(text: String, language_id: String = "") -> float:
	var compact:= text.strip_edges()
	for space_char in CryptoState.GROUP_SPACE_CHARS:
		compact = compact.replace(str(space_char), "")
	if compact.is_empty():
		return 0.0

	for index in range(compact.length()):
		if "0123456789.,".find(compact[index]) < 0:
			return 0.0
	if compact.contains("..") or compact.contains(",,") or compact.contains(".,") or compact.contains(",."):
		return 0.0

	var dots:= compact.count(".")
	var commas:= compact.count(",")
	if dots == 0 and commas == 0:
		return compact.to_float()

	var locale_separators:= _locale_separators(language_id)
	var decimal_separator:= str(locale_separators[0])
	var group_separator:= str(locale_separators[1])

	if dots > 0 and commas > 0:
		var last_index:= maxi(compact.rfind("."), compact.rfind(","))
		var decimal_char:= compact[last_index]
		var group_char:= "," if decimal_char == "." else "."
		var integer_text:= compact.substr(0, last_index)
		var fraction_text:= compact.substr(last_index + 1)
		if fraction_text.is_empty() or not _has_valid_grouping(integer_text, group_char):
			return 0.0
		return ("%s.%s" % [integer_text.replace(group_char, ""), fraction_text]).to_float()

	var separator:= "." if dots > 0 else ","
	var count:= dots + commas
	if count > 1:
		if not _has_valid_grouping(compact, separator):
			return 0.0
		return compact.replace(separator, "").to_float()

	var split_index:= compact.rfind(separator)
	var integer_part:= compact.substr(0, split_index)
	var fraction_part:= compact.substr(split_index + 1)
	if fraction_part.is_empty():
		return 0.0
	var leading_zero:= integer_part.is_empty() or integer_part.lstrip("0").is_empty()
	if leading_zero or fraction_part.length() <= 2:
		var whole:= "0" if integer_part.is_empty() else integer_part
		return ("%s.%s" % [whole, fraction_part]).to_float()
	if fraction_part.length() == 3 and _has_valid_grouping(compact, separator):
		return compact.replace(separator, "").to_float()
	if separator == group_separator:
		return 0.0
	if separator == decimal_separator:
		return ("%s.%s" % [integer_part, fraction_part]).to_float()
	return 0.0

static func _locale_separators(language_id: String) -> Array:
	var language:= language_id.strip_edges().to_lower().replace("-", "_")
	if language == "id" or language.begins_with("es") or language.begins_with("pt"):
		return [",", "."]
	if language.begins_with("fr"):
		return [",", " "]
	return [".", ","]

static func _has_valid_grouping(text: String, separator: String) -> bool:
	var groups:= text.split(separator)
	if groups.size() < 2:
		return false
	if groups[0].is_empty() or groups[0].length() > 3:
		return false
	for index in range(1, groups.size()):
		if groups[index].length() != 3:
			return false
	return true

static func get_coin_ids() -> Array:
	return CryptoState.COINS.keys()

static func get_coin(coin_id: String) -> Dictionary:
	var coin: Dictionary = CryptoState.COINS.get(coin_id, {}).duplicate(true)
	if not coin.is_empty():
		coin["id"] = coin_id
	return coin

static func get_coin_color(coin_id: String) -> Color:
	return CryptoState.COINS.get(coin_id, {}).get("color", Color(0.322, 0.729, 0.353, 1.0))

static func get_coin_symbol(coin_id: String) -> String:
	return str(CryptoState.COINS.get(coin_id, {}).get("symbol", coin_id.to_upper()))

static func get_coin_name(coin_id: String) -> String:
	return str(CryptoState.COINS.get(coin_id, {}).get("name", coin_id.capitalize()))

static func get_timeframes() -> Array:
	return CryptoState.TIMEFRAMES.duplicate(true)

static func get_timeframe(timeframe_id: String) -> Dictionary:
	for timeframe in CryptoState.TIMEFRAMES:
		if str(timeframe.get("id", "")) == timeframe_id:
			return timeframe.duplicate(true)
	for timeframe in CryptoState.TIMEFRAMES:
		if str(timeframe.get("id", "")) == CryptoState.DEFAULT_TIMEFRAME:
			return timeframe.duplicate(true)
	return CryptoState.TIMEFRAMES[0].duplicate(true)
