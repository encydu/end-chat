extends RefCounted

























const TRUNK: = "trunk"




static func build(girl: Dictionary, all_girls: Array, focus: Dictionary, walk_all: bool) -> Dictionary:
	var ctx: = _context(girl, all_girls)
	ctx["focus"] = focus
	ctx["walk_all"] = walk_all
	ctx["lanes"] = []
	ctx["pending"] = []
	ctx["seen_routes"] = {}
	ctx["seen_forks"] = {}
	var main: = _new_lane(ctx, -1, -1, -1)
	_walk_route(ctx, main, TRUNK, "")
	var guard: = 0
	while not (ctx.pending as Array).is_empty() and guard < 64:
		guard += 1
		var p: Dictionary = (ctx.pending as Array).pop_front()
		var lane: = _new_lane(ctx, int(p.lane), int(p.row), int(p.option))
		if not str(p.route).is_empty():
			_walk_route(ctx, lane, str(p.route), str(p.fork))
		elif not str(p.fork).is_empty():
			_follow(ctx, lane, _fork_row(ctx, lane, str(p.fork)))
		if (lane.rows as Array).is_empty(): (ctx.lanes as Array).erase(lane)
	return {
		"lanes": ctx.lanes, 
		"cards": _cards(ctx), 
		"has_forks": ctx.has_forks, 
		"here_route": _here_card_route(ctx), 
	}



static func _context(girl: Dictionary, all_girls: Array) -> Dictionary:
	var routes: = {}
	var order: Array = []
	var children: = {}
	for raw in girl.get("routes", []):
		var r: Dictionary = raw
		routes[str(r.id)] = r
		order.append(str(r.id))
	for id in order:
		var parent: = str(routes[id].get("parent", ""))
		if id == TRUNK or parent.is_empty(): continue
		if not children.has(parent): children[parent] = []
		(children[parent] as Array).append(id)
	var forks: = {}
	var root_forks: = {}
	for raw in girl.get("forks", []):
		var f: Dictionary = raw
		forks[str(f.id)] = f
		if not str(f.get("parent_fork", "")).is_empty(): continue
		var home: = str(f.get("route", TRUNK))
		if not root_forks.has(home): root_forks[home] = []
		(root_forks[home] as Array).append(str(f.id))

	var written: = {}
	for raw in all_girls:
		for r in (raw as Dictionary).get("routes", []):
			if int((r as Dictionary).get("steps_total", 0)) > 0: written[str(r.id)] = true
	var ctx: = {
		"girl": girl, "routes": routes, "order": order, "children": children, 
		"forks": forks, "root_forks": root_forks, "written": written, 
		"has_forks": _has_route_fork(forks), 
		"position": girl.get("position", {}), 
	}
	var subtree: = {}
	for id in order: subtree[id] = _subtree_steps(ctx, id, {})
	ctx["subtree"] = subtree

	var chain: = {}
	var cursor: = str((ctx.position as Dictionary).get("route", ""))
	var guard: = 0
	while not cursor.is_empty() and routes.has(cursor) and guard < 16:
		guard += 1
		chain[cursor] = true
		cursor = str(routes[cursor].get("parent", ""))
	ctx["chain"] = chain
	return ctx



static func _has_route_fork(forks: Dictionary) -> bool:
	for f in forks.values():
		if str((f as Dictionary).get("kind", "route")) == "route": return true
	return false

static func _subtree_steps(ctx: Dictionary, id: String, guard: Dictionary) -> int:
	if guard.has(id) or not (ctx.routes as Dictionary).has(id): return 0
	guard[id] = true
	var n: = int(ctx.routes[id].get("steps_total", 0))
	for child in (ctx.children as Dictionary).get(id, []): n += _subtree_steps(ctx, str(child), guard)
	return n

static func route_visible(ctx: Dictionary, id: String) -> bool:
	if id == TRUNK: return true
	return int((ctx.subtree as Dictionary).get(id, 0)) > 0



static func is_continuation(ctx: Dictionary, id: String) -> bool:
	var r: Dictionary = (ctx.routes as Dictionary).get(id, {})
	var parent: = str(r.get("parent", ""))
	if id == TRUNK or parent.is_empty() or not (ctx.routes as Dictionary).has(parent): return false
	var pr: Dictionary = ctx.routes[parent]
	if str(pr.get("kind", "")) == str(r.get("kind", "")) and not str(r.get("kind", "")).is_empty(): return true
	return str(pr.get("name", "")) == str(r.get("name", "")) and not str(r.get("name", "")).is_empty()


static func is_passage(ctx: Dictionary, id: String) -> bool:
	if id == TRUNK: return false
	var r: Dictionary = (ctx.routes as Dictionary).get(id, {})

	if r.has("passage"): return bool(r.passage) and int((ctx.subtree as Dictionary).get(id, 0)) > 0
	return int(r.get("steps_total", 0)) == 0 and int((ctx.subtree as Dictionary).get(id, 0)) > 0


