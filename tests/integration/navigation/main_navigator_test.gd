extends GdUnitTestSuite
## Integration tests for the navigation (story 043): tabs, flows, Back by key and by
## Android notification, focus, the kept scroll position, safe area insets and layout
## at the phone size. Nothing here touches the player's save or settings.

const NAVIGATOR_SCENE: String = "res://src/ui/navigation/main_navigator.tscn"
const SETTINGS: String = "user://main_navigator_test_settings.json"
const PHONE: Vector2i = Vector2i(540, 960)
const TODAY: int = 20000
const STUCK_PUZZLE: String = "1....7.9..3..2...8..96..5....53..9...1..8...26....4...3......1..4......7..7...3.."

var _old_locale: String = ""
var _old_scale_size: Vector2i


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_old_scale_size = get_tree().root.content_scale_size
	get_tree().root.content_scale_size = PHONE


func after_test() -> void:
	RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))  # AppTheme.apply sets it
	TranslationServer.set_locale(_old_locale)
	get_tree().root.content_scale_size = _old_scale_size
	DirAccess.remove_absolute(SETTINGS)


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in TechniqueDetector.from_file().techniques:
		ids.append(entry["id"])
	return ids


## Progress with the first [param completed] techniques finished.
func _progress(completed: int = 0) -> ProgressState:
	var progress := ProgressState.new(_ids(), {}, func() -> int: return TODAY)
	for i: int in completed:
		progress.mark_lesson_completed(_ids()[i])
		progress.mark_practice_completed(_ids()[i])
	return progress


func _frames(count: int = 3) -> void:
	for i: int in count:
		await get_tree().process_frame


## A navigator exactly the phone's size, with its own settings file.
func _make(progress: ProgressState = null) -> MainNavigator:
	var settings: SettingsState = SettingsStore.new(SETTINGS).load_settings(["en", "pt_BR"])
	settings.set_language("en")
	var navigator: MainNavigator = auto_free((load(NAVIGATOR_SCENE) as PackedScene).instantiate())
	navigator.setup(progress if progress != null else _progress(), settings,
			SettingsStore.load_language_entries("res://src/data/languages.json"))
	add_child(navigator)
	navigator.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	navigator.size = Vector2(PHONE)
	await _frames()
	return navigator


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _pad(index: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func _android_back(navigator: MainNavigator) -> void:
	navigator.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _frames()


func _focus() -> Control:
	return get_tree().root.gui_get_focus_owner()


func _open_pack(navigator: MainNavigator) -> PacksScreen:
	navigator.show_tab(NavBar.Tab.PACKS)
	await _frames()
	var packs: PacksScreen = navigator.packs_page().screen()
	packs.pack_button("naked_single").pressed.emit()
	await _frames()
	return packs


func _scroll(navigator: MainNavigator) -> ScrollContainer:
	return navigator.path_screen().get_node("%Scroll")


# --- tabs ---

func test_starts_on_learn_with_the_bar_and_only_learn_marked() -> void:
	# Arrange / Act
	var navigator: MainNavigator = await _make()

	# Assert
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.LEARN)
	assert_bool(navigator.nav_bar().visible).is_true()
	for tab: int in NavBar.Tab.values():
		assert_bool(navigator.nav_bar().button(tab).is_current()).is_equal(tab == NavBar.Tab.LEARN)


func test_each_tab_shows_only_its_page_and_marks_the_tab() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()

	for tab: int in [NavBar.Tab.DAILY, NavBar.Tab.PACKS, NavBar.Tab.SOLVER, NavBar.Tab.SETTINGS, NavBar.Tab.LEARN]:
		# Act
		navigator.nav_bar().button(tab).pressed.emit()
		await _frames()

		# Assert
		var visible_pages: Array[Node] = navigator.get_node("%Pages").get_children().filter(
				func(page: Node) -> bool: return (page as Control).visible)
		assert_int(visible_pages.size()).is_equal(1)
		assert_int(navigator.current_tab()).is_equal(tab)
		assert_bool(navigator.nav_bar().button(tab).is_current()).is_true()
		assert_bool(navigator.nav_bar().visible).is_true()


