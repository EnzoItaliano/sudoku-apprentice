extends SceneTree
## PROTOTYPE - NOT FOR PRODUCTION
## Story 009: synthetic press-drag-release vs tap on the skill path.
## godot --headless --path . -s res://prototypes/path-capture/verify_touch.gd

var _fails: int = 0


func _check(name: String, ok: bool) -> void:
	print(("PASS " if ok else "FAIL ") + name)
	if not ok:
		_fails += 1


func _mouse(win: Window, pos: Vector2, pressed: bool) -> void:
	if pressed:
		var m := InputEventMouseMotion.new()
		m.position = pos
		m.global_position = pos
		Input.parse_input_event(m)
		await _f()
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = pressed
	e.position = pos
	e.global_position = pos
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	Input.parse_input_event(e)


func _motion(win: Window, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(e)


func _touch(win: Window, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(win: Window, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	e.relative = rel
	Input.parse_input_event(e)


func _initialize() -> void:
	ProjectSettings.set_setting("input_devices/pointing/emulate_touch_from_mouse", true)
	print("touchscreen available: ", DisplayServer.is_touchscreen_available())
	root.content_scale_size = Vector2i(540, 960)
	var ids: Array[String] = []
	for e: Dictionary in TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH).techniques:
		ids.append(e["id"])
	var screen: SkillPathScreen = (load("res://src/ui/path/skill_path_screen.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await _f()
	await _f()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var msg: Label = screen.get_node("%Message")
	var flow: Control = screen.get_node("%Flow")
	var locked: Button = screen.node_button(ids[1])
	print("button rect ", locked.get_global_rect(), " visible ", locked.is_visible_in_tree(), " filter ", locked.mouse_filter)
	print("viewport ", root.get_visible_rect().size, " scroll max ", scroll.get_v_scroll_bar().max_value, " page ", scroll.get_v_scroll_bar().page)
	var center: Vector2 = locked.get_global_rect().get_center()

	# Tap on a locked node: message shows.
	await _mouse(root, center, true)
	await _f()
	await _mouse(root, center, false)
	await _f()
	_check("mouse tap on locked node shows message", msg.text != "")
	msg.text = ""

	# Mouse press-drag-release starting on the locked node.
	var before: int = scroll.scroll_vertical
	await _mouse(root, center, true)
	await _f()
	var pos: Vector2 = center
	for i: int in 12:
		pos += Vector2(0, -20)
		_motion(root, pos, Vector2(0, -20))
		await _f()
	await _mouse(root, pos, false)
	await _f()
	print("mouse drag: scroll ", before, " -> ", scroll.scroll_vertical)
	_check("mouse drag does not show message", msg.text == "")
	_check("mouse drag does not open flow", not flow.visible)

	scroll.scroll_vertical = 0
	await _f()
	center = locked.get_global_rect().get_center()
	# Touch press-drag-release.
	before = scroll.scroll_vertical
	_touch(root, center, true)
	await _f()
	pos = center
	for i: int in 12:
		pos += Vector2(0, -20)
		_drag(root, pos, Vector2(0, -20))
		await _f()
	_touch(root, pos, false)
	await _f()
	print("touch drag: scroll ", before, " -> ", scroll.scroll_vertical)
	_check("touch drag does not show message", msg.text == "")
	_check("touch drag does not open flow", not flow.visible)

	scroll.scroll_vertical = 0
	await _f()
	center = locked.get_global_rect().get_center()
	_touch(root, center, true)
	await _f()
	_touch(root, center, false)
	await _f()
	print("touch tap message: '", msg.text, "'")
	_check("touch tap on locked node shows message", msg.text != "")
	msg.text = ""
	var first: Vector2 = screen.node_button(ids[0]).get_global_rect().get_center()
	await _mouse(root, first, true)
	await _f()
	await _mouse(root, first, false)
	await _f()
	_check("tap on available node opens flow", flow.visible)
	# Control: touch drag starting in the gap between nodes (must scroll the list).
	flow.visible = false
	screen.get_node("%Page").visible = true
	scroll.scroll_vertical = 0
	await _f()
	var gap: Vector2 = Vector2(50, 400)
	before = scroll.scroll_vertical
	var mm := InputEventMouseMotion.new()
	mm.position = gap
	mm.global_position = gap
	Input.parse_input_event(mm)
	await _f()
	print("hovered at gap: ", root.gui_get_hovered_control(), " gap ", gap)
	_touch(root, gap, true)
	await _f()
	pos = gap
	for i: int in 12:
		pos += Vector2(0, -20)
		_drag(root, pos, Vector2(0, -20))
		await _f()
	_touch(root, pos, false)
	await _f()
	print("touch drag from gap: scroll ", before, " -> ", scroll.scroll_vertical)
	print("RESULT ", "FAIL" if _fails > 0 else "OK")
	quit(1 if _fails > 0 else 0)


func _f() -> void:
	await process_frame
	await process_frame
