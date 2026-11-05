extends Control
## PROTOTYPE - NOT FOR PRODUCTION
## Screenshot harness for story 005. Args after "--":
## --technique=<id> --state=start|wrong|hint|solved|complete --out=<abs .png> [--keep]

var _screen: PracticeScreen
var _view: BoardView


func _ready() -> void:
	var tech: String = "naked_pair"
	var state: String = "start"
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--technique="):
			tech = arg.trim_prefix("--technique=")
		elif arg.begins_with("--state="):
			state = arg.trim_prefix("--state=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if OS.get_cmdline_user_args().has("--keep"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		await get_tree().process_frame
	_screen = (load("res://src/ui/practice/practice_screen.tscn") as PackedScene).instantiate()
	add_child(_screen)
	_view = _screen.get_node("%BoardView")
	_screen.practice_completed.connect(func(id: String) -> void: print("signal practice_completed ", id))
	_screen.start_practice(tech)
	for i: int in 20:
		await get_tree().process_frame
	_print_sizes()
	var s: PracticeSession = _screen.session
	match state:
		"wrong":
			var p: Dictionary = s.current_puzzle()
			var cell: int = (p["givens"] as String).find(".")
			var wrong: int = (str(p["solution"])[cell].to_int() % 9) + 1
			for attempt: int in 6:
				if s.hearts < s.max_hearts:
					break
				await _click_until(_cell_view(cell), func() -> bool: return _view.selected_cell == cell)
				await _click_control(_pad(wrong))
		"hint":
			# Play the easier single placements first so the hint names the practised technique.
			for i: int in 70:
				var step: Dictionary = s.hint()
				if step["stuck"] or step["technique"] == tech or (step["placements"] as Array).is_empty():
					break
				var pl: Dictionary = (step["placements"] as Array)[0]
				_view.select_cell(int(pl["cell"]))
				_view.enter_digit(int(pl["digit"]))
			for attempt: int in 6:
				if _msg().begins_with("Hint") or _msg().begins_with("No hint"):
					break
				await _click_control(_screen.get_node("%HintButton"))
		"solved_tap":
			_fill()
			await _settle()
			await _click_until(_cell_view(0), func() -> bool: return _view.selected_cell == 0)
			await _click_control(_pad(5))
			await _click_control(_pad(5))
		"restored":
			var p2: Dictionary = s.current_puzzle()
			var c2: int = (p2["givens"] as String).find(".")
			var right: int = str(p2["solution"])[c2].to_int()
			_view.select_cell(c2)
			_view.enter_digit(right)
			await _settle()
			await _click_until(_cell_view(c2), func() -> bool: return _view.selected_cell == c2)
			await _click_control(_pad((right % 9) + 1))
		"solved", "complete":
			_fill()
			await _settle()
			if state == "complete":
				for attempt: int in 6:
					if (_screen.get_node("%Progress") as Label).text.begins_with("Puzzle 2"):
						break
					await _click_control(_screen.get_node("%ActionButton"))
				_fill()
				await _settle()
	await _settle()
	print("state ", state, " technique ", tech, " hearts ", s.hearts, "/", s.max_hearts, " message: ", _msg())
	print("progress: ", (_screen.get_node("%Progress") as Label).text, " action visible ", (_screen.get_node("%ActionButton") as Control).visible)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	if state == "complete":
		await _click_control(_screen.get_node("%ActionButton"))
	get_tree().quit()


func _msg() -> String:
	return (_screen.get_node("%Message") as Label).text


func _settle() -> void:
	for i: int in 5:
		await get_tree().process_frame


func _fill() -> void:
	var p: Dictionary = _screen.session.current_puzzle()
	for c: int in BoardState.CELLS:
		if (p["givens"] as String)[c] == ".":
			_view.select_cell(c)
			_view.enter_digit(str(p["solution"])[c].to_int())


func _pad(digit: int) -> Control:
	return (_view.get_node("%DigitPad") as Control).get_child(digit - 1)


func _print_sizes() -> void:
	var min_cell: float = INF
	for c: CellView in _view.find_children("*", "CellView", true, false):
		min_cell = minf(min_cell, minf(c.size.x, c.size.y))
	var min_pad: Vector2 = Vector2(INF, INF)
	for b: Node in (_view.get_node("%DigitPad") as Control).get_children():
		var c: Control = b
		min_pad = Vector2(minf(min_pad.x, c.size.x), minf(min_pad.y, c.size.y))
	print("viewport ", get_viewport().get_visible_rect().size)
	print("min cell edge ", min_cell, " (required ", BoardView.MIN_TAP_SIZE, ")")
	print("min pad button size ", min_pad)
	print("hint button size ", (_screen.get_node("%HintButton") as Control).size)
	print("pencil toggle size ", (_view.get_node("%PencilToggle") as Control).size)


func _cell_view(cell: int) -> Control:
	for v: Node in _view.find_children("*", "CellView", true, false):
		var box: int = v.get_parent().get_index()
		var i: int = v.get_index()
		if ((box / 3) * 3 + i / 3) * 9 + (box % 3) * 3 + i % 3 == cell:
			return v
	return null


func _click_until(target: Control, done: Callable) -> void:
	for attempt: int in 6:
		if done.call():
			return
		await _click_control(target)


func _click_control(target: Control) -> void:
	var pos: Vector2 = target.get_global_rect().get_center()
	await _mouse(pos, true)
	await _mouse(pos, false)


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