func test_pages_are_kept_between_visits() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	navigator.show_tab(NavBar.Tab.SOLVER)
	await _frames()
	var solver: SolverScreen = navigator.solver_screen()
	solver.load_puzzle(STUCK_PUZZLE)

	# Act
	navigator.show_tab(NavBar.Tab.LEARN)
	navigator.show_tab(NavBar.Tab.SOLVER)

	# Assert
	assert_object(navigator.solver_screen()).is_same(solver)
	assert_str(solver.puzzle_text()).is_equal(STUCK_PUZZLE)


func test_settings_tab_has_no_back_button() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()

	# Act
	navigator.show_tab(NavBar.Tab.SETTINGS)
	await _frames()

	# Assert
	assert_bool((navigator.settings_screen().get_node("%BackButton") as Button).visible).is_false()


# --- Back ---

func test_android_back_from_every_other_tab_goes_to_learn() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	var monitor: Array[int] = [0]
	navigator.exit_requested.connect(func() -> void: monitor[0] += 1)

	for tab: int in [NavBar.Tab.DAILY, NavBar.Tab.PACKS, NavBar.Tab.SOLVER, NavBar.Tab.SETTINGS]:
		navigator.show_tab(tab)
		await _frames()

		# Act
		await _android_back(navigator)

		# Assert
		assert_int(navigator.current_tab()).is_equal(NavBar.Tab.LEARN)
	assert_int(monitor[0]).is_equal(0)


func test_android_back_on_learn_asks_to_exit() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	var monitor: Array[int] = [0]
	navigator.exit_requested.connect(func() -> void: monitor[0] += 1)

	# Act
	await _android_back(navigator)

	# Assert
	assert_int(monitor[0]).is_equal(1)


func test_escape_on_learn_does_not_ask_to_exit() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	var monitor: Array[int] = [0]
	navigator.exit_requested.connect(func() -> void: monitor[0] += 1)

	# Act
	await _key(KEY_ESCAPE)

	# Assert
	assert_int(monitor[0]).is_equal(0)
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.LEARN)


func test_escape_and_pad_b_from_a_tab_go_to_learn() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()

	for tab: int in [NavBar.Tab.DAILY, NavBar.Tab.PACKS, NavBar.Tab.SOLVER, NavBar.Tab.SETTINGS]:
		navigator.show_tab(tab)
		await _frames()

		# Act
		await _key(KEY_ESCAPE)

		# Assert
		assert_int(navigator.current_tab()).is_equal(NavBar.Tab.LEARN)
		navigator.show_tab(tab)
		await _frames()
		await _pad(JOY_BUTTON_B)
		assert_int(navigator.current_tab()).is_equal(NavBar.Tab.LEARN)


func test_escape_on_hidden_settings_page_does_nothing_to_the_current_tab() -> void:
	# Arrange: Settings was visited, so its page exists but is hidden
	var navigator: MainNavigator = await _make(_progress(1))
	navigator.show_tab(NavBar.Tab.SETTINGS)
	await _frames()
	var packs: PacksScreen = await _open_pack(navigator)

	# Act
	await _key(KEY_ESCAPE)

	# Assert
	assert_bool(packs.library != null).is_true()
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.PACKS)
	assert_bool(packs.is_playing()).is_false()


func test_back_closes_the_picture_import_before_leaving_the_solver() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	navigator.show_tab(NavBar.Tab.SOLVER)
	await _frames()
	var solver: SolverScreen = navigator.solver_screen()
	solver.open_picture_import()

	# Act
	await _android_back(navigator)

	# Assert
	assert_bool(solver.picture_import_view().visible).is_false()
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.SOLVER)


func test_open_picture_import_on_a_hidden_solver_ignores_back() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	navigator.show_tab(NavBar.Tab.SOLVER)
	await _frames()
	var solver: SolverScreen = navigator.solver_screen()
	solver.open_picture_import()
	navigator.show_tab(NavBar.Tab.DAILY)
	await _frames()

	# Act
	await _key(KEY_ESCAPE)

	# Assert
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.LEARN)
	assert_bool(solver.picture_import_view().visible).is_true()


