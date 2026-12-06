extends GdUnitTestSuite
## Theme resolution and applying (story 044), with the device's dark mode injected.

var _system_dark: bool = false


func after_test() -> void:
	RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))  # AppTheme.apply sets it
	UiPalette.use(null)


func _theme(settings: SettingsState) -> AppTheme:
	return auto_free(AppTheme.new(settings, func() -> bool: return _system_dark))


func test_resolve_dark_follows_choice_and_system() -> void:
	# Arrange / Act / Assert
	assert_bool(AppTheme.resolve_dark(SettingsState.ThemeChoice.SYSTEM, true)).is_true()
	assert_bool(AppTheme.resolve_dark(SettingsState.ThemeChoice.SYSTEM, false)).is_false()
	assert_bool(AppTheme.resolve_dark(SettingsState.ThemeChoice.LIGHT, true)).is_false()
	assert_bool(AppTheme.resolve_dark(SettingsState.ThemeChoice.LIGHT, false)).is_false()
	assert_bool(AppTheme.resolve_dark(SettingsState.ThemeChoice.DARK, true)).is_true()
	assert_bool(AppTheme.resolve_dark(SettingsState.ThemeChoice.DARK, false)).is_true()


func test_apply_uses_palette_for_choice(choice: SettingsState.ThemeChoice, system_dark: bool, dark_expected: bool, test_parameters := [
		[SettingsState.ThemeChoice.SYSTEM, true, true], [SettingsState.ThemeChoice.SYSTEM, false, false],
		[SettingsState.ThemeChoice.LIGHT, true, false], [SettingsState.ThemeChoice.DARK, false, true]]) -> void:
	# Arrange
	var settings := SettingsState.new()
	settings.theme = choice
	_system_dark = system_dark
	var expected: Color = UiPalette.load_from(UiPalette.DARK_PATH if dark_expected else UiPalette.LIGHT_PATH).background

	# Act
	_theme(settings).apply()

	# Assert
	assert_object(UiPalette.current().background).is_equal(expected)


func test_choice_change_applies_at_once() -> void:
	# Arrange
	var settings := SettingsState.new()
	var app_theme: AppTheme = _theme(settings)
	app_theme.apply()
	var dark_background: Color = UiPalette.load_from(UiPalette.DARK_PATH).background

	# Act
	settings.set_theme(SettingsState.ThemeChoice.DARK)

	# Assert
	assert_object(UiPalette.current().background).is_equal(dark_background)


func test_system_theme_rechecked_when_app_regains_focus() -> void:
	# Arrange
	var app_theme: AppTheme = _theme(SettingsState.new())
	app_theme.apply()
	var dark_background: Color = UiPalette.load_from(UiPalette.DARK_PATH).background

	# Act: the device went dark while the app was away
	_system_dark = true
	app_theme.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)

	# Assert
	assert_object(UiPalette.current().background).is_equal(dark_background)
