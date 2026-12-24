extends SceneTree
## F4 probe: Story tree structure after the day bridges + band layout fix.
##
## Headless (structure, layout, ending classification, canvas focus/fit/input):
##   Godot --headless --path <worktree> --script res://tools/probe_story_tree_structure.gd
##
## Optional evidence screenshots (needs a real renderer / display):
##   Godot --path <worktree> --script res://tools/probe_story_tree_structure.gd -- --shots=<dir>
##
## Checks:
##   - graph: 77 blocks, 77 base edges + 20 day bridges, 1 connected component,
##     0 unreachable blocks, 0 duplicate edges, 0 self-loops, 0 missing targets;
##   - day bridges: every terminal (day_end) block of day i links to
##     days[i+1].start_block (including day 6's two terminals);
##   - ending classification: only the last day's terminal block(s) are "ending"
##     (the *_END suffix no longer decides it), screen _augment_tree keeps it;
##   - layout: bounds and fit zoom at 1120x900 and 1120x606 (real canvas area),
##     compared with the old max-depth layout (before and after day bridges);
##   - canvas: focus_on_start remains 62% at the start node, fit_to_view places
##     every node inside the viewport above MIN_ZOOM, resize + refocus still work,
##     click hit-testing and zoom still select nodes.

const StoryRepositoryScript = preload("res://src/domain/story_repository.gd")
const StoryEngineScript = preload("res://src/domain/story_engine.gd")
const StoryMapData = preload("res://src/domain/story_map_data.gd")
const CanvasScript = preload("res://src/apps/story_tree_canvas.gd")
const ScreenScript = preload("res://src/apps/story_tree_screen.gd")
const UiPreferences = preload("res://src/services/ui_preferences.gd")

const STORY_ID := "lucia_pilihan_sendiri"
const NODE_WIDTH := 300.0
const NODE_HEIGHT := 132.0
const COLUMN_GAP := 130.0
const ROW_GAP := 44.0
const FIT_INSETS := Vector2(40.0 + 140.0, 120.0 + 60.0)
const WINDOW_SIZE := Vector2(1120.0, 900.0)
const CANVAS_SIZE := Vector2(1120.0, 606.0) # 1120x900 window minus 224 header and 70 footer

var _checks := 0
var _failures: Array[String] = []
var _shots_dir := ""

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots_dir = arg.substr("--shots=".length())
	call_deferred("_run")