# --- flows ---

func test_lesson_and_drills_hide_the_bar_and_back_returns_to_learn() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	var id: String = _ids()[0]

	# Act
	navigator.path_screen().node_button(id).pressed.emit()
	await _frames()
	var hidden_in_lesson: bool = not navigator.nav_bar().visible
	var lesson: LessonScreen = navigator.flow_host().get_node("%Content").get_child(0) as LessonScreen
	lesson.lesson_completed.emit(id)
	await _frames()
	var hidden_in_drills: bool = not navigator.nav_bar().visible
	var switched: bool = navigator.show_tab(NavBar.Tab.PACKS)
	await _android_back(navigator)

	# Assert
	assert_bool(hidden_in_lesson).is_true()
	assert_bool(hidden_in_drills).is_true()
	assert_bool(switched).is_false()
	assert_bool(navigator.is_in_flow()).is_false()
	assert_bool(navigator.nav_bar().visible).is_true()
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.LEARN)
	assert_object(_focus()).is_same(navigator.path_screen().node_button(id))


func test_daily_puzzle_hides_the_bar_and_back_returns_to_the_daily_tab() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	navigator.show_tab(NavBar.Tab.DAILY)
	await _frames()

	# Act
	navigator.daily_screen().start_button().pressed.emit()
	await _frames()
	var hidden: bool = not navigator.nav_bar().visible
	await _key(KEY_ESCAPE)

	# Assert
	assert_bool(hidden).is_true()
	assert_bool(navigator.nav_bar().visible).is_true()
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.DAILY)
	assert_object(_focus()).is_same(navigator.daily_screen().start_button())


func test_failed_daily_start_shows_message_on_the_daily_tab() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	navigator.flow_host().puzzles_dir = "res://does_not_exist"
	navigator.show_tab(NavBar.Tab.DAILY)
	await _frames()

	# Act
	navigator.daily_screen().start_button().pressed.emit()
	await _frames()

	# Assert
	assert_bool(navigator.is_in_flow()).is_false()
	assert_bool(navigator.nav_bar().visible).is_true()
	assert_str((navigator.daily_screen().get_node("%Message") as Label).text) \
			.is_equal("The daily challenge could not be started.")


func test_pack_puzzle_hides_the_bar_and_back_returns_to_the_focused_pack() -> void:
	# Arrange
	var navigator: MainNavigator = await _make(_progress(1))

	# Act
	var packs: PacksScreen = await _open_pack(navigator)
	var hidden: bool = not navigator.nav_bar().visible
	var back_shown: bool = navigator.packs_page().header().back_button().visible
	await _android_back(navigator)

	# Assert
	assert_bool(hidden).is_true()
	assert_bool(back_shown).is_true()
	assert_bool(packs.is_playing()).is_false()
	assert_bool(navigator.nav_bar().visible).is_true()
	assert_bool(navigator.packs_page().header().back_button().visible).is_false()
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.PACKS)
	assert_object(_focus()).is_same(packs.pack_button("naked_single"))


# --- scroll position ---

func test_learn_opens_centred_on_the_available_node() -> void:
	# Arrange / Act
	var navigator: MainNavigator = await _make(_progress(6))

	# Assert
	var node: Control = navigator.path_screen().node_button(_ids()[6])
	var view: Rect2 = _scroll(navigator).get_global_rect()
	assert_int(_scroll(navigator).scroll_vertical).is_greater(0)
	assert_float(node.get_global_rect().get_center().y).is_equal_approx(view.get_center().y, 2.0)
	assert_object(_focus()).is_same(node)


func test_learn_opened_while_hidden_scrolls_when_first_shown() -> void:
	# Arrange: another tab is shown before the first frame, as with --settings
	var settings: SettingsState = SettingsStore.new(SETTINGS).load_settings(["en", "pt_BR"])
	var navigator: MainNavigator = auto_free((load(NAVIGATOR_SCENE) as PackedScene).instantiate())
	navigator.setup(_progress(6), settings, SettingsStore.load_language_entries("res://src/data/languages.json"))
	add_child(navigator)
	navigator.show_tab(NavBar.Tab.SETTINGS)
	await _frames()

	# Act
	navigator.show_tab(NavBar.Tab.LEARN)
	await _frames()

	# Assert
	assert_int(_scroll(navigator).scroll_vertical).is_greater(0)


