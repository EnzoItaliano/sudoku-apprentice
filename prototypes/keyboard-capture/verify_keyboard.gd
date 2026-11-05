extends SceneTree
## PROTOTYPE - NOT FOR PRODUCTION
## Story 011: keyboard-only play through synthetic InputEventKey (needs a window for GUI input).
## godot --path . -s res://prototypes/keyboard-capture/verify_keyboard.gd [-- --shots]

var _fails: int = 0
var _app: AppRoot
var _shots: bool = false


func _check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		_fails += 1


func _f() -> void:
	await process_frame
	await process_frame


func _key(code: Key, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.shift_pressed = shift
		e.pressed = pressed
		Input.parse_input_event(e)
		await _f()


func _focus() -> Control:
	return root.gui_get_focus_owner()


func _shot(name: String) -> void:
	if _shots:
		await _f()
		root.get_texture().get_image().save_png("/tmp/claude-1000/-home-enzoitaliano-Documentos-github-sudoku-apprentice/8b93a3f4-861f-48ec-9b5a-581f862c75a9/scratchpad/%s.png" % name)


func _goto(view: BoardView, cell: int) -> void:
	if view.selected_cell < 0:
		await _key(KEY_LEFT)
	while view.selected_cell / 9 < cell / 9:
		await _key(KEY_DOWN)
	while view.selected_cell / 9 > cell / 9:
		await _key(KEY_UP)
	while view.selected_cell % 9 < cell % 9:
		await _key(KEY_RIGHT)
	while view.selected_cell % 9 > cell % 9:
		await _key(KEY_LEFT)


func _initialize() -> void:
	_shots = OS.get_cmdline_user_args().has("--shots")
	root.content_scale_size = Vector2i(540, 960)
	_app = (load("res://src/app/app_root.tscn") as PackedScene).instantiate()
	_app.save_path = "user://kb_test_save.json"
	DirAccess.remove_absolute("user://kb_test_save.json")
	root.add_child(_app)
	await _f()
	await _run()
	print("FAILS: ", _fails)
	quit(_fails)


func _run() -> void:
	var path: SkillPathScreen = _app.path_screen
	var ids: Array[String] = []
	for e: Dictionary in TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH).techniques:
		ids.append(e["id"])
	var flow: Control = path.get_node("%Flow")
	var msg: Label = path.get_node("%Message")
	_check("start focus on first node", _focus() == path.node_button(ids[0]))
	await _shot("kb_path_start")
	await _key(KEY_DOWN)
	_check("Down moves focus to node 2", _focus() == path.node_button(ids[1]))
	await _key(KEY_ENTER)
	_check("Enter on locked node shows message, no flow", msg.text != "" and not flow.visible)
	await _shot("kb_path_locked")
	await _key(KEY_TAB)
	_check("Tab moves focus to node 3", _focus() == path.node_button(ids[2]))
	await _key(KEY_TAB, true)
	await _key(KEY_UP)
	_check("Shift+Tab, Up return to node 1", _focus() == path.node_button(ids[0]))
	await _key(KEY_SPACE)
	_check("Space opens lesson", flow.visible)
	await _key(KEY_ESCAPE)
	_check("Esc goes back", not flow.visible and _focus() == path.node_button(ids[0]))
	await _key(KEY_ENTER)
	_check("Enter opens lesson again", flow.visible)

	# Naked single placement lesson
	var lesson: LessonScreen = path.get("_child")
	var view: BoardView = lesson.get_node("%BoardView")
	var btn: Button = lesson.get_node("%PrimaryButton")
	_check("lesson primary button focused", _focus() == btn)
	await _shot("kb_lesson_explain")
	var guard: int = 0
	while btn.text == tr("Next") and guard < 6:
		await _key(KEY_ENTER)
		guard += 1
	_check("reached prompt (Finish disabled)", btn.disabled)
	await _key(KEY_ENTER)
	_check("disabled Finish does nothing", is_instance_valid(lesson) and path.get("_stage") == 1)
	await _goto(view, 73)
	_check("arrows select cell 73", view.selected_cell == 73)
	await _shot("kb_board_selected_highlight")
	await _key(KEY_4)
	_check("wrong digit rejected", not btn.text.is_empty() and btn.disabled and view.entries[73] == 0)
	await _key(KEY_5)
	_check("digit 5 completes the move", not btn.disabled and _focus() == btn)
	await _key(KEY_ENTER)
	var practice: PracticeScreen = path.get("_child")
	_check("Finish opens practice", practice != null and practice.session != null)

	# Practice by keyboard
	var pview: BoardView = practice.get_node("%BoardView")
	var action: Button = practice.get_node("%ActionButton")
	_check("hint button focused", _focus() == practice.get_node("%HintButton"))
	await _key(KEY_ENTER)
	_check("Enter on Hint shows hint", practice.get_node("%Message").text.begins_with("Hint"))
	await _shot("kb_practice_hint")
	for n: int in practice.session.puzzle_count():
		var puzzle: Dictionary = practice.session.current_puzzle()
		var given: String = puzzle["givens"]
		var sol: String = puzzle["solution"]
		for cell: int in 81:
			if given[cell] == "." or given[cell] == "0":
				await _goto(pview, cell)
				await _key(KEY_1 + sol[cell].to_int() - 1)
		_check("puzzle %d solved by keys" % n, action.visible and _focus() == action)
		if n == 0:
			await _shot("kb_practice_solved")
		await _key(KEY_ENTER)
	_check("practice finished back on path", not flow.visible and path.progress.status(ids[0]) == ProgressState.Status.COMPLETED)

	# Backspace / P / notes
	var s2: Button = path.node_button("naked_pair")
	if path.progress.status("naked_pair") == ProgressState.Status.LOCKED:
		path.progress.unlock_all = true
		path.progress.progress_changed.emit()
	s2.grab_focus()
	await _key(KEY_ENTER)
	lesson = path.get("_child")
	view = lesson.get_node("%BoardView")
	btn = lesson.get_node("%PrimaryButton")
	guard = 0
	while btn.text == tr("Next") and guard < 6:
		await _key(KEY_ENTER)
		guard += 1
	_check("pair prompt reached, pencil on", btn.disabled and view.pencil_mode)
	await _shot("kb_pair_prompt")
	var answer: Dictionary = lesson.get("_lesson")["answer"]
	await _goto(view, int(answer["cell"]))
	await _key(KEY_P)
	_check("P toggles pencil off", not view.pencil_mode)
	await _key(KEY_P)
	_check("P toggles pencil on", view.pencil_mode)
	await _key(KEY_1 + int(answer["digit"]) - 1)
	_check("elimination by key completes", not btn.disabled)
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	_check("Esc leaves practice", not flow.visible)
