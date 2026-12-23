class_name FreelanceState

const FreelanceDataScript = preload("res://src/domain/freelance_data.gd")
const WalletStateScript = preload("res://src/domain/wallet_state.gd")
const StoryContext = preload("res://src/services/story_context.gd")
const AchievementsScript = preload("res://src/services/achievements.gd")
const TextCatalog = preload("res://src/services/text_catalog.gd")

const MAX_PENDING_REQUESTS:= 5

const MAX_ACCEPTED_JOBS:= 1

const REQUESTS_PER_DAY_MIN:= 1
const REQUESTS_PER_DAY_MAX:= 2

const EMAIL_LIFETIME_DAYS:= 2

const RESCUE_BALANCE:= 150.0

const BUILD_SECONDS:= 30.0

const BUDGET_CEILING:= 300.0
const ROOKIE_BUDGET_MIN:= 40.0
const ROOKIE_BUDGET_MAX:= 120.0
const STAR_BUDGET_MIN:= 170.0
const STAR_BUDGET_MAX:= 300.0

const PAYOUT_BY_ERRORS:= [1.0, 0.8, 0.5]
const STARS_BY_ERRORS:= [5, 4, 3]

const MAX_STARS:= 5
const MIN_STARS:= 1

const REPUTATION_SPAN:= 20.0

const AD_TITLE:= "I build websites that open fast and read well"

static var _state_by_device: Dictionary = {}

static var _tick_clock_ms: Dictionary = {}

static func get_revision() -> int:
	return RevisionBus.revision(RevisionBus.FREELANCE)

static func _touch() -> void:
	RevisionBus.bump(RevisionBus.FREELANCE)

static func _clean_id(device_id: String) -> String:
	return device_id.strip_edges()

static func _device_state(device_id: String) -> Dictionary:
	var key:= _clean_id(device_id)
	if key.is_empty():
		return _blank_state()
	var state = _state_by_device.get(key, null)
	if typeof(state) != TYPE_DICTIONARY:
		state = _blank_state()
		_state_by_device[key] = state
	return state

static func _blank_state() -> Dictionary:
	return {
		"published": false,
		"jobs": [],
		"next_id": 1,
		"last_day": -1,
		"last_rescue_day": -1,
		"completed": 0,
		"failed": 0,
		"earned": 0.0,
		"seen_ids": [],
		"stars_sum": 0,
		"stars_count": 0,
		"five_stars": 0,
	}

static func reputation(device_id: String) -> float:
	return _reputation_of(_device_state(device_id))

static func _reputation_of(state: Dictionary) -> float:
	var sum:= float(state.get("stars_sum", 0))
	var count:= float(state.get("stars_count", 0))
	if count <= 0.0:
		return 0.0
	return clampf((sum - count * 3.0) / REPUTATION_SPAN, 0.0, 1.0)

static func average_stars(device_id: String) -> float:
	var state:= _device_state(device_id)
	var count:= int(state.get("stars_count", 0))
	if count <= 0:
		return 0.0
	return float(state.get("stars_sum", 0)) / float(count)

static func rating_count(device_id: String) -> int:
	return int(_device_state(device_id).get("stars_count", 0))

static func five_star_count(device_id: String) -> int:
	return int(_device_state(device_id).get("five_stars", 0))

static func budget_range(device_id: String) -> Array:
	return _budget_range_of(_device_state(device_id))

static func _budget_range_of(state: Dictionary) -> Array:
	var rank:= _reputation_of(state)

	return [
		snappedf(lerpf(ROOKIE_BUDGET_MIN, STAR_BUDGET_MIN, rank), 5.0),
		minf(snappedf(lerpf(ROOKIE_BUDGET_MAX, STAR_BUDGET_MAX, rank), 5.0), BUDGET_CEILING),
	]

static func ad_price_from(device_id: String) -> float:
	return float(budget_range(device_id)[0])

static func is_published(device_id: String) -> bool:
	return bool(_device_state(device_id).get("published", false))