func _run() -> void:
	await process_frame
	UiPreferences.set_language_id("en")

	var repository = StoryRepositoryScript.new()
	_check(repository.load_story(STORY_ID), "story fixture '%s' loads" % STORY_ID)
	var engine = load("res://src/domain/story_engine.gd").new(repository)
	Engine.set_meta("ec_story_engine", engine)
	var flow: Dictionary = repository.flow
	var blocks: Dictionary = flow.get("blocks", {})
	var days: Array = repository.get_days()
	var step_total := 0
	for block_id in blocks.keys():
		step_total += (blocks[block_id] as Array).size()

	var tree: Dictionary = StoryMapData.build_tree(STORY_ID)
	var nodes: Dictionary = tree.get("nodes", {})
	var edges: Array = tree.get("edges", [])
	print("== STORY TREE STRUCTURE PROBE ==")
	print("flow: blocks=%d steps=%d days=%d" % [blocks.size(), step_total, days.size()])
	print("tree: nodes=%d edges=%d width=%.0f height=%.0f day_edges=%d ending_ids=%s" % [
		nodes.size(), edges.size(), float(tree.get("width", 0.0)), float(tree.get("height", 0.0)),
		int(tree.get("day_edges", 0)), JSON.stringify(tree.get("ending_ids", []))])

	_check(blocks.size() == 77, "flow has 77 blocks (got %d)" % blocks.size())
	_check(step_total == 1932, "flow has 1932 steps (got %d)" % step_total)
	_check(days.size() == 20, "story has 20 days (got %d)" % days.size())
	_check(nodes.size() == blocks.size(), "every flow block becomes a tree node (%d/%d)" % [nodes.size(), blocks.size()])

	var kinds := {}
	for edge in edges:
		var kind := str(edge.get("kind", ""))
		kinds[kind] = int(kinds.get(kind, 0)) + 1
	print("edge kinds: %s" % JSON.stringify(kinds))
	var base_edges: Array = edges.filter(func(edge: Dictionary) -> bool: return str(edge.get("kind", "")) != "day")
	_check(base_edges.size() == 77, "base flow edges unchanged at 77 (got %d)" % base_edges.size())
	_check(int(kinds.get("choice", 0)) == 36, "choice edges = 36 (got %d)" % int(kinds.get("choice", 0)))
	_check(int(kinds.get("day", 0)) == 20, "day bridges = 20 (got %d)" % int(kinds.get("day", 0)))
	_check(edges.size() == 97, "total edges = 77 + 20 = 97 (got %d)" % edges.size())

	# ---- integrity ---------------------------------------------------------
	var duplicate_keys := {}
	var duplicates: Array[String] = []
	var self_loops: Array[String] = []
	var missing_targets: Array[String] = []
	for edge in edges:
		var from_id := str(edge.get("from", ""))
		var to_id := str(edge.get("to", ""))
		var label := str(edge.get("label", ""))
		var key := "%s|%s|%s" % [from_id, to_id, label]
		if duplicate_keys.has(key):
			duplicates.append(key)
		duplicate_keys[key] = true
		if from_id == to_id:
			self_loops.append(key)
		if not nodes.has(to_id):
			missing_targets.append(key)
		if not nodes.has(from_id):
			missing_targets.append(key)
	_check(duplicates.is_empty(), "no duplicate edges (got %s)" % JSON.stringify(duplicates))
	_check(self_loops.is_empty(), "no self-loops (got %s)" % JSON.stringify(self_loops))
	_check(missing_targets.is_empty(), "no edges to missing blocks (got %s)" % JSON.stringify(missing_targets))

	var node_ids: Array = nodes.keys()
	var roots: Array = [str(flow.get("start_block", ""))]
	for thread in repository.threads:
		var initial := str(thread.get("initial_block", ""))
		if not initial.is_empty() and not roots.has(initial):
			roots.append(initial)

	var components := _components(node_ids, edges)
	var component_sizes: Array = []
	for component in components:
		component_sizes.append(component.size())
	component_sizes.sort()
	component_sizes.reverse()
	print("components: %d %s" % [components.size(), JSON.stringify(component_sizes)])
	_check(components.size() == 1, "graph is 1 connected component (got %d)" % components.size())
	_check(component_sizes.size() == 1 and int(component_sizes[0]) == 77, "single component holds all 77 blocks (got %s)" % JSON.stringify(component_sizes))

	var unreachable: Array[String] = []
	var reachable := _reachable(roots, edges)
	for id in node_ids:
		if not reachable.has(id):
			unreachable.append(str(id))
	print("reachable from %s: %d / %d, unreachable=%d" % [JSON.stringify(roots), reachable.size(), node_ids.size(), unreachable.size()])
	_check(unreachable.is_empty(), "0 unreachable blocks from roots (got %s)" % JSON.stringify(unreachable))

	# ---- day bridges -------------------------------------------------------
	var day_by_id := {}
	for day in days:
		day_by_id[str(day.get("id", ""))] = day
	var bridge_pairs: Array[String] = []
	var bridges_by_from := {}
	for edge in edges:
		if str(edge.get("kind", "")) != "day":
			continue
		var from_id := str(edge.get("from", ""))
		var to_id := str(edge.get("to", ""))
		bridge_pairs.append("%s->%s" % [from_id, to_id])
		bridges_by_from[from_id] = to_id
		var node: Dictionary = nodes.get(from_id, {})
		var day_id := str(node.get("day_id", ""))
		var day_index: int = repository.day_index(day_id)
		_check(bool(node.get("terminal", false)), "day bridge starts at a terminal block: %s" % from_id)
		_check(day_index >= 0 and day_index < days.size() - 1, "day bridge comes from a non-last day: %s (%s)" % [from_id, day_id])
		if day_index >= 0 and day_index < days.size() - 1:
			var next_start := str(days[day_index + 1].get("start_block", ""))
			_check(to_id == next_start, "day bridge %s -> %s targets next day start %s" % [from_id, to_id, next_start])
		_check(not str(edge.get("label", "")).is_empty(), "day bridge has a day label: %s" % from_id)
	bridge_pairs.sort()
	print("day bridges (%d): %s" % [bridge_pairs.size(), JSON.stringify(bridge_pairs)])

	var day_terminals := {}
	for day in days:
		var day_id := str(day.get("id", ""))
		var terminals: Array[String] = []
		for id in node_ids:
			var node: Dictionary = nodes[id]
			if str(node.get("day_id", "")) == day_id and bool(node.get("terminal", false)):
				terminals.append(str(id))
		terminals.sort()
		day_terminals[day_id] = terminals
		_check(not terminals.is_empty(), "day %s has at least one terminal block" % day_id)
	for index in range(days.size() - 1):
		var day_id := str(days[index].get("id", ""))
		var next_day: Dictionary = days[index + 1]
		var next_start := str(next_day.get("start_block", ""))
		var next_label := "%s · %s" % [repository.day_title(str(next_day.get("id", ""))), repository.day_subtitle(str(next_day.get("id", "")))]
		var terminals: Array = day_terminals.get(day_id, [])
		for terminal_id in terminals:
			_check(str(bridges_by_from.get(terminal_id, "")) == next_start,
				"terminal %s (%s) bridges to %s (got '%s')" % [terminal_id, day_id, next_start, str(bridges_by_from.get(terminal_id, ""))])
		print("day %s terminals=%s -> next start %s label '%s'" % [day_id, JSON.stringify(terminals), next_start, next_label])
	_check(day_terminals.get("day_6", []).size() == 2, "day_6 keeps both terminals (D6_ISENG, D6_MAAF): %s" % JSON.stringify(day_terminals.get("day_6", [])))
	_check(str(day_terminals.get("day_6", ["", ""])[0]) == "D6_ISENG" and str(day_terminals.get("day_6", ["", ""])[1]) == "D6_MAAF",
		"day_6 terminals are D6_ISENG and D6_MAAF")
	_check(str(bridges_by_from.get("D6_ISENG", "")) == "D7_TEH" and str(bridges_by_from.get("D6_MAAF", "")) == "D7_TEH",
		"both day_6 terminals bridge to D7_TEH")
	# No edge may point into a later day's start except the bridge from the previous day.
	for index in range(1, days.size()):
		var start_id := str(days[index].get("start_block", ""))
		var incoming: Array[String] = []
		for edge in edges:
			if str(edge.get("to", "")) == start_id:
				incoming.append("%s:%s" % [str(edge.get("from", "")), str(edge.get("kind", ""))])
		var previous_terminals: Array = day_terminals.get(str(days[index - 1].get("id", "")), [])
		_check(incoming.size() == previous_terminals.size() and not previous_terminals.is_empty(),
			"day start %s has one incoming day bridge per terminal of the previous day (got %s)" % [start_id, JSON.stringify(incoming)])
		for entry in incoming:
			_check(str(entry).ends_with(":day"), "every edge into day start %s is a day bridge (%s)" % [start_id, str(entry)])
	print("day starts: 20, each entered only by day bridges from the previous day's terminals (day_1 P_LOBI is the story root)")

	# ---- ending classification ---------------------------------------------
	var suffix_end: Array[String] = []
	var kind_ending: Array[String] = []
	var terminal_nodes: Array[String] = []
	for id in node_ids:
		var node: Dictionary = nodes[id]
		if str(id).ends_with("_END"):
			suffix_end.append(str(id))
		if str(node.get("kind", "")) == "ending":
			kind_ending.append(str(id))
		if bool(node.get("terminal", false)):
			terminal_nodes.append(str(id))
	suffix_end.sort()
	kind_ending.sort()
	terminal_nodes.sort()
	var ending_ids: Array = tree.get("ending_ids", [])
	print("ending: kind_ending=%s ending_ids=%s suffix_END=%d %s terminal_nodes=%d" % [
		JSON.stringify(kind_ending), JSON.stringify(ending_ids), suffix_end.size(), JSON.stringify(suffix_end), terminal_nodes.size()])
	_check(terminal_nodes.size() == 21, "21 day_end terminal blocks (got %d)" % terminal_nodes.size())
	_check(suffix_end.size() == 9, "9 blocks end with _END (got %d)" % suffix_end.size())
	_check(kind_ending.size() == 1 and kind_ending[0] == "D20_END", "only D20_END is a real ending (got %s)" % JSON.stringify(kind_ending))
	_check(ending_ids.size() == 1 and str(ending_ids[0]) == "D20_END", "ending_ids = [D20_END] (got %s)" % JSON.stringify(ending_ids))
	var fake_endings := 0
	for id in suffix_end:
		if id != "D20_END":
			fake_endings += 1
			_check(str(nodes[id].get("kind", "")) != "ending", "suffix _END is not an ending: %s (%s)" % [id, str(nodes[id].get("kind", ""))])
	_check(fake_endings == 8, "8 non-final *_END blocks are not endings (got %d)" % fake_endings)
	var last_day_id := str(days[days.size() - 1].get("id", ""))
	for terminal_id in day_terminals.get(last_day_id, []):
		_check(str(nodes[terminal_id].get("kind", "")) == "ending", "last-day terminal %s is marked ending" % terminal_id)
		_check(not bridges_by_from.has(terminal_id), "last-day terminal %s has no outgoing day bridge" % terminal_id)

	# The screen augmentation must not re-promote *_END suffixes any more.
	var screen_probe = ScreenScript.new()
	var augmented: Dictionary = StoryMapData.build_tree(STORY_ID)
	screen_probe._augment_tree(augmented)
	var augmented_endings: Array[String] = []
	for id in augmented.get("nodes", {}).keys():
		var node = augmented["nodes"][id]
		if typeof(node) == TYPE_DICTIONARY and str(node.get("kind", "")) == "ending":
			augmented_endings.append(str(id))
	augmented_endings.sort()
	print("screen _augment_tree endings: %s" % JSON.stringify(augmented_endings))
	_check(augmented_endings.size() == 1 and augmented_endings[0] == "D20_END",
		"screen _augment_tree keeps only D20_END as ending (got %s)" % JSON.stringify(augmented_endings))
	screen_probe.free()

	# ---- layout: pre vs post ----------------------------------------------
	var post_bounds := _bounds(nodes)
	print("layout post: width=%.0f height=%.0f cols=%d rows=%d" % [post_bounds.width, post_bounds.height, int(post_bounds.columns), int(post_bounds.rows)])
	_check(is_equal_approx(post_bounds.width, float(tree.get("width", 0.0))) and is_equal_approx(post_bounds.height, float(tree.get("height", 0.0))),
		"tree width/height match node bounds (%.0fx%.0f vs %.0fx%.0f)" % [post_bounds.width, post_bounds.height, float(tree.get("width", 0.0)), float(tree.get("height", 0.0))])
	_check(_overlaps(nodes).is_empty(), "no node cards overlap after layout (got %s)" % JSON.stringify(_overlaps(nodes)))

	var old_base := _old_layout(node_ids, base_edges, roots)
	var old_with_days := _old_layout(node_ids, edges, roots)
	var pre_components := _components(node_ids, base_edges)
	print("layout old (main, no day edges): %.0fx%.0f components=%d" % [old_base.width, old_base.height, pre_components.size()])
	print("layout old (day edges, old max-depth): %.0fx%.0f" % [old_with_days.width, old_with_days.height])
	print("layout post (day edges, BFS band snake): %.0fx%.0f" % [post_bounds.width, post_bounds.height])
	_check(pre_components.size() == 20, "pre-fix graph has 20 components (got %d)" % pre_components.size())
	print("bounds pre->post: %.0fx%.0f -> %.0fx%.0f (%.0f%% shorter, %.0f%% wider)" % [
		old_base.width, old_base.height, post_bounds.width, post_bounds.height,
		(1.0 - post_bounds.height / old_base.height) * 100.0, (post_bounds.width / old_base.width - 1.0) * 100.0])
	_check(float(post_bounds.height) < float(old_base.height), "post layout is shorter than pre-fix layout (%.0f < %.0f)" % [post_bounds.height, old_base.height])

	for label in ["main_pre", "old_with_days", "post"]:
		var bounds: Dictionary = old_base if label == "main_pre" else (old_with_days if label == "old_with_days" else post_bounds)
		var fit_window := _fit_zoom(float(bounds.width), float(bounds.height), WINDOW_SIZE)
		var fit_canvas := _fit_zoom(float(bounds.width), float(bounds.height), CANVAS_SIZE)
		print("fit %s: @1120x900 raw=%.3f zoom=%.3f (clamped=%s) | @1120x606 raw=%.3f zoom=%.3f (clamped=%s)" % [
			label, fit_window.raw, fit_window.zoom, str(fit_window.clamped), fit_canvas.raw, fit_canvas.zoom, str(fit_canvas.clamped)])
	var post_fit_window := _fit_zoom(post_bounds.width, post_bounds.height, WINDOW_SIZE)
	var post_fit_canvas := _fit_zoom(post_bounds.width, post_bounds.height, CANVAS_SIZE)
	_check(not post_fit_window.clamped, "post fit @1120x900 is above MIN_ZOOM (raw %.3f)" % post_fit_window.raw)
	_check(not post_fit_canvas.clamped, "post fit @1120x606 is above MIN_ZOOM (raw %.3f)" % post_fit_canvas.raw)

	# ---- canvas: focus, fit, resize, input ---------------------------------
	var host := Control.new()
	host.name = "ProbeHost"
	root.add_child(host)
	host.size = WINDOW_SIZE
	var canvas = CanvasScript.new()
	host.add_child(canvas)
	canvas.size = WINDOW_SIZE
	await process_frame
	canvas.set_tree(tree)
	var start_node: Dictionary = nodes.get("P_LOBI", {})
	var start_center := Vector2(float(start_node.get("x", 0.0)), float(start_node.get("y", 0.0))) + Vector2(NODE_WIDTH, NODE_HEIGHT) * 0.5

	canvas.focus_on_start()
	var start_screen: Vector2 = canvas.offset + start_center * canvas.zoom
	print("focus_on_start @1120x900: zoom=%.3f (%.0f%%) start_screen=%s" % [canvas.zoom, canvas.zoom * 100.0, str(start_screen)])
	_check(is_equal_approx(canvas.zoom, CanvasScript.START_ZOOM), "focus_on_start keeps START_ZOOM %.2f (got %.3f)" % [CanvasScript.START_ZOOM, canvas.zoom])
	_check(start_node.get("kind", "") == "start", "start block P_LOBI keeps kind=start (%s)" % str(start_node.get("kind", "")))
	_check(Rect2(Vector2.ZERO, canvas.size).has_point(start_screen), "start node is visible after focus_on_start (%s)" % str(start_screen))
	_check(start_screen.x < canvas.size.x * 0.25, "start node sits on the left after focus_on_start (x=%.1f)" % start_screen.x)

	# click hit-testing on the focused start node
	canvas._select_at(start_screen)
	_check(canvas.selected_node_id == "P_LOBI", "click selects start node after focus_on_start (got '%s')" % canvas.selected_node_id)

	# fit to view (window size)
	canvas.fit_to_view()
	var fit_zoom_window: float = canvas.zoom
	var bounds_rect: Rect2 = canvas._tree_bounds()
	var expected_window := minf((WINDOW_SIZE.x - FIT_INSETS.x) / bounds_rect.size.x, (WINDOW_SIZE.y - FIT_INSETS.y) / bounds_rect.size.y)
	print("fit_to_view @1120x900: zoom=%.4f (%.1f%%) expected_raw=%.4f visible_rect=%s" % [fit_zoom_window, fit_zoom_window * 100.0, expected_window, str(bounds_rect)])
	_check(is_equal_approx(fit_zoom_window, clampf(expected_window, CanvasScript.MIN_ZOOM, CanvasScript.MAX_ZOOM)),
		"fit_to_view zoom matches bounds formula (%.4f vs %.4f)" % [fit_zoom_window, expected_window])
	_check(fit_zoom_window > CanvasScript.MIN_ZOOM, "fit_to_view at 1120x900 is not clamped (%.4f > %.2f)" % [fit_zoom_window, CanvasScript.MIN_ZOOM])
	_check(_all_nodes_on_screen(canvas, nodes), "fit_to_view @1120x900 places all 77 nodes inside the canvas")
	var usable := WINDOW_SIZE - FIT_INSETS
	var expected_screen := Rect2(Vector2(40.0, 120.0) + (usable - bounds_rect.size * fit_zoom_window) * 0.5, bounds_rect.size * fit_zoom_window)
	_check(_visible_tree(canvas, bounds_rect).is_equal_approx(expected_screen),
		"fit_to_view centers the full tree bounds inside the usable area at 1120x900 (%s vs %s)" % [str(_visible_tree(canvas, bounds_rect)), str(expected_screen)])

	# click a real ending node after fit
	var ending_node: Dictionary = nodes.get("D20_END", {})
	var ending_center := Vector2(float(ending_node.get("x", 0.0)), float(ending_node.get("y", 0.0))) + Vector2(NODE_WIDTH, NODE_HEIGHT) * 0.5
	canvas._select_at(canvas.offset + ending_center * canvas.zoom)
	_check(canvas.selected_node_id == "D20_END", "click selects D20_END after fit_to_view (got '%s')" % canvas.selected_node_id)

	# zoom in/out keeps working
	var zoom_before: float = canvas.zoom
	canvas.zoom_in()
	_check(canvas.zoom > zoom_before, "zoom_in increases zoom (%.4f -> %.4f)" % [zoom_before, canvas.zoom])
	canvas.zoom_out()
	canvas.zoom_out()
	_check(canvas.zoom < zoom_before, "zoom_out decreases zoom (%.4f -> %.4f)" % [zoom_before, canvas.zoom])
	canvas._select_relative(1)
	_check(canvas.selected_node_id != "", "keyboard select_relative picks a node (%s)" % canvas.selected_node_id)

	# resize to real canvas area (1120x606) then fit, refocus, resize back
	canvas.size = CANVAS_SIZE
	await process_frame
	canvas.fit_to_view()
	var fit_zoom_canvas: float = canvas.zoom
	var expected_canvas := minf((CANVAS_SIZE.x - FIT_INSETS.x) / bounds_rect.size.x, (CANVAS_SIZE.y - FIT_INSETS.y) / bounds_rect.size.y)
	print("fit_to_view @1120x606: zoom=%.4f (%.1f%%) expected_raw=%.4f" % [fit_zoom_canvas, fit_zoom_canvas * 100.0, expected_canvas])
	_check(is_equal_approx(fit_zoom_canvas, clampf(expected_canvas, CanvasScript.MIN_ZOOM, CanvasScript.MAX_ZOOM)),
		"fit after resize matches bounds formula (%.4f vs %.4f)" % [fit_zoom_canvas, expected_canvas])
	_check(fit_zoom_canvas > CanvasScript.MIN_ZOOM, "fit after resize is not clamped (%.4f > %.2f)" % [fit_zoom_canvas, CanvasScript.MIN_ZOOM])
	_check(_all_nodes_on_screen(canvas, nodes), "fit after resize @1120x606 places all 77 nodes inside the canvas")

	canvas.focus_on_start()
	var start_after_resize: Vector2 = canvas.offset + start_center * canvas.zoom
	_check(is_equal_approx(canvas.zoom, CanvasScript.START_ZOOM), "focus_on_start still 62%% after resize (got %.3f)" % canvas.zoom)
	_check(Rect2(Vector2.ZERO, canvas.size).has_point(start_after_resize), "start node visible after resize + refocus (%s)" % str(start_after_resize))

	canvas.size = WINDOW_SIZE
	await process_frame
	canvas.focus_on_start()
	_check(is_equal_approx(canvas.zoom, CanvasScript.START_ZOOM), "focus_on_start still 62%% after resizing back (got %.3f)" % canvas.zoom)
	# pending focus path: a canvas not visible yet stores the request and applies it on visibility/resize.
	var hidden_canvas = CanvasScript.new()
	hidden_canvas.size = WINDOW_SIZE
	hidden_canvas.set_tree(tree)
	host.add_child(hidden_canvas)
	hidden_canvas.visible = false
	hidden_canvas.focus_on_start()
	_check(hidden_canvas._pending_focus_start, "focus_on_start defers while canvas is hidden")
	hidden_canvas.visible = true
	hidden_canvas.focus_on_start()
	_check(not hidden_canvas._pending_focus_start and is_equal_approx(hidden_canvas.zoom, CanvasScript.START_ZOOM),
		"deferred focus_on_start applies once visible (zoom=%.3f)" % hidden_canvas.zoom)
	hidden_canvas.queue_free()
	canvas.queue_free()
	host.queue_free()
	await process_frame
	await process_frame
	if Engine.has_meta("ec_story_engine"):
		Engine.remove_meta("ec_story_engine")

	if not _shots_dir.is_empty():
		await _capture_screens(_shots_dir)

	# ---- summary -------------------------------------------------------------
	print("")
	if _failures.is_empty():
		print("PROBE RESULT: PASS (%d checks)" % _checks)
	else:
		print("PROBE RESULT: FAIL (%d checks, %d failures)" % [_checks, _failures.size()])
		for failure in _failures:
			print("  - %s" % failure)
	quit(1 if not _failures.is_empty() else 0)

