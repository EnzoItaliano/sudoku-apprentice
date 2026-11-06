class_name GlyphTemplates
extends RefCounted
## Digit templates for [DigitReader], drawn at run time from fonts instead of trained or
## shipped as data: the app's own font (regular and emboldened, as the board draws its
## givens) plus the platform's serif, sans-serif and monospace fonts, so printed
## puzzles in the usual typefaces match. No training step and no weights file.
##
## Glyphs are rasterised with the [TextServer] (no scene, window or renderer needed),
## placed on a cell-sized canvas and passed through the same ink-finding steps as a
## photographed cell, so a template and a cell are comparable.
##
## Example:
## [codeblock]
## var templates: GlyphTemplates = GlyphTemplates.shared()
## var reader := DigitReader.new(templates)
## [/codeblock]

## Pixel size glyphs are rasterised at.
const RENDER_SIZE: int = 64
## Height of the digit on the template canvas, in pixels (about the share of a cell
## interior a printed digit fills).
const GLYPH_HEIGHT: int = 22
## Embolden strength of the bold variant (matches the board's given digits).
const BOLD_EMBOLDEN: float = 0.8
## Platform font families added next to the app font.
const SYSTEM_FAMILIES: Array[String] = ["serif", "sans-serif", "monospace"]
## Pixel coverage below this (0..255) is not part of the glyph when cropping.
const COVERAGE_CUTOFF: int = 16

static var _shared: GlyphTemplates
static var _lock := Mutex.new()

## [constant DigitReader.NORM] squared values per template, zero mean and unit length.
var vectors: PackedFloat32Array = PackedFloat32Array()
## The digit (1-9) each template stands for.
var digits: PackedInt32Array = PackedInt32Array()


## The templates of [method default_fonts], built once and then reused. Safe to call
## from a worker thread.
static func shared() -> GlyphTemplates:
	_lock.lock()
	if _shared == null:
		_shared = from_fonts(default_fonts())
		if OS.is_debug_build():
			print("GlyphTemplates: %d templates built" % _shared.digits.size())
	_lock.unlock()
	return _shared


## The fonts [method shared] draws from.
static func default_fonts() -> Array[Font]:
	var bases: Array[Font] = [ThemeDB.fallback_font]
	for family: String in SYSTEM_FAMILIES:
		var system := SystemFont.new()
		system.font_names = PackedStringArray([family])
		bases.append(system)
	var fonts: Array[Font] = []
	for base: Font in bases:
		fonts.append(base)
		var bold := FontVariation.new()
		bold.base_font = base
		bold.variation_embolden = BOLD_EMBOLDEN
		fonts.append(bold)
	return fonts


## Builds templates for digits 1-9 from each of [param fonts]. A font that cannot draw
## a digit is skipped for that digit.
static func from_fonts(fonts: Array[Font]) -> GlyphTemplates:
	var result := GlyphTemplates.new()
	for font: Font in fonts:
		for digit: int in range(1, 10):
			var coverage: Image = _render_digit(font, digit)
			if coverage == null:
				continue
			var vector: PackedFloat32Array = DigitReader.glyph_vector(_on_cell_canvas(coverage))
			if vector.is_empty():
				continue
			result.vectors.append_array(DigitReader.unit_vector(vector))
			result.digits.append(digit)
	return result


# The coverage (0..255, L8) of [param digit] cropped to its ink, or null.
static func _render_digit(font: Font, digit: int) -> Image:
	var server: TextServer = TextServerManager.get_primary_interface()
	var size := Vector2i(RENDER_SIZE, 0)
	for rid: RID in font.get_rids():
		var glyph: int = server.font_get_glyph_index(rid, RENDER_SIZE, "0".unicode_at(0) + digit, 0)
		if glyph == 0:
			continue
		server.font_render_glyph(rid, size, glyph)
		var sheet: Image = server.font_get_texture_image(rid, size, server.font_get_glyph_texture_idx(rid, size, glyph))
		var uv: Rect2i = Rect2i(server.font_get_glyph_uv_rect(rid, size, glyph))
		if sheet == null or uv.size.x < 1 or uv.size.y < 1:
			continue
		var coverage: Image = _alpha_of(sheet.get_region(uv.intersection(Rect2i(Vector2i.ZERO, sheet.get_size()))))
		if coverage != null:
			return coverage
	return null


# The coverage channel of a glyph-sheet region as an L8 image, cropped to pixels
# above COVERAGE_CUTOFF. Null when the format is unknown or nothing is drawn.
static func _alpha_of(region: Image) -> Image:
	var step: int = 0
	var offset: int = 0
	match region.get_format():
		Image.FORMAT_L8:
			step = 1
		Image.FORMAT_LA8:
			step = 2
			offset = 1
		Image.FORMAT_RGBA8:
			step = 4
			offset = 3
		_:
			return null
	var w: int = region.get_width()
	var h: int = region.get_height()
	var data: PackedByteArray = region.get_data()
	var plain := PackedByteArray()
	plain.resize(w * h)
	for i: int in w * h:
		plain[i] = data[i * step + offset]
	var image: Image = Image.create_from_data(w, h, false, Image.FORMAT_L8, plain)
	var used: Rect2i = Rect2i()
	for y: int in h:
		for x: int in w:
			if plain[y * w + x] >= COVERAGE_CUTOFF:
				used = Rect2i(x, y, 1, 1) if used.size == Vector2i.ZERO else used.expand(Vector2i(x, y))
	if used.size == Vector2i.ZERO:
		return null
	return image.get_region(Rect2i(used.position, used.size + Vector2i.ONE).intersection(Rect2i(0, 0, w, h)))


# A CELL x CELL paper-coloured canvas with the glyph, dark on light, centred and scaled
# to GLYPH_HEIGHT (narrower if it would not fit the interior).
static func _on_cell_canvas(coverage: Image) -> PackedByteArray:
	var scale: float = minf(float(GLYPH_HEIGHT) / coverage.get_height(),
			float(DigitReader.INNER - 2) / coverage.get_width())
	var glyph: Image = coverage.duplicate()
	glyph.resize(maxi(roundi(coverage.get_width() * scale), 1), maxi(roundi(coverage.get_height() * scale), 1),
			Image.INTERPOLATE_BILINEAR)
	var canvas := PackedByteArray()
	canvas.resize(DigitReader.CELL * DigitReader.CELL)
	canvas.fill(255)
	var data: PackedByteArray = glyph.get_data()
	var off_x: int = (DigitReader.CELL - glyph.get_width()) / 2
	var off_y: int = (DigitReader.CELL - glyph.get_height()) / 2
	for y: int in glyph.get_height():
		for x: int in glyph.get_width():
			canvas[(off_y + y) * DigitReader.CELL + off_x + x] = 255 - data[y * glyph.get_width() + x]
	return canvas