func test_learn_keeps_its_scroll_position_after_tabs_and_flows() -> void:
	# Arrange: the player scrolls the current node out of sight
	var navigator: MainNavigator = await _make(_progress(1))
	var scroll: ScrollContainer = _scroll(navigator)
	scroll.scroll_vertical = 500
	await _frames()

	# Act
	navigator.show_tab(NavBar.Tab.PACKS)
	await _frames()
	navigator.show_tab(NavBar.Tab.LEARN)
	await _frames()
	var after_tabs: int = scroll.scroll_vertical
	var focused: Control = _focus()
	navigator.path_screen().node_button(_ids()[0]).pressed.emit()
	await _frames()
	navigator.handle_back()
	await _frames()

	# Assert
	assert_int(after_tabs).is_equal(500)
	assert_int(scroll.scroll_vertical).is_equal(500)
	assert_bool(scroll.get_global_rect().has_point(focused.get_global_rect().get_center())).is_true()


func test_learn_keeps_its_scroll_position_after_a_pack_puzzle() -> void:
	# Arrange
	var navigator: MainNavigator = await _make(_progress(1))
	var scroll: ScrollContainer = _scroll(navigator)
	scroll.scroll_vertical = 500
	await _frames()

	# Act: the Packs page grows over the hidden bar while a puzzle is open
	var packs: PacksScreen = await _open_pack(navigator)
	var packs_bottom: float = navigator.packs_page().get_global_rect().end.y
	navigator.handle_back()
	await _frames()
	navigator.show_tab(NavBar.Tab.LEARN)
	await _frames()

	# Assert
	assert_bool(packs.is_playing()).is_false()
	assert_float(packs_bottom).is_equal(float(PHONE.y))
	assert_int(scroll.scroll_vertical).is_equal(500)


# --- keyboard ---

func test_down_walks_the_path_into_the_tab_bar_and_up_returns() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()

	# Act
	for i: int in _ids().size():
		await _key(KEY_DOWN)
	var on_bar: Control = _focus()
	await _key(KEY_UP)

	# Assert
	assert_object(on_bar).is_same(navigator.nav_bar().button(NavBar.Tab.LEARN))
	assert_object(_focus()).is_instanceof(PathNode)


func test_tab_bar_is_walked_with_arrows_and_enter_switches_tab() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	navigator.nav_bar().button(NavBar.Tab.LEARN).grab_focus()

	# Act
	await _key(KEY_RIGHT)
	await _key(KEY_ENTER)

	# Assert
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.DAILY)
	assert_object(_focus()).is_same(navigator.daily_screen().start_button())

	# Act: Down walks to the daily drill's button, then to the bar
	await _key(KEY_DOWN)

	# Assert
	assert_object(_focus()).is_same(navigator.daily_screen().drill_button())

	# Act
	await _key(KEY_DOWN)

	# Assert
	assert_object(_focus()).is_instanceof(NavButton)


func test_solver_buttons_reach_the_tab_bar_by_keyboard() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	navigator.show_tab(NavBar.Tab.SOLVER)
	await _frames()
	var board_mode_focus: Control = _focus()

	# Act: P moves to the buttons, then Down walks to the bar
	await _key(KEY_P)
	var guard: int = 0
	while not _focus() is NavButton and guard < 6:
		await _key(KEY_DOWN)
		guard += 1

	# Assert
	assert_object(board_mode_focus).is_null()
	assert_object(_focus()).is_instanceof(NavButton)


func test_up_from_the_learn_tab_button_on_another_tab_leaves_the_bar() -> void:
	# Arrange: Learn's button was focused on Learn, which points Up at a path node
	var navigator: MainNavigator = await _make()
	var learn: NavButton = navigator.nav_bar().button(NavBar.Tab.LEARN)
	learn.grab_focus()
	navigator.show_tab(NavBar.Tab.DAILY)
	await _frames()
	learn.grab_focus()

	# Act
	await _key(KEY_UP)

	# Assert: the lowest button of the Daily tab, now the daily drill's
	assert_object(_focus()).is_same(navigator.daily_screen().drill_button())