static func color_kind(ctx: Dictionary, id: String) -> String:
	var cursor: = id
	var guard: = 0
	while is_continuation(ctx, cursor) and guard < 8:
		guard += 1
		cursor = str(ctx.routes[cursor].get("parent", ""))
	return str((ctx.routes as Dictionary).get(cursor, {}).get("kind", TRUNK))

static func _locked_tier(r: Dictionary) -> int:
	var tier: = 0
	for s in r.get("steps", []):
		if str((s as Dictionary).get("status", "")) == "locked": tier = maxi(tier, int(s.get("tier", 0)))
	return tier



static func _new_lane(ctx: Dictionary, parent_lane: int, parent_row: int, option: int) -> Dictionary:
	var lane: = {"index": (ctx.lanes as Array).size(), "parent_lane": parent_lane, "parent_row": parent_row, 
		"option": option, "rows": [], "kind": "", "closed": false}
	(ctx.lanes as Array).append(lane)
	return lane

static func _add(lane: Dictionary, row: Dictionary) -> int:
	if str(lane.kind).is_empty() and row.has("color_kind"): lane.kind = str(row.color_kind)
	(lane.rows as Array).append(row)
	return (lane.rows as Array).size() - 1

static func _walk_route(ctx: Dictionary, lane: Dictionary, id: String, then_fork: String) -> void :
	if (ctx.seen_routes as Dictionary).has(id) or not (ctx.routes as Dictionary).has(id): return
	ctx.seen_routes[id] = true
	var r: Dictionary = ctx.routes[id]
	var ck: = color_kind(ctx, id)
	var closed: = str(r.get("state", "")) == "closed"
	if closed: lane.closed = true
	var label_it: = (id != TRUNK or bool(ctx.has_forks)) and not is_continuation(ctx, id) and not is_passage(ctx, id)
	if id == TRUNK and int(r.get("steps_total", 0)) == 0 and not bool(ctx.has_forks): label_it = false
	if label_it:
		_add(lane, {"kind": "route", "route": id, "name": str(r.get("name", "")), "color_kind": ck, 
			"lit": str(r.get("state", "")) == "taken", "closed": closed, 
			"steps_done": int(r.get("steps_done", 0)), "steps_total": int(r.get("steps_total", 0)), 
			"photos_unlocked": int(r.get("photos_unlocked", 0)), "photos_total": int(r.get("photos_total", 0)), 
			"tier": _locked_tier(r)})

	var at: = {}
	var steps: Array = r.get("steps", [])
	for fork_id in (ctx.root_forks as Dictionary).get(id, []):
		var f: Dictionary = ctx.forks[fork_id]
		var where: = -1
		var after: = str(f.get("after_step", ""))
		if not after.is_empty():
			where = steps.size() - 1
			for i in steps.size():
				if str(steps[i].get("id", "")) == after: where = i
		if not at.has(where): at[where] = []
		(at[where] as Array).append(str(fork_id))
	var descents: Array = []
	for fork_id in at.get(-1, []): descents.append_array(_fork_row(ctx, lane, str(fork_id)))
	var number: = 0
	for i in steps.size():
		number += 1
		var s: Dictionary = steps[i]
		var kind: = "step"
		_add(lane, {"kind": kind, "step": s, "route": id, "color_kind": ck, "closed": closed, 
			"number": number, "here": bool(s.get("here", false)), 
			"lit": str(s.get("status", "")) == "done" and not closed or bool(s.get("here", false))})
		for fork_id in at.get(i, []): descents.append_array(_fork_row(ctx, lane, str(fork_id)))
	if not then_fork.is_empty():
		descents.append_array(_fork_row(ctx, lane, then_fork))
	if descents.is_empty() and (ctx.children as Dictionary).get(id, []).is_empty():

		var empty: = steps.is_empty() or (r.has("written") and not bool(r.written))
		_add(lane, {"kind": "end_empty" if empty else "end", "route": id, "name": str(r.get("name", "")), 
			"color_kind": ck, "closed": closed, "lit": bool(r.get("finished", false)) and not closed})
	_follow(ctx, lane, descents)



static func _follow(ctx: Dictionary, lane: Dictionary, descents: Array) -> void :
	for d in descents:
		if not str(d.route).is_empty():
			_walk_route(ctx, lane, str(d.route), str(d.fork))
		elif not str(d.fork).is_empty():
			_follow(ctx, lane, _fork_row(ctx, lane, str(d.fork)))



