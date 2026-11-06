class_name SolverSession
extends RefCounted
## Forward/back navigation through one [Solver] result (story 026, Brief MVP
## feature 11). The steps are computed once by [method Solver.solve]; the session
## only replays them, keeping a board snapshot per position. Pure logic: no Node.
##
## Position [code]i[/code] means "the first i steps applied": 0 is the givens,
## [method step_count] is the last step's board.
##
## Example:
## [codeblock]
## var solver := Solver.new(TechniqueDetector.from_file())
## var session := SolverSession.new(solver, solver.solve(text))
## session.forward()
## var step: Dictionary = session.current_step()   # the step just applied
## if session.is_stuck():
##     session.show_rest()                          # the "Show the rest" button
## [/codeblock]

## A copy of the session's own [method Solver.solve] result; its [code]"steps"[/code]
## include the trial steps once [method show_rest] has added them. Read-only: changes
## to the copy do not reach the session.
var result: Dictionary:
	get:
		return _result.duplicate(true)
## Number of steps applied to the board being shown (0..[method step_count]).
## Assigning goes through [method go_to], so an out-of-range value is ignored.
var position: int:
	get:
		return _position
	set(value):
		go_to(value)

var _solver: Solver
var _result: Dictionary
var _position: int = 0
var _boards: Array[BoardState] = []


## Wraps a copy of [param solve_result] from [param solver] (kept to fill the rest
## on request); [param solve_result] itself is never changed.
func _init(solver: Solver, solve_result: Dictionary) -> void:
	_solver = solver
	_result = solve_result.duplicate(true)
	var work: BoardState = BoardState.from_string(_result["givens"])
	if work == null:
		return
	_boards.append(work.copy())
	for s: Dictionary in _result["steps"]:
		_apply(work, s)


## Number of steps (trial steps included once shown).
func step_count() -> int:
	return (_result["steps"] as Array).size()


## A copy of the step at [param index] (0-based), or {} when out of range.
func step(index: int) -> Dictionary:
	if index < 0 or index >= step_count():
		return {}
	return (_result["steps"][index] as Dictionary).duplicate(true)


## A copy of the step that produced the board being shown, or {} at position 0.
func current_step() -> Dictionary:
	return step(_position - 1)


## True when the puzzle is valid and the techniques ran out before the end.
func is_stuck() -> bool:
	return _result["status"] == Solver.Status.STUCK


## True once [method show_rest] has added the trial steps.
func has_trial_steps() -> bool:
	return step_count() > 0 and bool(step(step_count() - 1).get("trial", false))


## Moves one step forward. Returns false at the end.
func forward() -> bool:
	return go_to(_position + 1)


## Moves one step back. Returns false at the start.
func back() -> bool:
	return go_to(_position - 1)


## Jumps to [param target] (0..[method step_count]). Returns false if out of range.
func go_to(target: int) -> bool:
	if target < 0 or target > step_count() or _boards.is_empty():
		return false
	_position = target
	return true


## A copy of the board after the first [param index] steps; null if out of range
## or the puzzle was malformed.
func board_at(index: int) -> BoardState:
	if index < 0 or index >= _boards.size():
		return null
	return _boards[index].copy()


## A copy of the board at the current [member position].
func board() -> BoardState:
	return board_at(_position)


## For a stuck puzzle, appends the search-filled steps ("found by trial, no
## explanation") once, without moving [member position]. Returns the number of
## steps added (0 when not stuck or already shown).
func show_rest() -> int:
	if not is_stuck() or has_trial_steps():
		return 0
	var rest: Array[Dictionary] = _solver.fill_rest(_result)
	var work: BoardState = _boards[_boards.size() - 1].copy()
	for s: Dictionary in rest:
		(_result["steps"] as Array).append(s)
		_apply(work, s)
	return rest.size()


func _apply(work: BoardState, s: Dictionary) -> void:
	for p: Dictionary in s["placements"]:
		work.place(p["cell"], p["digit"])
	for e: Dictionary in s["eliminations"]:
		work.eliminate(e["cell"], e["digit"])
	_boards.append(work.copy())
