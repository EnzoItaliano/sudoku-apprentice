extends Control
## Throwaway screenshot harness for story 004. Args after "--":
## --lesson=<id> --state=explain|pattern|prompt|wrong|done --out=<abs .png> [--keep]

var _screen: LessonScreen
var _view: BoardView


func _ready() -> void:
	var lesson_id: String = "naked_single"
	var state: String = "explain"
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--lesson="):
			lesson_id = arg.trim_prefix("--lesson=")
		elif arg.begins_with("--state="):
			state = arg.trim_prefix("--state=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if OS.get_cmdline_user_args().has("--keep"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		await get_tree().process_frame
	_screen = (load("res://src/ui/lesson/lesson_screen.tscn") as PackedScene).instantiate()
	add_child(_screen)
	_view = _screen.get_node("%BoardView")
	_screen.lesson_completed.connect(func(id: String) -> void: print("signal lesson_completed ", id))
	_screen.start_lesson(lesson_id)
	for i: int in 20:
		await get_tree().process_frame
	_print_sizes()
	var lesson: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/lessons/%s.json" % lesson_id))
	var presses: int = {"explain": 0, "pattern": (lesson["explain"] as Array).size(), "prompt": (lesson["explain"] as Array).size() + 1,
			"wrong": (lesson["explain"] as Array).size() + 1, "done": (lesson["explain"] as Array).size() + 1}[state]
	for i: int in presses:
		await _click_control(_screen.get_node("%PrimaryButton"))
	var cell: int = int(lesson["answer"]["cell"])
	var digit: int = int(lesson["answer"]["digit"])
	if state == "wrong":
		await _click_control(_cell_view(cell))
		await _click_control((_view.get_node("%DigitPad") as Control).get_child(digit % 9))  # a different digit
	elif state == "done":
		await _click_control(_cell_view(cell))
		await _click_control((_view.get_node("%DigitPad") as Control).get_child(digit - 1))
	for i: int in 4:
		await get_tree().process_frame
	print("state ", state, " body: ", (_screen.get_node("%Body") as Label).text)
	print("body rect ", (_screen.get_node("%Body") as Control).get_global_rect(), " button disabled ", (_screen.get_node("%PrimaryButton") as Button).disabled)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	if state == "done":
		await _click_control(_screen.get_node("%PrimaryButton"))
	get_tree().quit()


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
	print("pencil toggle size ", (_view.get_node("%PencilToggle") as Control).size)
	print("primary button size ", (_screen.get_node("%PrimaryButton") as Control).size)
	print("text panel size ", (_screen.get_node("%TextPanel") as Control).size)


func _cell_view(cell: int) -> Control:
	for v: Node in _view.find_children("*", "CellView", true, false):
		var box: int = v.get_parent().get_index()
		var i: int = v.get_index()
		if ((box / 3) * 3 + i / 3) * 9 + (box % 3) * 3 + i % 3 == cell:
			return v
	return null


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
