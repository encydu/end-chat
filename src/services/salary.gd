class_name Salary
extends RefCounted

const JournalScript = preload("res://src/services/game_journal.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")








const AMOUNT: = 1700.0
const EVERY_DAYS: = 15
const LAST_FLAG: = "salary_last_day"
const DEVICE: = "mc_main"



static func on_day_started(engine: StoryEngine, day: int) -> int:
	if engine == null or day < EVERY_DAYS: return 0
	var last: = int(engine.flags.get(LAST_FLAG, 0))
	var paid: = 0
	var due: = (day / EVERY_DAYS) * EVERY_DAYS
	while last + EVERY_DAYS <= due:
		last += EVERY_DAYS
		var label: String = TextCatalog.ui_text("wallet.salary", "Salary")
		WalletState.credit(DEVICE, AMOUNT, label, TextCatalog.ui_text("wallet.salary_from", "Employer"), engine.date_label(last), "income")
		JournalScript.write("money", "salary paid", {"day": last, "amount": AMOUNT})
		paid += 1
	if paid > 0: engine.flags[LAST_FLAG] = last
	return paid





static func grant(amount: float) -> float:
	WalletState.add_cheat(DEVICE, amount)
	AchievementsScript.bump("cheat_uses")
	return WalletState.credit(DEVICE, amount, TextCatalog.ui_text("wallet.cheat", "Superpower"), TextCatalog.ui_text("wallet.cheat_from", "Settings"), "", "income")
