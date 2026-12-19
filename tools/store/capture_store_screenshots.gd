extends SceneTree
## Offline capture of the Google Play phone screenshots. Never shipped in the app.
##
## Renders the real screens at 1080x1920 (9:16, within Play's limits) inside a SubViewport
## that draws the 540x960 layout at twice the size, so text stays sharp. Needs a window
## (not --headless), because a headless run has no renderer.
##
## [codeblock]
## godot --path . -s res://tools/store/capture_store_screenshots.gd -- \
##     --lang=en --theme=light --out=/some/folder
## [/codeblock]
## Arguments: --lang=<en|pt_BR>, --theme=<light|dark>, --out=<existing folder>,
## --only=<comma separated names> (default: every shot of the theme).
##
## The progress shown is made up for the pictures (a few lessons done, a streak, some XP);
## nothing is read from or written to the player's save.

const SIZE: Vector2i = Vector2i(1080, 1920)
const LAYOUT: Vector2i = Vector2i(540, 960)
const DAY: int = 20000  # a day on which the daily drill is an X-Wing

var _out: String = ""
var _sub: SubViewport
var _progress: ProgressState


func _init() -> void:
	var args: Dictionary = {}
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--") and a.contains("="):
			var parts: PackedStringArray = a.substr(2).split("=", true, 1)
			args[parts[0]] = parts[1]
	_out = args.get("out", "")
	TranslationServer.set_locale(args.get("lang", "en"))
	var dark: bool = args.get("theme", "light") == "dark"
	UiPalette.use(UiPalette.load_from("res://src/data/palette_dark.tres" if dark else "res://src/data/palette_light.tres"))
	_sub = SubViewport.new()
	_sub.size = SIZE
	_sub.size_2d_override = LAYOUT
	_sub.size_2d_override_stretch = true
	_sub.transparent_bg = false
	_sub.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_sub)
	var names: PackedStringArray = (args.get("only", "") as String).split(",", false)
	_run(dark, names)


func _make_progress() -> ProgressState:
	var ids: Array[String] = []
	for entry: Dictionary in TechniqueDetector.from_file().techniques:
		ids.append(entry["id"])
	var rewards: Dictionary = {"xp_per_lesson": 10, "xp_per_practice": 20, "xp_per_daily": 15, "xp_per_daily_drill": 10}
	var progress := ProgressState.new(ids, rewards, func() -> int: return DAY)
	for id: String in ids.slice(0, 5):
		progress.mark_lesson_completed(id)
		progress.mark_practice_completed(id)
	progress.mark_lesson_completed(ids[5])
	progress.streak = 6
	progress.last_played_day = DAY
	return progress


func _navigator() -> MainNavigator:
	var navigator: MainNavigator = (load("res://src/ui/navigation/main_navigator.tscn") as PackedScene).instantiate()
	navigator.setup(_progress)
	_sub.add_child(navigator)
	return navigator


func _shot(name: String) -> void:
	for i: int in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	_sub.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("saved ", name)


func _drop(node: Node) -> void:
	_sub.remove_child(node)
	node.queue_free()
	await process_frame


func _run(dark: bool, only: PackedStringArray) -> void:
	if _out == "" or not DirAccess.dir_exists_absolute(_out):
		push_error("--out must be an existing folder")
		quit(2)
		return
	_progress = _make_progress()
	var want := func(name: String) -> bool: return only.is_empty() or only.has(name)

	if want.call("1-learn"):
		var nav: MainNavigator = _navigator()
		await process_frame
		nav.show_tab(NavBar.Tab.LEARN)
		await _shot("1-learn")
		await _drop(nav)

	if want.call("2-lesson"):
		var nav: MainNavigator = _navigator()
		await process_frame
		nav.open_lesson("naked_pair")
		await process_frame
		var lesson: LessonScreen = null
		for child: Node in (nav.flow_host().get_node("%Content") as Control).get_children():
			lesson = child as LessonScreen
		lesson._on_primary_pressed()
		await _shot("2-lesson")
		await _drop(nav)

	if want.call("3-drill"):
		var nav: MainNavigator = _navigator()
		await process_frame
		nav.open_daily_drill()
		await process_frame
		var drills: DrillScreen = null
		for child: Node in (nav.flow_host().get_node("%Content") as Control).get_children():
			drills = child as DrillScreen
		var instance: Dictionary = TechniqueDetector.from_file().find_all(drills.session.technique_id, drills.session.board)[0]
		for cell: Variant in instance["cells"]:
			drills._toggle(int(cell))
		await _shot("3-drill")
		await _drop(nav)

	if want.call("4-practice"):
		var nav: MainNavigator = _navigator()
		await process_frame
		nav.open_daily()
		await process_frame
		var practice: PracticeScreen = null
		for child: Node in (nav.flow_host().get_node("%Content") as Control).get_children():
			practice = child as PracticeScreen
		var view: BoardView = practice.get_node("%BoardView")
		var puzzle: Dictionary = practice.session.current_puzzle()
		var placed: int = 0
		for cell: int in BoardState.CELLS:
			if (puzzle["givens"] as String)[cell] == "." and placed < 14:
				view.select_cell(cell)
				view.enter_digit(str(puzzle["solution"])[cell].to_int())
				placed += 1
		await _shot("4-practice")
		await _drop(nav)

	if want.call("5-daily"):
		var nav: MainNavigator = _navigator()
		await process_frame
		nav.show_tab(NavBar.Tab.DAILY)
		await _shot("5-daily")
		await _drop(nav)

	if want.call("6-solver"):
		var nav: MainNavigator = _navigator()
		await process_frame
		nav.show_tab(NavBar.Tab.SOLVER)
		await process_frame
		var solver: SolverScreen = nav.solver_screen()
		solver.load_puzzle(str(PuzzleLibrary.from_directory().puzzles_for("x_wing")[0]["givens"]))
		solver.solve()
		for i: int in 3:
			solver.next_step()
		await _shot("6-solver")
		await _drop(nav)
	quit()