static func publish(device_id: String) -> void:
	var state:= _device_state(device_id)
	if bool(state.get("published", false)):
		return
	state["published"] = true
	AchievementsScript.bump("freelance_published")

	var day:= StoryContext.get_story_day()
	if int(state.get("last_day", -1)) < day:
		state["last_day"] = day - 1
	_state_by_device[_clean_id(device_id)] = state
	_touch()

static func unpublish(device_id: String) -> void:
	var state:= _device_state(device_id)
	if not bool(state.get("published", false)):
		return
	state["published"] = false
	_state_by_device[_clean_id(device_id)] = state
	_touch()

static func _consume_tick_delta(device_id: String, delta: float) -> float:
	var now:= Time.get_ticks_msec()
	var last:= int(_tick_clock_ms.get(device_id, 0))
	_tick_clock_ms[device_id] = now
	if delta > 0.0:
		return delta
	if last <= 0:
		return 0.0
	return maxf(float(now - last) / 1000.0, 0.0)

static func _tick_accepted_job(device_id: String, step: float) -> void:
	if step <= 0.0:
		return
	for job in get_accepted_jobs(device_id):
		if not bool(job.get("timer_started", false)):
			continue
		tick_timer(device_id, int(job.get("id", -1)), step)
		return

static func advance(device_id: String, delta: float = 0.0) -> int:
	var key:= _clean_id(device_id)
	if key.is_empty():
		return 0
	var state:= _device_state(key)

	var step:= _consume_tick_delta(key, delta)
	_tick_accepted_job(key, step)

	if not bool(state.get("published", false)):
		return 0

	var arrived:= 0
	var day:= StoryContext.get_story_day()

	var expired:= _purge_expired(state, day)

	if expired > 0:
		AchievementsScript.bump("freelance_ghosted", expired)

	var last_day:= int(state.get("last_day", -1))
	if day > last_day:
		state["last_day"] = day
		var rng:= _rng_for(key, day)
		var wanted:= rng.randi_range(REQUESTS_PER_DAY_MIN, REQUESTS_PER_DAY_MAX)
		for index in range(wanted):
			var born = _spawn_request(state, key)
			if born == null:
				break
			arrived += 1
			_announce(born)

	if _pending_count(state) == 0 and _accepted_count(state) == 0\
	and int(state.get("last_rescue_day", -1)) < day\
	and WalletStateScript.get_balance(key) < RESCUE_BALANCE:
		var rescue = _spawn_request(state, key)
		if rescue != null:
			state["last_rescue_day"] = day
			AchievementsScript.bump("freelance_rescues")
			arrived += 1
			_announce(rescue)

	_state_by_device[key] = state
	if arrived > 0 or expired > 0:
		_touch()
	return arrived

static func _announce(job: Dictionary) -> void:
	StoryContext.push_notification({
		"title": "Fivurr — %s" % str(job.get("company", "")),
		"body": TextCatalog.ui_text("freelance.mail_arrived", "%s has written to you.") % client_name(job),
		"app_id": "mail",
	})

static func _purge_expired(state: Dictionary, day: int) -> int:
	var jobs = state.get("jobs", [])
	if typeof(jobs) != TYPE_ARRAY:
		return 0
	var kept:= []
	var dropped:= 0
	for job in jobs:
		if typeof(job) != TYPE_DICTIONARY:
			continue
		if str(job.get("status", "")) == "new" and day - int(job.get("day", day)) >= EMAIL_LIFETIME_DAYS:
			dropped += 1
			continue
		kept.append(job)
	if dropped > 0:
		state["jobs"] = kept
	return dropped

static func days_left(job: Dictionary) -> int:
	if str(job.get("status", "")) != "new":
		return EMAIL_LIFETIME_DAYS
	var age:= StoryContext.get_story_day() - int(job.get("day", 0))
	return maxi(EMAIL_LIFETIME_DAYS - age, 0)

static func _rng_for(device_id: String, salt: int) -> RandomNumberGenerator:
	var rng:= RandomNumberGenerator.new()
	rng.seed = hash("%s#%d" % [device_id, salt])
	return rng

static func get_jobs(device_id: String) -> Array:
	var raw = _device_state(device_id).get("jobs", [])
	return raw if typeof(raw) == TYPE_ARRAY else []

