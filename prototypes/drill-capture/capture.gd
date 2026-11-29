extends Control
## PROTOTYPE - NOT FOR PRODUCTION
## Screenshot harness for story 040. Args after "--":
## --technique=<id> --state=<state> --out=<abs .png> [--keep] [--locale=pt_BR]
## States: start, wrong_move, selecting, wrong_confirm, eliminate, eliminate_hint,
## drill_done, restart, complete, full_selection

var _screen: DrillScreen
var _view: BoardView
var _detector: TechniqueDetector = TechniqueDetector.from_file()


func _ready() -> void:
	var tech: String = "x_wing"
	var state: String = "start"
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--technique="):
			tech = arg.trim_prefix("--technique=")
		elif arg.begins_with("--state="):
			state = arg.trim_prefix("--state=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
		elif arg.begins_with("--locale="):
			TranslationServer.set_locale(arg.trim_prefix("--locale="))
	if OS.get_cmdline_user_args().has("--keep"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		await get_tree().process_frame
	_screen = (load("res://src/ui/practice/drill_screen.tscn") as PackedScene).instantiate()
	add_child(_screen)
	_view = _screen.get_node("%BoardView")
	_screen.practice_completed.connect(func(id: String) -> void: print("signal practice_completed ", id))
	var ok: bool = _screen.start_practice(tech)
	print("start_practice ", ok)
	await _settle(20)
	var s: DrillSession = _screen.session
	match state:
		"wrong_move":
			_wrong_move()
		"selecting":
			var cells: Array = _instance()["cells"]
			for i: int in mini(2, cells.size()):
				_screen._toggle(int(cells[i]))
		"wrong_confirm":
			_wrong_confirm()
		"full_selection":
			for c: Variant in _instance()["cells"]:
				_screen._toggle(int(c))
		"eliminate":
			_select_correct()
		"eliminate_hint":
			_select_correct()
			await _settle(3)
			var rem: Array[Dictionary] = s.remaining_eliminations()
			if rem.size() > 1:
				_eliminate(rem[0])
			await _settle(3)
			_screen._on_hint_pressed()
		"drill_done":
			_solve_current()
		"restart":
			for i: int in s.max_hearts:
				if s.is_move_only:
					_wrong_move()
				else:
					_wrong_confirm()
				await _settle(2)
		"complete":
			for i: int in s.drill_count():
				_solve_current()
				await _settle(3)
				if not s.is_complete:
					_screen._on_action_pressed()
					await _settle(3)
	await _settle(5)
	print("state ", state, " technique ", tech, " phase ", s.phase, " hearts ", s.hearts, "/", s.max_hearts,
			" drill ", s.drill_index + 1, "/", s.drill_count(), " complete ", s.is_complete)
	print("prompt: ", (_screen.get_node("%Prompt") as Label).text)
	print("message: ", (_screen.get_node("%Message") as Label).text)
	print("progress: ", (_screen.get_node("%Progress") as Label).text)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()


func _instance() -> Dictionary:
	return _detector.find_all(_screen.session.technique_id, _screen.session.board)[0]


func _wrong_move() -> void:
	var s: DrillSession = _screen.session
	var good: Dictionary = (_instance()["placements"] as Array)[0]
	var cell: int = int(good["cell"])
	var wrong: int = (int(good["digit"]) % 9) + 1
	_view.select_cell(cell)
	_view.enter_digit(wrong)


func _wrong_confirm() -> void:
	var cells: Array = _instance()["cells"]
	var other: int = -1
	for c: int in BoardState.CELLS:
		if _screen.session.board.values[c] == 0 and not cells.has(c):
			other = c
			break
	_screen._toggle(int(cells[0]))
	_screen._toggle(other)
	_screen._on_confirm_pressed()


func _select_correct() -> void:
	for c: Variant in _instance()["cells"]:
		_screen._toggle(int(c))
	_screen._on_confirm_pressed()


func _eliminate(e: Dictionary) -> void:
	_screen._on_note_toggled(int(e["cell"]), int(e["digit"]))


func _solve_current() -> void:
	var s: DrillSession = _screen.session
	if s.is_move_only:
		var p: Dictionary = (_instance()["placements"] as Array)[0]
		_view.select_cell(int(p["cell"]))
		_view.enter_digit(int(p["digit"]))
		return
	_select_correct()
	for e: Dictionary in s.remaining_eliminations():
		_eliminate(e)


func _settle(frames: int) -> void:
	for i: int in frames:
		await get_tree().process_frame
