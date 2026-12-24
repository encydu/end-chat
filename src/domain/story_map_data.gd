extends RefCounted

const TextCatalog = preload("res://src/services/text_catalog.gd")

const NODE_WIDTH:= 300.0
const NODE_HEIGHT:= 132.0
const COLUMN_GAP:= 130.0
const ROW_GAP:= 44.0
# Columns per horizontal band before the layout wraps to a new band below.
# 11 columns keeps the 77-block story at ~4680x2324 px, which fits above
# MIN_ZOOM (0.14) on the default 1120x900 Story tree window.
const BAND_COLUMNS:= 11
const BAND_GAP:= 44.0

static func get_active_story_id() -> String:
	var engine:= _engine()
	return str(engine.repository.story.get("id", "lucia_nier_ruth")) if engine != null else "lucia_nier_ruth"

static func build_tree(story_id: String) -> Dictionary:
	var engine:= _engine()
	if engine == null:
		return _empty(story_id)
	var blocks: Dictionary = engine.repository.flow.get("blocks", {})
	var nodes: Dictionary = {}
	var edges: Array = []
	var terminal_blocks: Dictionary = {}
	for block_id in blocks.keys():
		var steps: Array = blocks.get(block_id, [])
		var message_count:= 0
		var choice_count:= 0
		var preview:= ""
		var is_terminal:= false
		for raw in steps:
			if not raw is Dictionary: continue
			var step: Dictionary = raw
			var kind:= str(step.get("kind", ""))
			if kind in ["message", "image", "link", "notice"]:
				message_count += 1
				if preview.is_empty(): preview = str(step.get("body", step.get("title", ""))).strip_edges()
			if kind == "choice":
				choice_count += step.get("options", []).size()
				for option in step.get("options", []):
					_append_edge(edges, str(block_id), str(option.get("next", "")), str(option.get("label", "")), "choice")
			elif kind == "route":
				_append_edge(edges, str(block_id), str(step.get("block", "")), "", "route")
			elif kind == "activate":
				_append_edge(edges, str(block_id), str(step.get("block", "")), str(step.get("thread", "")), "route")
			elif kind == "branch":
				for branch in step.get("branches", []):
					_append_edge(edges, str(block_id), str(branch.get("next", "")), "si", "condition")
				_append_edge(edges, str(block_id), str(step.get("fallback", "")), "sinon", "condition")
			elif kind == "day_end":
				is_terminal = true
		if is_terminal:
			terminal_blocks[str(block_id)] = true
		var node_kind:= "choice" if choice_count > 0 else ("idle" if str(block_id).ends_with("_IDLE") else "normal")
		nodes[str(block_id)] = {"id": str(block_id), "kind": node_kind, "message_count": message_count, "choice_count": choice_count, "preview": preview}
	var roots: Array[String] = []
	roots.append(str(engine.repository.flow.get("start_block", "")))
	for thread in engine.repository.threads:
		var initial:= str(thread.get("initial_block", ""))
		if not initial.is_empty() and not roots.has(initial): roots.append(initial)
	for root in roots:
		if nodes.has(root) and str(nodes[root].get("kind", "")) != "idle": nodes[root]["kind"] = "start"
	var day_flow:= _connect_days(engine.repository, nodes, edges, terminal_blocks)
	_layout(nodes, edges, roots)
	var choice_edges:= edges.filter( func(edge: Dictionary) -> bool: return str(edge.get("kind", "")) == "choice").size()
	return {"story_id": story_id, "title": TextCatalog.content_field(engine.repository.story, "title", story_id), "nodes": nodes, "edges": edges, "width": _width(nodes), "height": _height(nodes), "ending_ids": day_flow.get("ending_ids", []), "day_edges": int(day_flow.get("day_edges", 0)), "counts": {"blocks": nodes.size(), "branches": edges.size(), "choices": choice_edges}}

# Runtime day transitions never jump through a flow edge: the last block of a
# day ends with a `day_end` step and SaveCompatibility.open_next_day() routes
# the thread to the next day's start_block. Draw those day bridges as virtual
# edges so the tree is one connected story instead of one island per day.
# Also tags terminal blocks and decides which ones are a real ending (last day
# in story.json) instead of trusting a block-id suffix.
static func _connect_days(repository, nodes: Dictionary, edges: Array, terminal_blocks: Dictionary) -> Dictionary:
	var days: Array = repository.get_days() if repository != null else []
	if days.is_empty():
		return {"ending_ids": [], "day_edges": 0}

	var outgoing:= {}
	for edge in edges:
		var from_id:= str(edge.get("from", ""))
		var to_id:= str(edge.get("to", ""))
		if not nodes.has(from_id) or not nodes.has(to_id): continue
		if not outgoing.has(from_id): outgoing[from_id] = []
		outgoing[from_id].append(to_id)

	var day_terminals: Array = []
	for day in days:
		var day_id:= str(day.get("id", ""))
		var day_title:= str(repository.day_title(day_id))
		var day_subtitle:= str(repository.day_subtitle(day_id))
		var start_id:= str(day.get("start_block", ""))
		var terminals: Array[String] = []
		if nodes.has(start_id):
			var visited:= {start_id: true}
			var queue: Array[String] = [start_id]
			var head:= 0
			while head < queue.size():
				var current: String = queue[head]
				head += 1
				if terminal_blocks.has(current):
					terminals.append(current)
					continue
				for next_id in outgoing.get(current, []):
					if nodes.has(next_id) and not visited.has(next_id):
						visited[next_id] = true
						queue.append(str(next_id))
		for terminal_id in terminals:
			var node: Dictionary = nodes[terminal_id]
			node["terminal"] = true
			node["day_id"] = day_id
			node["day_title"] = day_title
			node["day_subtitle"] = day_subtitle
		day_terminals.append(terminals)

	var day_edges:= 0
	for index in range(days.size() - 1):
		var next_day: Dictionary = days[index + 1]
		var next_start:= str(next_day.get("start_block", ""))
		if next_start.is_empty() or not nodes.has(next_start): continue
		var label:= _day_label(repository, next_day)
		for terminal_id in day_terminals[index]:
			var before:= edges.size()
			_append_edge(edges, terminal_id, next_start, label, "day")
			if edges.size() > before: day_edges += 1

	var ending_ids: Array[String] = []
	var last_terminals: Array = day_terminals[days.size() - 1]
	for terminal_id in last_terminals:
		ending_ids.append(terminal_id)
		var node: Dictionary = nodes[terminal_id]
		node["kind"] = "ending"
	return {"ending_ids": ending_ids, "day_edges": day_edges}

