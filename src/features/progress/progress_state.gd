class_name ProgressState
extends RefCounted
## Plain learning progress (story 006): which techniques have a finished lesson and
## a finished practice. Holds no nodes and no engine state, so story 007 can save
## it by writing [member lessons_completed] and [member practices_completed].
##
## Unlock rule: technique i is available when i is 0 or technique i-1 is completed
## (lesson AND practice done). The ordered ids are injected, normally read from
## the technique data file by the caller.
##
## Example:
## [codeblock]
## var progress := ProgressState.new(["naked_single", "hidden_single"])
## progress.mark_lesson_completed("naked_single")
## progress.mark_practice_completed("naked_single")
## print(progress.status("hidden_single") == ProgressState.Status.AVAILABLE)
## [/codeblock]

## Emitted after a mark changed the stored progress.
signal progress_changed

## What the path shows for one technique.
enum Status {
	## Cannot be opened yet.
	LOCKED,
	## Can be opened; the lesson and/or practice are not both done.
	AVAILABLE,
	## Lesson and practice are both done.
	COMPLETED,
}

## Ids of techniques whose lesson was completed (serializable).
var lessons_completed: Array[String] = []
## Ids of techniques whose practice was completed (serializable).
var practices_completed: Array[String] = []

var _order: Array[String] = []


## Creates a state for the ordered ladder [param order] (basic to advanced).
func _init(order: Array[String] = []) -> void:
	_order = order.duplicate()


## The ordered technique ids this state was built for.
func order() -> Array[String]:
	return _order.duplicate()


## True when both the lesson and the practice of [param id] are done.
func is_completed(id: String) -> bool:
	return lessons_completed.has(id) and practices_completed.has(id)


## Locked / available / completed for [param id]. Unknown ids are locked.
func status(id: String) -> Status:
	var index: int = _order.find(id)
	if index < 0:
		return Status.LOCKED
	if index > 0 and not is_completed(_order[index - 1]):
		return Status.LOCKED
	return Status.COMPLETED if is_completed(id) else Status.AVAILABLE


## Records a finished lesson. Returns false (nothing changes) for an unknown or
## locked technique.
func mark_lesson_completed(id: String) -> bool:
	return _mark(lessons_completed, id)


## Records a finished practice. Returns false (nothing changes) for an unknown or
## locked technique.
func mark_practice_completed(id: String) -> bool:
	return _mark(practices_completed, id)


func _mark(list: Array[String], id: String) -> bool:
	if status(id) == Status.LOCKED:
		return false
	if not list.has(id):
		list.append(id)
		progress_changed.emit()
	return true
