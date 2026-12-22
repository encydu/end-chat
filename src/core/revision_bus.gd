class_name RevisionBus










static var _counters: Dictionary = {}



const WALLET: = &"wallet"
const BROWSER: = &"browser"
const FREELANCE: = &"freelance"
const CRYPTO_MARKET: = &"crypto_market"
const CRYPTO_LEDGER: = &"crypto_ledger"
const SECOND_LINE: = &"second_line"


const STORY_PATH: = &"story_path"

const ALL: Array[StringName] = [WALLET, BROWSER, FREELANCE, CRYPTO_MARKET, CRYPTO_LEDGER, SECOND_LINE, STORY_PATH]

static func revision(channel: StringName) -> int:
	return int(_counters.get(channel, 0))

static func bump(channel: StringName) -> void :
	_counters[channel] = int(_counters.get(channel, 0)) + 1




static func bump_all() -> void :
	for channel in ALL:
		bump(channel)

static func reset(channel: StringName) -> void :
	_counters[channel] = 0
