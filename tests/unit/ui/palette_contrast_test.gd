extends GdUnitTestSuite
## Contrast checks of the shipped palette (story 042), using the WCAG 2 contrast ratio.

## Smallest ratio for text, board digits and pencil marks.
const MIN_TEXT_RATIO: float = 4.5
## Smallest ratio for the focus ring against the fill it is drawn on.
const MIN_RING_RATIO: float = 3.0

## Text role -> every background role it can appear on.
const TEXT_PAIRS: Dictionary = {
	&"text": [&"background", &"surface"],
	&"title_text": [&"background", &"surface"],
	&"error_text": [&"background", &"surface"],
	&"success_text": [&"background", &"surface"],
	&"info_text": [&"background", &"surface"],
	&"muted_text": [&"background", &"surface", &"disabled"],
	&"on_header": [&"header"],
	&"on_primary": [&"primary", &"primary_pressed"],
	&"on_secondary": [&"secondary", &"surface"],
	&"on_completed": [&"completed"],
	&"on_disabled": [&"disabled"],
	&"on_candidate_mark": [&"candidate_mark"],
	&"digit_given": CELL_ROLES,
	&"digit_entry": CELL_ROLES,
	&"digit_marked": CELL_ROLES,
	&"note": CELL_ROLES,
	&"cell_letter": CELL_ROLES,
}
## Every background a board cell can have.
const CELL_ROLES: Array[StringName] = [&"cell", &"cell_given", &"cell_related",
		&"cell_selected", &"cell_highlight", &"cell_marked", &"cell_unit", &"cell_group_b"]
## Fills the focus ring is drawn on: buttons, the paste field and the pad cursor.
const FOCUSABLE_ROLES: Array[StringName] = [&"primary", &"secondary", &"completed", &"disabled",
		&"background"]


func test_palette_text_pairs_reach_minimum_contrast() -> void:
	# Arrange
	var palette: UiPalette = UiPalette.load_from(UiPalette.DEFAULT_PATH)
	var failures: Array[String] = []

	# Act
	for text_role: StringName in TEXT_PAIRS:
		for background_role: StringName in TEXT_PAIRS[text_role]:
			var ratio: float = _ratio(palette.get(text_role), palette.get(background_role))
			if ratio < MIN_TEXT_RATIO:
				failures.append("%s on %s: %.2f" % [text_role, background_role, ratio])

	# Assert
	assert_array(failures).is_empty()


func test_palette_focus_ring_stands_out_on_focusable_fills() -> void:
	# Arrange
	var palette: UiPalette = UiPalette.load_from(UiPalette.DEFAULT_PATH)
	var failures: Array[String] = []

	# Act
	for fill_role: StringName in FOCUSABLE_ROLES:
		var ratio: float = _ratio(palette.focus, palette.get(fill_role))
		if ratio < MIN_RING_RATIO:
			failures.append("focus on %s: %.2f" % [fill_role, ratio])

	# Assert
	assert_array(failures).is_empty()


func test_use_replacement_palette_becomes_current() -> void:
	# Arrange
	var replacement := UiPalette.new()

	# Act
	UiPalette.use(replacement)
	var during: UiPalette = UiPalette.current()
	UiPalette.use(null)
	var after: UiPalette = UiPalette.current()

	# Assert
	assert_object(during).is_same(replacement)
	assert_object(after).is_not_same(replacement)


# WCAG 2 contrast ratio of two opaque colors (1 to 21).
func _ratio(first: Color, second: Color) -> float:
	var a: float = first.srgb_to_linear().get_luminance()
	var b: float = second.srgb_to_linear().get_luminance()
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)