static func get_inbox(device_id: String) -> Array:
	var inbox:= []
	for job in get_jobs(device_id):
		if typeof(job) == TYPE_DICTIONARY and str(job.get("status", "")) != "archived":
			inbox.append(job)
	inbox.reverse()
	return inbox

static func get_accepted_jobs(device_id: String) -> Array:
	var jobs:= []
	for job in get_jobs(device_id):
		if typeof(job) == TYPE_DICTIONARY and str(job.get("status", "")) == "accepted":
			jobs.append(job)
	return jobs

static func get_job(device_id: String, job_id: int) -> Dictionary:
	for job in get_jobs(device_id):
		if typeof(job) == TYPE_DICTIONARY and int(job.get("id", -1)) == job_id:
			return job
	return {}

static func get_unread_count(device_id: String) -> int:
	var count:= 0
	for job in get_jobs(device_id):
		if typeof(job) == TYPE_DICTIONARY and not bool(job.get("read", false)) and str(job.get("status", "")) != "archived":
			count += 1
	return count

static func mark_read(device_id: String, job_id: int) -> void:
	var job:= get_job(device_id, job_id)
	if job.is_empty() or bool(job.get("read", false)):
		return
	job["read"] = true
	_touch()

static func get_stats(device_id: String) -> Dictionary:
	var state:= _device_state(device_id)
	var count:= int(state.get("stars_count", 0))
	var band:= _budget_range_of(state)
	return {
		"completed": int(state.get("completed", 0)),
		"failed": int(state.get("failed", 0)),
		"earned": float(state.get("earned", 0.0)),
		"pending": _pending_count(state),
		"accepted": get_accepted_jobs(device_id).size(),
		"ratings": count,
		"five_stars": int(state.get("five_stars", 0)),
		"average_stars": (float(state.get("stars_sum", 0)) / float(count)) if count > 0 else 0.0,
		"reputation": _reputation_of(state),
		"budget_low": float(band[0]),
		"budget_high": float(band[1]),
	}

static func star_glyphs(stars: int) -> String:
	var filled:= clampi(stars, 0, MAX_STARS)
	return "★".repeat(filled) + "☆".repeat(MAX_STARS - filled)

static func _pending_count(state: Dictionary) -> int:
	var count:= 0
	var jobs = state.get("jobs", [])
	if typeof(jobs) != TYPE_ARRAY:
		return 0
	for job in jobs:
		if typeof(job) == TYPE_DICTIONARY and str(job.get("status", "")) == "new":
			count += 1
	return count

static func _accepted_count(state: Dictionary) -> int:
	var count:= 0
	var jobs = state.get("jobs", [])
	if typeof(jobs) != TYPE_ARRAY:
		return 0
	for job in jobs:
		if typeof(job) == TYPE_DICTIONARY and str(job.get("status", "")) == "accepted":
			count += 1
	return count

static func _spawn_request(state: Dictionary, device_id: String):
	if _pending_count(state) >= MAX_PENDING_REQUESTS:
		return null

	var jobs = state.get("jobs", [])
	if typeof(jobs) != TYPE_ARRAY:
		jobs = []

	var job_id:= int(state.get("next_id", 1))
	var rng:= _rng_for(device_id, job_id * 7919)

	var category:= str(FreelanceDataScript.CATEGORY_ORDER[rng.randi() % FreelanceDataScript.CATEGORY_ORDER.size()])
	var colors:= FreelanceDataScript.pick_color_pair(rng)

	var band:= _budget_range_of(state)
	var low:= int(round(float(band[0])))
	var high:= maxi(low, int(round(float(band[1]))))
	var amount:= snappedf(float(rng.randi_range(low, high)), 10.0)
	amount = clampf(amount, 10.0, BUDGET_CEILING)

	var brief_index:= FreelanceDataScript.pick_brief(category, rng)

	var job:= {
		"id": job_id,
		"status": "new",
		"read": false,
		"category": category,
		"first_name": FreelanceDataScript.first_name(rng),
		"last_name": FreelanceDataScript.last_name(rng),
		"company": FreelanceDataScript.company_name(category, rng),
		"colors": colors,
		"amount": amount,
		"brief": brief_index,
		"description": FreelanceDataScript.brief_text(category, brief_index),
		"day": StoryContext.get_story_day(),

		"timer_started": false,
		"time_left": BUILD_SECONDS,
		"stars": 0,
		"notes": [],
		"wants": {
			"header": FreelanceDataScript.pick_component(category, "header", rng),
			"section": FreelanceDataScript.pick_component(category, "section", rng),
			"footer": FreelanceDataScript.pick_component(category, "footer", rng),
			"logo": FreelanceDataScript.pick_component(category, "logo", rng),
		},
		"build": {},
	}

	jobs.append(job)
	state["jobs"] = jobs
	state["next_id"] = job_id + 1
	return job

