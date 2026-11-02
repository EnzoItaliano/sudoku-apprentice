extends SceneTree
## PROTOTYPE - NOT FOR PRODUCTION
## Headless rules check for ProgressState (story 006). Exit 1 on failure.

var _fails: int = 0
var _changes: int = 0


func _check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL "), name)
	if not ok:
		_fails += 1


func _initialize() -> void:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/techniques.json"))
	var file_ids: Array[String] = []
	for e: Dictionary in file["techniques"]:
		file_ids.append(e["id"])
	var det: TechniqueDetector = TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH)
	var ids: Array[String] = []
	for e: Dictionary in det.techniques:
		ids.append(e["id"])
	_check("order and count come from techniques.json (%d entries)" % ids.size(), ids == file_ids and ids.size() == 10)

	var p := ProgressState.new(ids)
	p.progress_changed.connect(func() -> void: _changes += 1)
	var ok: bool = p.status(ids[0]) == ProgressState.Status.AVAILABLE
	for i: int in range(1, ids.size()):
		ok = ok and p.status(ids[i]) == ProgressState.Status.LOCKED
	_check("fresh: only first available, rest locked", ok)

	p.mark_lesson_completed(ids[0])
	_check("lesson only: not completed", not p.is_completed(ids[0]) and p.status(ids[0]) == ProgressState.Status.AVAILABLE)
	_check("lesson only: next stays locked", p.status(ids[1]) == ProgressState.Status.LOCKED)
	p.mark_practice_completed(ids[0])
	_check("lesson+practice: completed", p.status(ids[0]) == ProgressState.Status.COMPLETED)
	_check("lesson+practice: next available", p.status(ids[1]) == ProgressState.Status.AVAILABLE)
	_check("progress_changed fired (2 changes)", _changes == 2)

	var rejected: bool = not p.mark_lesson_completed(ids[3]) and not p.mark_practice_completed(ids[3])
	_check("out-of-order mark rejected", rejected and p.status(ids[3]) == ProgressState.Status.LOCKED)
	_check("i+2 stays locked until i+1 completed", p.status(ids[2]) == ProgressState.Status.LOCKED)
	_check("no signal for rejected marks", _changes == 2)
	_check("unknown id rejected", not p.mark_lesson_completed("nope") and p.status("nope") == ProgressState.Status.LOCKED)
	p.mark_lesson_completed(ids[0])
	_check("repeat mark is no-op", _changes == 2)

	for id: String in ids:
		p.mark_lesson_completed(id)
		p.mark_practice_completed(id)
	_check("all, including the last, can complete", p.is_completed(ids[ids.size() - 1]) and p.status(ids[ids.size() - 1]) == ProgressState.Status.COMPLETED)
	quit(1 if _fails > 0 else 0)
