class_name AppTheme
extends Node
## Applies the player's theme choice (story 044): picks the light or dark [UiPalette]
## from [member SettingsState.theme] and, for [constant SettingsState.ThemeChoice.SYSTEM], from
## the device's dark mode. Alive screens re-color themselves through [method UiPalette.watch].
##
## Re-applies when the choice changes, when the device reports a theme change (Android:
## [method DisplayServer.set_system_theme_change_callback], checked on a real phone for
## story 044) and, as a fallback, when the app regains focus or resumes. Where the device
## has no dark mode (desktop, web), System is Light unless the device reports dark.
##
## Example:
## [codeblock]
## var app_theme := AppTheme.new(settings)
## app_theme.apply()  # before the first screen is created
## add_child(app_theme)  # starts following the device
## settings.set_theme(SettingsState.ThemeChoice.DARK)  # applied at once
## [/codeblock]

var _settings: SettingsState
var _system_dark: Callable
var _palettes: Dictionary = {}
## Instance id of the AppTheme whose device callback is registered (0: none). The engine
## keeps one callback, so only the instance that set it clears it.
static var _callback_owner: int = 0

var _injected: bool = false


## Follows [param settings] (null: System). [param system_dark] returns true when the
## device is in dark mode (default [method device_is_dark]); inject it in tests. With an
## injected query the device's change callback is not registered.
func _init(settings: SettingsState = null, system_dark: Callable = Callable()) -> void:
	_settings = settings
	_injected = system_dark.is_valid()
	_system_dark = system_dark if _injected else device_is_dark
	if _settings != null:
		_settings.theme_changed.connect(_on_choice_changed)


## True when [param choice] with the device in dark mode ([param system_dark]) means dark.
static func resolve_dark(choice: SettingsState.ThemeChoice, system_dark: bool) -> bool:
	match choice:
		SettingsState.ThemeChoice.LIGHT:
			return false
		SettingsState.ThemeChoice.DARK:
			return true
		_:
			return system_dark


## True when the device reports dark mode; false where it has none.
static func device_is_dark() -> bool:
	return DisplayServer.is_dark_mode_supported() and DisplayServer.is_dark_mode()


## True when the dark palette is the one to show now.
func is_dark() -> bool:
	var choice: SettingsState.ThemeChoice = _settings.theme if _settings != null else SettingsState.ThemeChoice.SYSTEM
	return resolve_dark(choice, choice == SettingsState.ThemeChoice.SYSTEM and bool(_system_dark.call()))


## Makes the palette for [method is_dark] the one in use (alive screens re-color) and
## sets the window's clear color to its background, so no other color shows behind it.
## Keeps the current palette when the file cannot be loaded.
func apply() -> void:
	var dark: bool = is_dark()
	if not _palettes.has(dark):
		var loaded: UiPalette = UiPalette.load_from(UiPalette.DARK_PATH if dark else UiPalette.LIGHT_PATH)
		if loaded == null:
			return
		_palettes[dark] = loaded
	var palette: UiPalette = _palettes[dark]
	UiPalette.use(palette)
	RenderingServer.set_default_clear_color(palette.background)


func _enter_tree() -> void:
	# Only the device query listens to the device; an injected one is a test.
	if not _injected and DisplayServer.is_dark_mode_supported():
		DisplayServer.set_system_theme_change_callback(_on_system_theme_changed)
		_callback_owner = get_instance_id()


func _exit_tree() -> void:
	if _callback_owner == get_instance_id():
		DisplayServer.set_system_theme_change_callback(Callable())
		_callback_owner = 0


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN or what == NOTIFICATION_APPLICATION_RESUMED:
		apply()


func _on_choice_changed(_choice: SettingsState.ThemeChoice) -> void:
	apply()


# The engine may call this outside the main loop's normal flow: apply on the next idle step.
func _on_system_theme_changed() -> void:
	apply.call_deferred()
