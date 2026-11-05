extends SceneTree
## PROTOTYPE - NOT FOR PRODUCTION
## Story 010: XP/streak label on the skill path, with a fake clock.
## godot --headless --path . -s res://prototypes/path-capture/verify_progress_ui.gd

var _fails: int = 0
var _day: int = 100


func _check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		_fails += 1


func _initialize() -> void:
	var det: TechniqueDetector = TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH)
	var ids: Array[String] = []
	for e: Dictionary in det.techniques:
		ids.append(e["id"])
	var p := ProgressState.new(ids, {"xp_per_lesson": 10, "xp_per_practice": 20}, func() -> int: return _day)
	var screen: SkillPathScreen = (load("res://src/ui/path/skill_path_screen.tscn") as PackedScene).instantiate()
	screen.setup(p)
	root.add_child(screen)
	await process_frame
	var stats: Label = screen.get_node("%Stats")
	_check("fresh: '%s'" % stats.text, stats.text == "XP: 0   Streak: 0")
	p.mark_lesson_completed(ids[0])
	_check("after lesson: '%s'" % stats.text, stats.text == "XP: 10   Streak: 1")
	p.mark_practice_completed(ids[0])
	_check("after practice: '%s'" % stats.text, stats.text == "XP: 30   Streak: 1")
	_day = 102
	screen.setup(p)
	_check("missed day reads 0: '%s'" % stats.text, stats.text == "XP: 30   Streak: 0")
	_day = 101
	screen.setup(p)
	_check("next day still 1: '%s'" % stats.text, stats.text == "XP: 30   Streak: 1")
	quit(1 if _fails > 0 else 0)