static func _fork_row(ctx: Dictionary, lane: Dictionary, fork_id: String) -> Array:
	if (ctx.seen_forks as Dictionary).has(fork_id) or not (ctx.forks as Dictionary).has(fork_id): return []
	ctx.seen_forks[fork_id] = true
	var f: Dictionary = ctx.forks[fork_id]
	var options: Array = f.get("options", [])
	var home: = str(f.get("route", TRUNK))
	var home_state: = str((ctx.routes as Dictionary).get(home, {}).get("state", "taken"))
	var reached: = bool(f.get("reached", false))
	var closed: = not reached and (home_state == "closed" or bool(lane.closed))

	var up: = str(f.get("parent_fork", ""))
	if not reached and (ctx.forks as Dictionary).has(up):
		var up_taken: = str(ctx.forks[up].get("taken", ""))
		if not up_taken.is_empty() and up_taken != str(f.get("parent_option", "")): closed = true
	var focus: = -1
	var forced: Dictionary = ctx.focus
	if forced.has(fork_id): focus = int(forced[fork_id])
	if focus < 0 or focus >= options.size():
		focus = -1


		for i in options.size():
			if bool(options[i].get("taken", false)) and _option_has_lane(ctx, options[i]): focus = i


	if focus < 0:
		for i in options.size():
			var r: = _lane_route(ctx, options[i])
			if not r.is_empty() and is_continuation(ctx, r):
				focus = i
				break
	if focus < 0:
		for i in options.size():
			if _option_has_lane(ctx, options[i]):
				focus = i
				break
	if focus < 0: focus = 0
	var opts: Array = []
	for i in options.size():
		var o: Dictionary = options[i]
		var out: = {"index": i, "taken": bool(o.get("taken", false)), "targets": _targets(ctx, o, {}), 
			"lane": _option_has_lane(ctx, o), "ends": bool(o.get("ends", false)), 
			"skips": (o.get("skips", []) as Array).size() if o.get("skips", []) is Array else 0, 
			"skip_ids": (o.get("skips", []) as Array).duplicate() if o.get("skips", []) is Array else []}
		if o.has("label") and reached: out["label"] = str(o.label)
		opts.append(out)
	var here: = str((ctx.position as Dictionary).get("fork", "")) == fork_id
	var ck: = color_kind(ctx, home)
	var row: = {"kind": "fork_closed" if closed else "fork", "fork": fork_id, "color_kind": ck, 
		"fork_kind": str(f.get("kind", "route")), "missed": here and bool((ctx.position as Dictionary).get("missed", false)), 
		"reached": reached, "taken": not str(f.get("taken", "")).is_empty(), "options": opts, "focus": focus, 
		"here": here, "closed": closed, "lit": (reached and not str(f.get("taken", "")).is_empty()) or here}
	var row_index: = _add(lane, row)
	if bool(ctx.walk_all):
		for i in options.size():
			if i == focus or not bool(opts[i].lane): continue
			(ctx.pending as Array).append({"lane": int(lane.index), "row": row_index, "option": i, 
				"route": _lane_route(ctx, options[i]), "fork": str(options[i].get("next_fork", ""))})
	var chosen: Dictionary = options[focus] if focus < options.size() else {}
	if chosen.is_empty() or not bool(opts[focus].lane): return []
	return [{"route": _lane_route(ctx, chosen), "fork": str(chosen.get("next_fork", ""))}]

static func _lane_route(ctx: Dictionary, o: Dictionary) -> String:
	var r: = str(o.get("route", ""))
	return r if not r.is_empty() and route_visible(ctx, r) else ""

static func _option_has_lane(ctx: Dictionary, o: Dictionary) -> bool:
	if not _lane_route(ctx, o).is_empty(): return true
	var nested: = str(o.get("next_fork", ""))
	if nested.is_empty() or not (ctx.forks as Dictionary).has(nested): return false
	for sub in ctx.forks[nested].get("options", []):
		if _option_has_lane(ctx, sub): return true
	return false



static func _targets(ctx: Dictionary, o: Dictionary, guard: Dictionary) -> Array:
	var out: Array = []
	var r: = str(o.get("route", ""))
	var nested: = str(o.get("next_fork", ""))
	if not r.is_empty() and not is_passage(ctx, r):
		out.append(_target(ctx, r))
		return out
	if not nested.is_empty() and (ctx.forks as Dictionary).has(nested) and not guard.has(nested):
		guard[nested] = true
		for sub in ctx.forks[nested].get("options", []):
			for t in _targets(ctx, sub, guard):
				var dup: = false
				for kept in out:
					if str(kept.route) == str(t.route): dup = true
				if not dup: out.append(t)
	elif not r.is_empty():
		for child in (ctx.children as Dictionary).get(r, []): out.append(_target(ctx, str(child)))
	return out