# ---------------------------------------------------------------- graph helpers
func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)

func _adjacency(node_ids: Array, edges: Array) -> Dictionary:
	var adjacency := {}
	for id in node_ids:
		adjacency[id] = []
	for edge in edges:
		var from_id := str(edge.get("from", ""))
		var to_id := str(edge.get("to", ""))
		if not adjacency.has(from_id) or not adjacency.has(to_id):
			continue
		adjacency[from_id].append(to_id)
	return adjacency

func _reachable(roots: Array, edges: Array) -> Dictionary:
	var adjacency := {}
	for edge in edges:
		var from_id := str(edge.get("from", ""))
		var to_id := str(edge.get("to", ""))
		if not adjacency.has(from_id):
			adjacency[from_id] = []
		adjacency[from_id].append(to_id)
	var seen := {}
	var stack: Array = []
	for root in roots:
		if not seen.has(root):
			seen[root] = true
			stack.append(root)
	while not stack.is_empty():
		var current = stack.pop_back()
		for next_id in adjacency.get(str(current), []):
			if not seen.has(next_id):
				seen[next_id] = true
				stack.append(next_id)
	return seen

func _components(node_ids: Array, edges: Array) -> Array:
	var adjacency := {}
	for id in node_ids:
		adjacency[id] = []
	for edge in edges:
		var from_id := str(edge.get("from", ""))
		var to_id := str(edge.get("to", ""))
		if not adjacency.has(from_id) or not adjacency.has(to_id):
			continue
		adjacency[from_id].append(to_id)
		adjacency[to_id].append(from_id)
	var seen := {}
	var out: Array = []
	for id in node_ids:
		if seen.has(id):
			continue
		seen[id] = true
		var stack: Array = [id]
		var members: Array = []
		while not stack.is_empty():
			var current = stack.pop_back()
			members.append(current)
			for next_id in adjacency.get(current, []):
				if not seen.has(next_id):
					seen[next_id] = true
					stack.append(next_id)
		out.append(members)
	out.sort_custom(func(left: Array, right: Array) -> bool: return left.size() > right.size())
	return out

