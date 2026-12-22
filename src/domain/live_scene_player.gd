class_name LiveScenePlayer
extends RefCounted
















var step: Dictionary
var lines: Array = []
var cursor: = 0

var clock_s: = 0


var choice_slide: = 0
var _earlier: Array = []

func _init(value: Dictionary = {}, progress: Dictionary = {}) -> void :
	step = value
	lines = value.get("lines", [])
	_earlier = progress.get("earlier", [])
	cursor = clampi(int(progress.get("cursor", 0)), 0, lines.size())
	clock_s = maxi(int(progress.get("clock_s", 0)), 0)


static func seconds_of(mark: Variant) -> int:
	var text: = str(mark if mark != null else "").strip_edges()
	var parts: = text.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int(): return -1
	return int(parts[0]) * 60 + int(parts[1])

static func mmss(total: int) -> String:
	total = maxi(total, 0)
	return "%02d:%02d" % [total / 60, total % 60]




static func clock_between(mark: int, cap: int, elapsed: float) -> int:
	var value: = mark + int(floor(maxf(elapsed, 0.0)))
	if cap >= 0: value = mini(value, cap)
	return maxi(mark, value)

func is_done() -> bool:
	return cursor >= lines.size()


func advance() -> Dictionary:
	if is_done(): return {}
	var line: Dictionary = lines[cursor]
	cursor += 1

	if str(line.get("gl", "")) == "answered": clock_s = 0
	var state: = call_state()
	if str(state.get("state", "")) == "active": clock_s = maxi(clock_s, int(state.get("mark_s", 0)))
	elif str(state.get("state", "")) == "ended": clock_s = int(state.get("final_s", 0))
	return line


func played() -> Array:
	var out: Array = _earlier.duplicate()
	out.append_array(lines.slice(0, cursor))
	return out

func last_line() -> Dictionary:
	var all: = played()
	return all[all.size() - 1] if not all.is_empty() else {}

func slides() -> Array:
	return step.get("slides", [])

func slide_by_number(number: int) -> Dictionary:
	for slide in slides():
		if int((slide as Dictionary).get("n", 0)) == number: return slide
	return {}



func slide() -> Dictionary:
	var line: = last_line()
	var number: = choice_slide if choice_slide > 0 else int(line.get("slide", 0))
	if number <= 0 and not lines.is_empty(): number = int((lines[0] as Dictionary).get("slide", 1))
	var found: = slide_by_number(number)
	if found.is_empty() and not slides().is_empty(): return slides()[0]
	return found



func _subtitles() -> Array:
	var out: Array = []
	for line in played():
		if str((line as Dictionary).get("kind", "")) in ["thought", "say"]: out.append(line)
	return out

func subtitle() -> Dictionary:
	if choice_slide > 0: return {}
	var subs: = _subtitles()
	if subs.is_empty(): return {}
	var current: Dictionary = subs[subs.size() - 1]
	return current if int(current.get("slide", 0)) == int(slide().get("n", -1)) else {}

func previous_subtitle() -> Dictionary:
	if subtitle().is_empty(): return {}
	var subs: = _subtitles()
	return subs[subs.size() - 2] if subs.size() >= 2 else {}


func column() -> Array:
	var out: Array = []
	for line in played():
		if str((line as Dictionary).get("kind", "")) == "gl": out.append(line)
	return out


func flash_count() -> int:
	var line: = last_line()
	return int(line.get("count", 1)) if str(line.get("kind", "")) == "flash" else 0


func vibrates() -> bool:
	return bool(last_line().get("vibrate", false))



func call_state() -> Dictionary:
	var out: = {"state": "idle", "from": "", "mark_s": 0, "cap_s": -1, "final_s": 0}

	if step.get("video_call") is Dictionary:
		out["state"] = "active"
		out["from"] = str((step["video_call"] as Dictionary).get("from", ""))
	for raw in played():
		var line: Dictionary = raw
		if str(line.get("kind", "")) == "gl":
			match str(line.get("gl", "")):
				"ring":
					out["state"] = "ring"
					out["from"] = str(line.get("sender", ""))
				"missed":
					out["state"] = "idle"
				"answered":
					out["state"] = "active"
					out["from"] = str(line.get("sender", ""))
					out["mark_s"] = 0
				"ended":
					out["state"] = "ended"
					out["final_s"] = maxi(seconds_of(line.get("clock", "")), 0)
		if out["state"] == "active" and str(line.get("gl", "")) != "ended":
			var mark: = seconds_of(line.get("clock", ""))
			if mark >= 0: out["mark_s"] = mark
	if out["state"] == "active":
		out["mark_s"] = maxi(int(out["mark_s"]), clock_s)
		for index in range(cursor, lines.size()):
			var next: = seconds_of((lines[index] as Dictionary).get("clock", ""))
			if next >= 0:
				out["cap_s"] = next
				break
	return out


func clock_now(elapsed: float) -> int:
	var state: = call_state()
	match str(state.get("state", "")):
		"ended": return int(state.get("final_s", 0))
		"active": return clock_between(int(state.get("mark_s", 0)), int(state.get("cap_s", -1)), elapsed)
	return 0