static func brief_of(job: Dictionary) -> String:
	if job.has("brief"):
		var text:= FreelanceDataScript.brief_text(str(job.get("category", "")), int(job.get("brief", -1)))
		if not text.is_empty():
			return text
	return str(job.get("description", ""))

static func client_name(job: Dictionary) -> String:
	return "%s %s" % [str(job.get("first_name", "")), str(job.get("last_name", ""))]

static func client_email(job: Dictionary) -> String:
	var first:= str(job.get("first_name", "")).to_lower()
	var company:= str(job.get("company", "")).to_lower().replace(" ", "")

	first = ascii_of(first)
	company = ascii_of(company)
	return "%s@%s.com" % [first, company]

static func ascii_of(text: String) -> String:
	var pairs:= {
		"é": "e", "è": "e", "ê": "e", "ë": "e", "à": "a", "â": "a", "ä": "a",
		"î": "i", "ï": "i", "ô": "o", "ö": "o", "ù": "u", "û": "u", "ü": "u",
		"ç": "c", "ñ": "n", "ā": "a", "ō": "o", "ř": "r", "ł": "l", "ě": "e",
		"š": "s", "č": "c", "ž": "z", "á": "a", "í": "i", "ó": "o", "ý": "y",
		"ń": "n", "-": "", "'": "", "&": "",
	}
	var out:= ""
	for index in text.length():
		var glyph:= text.substr(index, 1)
		out += str(pairs.get(glyph, glyph))
	return out

static func player_handle(display_name: String) -> String:
	var slug:= ascii_of(display_name.strip_edges().to_lower()).replace(" ", ".")
	return slug if not slug.is_empty() else "me"

static func accept(device_id: String, job_id: int) -> bool:
	var state:= _device_state(device_id)
	if _accepted_count(state) >= MAX_ACCEPTED_JOBS:
		return false
	var job:= get_job(device_id, job_id)
	if job.is_empty() or str(job.get("status", "")) != "new":
		return false
	job["status"] = "accepted"
	job["read"] = true
	_touch()
	return true

static func start_timer(device_id: String, job_id: int) -> void:
	var job:= get_job(device_id, job_id)
	if job.is_empty() or str(job.get("status", "")) != "accepted":
		return
	if bool(job.get("timer_started", false)):
		return
	job["timer_started"] = true
	job["time_left"] = BUILD_SECONDS
	_tick_clock_ms[_clean_id(device_id)] = Time.get_ticks_msec()
	_touch()

static func timer_started(job: Dictionary) -> bool:
	return bool(job.get("timer_started", false))

static func time_left(job: Dictionary) -> float:
	return maxf(float(job.get("time_left", BUILD_SECONDS)), 0.0)

static func tick_timer(device_id: String, job_id: int, delta: float) -> bool:
	_tick_clock_ms[_clean_id(device_id)] = Time.get_ticks_msec()
	var job:= get_job(device_id, job_id)
	if job.is_empty() or str(job.get("status", "")) != "accepted":
		return false
	if not bool(job.get("timer_started", false)):
		return false
	var left:= maxf(float(job.get("time_left", BUILD_SECONDS)) - maxf(delta, 0.0), 0.0)
	job["time_left"] = left
	if left > 0.0:
		return false
	_close_unpaid(device_id, job, "expired")
	return true