func _old_layout(node_ids: Array, edges: Array, roots: Array) -> Dictionary:
	var depth := {}
	for id in node_ids:
		depth[id] = 0
	for root in roots:
		if depth.has(root):
			depth[root] = 0
	for _pass in range(node_ids.size()):
		var changed := false
		for edge in edges:
			var from_id := str(edge.get("from", ""))
			var to_id := str(edge.get("to", ""))
			if not depth.has(from_id) or not depth.has(to_id):
				continue
			var candidate: int = mini(int(depth.get(from_id, 0)) + 1, 18)
			if candidate > int(depth.get(to_id, 0)):
				depth[to_id] = candidate
				changed = true
		if not changed:
			break
	var rows := {}
	var positions := {}
	for id in node_ids:
		var column := int(depth.get(id, 0))
		var row := int(rows.get(column, 0))
		rows[column] = row + 1
		positions[id] = {"x": 40.0 + column * (NODE_WIDTH + COLUMN_GAP), "y": 40.0 + row * (NODE_HEIGHT + ROW_GAP)}
	return _bounds(positions)

func _bounds(nodes: Dictionary) -> Dictionary:
	var max_x := 0.0
	var max_y := 0.0
	var columns := {}
	var rows := {}
	for node in nodes.values():
		if typeof(node) != TYPE_DICTIONARY:
			continue
		var x := float(node.get("x", 0.0))
		var y := float(node.get("y", 0.0))
		max_x = maxf(max_x, x + NODE_WIDTH + 40.0)
		max_y = maxf(max_y, y + NODE_HEIGHT + 40.0)
		columns[int(round(x))] = true
		rows[int(round(y))] = true
	return {"width": max_x, "height": max_y, "columns": columns.size(), "rows": rows.size()}

