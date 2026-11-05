extends Control
## PROTOTYPE - NOT FOR PRODUCTION
## Story 015: drives path -> lesson -> practice with simulated joypad events only.
## Args after "--": --out=<abs dir for PNGs>

var _out: String = ""
var _path: SkillPathScreen


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
	var ids: Array[String] = []
	for entry: Dictionary in TechniqueDetector.from_file().techniques:
		ids.append(entry["id"])
	var progress := ProgressState.new(ids, {"xp_per_lesson": 10, "xp_per_practice": 20})
	_path = (load("res://src/ui/path/skill_path_screen.tscn") as PackedScene).instantiate()
	_path.setup(progress)
	add_child(_path)
	_path.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await _settle()
	await _shot("01-path-gamepad-focus")
	print("window focused: ", get_window().has_focus(), " focus owner: ", get_viewport().gui_get_focus_owner())
	await _press(JOY_BUTTON_A)  # open the focused technique (naked_single lesson)
	await _settle()
	print("A pressed; page visible: ", _path.get_node("%Page").visible)
	for pressed: bool in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_ENTER
		k.physical_keycode = KEY_ENTER
		k.pressed = pressed
		Input.parse_input_event(k)
		await _settle()
	print("Enter pressed; page visible: ", _path.get_node("%Page").visible)
	print("after A, focus owner: ", get_viewport().gui_get_focus_owner(), " page visible: ", _path.get_node("%Page").visible if _path.has_node("%Page") else "n/a")
	var lesson: LessonScreen = _find(self, "LessonScreen") as LessonScreen
	print("lesson open: ", lesson != null)
	if lesson == null:
		get_tree().quit()
		return
	var view: BoardView = lesson.get_node("%BoardView")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/lessons/naked_single.json"))
	for i: int in (data["explain"] as Array).size() + 1:
		await _press(JOY_BUTTON_A)  # Next ... until the prompt
	await _shot("02-lesson-gamepad-prompt")
	var cell: int = int(data["answer"]["cell"])
	var digit: int = int(data["answer"]["digit"])
	await _goto(view, cell)
	await _choose(view, digit)
	await _shot("03-lesson-gamepad-ready-to-place")
	await _press(JOY_BUTTON_X)
	await _settle()
	print("lesson placed: ", view.entries[cell] == digit, " finish enabled: ", not (lesson.get_node("%PrimaryButton") as Button).disabled)
	await _press(JOY_BUTTON_A)  # Finish -> practice starts
	var practice: PracticeScreen = _find(self, "PracticeScreen") as PracticeScreen
	print("practice open: ", practice != null)
	if practice == null:
		get_tree().quit()
		return
	var pview: BoardView = practice.get_node("%BoardView")
	var session: PracticeSession = practice.session
	var puzzle: Dictionary = session.current_puzzle()
	var givens: String = puzzle["givens"]
	for c: int in BoardState.CELLS:
		if givens[c] == ".":
			await _goto(pview, c)
			await _choose(pview, str(puzzle["solution"])[c].to_int())
			await _press(JOY_BUTTON_X)
		if c == 40:
			await _shot("04-practice-gamepad-midway")
	await _settle()
	print("practice puzzle 1 solved: ", session.puzzle_index == 1, " hearts: ", session.hearts)
	await _shot("05-practice-gamepad-solved")
	await _press(JOY_BUTTON_B)  # back to the path
	await _settle()
	print("back to path: ", _find(self, "PracticeScreen") == null or not (_find(self, "PracticeScreen") as Control).is_visible_in_tree())
	await _shot("06-path-after-back")
	get_tree().quit()


func _find(node: Node, class_name_: String) -> Node:
	if node.get_script() != null and (node.get_script() as Script).get_global_name() == class_name_ and (node as CanvasItem).is_visible_in_tree():
		return node
	for child: Node in node.get_children():
		var found: Node = _find(child, class_name_)
		if found != null:
			return found
	return null


func _goto(view: BoardView, target: int) -> void:
	if view.selected_cell < 0:
		await _press(JOY_BUTTON_DPAD_RIGHT)  # the first move selects cell 0
		if view.selected_cell < 0:
			view.select_cell(0)
	while view.selected_cell != target:
		var row: int = view.selected_cell / 9
		var col: int = view.selected_cell % 9
		var trow: int = target / 9
		var tcol: int = target % 9
		if col < tcol:
			await _press(JOY_BUTTON_DPAD_RIGHT)
		elif col > tcol:
			await _press(JOY_BUTTON_DPAD_LEFT)
		elif row < trow:
			await _press(JOY_BUTTON_DPAD_DOWN)
		else:
			await _press(JOY_BUTTON_DPAD_UP)


func _choose(view: BoardView, digit: int) -> void:
	while view.pad_digit != digit:
		var forward: int = (digit - view.pad_digit + 9) % 9
		await _press(JOY_BUTTON_RIGHT_SHOULDER if forward <= 4 else JOY_BUTTON_LEFT_SHOULDER)


func _press(button: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = button
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _settle() -> void:
	for i: int in 4:
		await get_tree().process_frame


func _shot(name_: String) -> void:
	await _settle()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name_])
	print("saved ", name_)
