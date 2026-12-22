extends RefCounted

const TextCatalog = preload("res://src/services/text_catalog.gd")

const NODE_WIDTH: = 300.0
const NODE_HEIGHT: = 132.0
const COLUMN_GAP: = 130.0
const ROW_GAP: = 44.0

static func get_active_story_id() -> String:
	var engine: = _engine()
	return str(engine.repository.story.get("id", "lucia_nier_ruth")) if engine != null else "lucia_nier_ruth"

static func build_tree(story_id: String) -> Dictionary:
	var engine: = _engine()
	if engine == null:
		return _empty(story_id)
	var blocks: Dictionary = engine.repository.flow.get("blocks", {})
	var nodes: Dictionary = {}
	var edges: Array = []
	for block_id in blocks.keys():
		var steps: Array = blocks.get(block_id, [])
		var message_count: = 0
		var choice_count: = 0
		var preview: = ""
		for raw in steps:
			if not raw is Dictionary: continue
			var step: Dictionary = raw
			var kind: = str(step.get("kind", ""))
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
		var node_kind: = "choice" if choice_count > 0 else ("idle" if str(block_id).ends_with("_IDLE") else "normal")
		nodes[str(block_id)] = {"id": str(block_id), "kind": node_kind, "message_count": message_count, "choice_count": choice_count, "preview": preview}
	var roots: Array[String] = []
	roots.append(str(engine.repository.flow.get("start_block", "")))
	for thread in engine.repository.threads:
		var initial: = str(thread.get("initial_block", ""))
		if not initial.is_empty() and not roots.has(initial): roots.append(initial)
	for root in roots:
		if nodes.has(root) and str(nodes[root].get("kind", "")) != "idle": nodes[root]["kind"] = "start"
	_layout(nodes, edges, roots)
	var choice_edges: = edges.filter( func(edge: Dictionary) -> bool: return str(edge.get("kind", "")) == "choice").size()
	return {"story_id": story_id, "title": TextCatalog.content_field(engine.repository.story, "title", story_id), "nodes": nodes, "edges": edges, "width": _width(nodes), "height": _height(nodes), "counts": {"blocks": nodes.size(), "branches": edges.size(), "choices": choice_edges}}

static func _append_edge(edges: Array, from_id: String, to_id: String, label: String, kind: String) -> void :
	if to_id.is_empty() or from_id == to_id: return
	for edge in edges:
		if edge.from == from_id and edge.to == to_id and edge.label == label: return
	edges.append({"from": from_id, "to": to_id, "label": label, "kind": kind})

static func _layout(nodes: Dictionary, edges: Array, roots: Array[String]) -> void :
	var depth: Dictionary = {}
	for id in nodes: depth[id] = 0
	for root in roots: if nodes.has(root): depth[root] = 0
	for _pass in range(nodes.size()):
		var changed: = false
		for edge in edges:
			var from_id: = str(edge.get("from", "")); var to_id: = str(edge.get("to", ""))
			if not nodes.has(from_id) or not nodes.has(to_id): continue
			var candidate: int = min(int(depth.get(from_id, 0)) + 1, 18)
			if candidate > int(depth.get(to_id, 0)): depth[to_id] = candidate;changed = true
		if not changed: break
	var rows: Dictionary = {}
	for id in nodes.keys():
		var column: = int(depth.get(id, 0))
		var row: = int(rows.get(column, 0));rows[column] = row + 1
		nodes[id]["x"] = 40.0 + column * (NODE_WIDTH + COLUMN_GAP)
		nodes[id]["y"] = 40.0 + row * (NODE_HEIGHT + ROW_GAP)

static func _width(nodes: Dictionary) -> float:
	var value: = 0.0
	for node in nodes.values(): value = maxf(value, float(node.get("x", 0.0)) + NODE_WIDTH + 40.0)
	return value

static func _height(nodes: Dictionary) -> float:
	var value: = 0.0
	for node in nodes.values(): value = maxf(value, float(node.get("y", 0.0)) + NODE_HEIGHT + 40.0)
	return value

static func _empty(story_id: String) -> Dictionary:
	return {"story_id": story_id, "title": story_id, "nodes": {}, "edges": [], "width": 0.0, "height": 0.0, "counts": {"blocks": 0, "branches": 0, "choices": 0}}

static func _engine() -> StoryEngine:
	return Engine.get_meta("ec_story_engine") as StoryEngine if Engine.has_meta("ec_story_engine") else null
