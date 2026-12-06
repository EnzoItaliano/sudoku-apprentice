extends GdUnitTestSuite
## Live theme switching (story 044): choosing Dark in Settings re-colors every alive
## screen at once, keeping its state. Uses its own settings file, never the player's.

const NAVIGATOR_SCENE: String = "res://src/ui/navigation/main_navigator.tscn"
const SETTINGS: String = "user://theme_switch_test_settings.json"
const PHONE: Vector2i = Vector2i(540, 960)

var _old_locale: String = ""
var _old_scale_size: Vector2i
var _light: UiPalette
var _dark: UiPalette


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_old_scale_size = get_tree().root.content_scale_size
	get_tree().root.content_scale_size = PHONE
	_light = UiPalette.load_from(UiPalette.LIGHT_PATH)
	_dark = UiPalette.load_from(UiPalette.DARK_PATH)


func after_test() -> void:
	RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))  # AppTheme.apply sets it
	TranslationServer.set_locale(_old_locale)
	get_tree().root.content_scale_size = _old_scale_size
	DirAccess.remove_absolute(SETTINGS)
	DirAccess.remove_absolute(SETTINGS + ".tmp")
	UiPalette.use(null)


func _frames(count: int = 3) -> void:
	for i: int in count:
		await get_tree().process_frame


func _make() -> MainNavigator:
	var settings: SettingsState = SettingsStore.new(SETTINGS).load_settings(["en", "pt_BR"])
	settings.set_language("en")
	var ids: Array[String] = []
	for entry: Dictionary in TechniqueDetector.from_file().techniques:
		ids.append(entry["id"])
	var navigator: MainNavigator = auto_free((load(NAVIGATOR_SCENE) as PackedScene).instantiate())
	navigator.setup(ProgressState.new(ids), settings,
			SettingsStore.load_language_entries("res://src/data/languages.json"))
	add_child(navigator)
	navigator.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	navigator.size = Vector2(PHONE)
	await _frames()
	return navigator


func _cell_color(solver: SolverScreen, cell: int) -> Color:
	return (solver._view._cells[cell].get_theme_stylebox(&"normal") as StyleBoxFlat).bg_color


func test_dark_choice_recolors_alive_screens_and_keeps_state() -> void:
	# Arrange: visit the solver, type a digit, then open Settings
	var navigator: MainNavigator = await _make()
	navigator.show_tab(NavBar.Tab.SOLVER)
	await _frames()
	var solver: SolverScreen = navigator.solver_screen()
	solver._view.select_cell(0)
	solver._view.enter_digit(5)
	navigator.show_tab(NavBar.Tab.LEARN)
	await _frames()
	var path: SkillPathScreen = navigator.path_screen()
	var scroll_before: int = path._scroll.scroll_vertical
	navigator.show_tab(NavBar.Tab.SETTINGS)
	await _frames()
	var light_cell: Color = _cell_color(solver, 40)

	# Act
	navigator.settings_screen().theme_button(SettingsState.ThemeChoice.DARK).pressed.emit()
	await _frames()

	# Assert: the shell, a board cell, the path and the tab bar use the dark palette
	assert_object(navigator.get_node(^"%Background").color).is_equal(_dark.background)
	assert_object(light_cell).is_equal(_light.cell)
	assert_object(_cell_color(solver, 40)).is_equal(_dark.cell)
	assert_object(path._path._palette).is_same(UiPalette.current())
	assert_object(path._path._palette.path_line).is_equal(_dark.path_line)
	assert_object(navigator.nav_bar()._palette.surface).is_equal(_dark.surface)
	assert_object(path.get_node(^"%Background").color).is_equal(_dark.background)
	# ... and keep their state
	assert_int(solver._view.entries[0]).is_equal(5)
	assert_int(path._scroll.scroll_vertical).is_equal(scroll_before)
	assert_str(navigator.settings_screen().theme_button(SettingsState.ThemeChoice.DARK).text).contains("Current theme")


func test_light_choice_switches_back() -> void:
	# Arrange
	var navigator: MainNavigator = await _make()
	navigator.show_tab(NavBar.Tab.SETTINGS)
	await _frames()
	var screen: SettingsScreen = navigator.settings_screen()
	screen.theme_button(SettingsState.ThemeChoice.DARK).pressed.emit()
	await _frames()

	# Act
	screen.theme_button(SettingsState.ThemeChoice.LIGHT).pressed.emit()
	await _frames()

	# Assert
	assert_object(navigator.get_node(^"%Background").color).is_equal(_light.background)
	assert_object(screen.get_node(^"%Background").color).is_equal(_light.background)


func test_saved_dark_choice_applies_before_first_screen() -> void:
	# Arrange: a saved Dark choice
	var file: FileAccess = FileAccess.open(SETTINGS, FileAccess.WRITE)
	file.store_string("{\"version\": 1, \"language\": \"en\", \"theme\": \"dark\"}")
	file.close()

	# Act
	var navigator: MainNavigator = await _make()

	# Assert: the Learn page was colored dark from the start
	assert_object(navigator.path_screen().get_node(^"%Background").color).is_equal(_dark.background)
	assert_object(navigator.app_theme()).is_not_null()
