extends Control
## PROTOTYPE - NOT FOR PRODUCTION
## Screenshot harness for story 007. Args after "--":
## --phase=first|second|corrupt --save=<user:// path> --out=<abs .png> [--keep]

var _root: AppRoot


func _ready() -> void:
	var phase: String = "first"
	var save: String = "user://progress_capture_test.json"
	var out: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--phase="):
			phase = arg.trim_prefix("--phase=")
		elif arg.begins_with("--save="):
			save = arg.trim_prefix("--save=")
		elif arg.begins_with("--out="):
			out = arg.trim_prefix("--out=")
	if OS.get_cmdline_user_args().has("--keep"):
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		await get_tree().process_frame
	var store := ProgressStore.new(save)
	if phase == "first":
		store.delete()
	elif phase == "corrupt":
		var f := FileAccess.open(save, FileAccess.WRITE)
		f.store_string("garbage {{{ not json")
		f.close()
	_root = (load("res://src/app/app_root.tscn") as PackedScene).instantiate()
	_root.save_path = save
	add_child(_root)
	for i: int in 20:
		await get_tree().process_frame
	if phase == "first":
		# Lesson and practice flows are not played: their completion signals are emitted on the real child screens.
		var id: String = _root.progress.order()[0]
		for attempt: int in 8:
			if _root.path_screen.node_button(id) != null and _root.path_screen.node_button(id).visible:
				await _click_control(_root.path_screen.node_button(id))
			var lesson: Node = _find_flow_child("lesson_completed")
			if lesson != null:
				break
		var lesson_node: Node = _find_flow_child("lesson_completed")
		print("flow child for lesson: ", lesson_node)
		if lesson_node != null:
			lesson_node.emit_signal("lesson_completed", id)
		for i: int in 10:
			await get_tree().process_frame
		var practice_node: Node = _find_flow_child("practice_completed")
		print("flow child for practice: ", practice_node)
		if practice_node != null:
			practice_node.emit_signal("practice_completed", id)
		for i: int in 10:
			await get_tree().process_frame
		print("save file written: ", store.exists())
	_print_state(phase)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	print("saved ", out)
	if phase == "corrupt":
		store.delete()
		print("test save deleted: ", not store.exists())
	get_tree().quit()


func _print_state(phase: String) -> void:
	var p: ProgressState = _root.progress
	print("phase ", phase, " xp ", p.xp, " streak ", p.streak, " last_played_day ", p.last_played_day,
		" lessons ", p.lessons_completed, " practices ", p.practices_completed)
	var line: Array[String] = []
	for id: String in p.order():
		line.append("%s=%s" % [id, ProgressState.Status.keys()[p.status(id)]])
	print("status: ", ", ".join(line))


func _find_flow_child(signal_name: String) -> Node:
	for n: Node in _root.path_screen.find_children("*", "", true, false):
		if n.has_signal(signal_name):
			return n
	return null


func _click_control(target: Control) -> void:
	var pos: Vector2 = target.get_global_rect().get_center()
	for down: bool in [true, false]:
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