func _overlaps(nodes: Dictionary) -> Array[String]:
	var rects := {}
	for id in nodes.keys():
		var node: Dictionary = nodes[id]
		rects[str(id)] = Rect2(Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0))), Vector2(NODE_WIDTH, NODE_HEIGHT))
	var ids: Array = rects.keys()
	var found: Array[String] = []
	for i in range(ids.size()):
		for j in range(i + 1, ids.size()):
			if rects[ids[i]].intersects(rects[ids[j]]):
				found.append("%s/%s" % [str(ids[i]), str(ids[j])])
	return found

func _fit_zoom(width: float, height: float, canvas_size: Vector2) -> Dictionary:
	var usable := Vector2(canvas_size.x - FIT_INSETS.x, canvas_size.y - FIT_INSETS.y)
	var raw := 0.0
	if width > 0.0 and height > 0.0 and usable.x > 0.0 and usable.y > 0.0:
		raw = minf(usable.x / width, usable.y / height)
	var clamped := clampf(raw, CanvasScript.MIN_ZOOM, CanvasScript.MAX_ZOOM)
	return {"raw": raw, "zoom": clamped, "clamped": raw <= CanvasScript.MIN_ZOOM}

func _all_nodes_on_screen(canvas, nodes: Dictionary) -> bool:
	var view := Rect2(Vector2.ZERO, canvas.size)
	for node in nodes.values():
		var rect := Rect2(
			canvas.offset + Vector2(float(node.get("x", 0.0)), float(node.get("y", 0.0))) * canvas.zoom,
			Vector2(NODE_WIDTH, NODE_HEIGHT) * canvas.zoom
		)
		if not view.grow(1.0).encloses(rect):
			return false
	return true