static func _close_unpaid(device_id: String, job: Dictionary, status: String) -> void:
	var state:= _device_state(device_id)
	job["status"] = status
	job["read"] = true
	job["stars"] = MIN_STARS
	state["failed"] = int(state.get("failed", 0)) + 1
	_record_stars(state, MIN_STARS)
	_state_by_device[_clean_id(device_id)] = state
	if status == "expired":
		AchievementsScript.bump("freelance_timed_out")
	AchievementsScript.streak("freelance_clean_streak", false)
	_touch()

static func refuse(device_id: String, job_id: int) -> bool:
	var job:= get_job(device_id, job_id)
	if job.is_empty() or str(job.get("status", "")) != "new":
		return false
	job["status"] = "refused"
	job["read"] = true
	AchievementsScript.bump("freelance_refused")
	_touch()
	return true

static func archive(device_id: String, job_id: int) -> void:
	var job:= get_job(device_id, job_id)
	if job.is_empty():
		return
	var status:= str(job.get("status", ""))
	if status == "new" or status == "accepted":
		return
	job["status"] = "archived"
	_touch()

static func get_build(device_id: String, job_id: int) -> Dictionary:
	var job:= get_job(device_id, job_id)
	if job.is_empty():
		return {}
	var build = job.get("build", {})
	return build if typeof(build) == TYPE_DICTIONARY else {}

static func set_choice(device_id: String, job_id: int, slot: String, value: String) -> void:
	var job:= get_job(device_id, job_id)
	if job.is_empty() or str(job.get("status", "")) != "accepted":
		return
	var build = job.get("build", {})
	if typeof(build) != TYPE_DICTIONARY:
		build = {}
	build[slot] = value
	job["build"] = build
	_touch()

static func is_build_complete(build: Dictionary) -> bool:
	for slot in FreelanceDataScript.SLOT_ORDER:
		if str(build.get(slot, "")).is_empty():
			return false
	return not str(build.get("color_1", "")).is_empty() and not str(build.get("color_2", "")).is_empty()

static func review(job: Dictionary) -> Array:
	var category:= str(job.get("category", ""))
	var wants: Dictionary = job.get("wants", {})
	var build: Dictionary = job.get("build", {})
	var checks:= []

	for slot in FreelanceDataScript.SLOT_ORDER:
		var wanted:= str(wants.get(slot, ""))
		var chosen:= str(build.get(slot, ""))
		checks.append({
			"slot": slot,
			"wanted": FreelanceDataScript.component_name(category, slot, wanted),
			"chosen": FreelanceDataScript.component_name(category, slot, chosen) if not chosen.is_empty() else "",
			"ok": not chosen.is_empty() and chosen == wanted,
		})

	var wanted_colors: Array = job.get("colors", [])
	var wanted_a:= str(wanted_colors[0]) if wanted_colors.size() > 0 else ""
	var wanted_b:= str(wanted_colors[1]) if wanted_colors.size() > 1 else ""
	var chosen_a:= str(build.get("color_1", ""))
	var chosen_b:= str(build.get("color_2", ""))
	var colors_ok:= (chosen_a == wanted_a and chosen_b == wanted_b) or (chosen_a == wanted_b and chosen_b == wanted_a)
	checks.append({
		"slot": "colors",
		"wanted": "%s + %s" % [FreelanceDataScript.color_label(wanted_a), FreelanceDataScript.color_label(wanted_b)],
		"chosen": _color_pair_label(chosen_a, chosen_b),
		"ok": colors_ok,
	})

	return checks

static func _color_pair_label(a: String, b: String) -> String:
	if a.is_empty() and b.is_empty():
		return ""
	if a.is_empty() or b.is_empty():
		return FreelanceDataScript.color_label(a if not a.is_empty() else b)
	return "%s + %s" % [FreelanceDataScript.color_label(a), FreelanceDataScript.color_label(b)]

static func review_is_clean(checks: Array) -> bool:
	for check in checks:
		if typeof(check) == TYPE_DICTIONARY and not bool(check.get("ok", false)):
			return false
	return not checks.is_empty()

