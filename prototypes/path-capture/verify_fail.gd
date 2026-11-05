extends SceneTree
## PROTOTYPE - NOT FOR PRODUCTION
## Story 009: failed lesson start returns to the path with a message.
func _initialize() -> void:
	var screen: SkillPathScreen = (load("res://src/ui/path/skill_path_screen.tscn") as PackedScene).instantiate()
	screen.lesson_scene_path = "res://src/ui/lesson/lesson_screen.tscn"
	root.add_child(screen)
	await process_frame
	var ids: Array[String] = []
	for e: Dictionary in TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH).techniques:
		ids.append(e["id"])
	# Force a failure: a technique id with no lesson data.
	screen._names["bogus"] = "Bogus"
	screen._open_flow("bogus")
	await process_frame
	print("page visible ", screen.get_node("%Page").visible, " flow visible ", screen.get_node("%Flow").visible, " msg '", screen.get_node("%Message").text, "'")
	# Double completion: second signal must be ignored.
	screen._open_flow(ids[0])
	var lesson: Node = screen._child
	lesson.lesson_completed.emit(ids[0])
	lesson.lesson_completed.emit(ids[0])
	await process_frame
	print("children in content: ", screen.get_node("%Content").get_child_count(), " (lesson being freed + one practice expected 2)")
	quit()