func _visible_tree(canvas, bounds_rect: Rect2) -> Rect2:
	return Rect2(canvas.offset + bounds_rect.position * canvas.zoom, bounds_rect.size * canvas.zoom)

# ---------------------------------------------------------------- screenshots
func _capture_screens(shots_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(shots_dir)
	# The structure section tore the engine down; the screen needs it again.
	var shots_repository = StoryRepositoryScript.new()
	shots_repository.load_story(STORY_ID)
	Engine.set_meta("ec_story_engine", load("res://src/domain/story_engine.gd").new(shots_repository))
	var viewport := SubViewport.new()
	viewport.size = Vector2i(int(WINDOW_SIZE.x), int(WINDOW_SIZE.y))
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var scene = load("res://src/apps/story_tree_screen.tscn")
	var screen = scene.instantiate()
	viewport.add_child(screen)
	screen.position = Vector2.ZERO
	screen.size = WINDOW_SIZE
	await process_frame
	await process_frame
	screen.size = WINDOW_SIZE
	screen.refresh()
	for _frame in range(8):
		await process_frame
	await RenderingServer.frame_post_draw
	var initial_zoom := 0.0
	var canvas = screen.get("_canvas")
	var tree_nodes: Dictionary = {}
	if canvas != null and typeof(canvas.tree) == TYPE_DICTIONARY:
		tree_nodes = canvas.tree.get("nodes", {})
	print("shot scene tree: nodes=%d edges=%d summary='%s'" % [tree_nodes.size(), (canvas.tree.get("edges", []) as Array).size() if canvas != null and typeof(canvas.tree) == TYPE_DICTIONARY else 0, _sheet_text(screen).replace("\n", " ")])
	_check(tree_nodes.size() == 77, "screen scene builds 77 nodes (got %d)" % tree_nodes.size())
	if canvas != null:
		initial_zoom = float(canvas.zoom)
	await _save_shot(viewport, shots_dir + "/f4_story_tree_initial_focus.png")
	print("shot initial: zoom=%.3f (%.0f%%)" % [initial_zoom, initial_zoom * 100.0])

	if canvas != null:
		canvas.fit_to_view()
	screen.call("_refresh_zoom_label")
	for _frame in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var fit_zoom := 0.0
	if canvas != null:
		fit_zoom = float(canvas.zoom)
	await _save_shot(viewport, shots_dir + "/f4_story_tree_fit_view.png")
	print("shot fit: zoom=%.3f (%.1f%%)" % [fit_zoom, fit_zoom * 100.0])

	# Day-boundary node sheet: should show the day bridge label, not "End of this branch".
	screen.call("_on_node_selected", "D12_END")
	for _frame in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var sheet_text := _sheet_text(screen)
	print("shot sheet D12_END: %s" % sheet_text.replace("\n", " | "))
	await _save_shot(viewport, shots_dir + "/f4_story_tree_day_sheet.png")

	# Real ending node sheet: still marked ending, keeps "End of this branch".
	screen.call("_on_node_selected", "D20_END")
	for _frame in range(3):
		await process_frame
	await RenderingServer.frame_post_draw
	var ending_text := _sheet_text(screen)
	print("shot sheet D20_END: %s" % ending_text.replace("\n", " | "))
	await _save_shot(viewport, shots_dir + "/f4_story_tree_ending_sheet.png")
	_check(sheet_text.contains("Hari 13"), "day-boundary sheet shows next day label (Hari 13) [%s]" % sheet_text.replace("\n", " | "))
	_check(sheet_text.contains("End of day"), "day-boundary sheet says End of day (got: %s)" % sheet_text.replace("\n", " | "))
	_check(not sheet_text.contains("End of this branch"), "day-boundary sheet no longer says End of this branch")
	_check(ending_text.contains("End of this branch"), "real ending sheet keeps End of this branch")
	_check(ending_text.contains("ending"), "real ending sheet labels the node as ending")
	viewport.queue_free()
	if Engine.has_meta("ec_story_engine"):
		Engine.remove_meta("ec_story_engine")

func _save_shot(viewport: SubViewport, path: String) -> void:
	var image: Image = viewport.get_texture().get_image()
	if image == null or image.is_empty():
		print("shot failed (empty image): %s" % path)
		return
	var err := image.save_png(path)
	print("shot saved: %s (err=%d size=%dx%d)" % [path, err, image.get_width(), image.get_height()])

func _sheet_text(screen) -> String:
	var list = screen.get("_sheet_list")
	var title = screen.get("_sheet_title")
	var subtitle = screen.get("_sheet_subtitle")
	var parts: Array[String] = []
	if title != null:
		parts.append(str(title.text))
	if subtitle != null:
		parts.append(str(subtitle.text))
	if list != null and is_instance_valid(list):
		for child in list.get_children():
			var texts: Array[String] = []
			_collect_labels(child, texts)
			parts.append(" ".join(texts))
	return "\n".join(parts)

func _collect_labels(node: Node, out: Array[String]) -> void:
	if node is Label:
		var label := node as Label
		if not label.text.strip_edges().is_empty():
			out.append(label.text.strip_edges())
	for child in node.get_children():
		_collect_labels(child, out)