# --- focus ring ---

## True when the focused control draws its ring.
func _ring_shown() -> bool:
	return _focus().has_focus(true)


func _click_nowhere() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames(2)


func test_start_up_focuses_the_current_node_without_a_ring() -> void:
	# Arrange / Act
	var navigator: MainNavigator = await _make()

	# Assert
	assert_object(_focus()).is_same(navigator.path_screen().node_button(_ids()[0]))
	assert_bool(_ring_shown()).is_false()


func test_first_navigation_key_after_hidden_focus_shows_the_ring() -> void:
	# Arrange
	await _make()

	# Act
	await _key(KEY_DOWN)

	# Assert
	assert_bool(_ring_shown()).is_true()


func test_first_gamepad_navigation_after_hidden_focus_shows_the_ring() -> void:
	# Arrange
	await _make()

	# Act
	await _pad(JOY_BUTTON_DPAD_DOWN)

	# Assert
	assert_bool(_ring_shown()).is_true()


func test_tab_switch_by_keyboard_shows_the_ring_and_by_mouse_hides_it() -> void:
	# Arrange
	var navigator: MainNavigator = await _make(_progress(1))

	for tab: int in [NavBar.Tab.DAILY, NavBar.Tab.PACKS, NavBar.Tab.SETTINGS, NavBar.Tab.LEARN]:
		# Act
		await _key(KEY_SHIFT)
		navigator.show_tab(tab)
		await _frames()

		# Assert
		assert_bool(_ring_shown()).is_true()

		# Act
		navigator.show_tab(NavBar.Tab.SOLVER)
		await _click_nowhere()
		navigator.show_tab(tab)
		await _frames()

		# Assert
		assert_object(_focus()).is_not_null()
		assert_bool(_ring_shown()).is_false()


func test_return_from_a_flow_after_a_click_has_no_ring() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	await _key(KEY_SHIFT)
	await _click_nowhere()
	navigator.open_lesson(_ids()[0])
	await _frames()

	# Act
	navigator.handle_back()
	await _frames()

	# Assert
	assert_object(_focus()).is_same(navigator.path_screen().node_button(_ids()[0]))
	assert_bool(_ring_shown()).is_false()


# --- language ---

func test_language_change_re_applies_texts_on_all_pages() -> void:
	# Arrange
	var navigator: MainNavigator = await _make(_progress(1))
	for tab: int in [NavBar.Tab.DAILY, NavBar.Tab.PACKS, NavBar.Tab.SOLVER, NavBar.Tab.SETTINGS]:
		navigator.show_tab(tab)
		await _frames()

	# Act
	TranslationServer.set_locale("pt_BR")
	get_tree().root.propagate_notification(Node.NOTIFICATION_TRANSLATION_CHANGED)
	await _frames()

	# Assert
	assert_str(navigator.nav_bar().button(NavBar.Tab.LEARN).label_text()).is_equal("Aprender")
	assert_str(navigator.nav_bar().button(NavBar.Tab.SETTINGS).label_text()).is_equal("Configurações")
	assert_str((navigator.path_screen().get_node("%StreakCaption") as Label).text).is_equal("Sequência")
	assert_str(navigator.path_screen().node_button(_ids()[1]).state_text()).is_equal("Disponível")
	assert_str(navigator.daily_screen().start_button().text).is_equal("Começar")
	assert_str(navigator.packs_page().header().title()).is_equal("Pacotes de quebra-cabeças")


# --- layout and safe area ---

