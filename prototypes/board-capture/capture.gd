extends Control
## Throwaway screenshot harness for story 003. Args after "--":
## --state=board|selected|notes|highlight --out=/abs/path.png

const PUZZLE: String = "53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79"

var _view: BoardView


func _ready() -> void:
	var state: String = "board"
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--state="):
			state = arg.trim_prefix("--state=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	# The compositor here forces a wide window; --keep emulates the 540x960 portrait viewport.
	if OS.get_cmdline_user_args().has("--keep"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		await get_tree().process_frame
	_view = (load("res://src/ui/board/board_view.tscn") as PackedScene).instantiate()
	add_child(_view)
	var board: BoardState = BoardState.from_string(PUZZLE)
	_view.set_board(board)
	_view.digit_placed.connect(func(c: int, d: int) -> void: print("signal digit_placed ", c, " ", d))
	_view.digit_cleared.connect(func(c: int) -> void: print("signal digit_cleared ", c))
	_view.note_toggled.connect(func(c: int, d: int) -> void: print("signal note_toggled ", c, " ", d))
	_view.pencil_mode_changed.connect(func(e: bool) -> void: print("signal pencil_mode_changed ", e))
	_view.cell_selected.connect(func(c: int) -> void: print("signal cell_selected ", c))
	await get_tree().process_frame
	await get_tree().process_frame
	_print_sizes()
	match state:
		"selected":
			await _setup_selected()
		"notes":
			_setup_notes(board)
		"highlight":
			_setup_highlight()
	for i: int in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	get_tree().quit()


func _print_sizes() -> void:
	var min_cell: float = INF
	for cell: CellView in _view.find_children("*", "CellView", true, false):
		min_cell = minf(min_cell, minf(cell.size.x, cell.size.y))
	var min_pad: Vector2 = Vector2(INF, INF)
	for b: Node in (_view.get_node("%DigitPad") as Control).get_children():
		var c: Control = b
		min_pad = Vector2(minf(min_pad.x, c.size.x), minf(min_pad.y, c.size.y))
	print("viewport ", get_viewport().get_visible_rect().size)
	print("min cell edge ", min_cell, " (required ", BoardView.MIN_TAP_SIZE, ")")
	print("min pad button size ", min_pad)
	print("pencil toggle size ", (_view.get_node("%PencilToggle") as Control).size)


func _click(cell: int) -> void:
	var node: Control = _view.find_children("*", "CellView", true, false)[0]
	var cells: Array[Node] = _view.find_children("*", "CellView", true, false)
	# find the CellView for this index by matching its box order
	var target: Control = null
	for c: Node in cells:
		var v: Control = c
		var idx: int = _index_of(v)
		if idx == cell:
			target = v
	var pos: Vector2 = target.get_global_rect().get_center()
	await _mouse(pos, true)
	await _mouse(pos, false)
	node = null


func _index_of(v: Control) -> int:
	var box_node: Node = v.get_parent()
	var box: int = box_node.get_index()
	var i: int = v.get_index()
	return ((box / 3) * 3 + i / 3) * 9 + (box % 3) * 3 + i % 3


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


func _press_digit(d: int) -> void:
	var b: Control = (_view.get_node("%DigitPad") as Control).get_child(d - 1)
	var pos: Vector2 = b.get_global_rect().get_center()
	await _mouse(pos, true)
	await _mouse(pos, false)


func _setup_selected() -> void:
	await _click(2)   # empty cell (row 0, col 2)
	await _press_digit(4)
	await _click(3)   # empty
	await _press_digit(6)
	await _press_digit(6)  # clears again
	await _click(0)   # a given
	await _press_digit(9)  # must be ignored
	await _click(11)  # empty, row 1 col 2: leave selected
	await _press_digit(8)
	await _click(20)  # leave selection here (row 2 col 2)
	await _press_digit(7)
	await _click(4 + 9 * 4)  # selection ends on center-ish empty cell
	print("entries[2]=", _view.entries[2], " entries[3]=", _view.entries[3], " entries[0]=", _view.entries[0])


func _setup_notes(board: BoardState) -> void:
	_view.set_pencil_mode(true)
	_view.select_cell(2)
	for d: int in [1, 2, 4]:
		_view.enter_digit(d)
	_view.select_cell(3)
	for d: int in [2, 6, 8, 9]:
		_view.enter_digit(d)
	_view.select_cell(11)
	for d: int in [1, 3, 5, 7, 9]:
		_view.enter_digit(d)
	_view.enter_digit(5)  # toggles 5 off again
	# candidates from the board in rows 3-5 (cells 27..53)
	var sub: BoardState = board.copy()
	for cell: int in range(27, 54):
		_view.set_notes(cell, sub.candidates[cell])
	_view.select_cell(30)


func _setup_highlight() -> void:
	_view.select_cell(40)
	_view.show_candidates_from(BoardState.from_string(PUZZLE))
	_view.highlight_cells([27, 28, 29, 36, 37, 38, 45, 46, 47] as Array[int])
	_view.highlight_candidates([{"cell": 2, "digit": 4}, {"cell": 3, "digit": 1}, {"cell": 11, "digit": 4}, {"cell": 11, "digit": 7}] as Array[Dictionary])
