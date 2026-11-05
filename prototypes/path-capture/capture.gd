extends Control
## PROTOTYPE - NOT FOR PRODUCTION
## Screenshot harness for story 006. Args after "--":
## --state=fresh|progress|locked|lesson|unlocked --out=<abs .png> [--keep]

var _screen: SkillPathScreen
var _ids: Array[String] = []


func _ready() -> void:
	var state: String = "fresh"
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--state="):
			state = arg.trim_prefix("--state=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if OS.get_cmdline_user_args().has("--keep"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		await get_tree().process_frame
	var det: TechniqueDetector = TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH)
	for e: Dictionary in det.techniques:
		_ids.append(e["id"])
	_screen = (load("res://src/ui/path/skill_path_screen.tscn") as PackedScene).instantiate()
	if state == "progress":
		var p := ProgressState.new(_ids)
		for i: int in 3:
			p.mark_lesson_completed(_ids[i])
			p.mark_practice_completed(_ids[i])
		_screen.setup(p)
	if state == "unlocked":
		_screen.setup(ProgressState.new(_ids, {"xp_per_lesson": 10, "xp_per_practice": 20}))
	add_child(_screen)
	await _settle()
	print("viewport ", get_viewport().get_visible_rect().size)
	_print_sizes()
	match state:
		"locked":
			await _click_until(_screen.node_button(_ids[1]), func() -> bool: return _msg() != "")
		"failed":
			_screen._names["bogus"] = "Bogus"
			_screen._open_flow("bogus")
		"lesson":
			await _open_first()
		"unlocked":
			await _open_first()
			var lesson: Node = _content().get_child(0)
			lesson.lesson_completed.emit(_ids[0])
			await _wait(func() -> bool: return _content().get_child_count() > 0 and _content().get_child(_content().get_child_count() - 1) is PracticeScreen)
			print("after lesson signal: child is ", _content().get_child(_content().get_child_count() - 1).get_class(), " progress lessons ", _screen.progress.lessons_completed)
			var practice: Node = _content().get_child(_content().get_child_count() - 1)
			practice.practice_completed.emit(_ids[0])
			await _wait(func() -> bool: return _page().visible)
	await _settle()
	print("state ", state, " message: '", _msg(), "'")
	for id: String in _ids:
		print("  ", (_screen.node_button(id).text as String).replace("\n", " | "))
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	if state == "lesson":
		_print_lesson_fit()
		var before: Array[String] = _screen.progress.lessons_completed.duplicate()
		await _click_until(_screen.get_node("%BackButton"), func() -> bool: return _page().visible)
		print("E2E back: page visible ", _page().visible, " flow visible ", _screen.get_node("%Flow").visible,
			" progress unchanged ", before == _screen.progress.lessons_completed and _screen.progress.practices_completed.is_empty(),
			" statuses ", _statuses())
	get_tree().quit()


func _statuses() -> Array[int]:
	var s: Array[int] = []
	for id: String in _ids:
		s.append(_screen.progress.status(id))
	return s


func _page() -> Control:
	return _screen.get_node("%Page")


func _content() -> Control:
	return _screen.get_node("%Content")


func _msg() -> String:
	return (_screen.get_node("%Message") as Label).text


func _open_first() -> void:
	await _click_until(_screen.node_button(_ids[0]), func() -> bool: return _content().get_child_count() > 0)
	await _settle()
	print("flow open: child ", _content().get_child(0).get_class(), " header visible ", _screen.get_node("%Header").visible)


func _print_sizes() -> void:
	var min_node: Vector2 = Vector2(INF, INF)
	for id: String in _ids:
		var b: Button = _screen.node_button(id)
		min_node = Vector2(minf(min_node.x, b.size.x), minf(min_node.y, b.size.y))
	print("min path node size ", min_node, " (required >= ", BoardView.MIN_TAP_SIZE, ")")
	print("back button size ", (_screen.get_node("%BackButton") as Control).size, " header size ", (_screen.get_node("%Header") as Control).size)


func _print_lesson_fit() -> void:
	var lesson: Control = _content().get_child(0)
	print("content area ", _content().size, " lesson size ", lesson.size)
	var min_cell: float = INF
	for c: CellView in lesson.find_children("*", "CellView", true, false):
		min_cell = minf(min_cell, minf(c.size.x, c.size.y))
	print("lesson min cell edge ", min_cell, " (required ", BoardView.MIN_TAP_SIZE, ")")


func _settle() -> void:
	for i: int in 15:
		await get_tree().process_frame


func _wait(done: Callable) -> void:
	for i: int in 60:
		if done.call():
			return
		await get_tree().process_frame
	await _settle()


func _click_until(target: Control, done: Callable) -> void:
	for attempt: int in 6:
		if done.call():
			return
		var pos: Vector2 = target.get_global_rect().get_center()
		await _mouse(pos, true)
		await _mouse(pos, false)
	await _settle()


func _mouse(pos: Vector2, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = down
	var window_pos: Vector2 = get_viewport().get_final_transform() * pos
	ev.position = window_pos
	ev.global_position = window_pos
	ev.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
