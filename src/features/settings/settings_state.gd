class_name SettingsState
extends RefCounted
## Player settings: the display language (story 019) and the color theme (story 044) and the interface size (story 046). Kept apart from
## [ProgressState] so a settings bug can never touch progress. Not thread-safe.
##
## Example:
## [codeblock]
## var settings := SettingsState.new(["en", "pt_BR"])
## settings.language_changed.connect(func(code: String) -> void: print(code))
## settings.set_language("pt_BR")  # false and no change for an unsupported code
## settings.set_theme(SettingsState.ThemeChoice.DARK)
## [/codeblock]

## Emitted after [method set_language] switched to a different supported language.
signal language_changed(code: String)
## Emitted after [method set_theme] switched to a different theme choice.
signal theme_changed(choice: ThemeChoice)
## Emitted after [method set_text_size] switched to a different size.
signal text_size_changed(size: TextSize)

## The player's theme choice. SYSTEM follows the device's light or dark setting.
enum ThemeChoice { SYSTEM, LIGHT, DARK }

## Saved name of each [enum ThemeChoice] value, in enum order.
const THEME_NAMES: Array[String] = ["system", "light", "dark"]

## How big the whole interface is drawn (story 046). NORMAL is the original size.
enum TextSize { NORMAL, LARGE, LARGER, LARGEST }

## Saved name of each [enum TextSize] value, in enum order.
const TEXT_SIZE_NAMES: Array[String] = ["normal", "large", "larger", "largest"]

## Scale of the whole interface for each [enum TextSize] value, in enum order.
const TEXT_SIZE_SCALES: Array[float] = [1.0, 1.15, 1.3, 1.5]

## Language used when nothing valid is saved and the system language is unsupported.
const DEFAULT_LANGUAGE: String = "en"

## The active language code (always one of the supported codes).
var language: String = DEFAULT_LANGUAGE
## The theme choice; read it, change it with [method set_theme].
var theme: ThemeChoice = ThemeChoice.SYSTEM
## The interface size; read it, change it with [method set_text_size].
var text_size: TextSize = TextSize.NORMAL

var _supported: Array[String] = []


## Creates a state for the [param supported] language codes (from the languages data file).
func _init(supported: Array[String] = [DEFAULT_LANGUAGE]) -> void:
	_supported = supported.duplicate()


## The supported language codes.
func supported_languages() -> Array[String]:
	return _supported.duplicate()


## True when [param code] is a supported language code.
func is_supported(code: String) -> bool:
	return _supported.has(code)


## Switches to [param code], applies it to [TranslationServer] and emits
## [signal language_changed]. Returns false and changes nothing for an unsupported code.
## Setting the current language again applies it but emits nothing.
func set_language(code: String) -> bool:
	if not is_supported(code):
		return false
	var changed: bool = code != language
	language = code
	apply()
	if changed:
		language_changed.emit(code)
	return true


## Switches the theme choice to [param value] and emits [signal theme_changed] when it
## differs from the current one. Applying the colors is up to whoever listens.
func set_theme(value: ThemeChoice) -> void:
	if value == theme:
		return
	theme = value
	theme_changed.emit(value)


## Switches the interface size to [param value] and emits [signal text_size_changed] when it
## differs from the current one. Applying the scale is up to whoever listens.
func set_text_size(value: TextSize) -> void:
	if value == text_size:
		return
	text_size = value
	text_size_changed.emit(value)


## The scale of the whole interface for the current [member text_size] (1.0 = original).
func text_scale() -> float:
	return TEXT_SIZE_SCALES[text_size]


## The [enum TextSize] saved as [param saved_name], or -1 when the name is not one of
## [constant TEXT_SIZE_NAMES].
static func text_size_from_name(saved_name: String) -> int:
	return TEXT_SIZE_NAMES.find(saved_name)


## The [enum ThemeChoice] saved as [param saved_name], or -1 when the name is not one of
## [constant THEME_NAMES].
static func theme_from_name(saved_name: String) -> int:
	return THEME_NAMES.find(saved_name)


## Applies [member language] to [TranslationServer]. Call once at startup before the
## first screen is shown. Missing catalogue entries fall back to the English text.
func apply() -> void:
	TranslationServer.set_locale(language)


## Plain JSON-safe snapshot.
func to_dict() -> Dictionary:
	return {"language": language, "theme": THEME_NAMES[theme], "text_size": TEXT_SIZE_NAMES[text_size]}
