class_name GuidedStep
extends RefCounted
## The correct answer of a lesson's guided move, and the judging of a player move.
##
## Pure data/logic: no Node, scene or autoload. A lesson file stores the answer as
## [code]{"type": "place"|"eliminate", "cell": int, "digit": int}[/code].
##
## Example:
## [codeblock]
## var step := GuidedStep.from_dict({"type": "place", "cell": 73, "digit": 5})
## var verdict: GuidedStep.Verdict = step.judge_placement(73, 4)  # WRONG_DIGIT
## [/codeblock]

## Outcome of judging a player move against the answer.
enum Verdict {
	## The move is the answer.
	CORRECT,
	## The digit matches the answer but the cell does not.
	WRONG_CELL,
	## The cell matches the answer but the digit does not.
	WRONG_DIGIT,
	## Neither matches, or the player made the other kind of move.
	WRONG,
}

## [member type] of a lesson that asks the player to put a digit in a cell.
const TYPE_PLACE: String = "place"
## [member type] of a lesson that asks the player to erase a pencil mark.
const TYPE_ELIMINATE: String = "eliminate"

## Either [constant TYPE_PLACE] or [constant TYPE_ELIMINATE].
var type: String = ""
## Target cell index (0..80).
var cell: int = -1
## Target digit (1..9).
var digit: int = 0


## Builds a step from a lesson file's answer dictionary (JSON numbers are floats).
static func from_dict(answer: Dictionary) -> GuidedStep:
	var step := GuidedStep.new()
	step.type = answer["type"]
	step.cell = int(answer["cell"])
	step.digit = int(answer["digit"])
	return step


## Judges the player putting [param move_digit] into [param move_cell].
func judge_placement(move_cell: int, move_digit: int) -> Verdict:
	return _judge(TYPE_PLACE, move_cell, move_digit)


## Judges the player erasing note [param move_digit] from [param move_cell].
func judge_elimination(move_cell: int, move_digit: int) -> Verdict:
	return _judge(TYPE_ELIMINATE, move_cell, move_digit)


func _judge(move_type: String, move_cell: int, move_digit: int) -> Verdict:
	if move_type != type:
		return Verdict.WRONG
	if move_cell == cell and move_digit == digit:
		return Verdict.CORRECT
	if move_digit == digit:
		return Verdict.WRONG_CELL
	if move_cell == cell:
		return Verdict.WRONG_DIGIT
	return Verdict.WRONG