static func _target(ctx: Dictionary, id: String) -> Dictionary:
	var r: Dictionary = (ctx.routes as Dictionary).get(id, {})
	var note: = ""
	var unwritten: = not (ctx.written as Dictionary).has(id) and int((ctx.subtree as Dictionary).get(id, 0)) == 0
	if r.has("written"): unwritten = not bool(r.written)
	if unwritten: note = "unwritten"
	elif not route_visible(ctx, id): note = "elsewhere"
	return {"route": id, "name": str(r.get("name", id)), "color_kind": color_kind(ctx, id), "state": str(r.get("state", "open")), 
		"steps": int(r.get("steps_total", 0)), "photos": int(r.get("photos_total", 0)), 
		"photos_unlocked": int(r.get("photos_unlocked", 0)), "tier": _locked_tier(r), "note": note}



static func _card_owner(ctx: Dictionary, id: String) -> String:
	var cursor: = id
	var guard: = 0
	while is_continuation(ctx, cursor) and guard < 8:
		guard += 1
		cursor = str(ctx.routes[cursor].get("parent", ""))
	return cursor

static func _cards(ctx: Dictionary) -> Array:
	var cards: = {}
	var order: Array = []
	for id in ctx.order:
		if not route_visible(ctx, id) or is_passage(ctx, id): continue
		var r: Dictionary = ctx.routes[id]
		if id == TRUNK and (int(r.get("steps_total", 0)) == 0 or not bool(ctx.has_forks)): continue
		var owner: = _card_owner(ctx, id)
		if not cards.has(owner):
			var base: Dictionary = ctx.routes[owner]
			cards[owner] = {"route": owner, "name": str(base.get("name", "")), "color_kind": color_kind(ctx, owner), 
				"steps_done": 0, "steps_total": 0, "photos_unlocked": 0, "photos_total": 0, "tier": 0, 
				"state": str(base.get("state", "open")), "mine": false, "finished": true, "members": []}
			order.append(owner)
		var c: Dictionary = cards[owner]
		c.steps_done += int(r.get("steps_done", 0))
		c.steps_total += int(r.get("steps_total", 0))
		c.photos_unlocked += int(r.get("photos_unlocked", 0))
		c.photos_total += int(r.get("photos_total", 0))
		c.tier = maxi(int(c.tier), _locked_tier(r))
		(c.members as Array).append(id)
		if (ctx.chain as Dictionary).has(id) and str(r.get("state", "")) == "taken": c.mine = true
		if not bool(r.get("finished", false)): c.finished = false

		if str(r.get("state", "")) == "taken": c.state = "taken"
	var out: Array = []
	for owner in order:
		var c: Dictionary = cards[owner]
		var here: = str((ctx.position as Dictionary).get("route", ""))
		var status: = "ahead"
		if str(c.state) == "closed": status = "closed"
		elif (c.members as Array).has(here) or (bool(c.mine) and not bool(c.finished)): status = "current"
		elif str(c.state) == "taken": status = "done" if bool(c.finished) else "current"
		elif int(c.steps_total) == 0: status = "unwritten"
		c["status"] = status
		out.append(c)
	return out


static func _here_card_route(ctx: Dictionary) -> String:
	var here: = str((ctx.position as Dictionary).get("route", ""))
	if here.is_empty() or here == TRUNK: return ""
	return _card_owner(ctx, here)


static func summary(girl: Dictionary, all_girls: Array) -> Dictionary:
	var ctx: = _context(girl, all_girls)
	var cards: = _cards(ctx)
	var owner: = _here_card_route(ctx)
	var card: Dictionary = {}
	for c in cards:
		if str(c.route) == owner: card = c
	if card.is_empty():
		var trunk: Dictionary = (ctx.routes as Dictionary).get(TRUNK, {})
		card = {"route": TRUNK, "name": str(trunk.get("name", "")) if bool(ctx.has_forks) else "", "color_kind": TRUNK, 
			"steps_done": int(trunk.get("steps_done", 0)), "steps_total": int(trunk.get("steps_total", 0)), 
			"photos_unlocked": int(trunk.get("photos_unlocked", 0)), "photos_total": int(trunk.get("photos_total", 0))}
	var locked: = 0
	for id in ctx.order:
		if str(ctx.routes[id].get("state", "")) == "closed": continue
		for s in ctx.routes[id].get("steps", []):
			if str((s as Dictionary).get("status", "")) == "locked": locked += 1
	return {"card": card, "has_forks": ctx.has_forks, "locked": locked, "here_step": _here_step(ctx)}

static func _here_step(ctx: Dictionary) -> Dictionary:
	var pos: Dictionary = ctx.position
	var id: = str(pos.get("step", ""))
	if id.is_empty(): return {}
	for s in (ctx.routes as Dictionary).get(str(pos.get("route", "")), {}).get("steps", []):
		if str((s as Dictionary).get("id", "")) == id: return s
	return {}