static func _day_label(repository, day: Dictionary) -> String:
	var day_id:= str(day.get("id", ""))
	var title:= str(repository.day_title(day_id))
	var subtitle:= str(repository.day_subtitle(day_id))
	if title.is_empty(): return subtitle if not subtitle.is_empty() else day_id
	if subtitle.is_empty(): return title
	return "%s · %s" % [title, subtitle]

static func _append_edge(edges: Array, from_id: String, to_id: String, label: String, kind: String) -> void:
	if to_id.is_empty() or from_id == to_id: return
	for edge in edges:
		if edge.from == from_id and edge.to == to_id and edge.label == label: return
	edges.append({"from": from_id, "to": to_id, "label": label, "kind": kind})

static func _layout(nodes: Dictionary, edges: Array, roots: Array[String]) -> void:
	# Breadth-first min-depth from the roots. The day bridges make the story one
	# long chain, so the old iterative max-depth pass would stretch it to depth
	# 54 and pile 55 blocks in a capped column. BFS gives each block its shortest
	# distance from the start, then columns wrap into horizontal bands (serpentine)
	# so the whole tree stays compact and fit-to-view still works.
	var outgoing:= {}
	for edge in edges:
		var from_id:= str(edge.get("from", ""))
		var to_id:= str(edge.get("to", ""))
		if not nodes.has(from_id) or not nodes.has(to_id): continue
		if not outgoing.has(from_id): outgoing[from_id] = []
		outgoing[from_id].append(to_id)

	var depth: Dictionary = {}
	var queue: Array[String] = []
	for root in roots:
		if nodes.has(root) and not depth.has(root):
			depth[root] = 0
			queue.append(root)
	var head:= 0
	while head < queue.size():
		var current: String = queue[head]
		head += 1
		for next_id in outgoing.get(current, []):
			if nodes.has(next_id) and not depth.has(next_id):
				depth[next_id] = int(depth[current]) + 1
				queue.append(str(next_id))

	var max_depth:= 0
	for id in depth.keys():
		max_depth = maxi(max_depth, int(depth[id]))
	for id in nodes.keys():
		if not depth.has(id): depth[id] = max_depth + 1

	var columns:= {}
	for id in nodes.keys():
		var column:= int(depth.get(id, 0))
		if not columns.has(column): columns[column] = []
		columns[column].append(str(id))
	var max_column:= 0
	for column in columns.keys():
		columns[column].sort()
		max_column = maxi(max_column, int(column))

	var band_count:= int(ceil(float(max_column + 1) / float(BAND_COLUMNS)))
	var top:= 40.0
	for band in range(band_count):
		var first_column:= band * BAND_COLUMNS
		var last_column:= mini(first_column + BAND_COLUMNS, max_column + 1)
		var reversed:= band % 2 == 1
		var rows_used:= 0
		for column in range(first_column, last_column):
			var ids: Array = columns.get(column, [])
			var slot:= column - first_column
			if reversed: slot = BAND_COLUMNS - 1 - slot
			for row in range(ids.size()):
				var node: Dictionary = nodes[ids[row]]
				node["x"] = 40.0 + slot * (NODE_WIDTH + COLUMN_GAP)
				node["y"] = top + row * (NODE_HEIGHT + ROW_GAP)
			rows_used = maxi(rows_used, ids.size())
		top += rows_used * (NODE_HEIGHT + ROW_GAP) + BAND_GAP

static func _width(nodes: Dictionary) -> float:
	var value:= 0.0
	for node in nodes.values(): value = maxf(value, float(node.get("x", 0.0)) + NODE_WIDTH + 40.0)
	return value

static func _height(nodes: Dictionary) -> float:
	var value:= 0.0
	for node in nodes.values(): value = maxf(value, float(node.get("y", 0.0)) + NODE_HEIGHT + 40.0)
	return value

static func _empty(story_id: String) -> Dictionary:
	return {"story_id": story_id, "title": story_id, "nodes": {}, "edges": [], "width": 0.0, "height": 0.0, "counts": {"blocks": 0, "branches": 0, "choices": 0}}

static func _engine() -> StoryEngine:
	return Engine.get_meta("ec_story_engine") as StoryEngine if Engine.has_meta("ec_story_engine") else null