func test_tabs_fit_the_phone_width_in_both_languages(locale: String, test_parameters := [["en"], ["pt_BR"]]) -> void:
	# Arrange
	TranslationServer.set_locale(locale)
	var navigator: MainNavigator = await _make()

	# Assert
	var right: float = 0.0
	for tab: int in NavBar.Tab.values():
		var button: NavButton = navigator.nav_bar().button(tab)
		var rect: Rect2 = button.get_global_rect()
		assert_bool(rect.size.x >= BoardView.MIN_TAP_SIZE and rect.size.y >= BoardView.MIN_TAP_SIZE).is_true()
		assert_bool(rect.size.x >= button.get_combined_minimum_size().x).is_true()
		right = maxf(right, rect.end.x)
	assert_float(right).is_less_equal(float(PHONE.x))
	assert_float(navigator.nav_bar().get_global_rect().end.y).is_equal(float(PHONE.y))


func test_every_page_stays_inside_the_phone_with_the_bar(locale: String, test_parameters := [["en"], ["pt_BR"]]) -> void:
	# Arrange
	TranslationServer.set_locale(locale)
	var navigator: MainNavigator = await _make()

	for tab: int in NavBar.Tab.values():
		# Act
		navigator.show_tab(tab)
		await _frames(4)

		# Assert
		var page: Control = navigator.get_node("%Pages").get_children().filter(
				func(child: Node) -> bool: return (child as Control).visible)[0]
		assert_float(page.size.x).is_equal(float(PHONE.x))
		assert_float(page.get_global_rect().end.y).is_less_equal(navigator.nav_bar().global_position.y)


func test_solver_fits_above_the_bar_without_page_scrolling(locale: String, test_parameters := [["en"], ["pt_BR"]]) -> void:
	# Arrange
	TranslationServer.set_locale(locale)
	var navigator: MainNavigator = await _make()
	navigator.show_tab(NavBar.Tab.SOLVER)
	await _frames(4)
	var solver: SolverScreen = navigator.solver_screen()
	var layout: Control = solver.get_node("%PageScroll").get_child(0)
	var editing: float = layout.get_combined_minimum_size().y

	# Act
	solver.load_puzzle(STUCK_PUZZLE)
	solver.solve()
	await _frames(4)

	# Assert
	assert_float(editing).is_less_equal(solver.size.y)
	assert_float(layout.get_combined_minimum_size().y).is_less_equal(solver.size.y)


func test_injected_insets_keep_content_and_bar_inside_the_safe_area() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()

	# Act
	navigator.set_safe_insets(Vector4(10, 40, 20, 30))
	await _frames()

	# Assert
	var safe := Rect2(10, 40, PHONE.x - 30, PHONE.y - 70)
	assert_bool(safe.encloses(navigator.nav_bar().get_global_rect())).is_true()
	assert_bool(safe.encloses(navigator.path_screen().get_global_rect())).is_true()
	for tab: int in NavBar.Tab.values():
		assert_bool(safe.encloses(navigator.nav_bar().button(tab).get_global_rect())).is_true()

	# Act
	navigator.path_screen().node_button(_ids()[0]).pressed.emit()
	await _frames()

	# Assert
	assert_bool(safe.encloses(navigator.flow_host().get_global_rect())).is_true()


func test_insets_are_converted_from_screen_pixels() -> void:
	# Arrange: a 1080x2400 window, 90 px status bar, 60 px gesture area, 2 px per unit
	var window := Rect2i(0, 0, 1080, 2400)

	# Act
	var insets: Vector4 = SafeArea.insets(Rect2i(0, 90, 1080, 2250), window, Vector2(2, 2))

	# Assert
	assert_that(insets).is_equal(Vector4(0, 45, 0, 30))


func test_insets_are_zero_for_unusable_input() -> void:
	# Arrange
	var window := Rect2i(0, 0, 1080, 2400)

	# Act / Assert
	assert_that(SafeArea.insets(Rect2i(), window, Vector2(2, 2))).is_equal(Vector4.ZERO)
	assert_that(SafeArea.insets(window, window, Vector2.ZERO)).is_equal(Vector4.ZERO)
	assert_that(SafeArea.insets(Rect2i(-10, -10, 1200, 2500), window, Vector2(2, 2))).is_equal(Vector4.ZERO)


func test_android_back_does_not_quit_by_itself() -> void:
	# Arrange / Act / Assert: project.godot leaves Back to the navigator
	assert_bool(get_tree().quit_on_go_back).is_false()