static func error_count(checks: Array) -> int:
	var errors:= 0
	for check in checks:
		if typeof(check) == TYPE_DICTIONARY and not bool(check.get("ok", false)):
			errors += 1
	return errors

static func stars_for_errors(errors: int) -> int:
	var index:= maxi(errors, 0)
	return STARS_BY_ERRORS[index] if index < STARS_BY_ERRORS.size() else MIN_STARS

static func payout_ratio(errors: int) -> float:
	var index:= maxi(errors, 0)
	return PAYOUT_BY_ERRORS[index] if index < PAYOUT_BY_ERRORS.size() else 0.0

static func _record_stars(state: Dictionary, stars: int) -> void:
	state["stars_sum"] = int(state.get("stars_sum", 0)) + stars
	state["stars_count"] = int(state.get("stars_count", 0)) + 1
	if stars >= MAX_STARS:
		state["five_stars"] = int(state.get("five_stars", 0)) + 1

static func deliver(device_id: String, job_id: int) -> Dictionary:
	var job:= get_job(device_id, job_id)
	if job.is_empty() or str(job.get("status", "")) != "accepted":
		return {"ok": false, "checks": [], "errors": 0, "amount": 0.0, "full_amount": 0.0, "stars": 0, "rated": false}

	var checks:= review(job)
	var errors:= error_count(checks)
	var state:= _device_state(device_id)
	var full_amount:= float(job.get("amount", 0.0))
	var stars:= stars_for_errors(errors)
	var amount:= snappedf(full_amount * payout_ratio(errors), 0.01)

	job["status"] = "paid" if amount > 0.0 else "cancelled"
	job["read"] = true
	job["stars"] = stars
	job["errors"] = errors

	job["paid"] = amount
	job["notes"] = _notes_from(checks)

	if amount > 0.0:
		state["completed"] = int(state.get("completed", 0)) + 1
		state["earned"] = float(state.get("earned", 0.0)) + amount
		AchievementsScript.bump("freelance_delivered")
		AchievementsScript.bump("freelance_earned", amount)
	else:
		state["failed"] = int(state.get("failed", 0)) + 1
		AchievementsScript.bump("freelance_cancelled")
	if stars >= MAX_STARS:
		AchievementsScript.bump("freelance_five_stars")

	AchievementsScript.streak("freelance_clean_streak", amount > 0.0 and stars >= MAX_STARS)
	_record_stars(state, stars)
	_state_by_device[_clean_id(device_id)] = state

	if amount > 0.0:
		WalletStateScript.credit(
			device_id,
			amount,
			"Fivurr — %s" % str(job.get("company", "")),
			client_name(job),
			"",
			"income"
		)
	_touch()
	return {
		"ok": errors == 0,
		"checks": checks,
		"errors": errors,
		"amount": amount,
		"full_amount": full_amount,
		"stars": stars,
		"rated": true,
	}

static func _notes_from(checks: Array) -> Array:
	var notes:= []
	for check in checks:
		if typeof(check) == TYPE_DICTIONARY and not bool(check.get("ok", false)):
			notes.append(str(check.get("slot", "")))
	return notes

static func status_label(status: String) -> String:
	match status:
		"new":
			return "New request"
		"accepted":
			return "In progress"
		"refused":
			return "Declined"
		"paid":
			return "Paid"
		"cancelled":
			return "Cancelled by client"
		"expired":
			return "Out of time"
	return status

static func get_save_data() -> Dictionary:
	return DeviceStateStore.export_table(_state_by_device)

static func load_save_data(data: Dictionary) -> void:
	_state_by_device = DeviceStateStore.import_table(data)
	_tick_clock_ms.clear()
	_touch()

static func restore_devices(device_ids: Array, state_by_phone: Dictionary) -> void:
	_state_by_device = DeviceStateStore.restore_devices(_state_by_device, device_ids, state_by_phone)
	_tick_clock_ms.clear()
	_touch()

static func forget_devices(device_ids: Array) -> void:
	_state_by_device = DeviceStateStore.forget_devices(_state_by_device, device_ids)
	_tick_clock_ms.clear()
	_touch()
