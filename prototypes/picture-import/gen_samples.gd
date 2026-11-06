extends Node
## PROTOTYPE - NOT FOR PRODUCTION (story 028). Writes assets/glyphs.png, samples/*.png|jpg
## and samples/manifest.json. Windowed: rendering must be real. Depends on src/, so it
## stays out of the Android bench project. Args after "--": --step=glyphs|samples|all

const BASE: String = "res://prototypes/picture-import/"
const TECHNIQUES: PackedStringArray = ["naked_single", "hidden_single", "naked_pair", "pointing_pair", "hidden_pair",
	"naked_triple", "x_wing", "xy_wing", "simple_chains", "swordfish"]
# Fonts the templates and the classifier know. "" = the app's font; "bold" as the app embolds givens.
const GLYPH_FONTS: PackedStringArray = ["", "bold",
	"/usr/share/fonts/liberation/LiberationSans-Regular.ttf", "/usr/share/fonts/liberation/LiberationSans-Bold.ttf",
	"/usr/share/fonts/liberation/LiberationSerif-Regular.ttf", "/usr/share/fonts/liberation/LiberationSerif-Bold.ttf",
	"/usr/share/fonts/TTF/DejaVuSans.ttf", "/usr/share/fonts/TTF/DejaVuSerif.ttf"]
# Fonts NOT in the list above, for the synthetic print boards.
const TUNE_PRINT_FONT: String = "/usr/share/fonts/noto/NotoSerif-Regular.ttf"
const HOLDOUT_PRINT_FONTS: PackedStringArray = ["/usr/share/fonts/Adwaita/AdwaitaSans-Regular.ttf",
	"/usr/share/fonts/cantarell/Cantarell-VF.otf", "/usr/share/fonts/liberation/LiberationMono-Regular.ttf"]
const GLYPH_SIDE: int = 144


class GlyphSheet extends Control:
	var fonts: Array[Font] = []

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
		for row: int in fonts.size():
			for d: int in 9:
				var font: Font = fonts[row]
				var font_size: int = GLYPH_SIDE * 3 / 4
				var at: Vector2 = Vector2(d * GLYPH_SIDE, row * GLYPH_SIDE + (GLYPH_SIDE + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)
				draw_string(font, at, str(d + 1), HORIZONTAL_ALIGNMENT_CENTER, GLYPH_SIDE, font_size, Color.BLACK)


class PrintBoard extends Control:
	var font: Font
	var puzzle: String = ""

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.98, 0.98, 0.96))
		var side: float = size.x * 0.86
		var origin: Vector2 = Vector2(size.x * 0.07, size.y * 0.16)
		var cell: float = side / 9.0
		draw_string(font, Vector2(origin.x, size.y * 0.1), "Sudoku - medium - No. 142", HORIZONTAL_ALIGNMENT_LEFT, -1, int(cell * 0.45), Color.BLACK)
		draw_string(font, Vector2(origin.x, origin.y + side + cell), "Fill the grid so that every row, column and box holds 1 to 9.", HORIZONTAL_ALIGNMENT_LEFT, -1, int(cell * 0.25), Color.BLACK)
		for i: int in 10:
			var w: float = 3.5 if i % 3 == 0 else 1.0
			var at: float = i * cell
			draw_line(origin + Vector2(at, 0), origin + Vector2(at, side), Color.BLACK, w)
			draw_line(origin + Vector2(0, at), origin + Vector2(side, at), Color.BLACK, w)
		var font_size: int = int(cell * 0.68)
		for i: int in 81:
			if puzzle[i] != ".":
				var at: Vector2 = origin + Vector2(i % 9 * cell, i / 9 * cell + (cell + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0)
				draw_string(font, at, puzzle[i], HORIZONTAL_ALIGNMENT_CENTER, cell, font_size, Color.BLACK)


var _rng := RandomNumberGenerator.new()
var _pool: Array[String] = []
var _entries: Array = []


func _ready() -> void:
	var step: String = "all"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--step="):
			step = arg.trim_prefix("--step=")
	_rng.seed = 2028
	if step == "glyphs" or step == "all":
		await _make_glyphs()
	if step == "samples" or step == "all":
		_load_pool()
		await _make_clean()
		await _make_print()
		await _make_degraded()
		await _make_harsh()
		await _make_fresh()
		var f: FileAccess = FileAccess.open(BASE + "samples/manifest.json", FileAccess.WRITE)
		f.store_string(JSON.stringify({"samples": _entries}, "\t"))
		f.close()
		print("manifest entries: ", _entries.size())
	get_tree().quit()


func _load_pool() -> void:
	var by_technique: Array = []
	for t: String in TECHNIQUES:
		by_technique.append(JSON.parse_string(FileAccess.get_file_as_string("res://src/data/puzzles/%s.json" % t))["puzzles"])
	for i: int in 20:
		for puzzles: Array in by_technique:
			_pool.append(puzzles[i]["givens"])


func _take_puzzle() -> String:
	return _pool.pop_front()


func _render(node: Control, pixels: Vector2i, logical: Vector2i) -> Image:
	var vp := SubViewport.new()
	vp.size = pixels
	vp.size_2d_override = logical
	vp.size_2d_override_stretch = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	vp.queue_free()
	img.convert(Image.FORMAT_RGB8)
	return img


func _make_glyphs() -> void:
	var sheet := GlyphSheet.new()
	for path: String in GLYPH_FONTS:
		sheet.fonts.append(_font(path))
	var pixels := Vector2i(9 * GLYPH_SIDE, GLYPH_FONTS.size() * GLYPH_SIDE)
	var img: Image = await _render(sheet, pixels, pixels)
	img.convert(Image.FORMAT_L8)
	img.save_png(BASE + "assets/glyphs.png")
	print("glyphs: ", GLYPH_FONTS.size(), " fonts")


func _font(path: String) -> Font:
	if path == "":
		return ThemeDB.fallback_font
	if path == "bold":
		var bold := FontVariation.new()
		bold.base_font = ThemeDB.fallback_font
		bold.variation_embolden = 0.8
		return bold
	var font := FontFile.new()
	var err: Error = font.load_dynamic_font(path)
	assert(err == OK, path)
	return font


func _app_board(puzzle: String, pixels: Vector2i, select: int) -> Image:
	var view: Control = (load("res://src/ui/board/board_view.tscn") as PackedScene).instantiate()
	var logical := Vector2i(540, roundi(540.0 * pixels.y / pixels.x))
	var vp_ready: Callable = func() -> void:
		view.set_board(BoardState.from_string(puzzle))
		if select >= 0:
			view.select_cell(select)
	view.ready.connect(vp_ready)
	return await _render(view, pixels, logical)


func _print_board(puzzle: String, font_path: String) -> Image:
	var board := PrintBoard.new()
	board.font = _font(font_path)
	board.puzzle = puzzle
	var pixels := Vector2i(900, 1200)
	return await _render(board, pixels, pixels)


func _add(file: String, puzzle: String, category: String, split: String, notes: String) -> void:
	_entries.append({"file": file, "answer": puzzle, "category": category, "split": split, "notes": notes})
	print(file, " [", category, "/", split, "] ", notes)


func _make_clean() -> void:
	var specs: Array = [
		[Vector2i(540, 960), -1, "tune"], [Vector2i(360, 640), -1, "tune"], [Vector2i(1080, 1920), 40, "tune"],
		[Vector2i(540, 960), -1, "holdout"], [Vector2i(540, 960), 10, "holdout"], [Vector2i(360, 640), 70, "holdout"],
		[Vector2i(720, 1280), -1, "holdout"], [Vector2i(720, 1280), 30, "holdout"], [Vector2i(1080, 2400), -1, "holdout"],
		[Vector2i(1080, 1920), -1, "holdout"], [Vector2i(800, 1280), 54, "holdout"], [Vector2i(1200, 1600), -1, "holdout"]]
	for i: int in specs.size():
		var spec: Array = specs[i]
		var puzzle: String = _take_puzzle()
		var img: Image = await _app_board(puzzle, spec[0], spec[1])
		var file: String = "clean-%02d.png" % (i + 1)
		img.save_png(BASE + "samples/" + file)
		_add(file, puzzle, "clean", spec[2], "app board %dx%d%s" % [spec[0].x, spec[0].y, ", cell selected" if spec[1] >= 0 else ""])


func _make_print() -> void:
	var fonts: Array = [[TUNE_PRINT_FONT, "tune"], [HOLDOUT_PRINT_FONTS[0], "holdout"], [HOLDOUT_PRINT_FONTS[1], "holdout"], [HOLDOUT_PRINT_FONTS[2], "holdout"]]
	for i: int in fonts.size():
		var puzzle: String = _take_puzzle()
		var img: Image = await _print_board(puzzle, fonts[i][0])
		var file: String = "synthetic-print-%02d.png" % (i + 1)
		img.save_png(BASE + "samples/" + file)
		_add(file, puzzle, "synthetic-print", fonts[i][1], fonts[i][0].get_file())


## Six kinds of damage, four pictures each. The first of each kind (tuning font, print
## board) is the tune split; the others are held out: two print boards in held-out fonts
## and one app board.
func _make_degraded() -> void:
	for kind: String in ["rotated", "perspective", "light", "blur", "noise", "combo"]:
		for i: int in 4:
			var puzzle: String = _take_puzzle()
			var split: String = "tune" if i == 0 else "holdout"
			var source: Image
			var origin: String
			if i == 1 or i == 3:
				var font_path: String = HOLDOUT_PRINT_FONTS[i / 2]
				source = await _print_board(puzzle, font_path)
				origin = "print " + font_path.get_file()
			elif i == 0:
				source = await _print_board(puzzle, TUNE_PRINT_FONT)
				origin = "print " + TUNE_PRINT_FONT.get_file()
			else:
				source = await _app_board(puzzle, Vector2i(720, 1280), -1)
				origin = "app board"
			var notes: String = _damage(source, kind)
			var file: String = "synthetic-%s-%02d.jpg" % [kind, i + 1]
			(_last as Image).save_jpg(BASE + "samples/" + file, 0.85)
			_add(file, puzzle, "synthetic-" + kind, split, origin + "; " + notes)


## Damage heavy enough that failures are expected: without any, a benchmark says nothing
## about whether wrong cells get flagged. Three pictures per kind, the first for tuning.
func _make_harsh() -> void:
	for kind: String in ["lowres", "heavyblur", "heavynoise", "steep", "smudge"]:
		for i: int in 3:
			var puzzle: String = _take_puzzle()
			var split: String = "tune" if i == 0 else "holdout"
			var source: Image
			var origin: String
			if i == 2:
				source = await _app_board(puzzle, Vector2i(720, 1280), -1)
				origin = "app board"
			else:
				var font_path: String = TUNE_PRINT_FONT if i == 0 else HOLDOUT_PRINT_FONTS[0]
				source = await _print_board(puzzle, font_path)
				origin = "print " + font_path.get_file()
			var notes: String = _damage(source, kind)
			var file: String = "synthetic-harsh-%s-%02d.jpg" % [kind, i + 1]
			(_last as Image).save_jpg(BASE + "samples/" + file, 0.85)
			_add(file, puzzle, "synthetic-harsh", split, origin + "; " + notes)


## Second held-out set, generated only after every threshold and check was frozen; no
## change was made after reading it (split "holdout2"). New sizes, new fonts, new puzzles.
func _make_fresh() -> void:
	var sizes: Array = [[Vector2i(480, 854), -1], [Vector2i(600, 1024), 20], [Vector2i(640, 1136), -1],
		[Vector2i(1080, 2340), 60], [Vector2i(1440, 2560), -1], [Vector2i(900, 1600), 44]]
	for i: int in sizes.size():
		var puzzle: String = _take_puzzle()
		var img: Image = await _app_board(puzzle, sizes[i][0], sizes[i][1])
		var file: String = "clean-%02d.png" % (i + 13)
		img.save_png(BASE + "samples/" + file)
		_add(file, puzzle, "clean", "holdout2", "app board %dx%d%s" % [sizes[i][0].x, sizes[i][0].y, ", cell selected" if sizes[i][1] >= 0 else ""])
	var bold_sans: String = "/usr/share/fonts/noto/NotoSans-Bold.ttf"
	var bold_serif: String = "/usr/share/fonts/noto/NotoSerif-Bold.ttf"
	var odd: String = "/usr/share/fonts/TTF/FantasqueSansMNerdFontMono-Regular.ttf"
	for i: int in 3:
		var puzzle: String = _take_puzzle()
		var font_path: String = [bold_sans, bold_serif, odd][i]
		var img: Image = await _print_board(puzzle, font_path)
		var file: String = "synthetic-print-%02d.png" % (i + 5)
		img.save_png(BASE + "samples/" + file)
		_add(file, puzzle, "synthetic-print", "holdout2", font_path.get_file())
	var damaged: Array = [["combo", bold_sans, "synthetic-combo-05.jpg", "synthetic-combo"], ["combo", odd, "synthetic-combo-06.jpg", "synthetic-combo"],
		["perspective", "", "synthetic-perspective-05.jpg", "synthetic-perspective"], ["light", bold_serif, "synthetic-light-05.jpg", "synthetic-light"],
		["rotated", odd, "synthetic-rotated-05.jpg", "synthetic-rotated"], ["smudge", bold_sans, "synthetic-harsh-smudge-04.jpg", "synthetic-harsh"]]
	for spec: Array in damaged:
		var puzzle: String = _take_puzzle()
		var source: Image
		if spec[1] == "":
			source = await _app_board(puzzle, Vector2i(720, 1280), -1)
		else:
			source = await _print_board(puzzle, spec[1])
		var notes: String = _damage(source, spec[0])
		(_last as Image).save_jpg(BASE + "samples/" + spec[2], 0.85)
		_add(spec[2], puzzle, spec[3], "holdout2", ("app board" if spec[1] == "" else "print " + (spec[1] as String).get_file()) + "; " + notes)


var _last: Image


func _damage(src: Image, kind: String) -> String:
	var notes: String = ""
	match kind:
		"rotated":
			var angle: float = _rng.randf_range(3.0, 12.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			_last = _warp_onto_table(src, _rotated_quad(src, angle))
			notes = "rotated %.1f deg" % angle
		"perspective":
			var jitter: float = _rng.randf_range(0.04, 0.09)
			_last = _warp_onto_table(src, _jittered_quad(src, jitter))
			notes = "corners moved up to %.0f%%" % (jitter * 100.0)
		"light":
			_last = src.duplicate()
			notes = _uneven_light(_last, _rng.randf_range(0.35, 0.55))
		"blur":
			_last = src.duplicate()
			var factor: float = _rng.randf_range(1.8, 3.0)
			_blur(_last, factor)
			notes = "blur factor %.1f" % factor
		"noise":
			_last = src.duplicate()
			var sigma: float = _rng.randf_range(8.0, 20.0)
			_noise(_last, sigma)
			notes = "gaussian noise sigma %.0f" % sigma
		"combo":
			var jitter: float = _rng.randf_range(0.02, 0.05)
			_last = _warp_onto_table(src, _jittered_quad(src, jitter))
			var light_note: String = _uneven_light(_last, _rng.randf_range(0.5, 0.7))
			_blur(_last, 1.5)
			_noise(_last, 6.0)
			notes = "corners up to %.0f%%, %s, blur 1.5, noise 6" % [jitter * 100.0, light_note]
		"smudge":
			_last = src.duplicate()
			_smudge(_last)
			notes = "glare patches and pen strokes"
		"lowres":
			var factor: float = _rng.randf_range(0.2, 0.3)
			_last = src.duplicate()
			_last.resize(roundi(src.get_width() * factor), roundi(src.get_height() * factor), Image.INTERPOLATE_BILINEAR)
			notes = "scaled to %.0f%%" % (factor * 100.0)
		"heavyblur":
			_last = src.duplicate()
			var factor: float = _rng.randf_range(3.5, 5.0)
			_blur(_last, factor)
			notes = "blur factor %.1f" % factor
		"heavynoise":
			_last = src.duplicate()
			var sigma: float = _rng.randf_range(28.0, 45.0)
			_noise(_last, sigma)
			notes = "gaussian noise sigma %.0f" % sigma
		"steep":
			var angle: float = _rng.randf_range(15.0, 28.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			var jitter: float = _rng.randf_range(0.06, 0.1)
			var quad: Array[Vector2] = _rotated_quad(src, angle, 0.8)
			for k: int in 4:
				quad[k] += Vector2(_rng.randf_range(-jitter, jitter) * src.get_width(), _rng.randf_range(-jitter, jitter) * src.get_height())
			_last = _warp_onto_table(src, quad)
			notes = "rotated %.1f deg, scale 0.8, corners moved up to %.0f%%" % [angle, jitter * 100.0]
	return notes


func _rotated_quad(src: Image, degrees: float, scale: float = 1.0) -> Array[Vector2]:
	var w: float = src.get_width()
	var h: float = src.get_height()
	var centre := Vector2(w, h) * 0.6
	var out: Array[Vector2] = []
	for p: Vector2 in [Vector2(-w, -h), Vector2(w, -h), Vector2(w, h), Vector2(-w, h)]:
		out.append(centre + (p * 0.5 * scale).rotated(deg_to_rad(degrees)))
	return out


func _jittered_quad(src: Image, jitter: float) -> Array[Vector2]:
	var w: float = src.get_width()
	var h: float = src.get_height()
	var out: Array[Vector2] = []
	for p: Vector2 in [Vector2(0.1, 0.1), Vector2(1.1, 0.1), Vector2(1.1, 1.1), Vector2(0.1, 1.1)]:
		out.append(Vector2(p.x * w, p.y * h) + Vector2(_rng.randf_range(-jitter, jitter) * w, _rng.randf_range(-jitter, jitter) * h))
	return out


## Draws the whole picture at quad on a dark table. Output is 1.2 x the source size.
func _warp_onto_table(src: Image, q: Array[Vector2]) -> Image:
	var sw: int = src.get_width()
	var sh: int = src.get_height()
	var w: int = roundi(sw * 1.2)
	var h: int = roundi(sh * 1.2)
	var inverse: Array[float] = _quad_to_unit(q)
	var data: PackedByteArray = src.get_data()
	var out: PackedByteArray = PackedByteArray()
	out.resize(w * h * 3)
	for y: int in h:
		for x: int in w:
			var z: float = inverse[6] * x + inverse[7] * y + inverse[8]
			var u: float = (inverse[0] * x + inverse[1] * y + inverse[2]) / z
			var v: float = (inverse[3] * x + inverse[4] * y + inverse[5]) / z
			var o: int = (y * w + x) * 3
			if u < 0.0 or v < 0.0 or u >= 1.0 or v >= 1.0:
				out[o] = 74
				out[o + 1] = 60
				out[o + 2] = 48
				continue
			var fx: float = u * (sw - 1)
			var fy: float = v * (sh - 1)
			var ix: int = int(fx)
			var iy: int = int(fy)
			fx -= ix
			fy -= iy
			var p: int = (iy * sw + ix) * 3
			var right: int = 3 if ix < sw - 1 else 0
			var down: int = sw * 3 if iy < sh - 1 else 0
			for c: int in 3:
				var top: float = data[p + c] + (data[p + right + c] - data[p + c]) * fx
				var bot: float = data[p + down + c] + (data[p + down + right + c] - data[p + down + c]) * fx
				out[o + c] = int(top + (bot - top) * fy)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGB8, out)


## 3x3 homography (row-major) taking picture points inside q to the unit square.
func _quad_to_unit(q: Array[Vector2]) -> Array[float]:
	var dx1: float = q[1].x - q[2].x
	var dx2: float = q[3].x - q[2].x
	var sx: float = q[0].x - q[1].x + q[2].x - q[3].x
	var dy1: float = q[1].y - q[2].y
	var dy2: float = q[3].y - q[2].y
	var sy: float = q[0].y - q[1].y + q[2].y - q[3].y
	var den: float = dx1 * dy2 - dx2 * dy1
	var g: float = (sx * dy2 - dx2 * sy) / den
	var h: float = (dx1 * sy - sx * dy1) / den
	var a: float = q[1].x - q[0].x + g * q[1].x
	var b: float = q[3].x - q[0].x + h * q[3].x
	var c: float = q[0].x
	var d: float = q[1].y - q[0].y + g * q[1].y
	var e: float = q[3].y - q[0].y + h * q[3].y
	var f: float = q[0].y
	# Adjugate of [a b c; d e f; g h 1].
	return [e - f * h, c * h - b, b * f - c * e,
		f * g - d, a - c * g, c * d - a * f,
		d * h - e * g, b * g - a * h, a * e - b * d]


func _uneven_light(img: Image, darkest: float) -> String:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var angle: float = _rng.randf_range(0.0, TAU)
	var dir := Vector2(cos(angle), sin(angle))
	var edge: float = _rng.randf_range(0.35, 0.65)
	var data: PackedByteArray = img.get_data()
	var diag: float = float(w + h)
	for y: int in h:
		for x: int in w:
			var along: float = (dir.x * (x - w * 0.5) + dir.y * (y - h * 0.5)) / diag + 0.5
			# Soft-edged shadow on one side, gentle slope across the picture.
			var s: float = clampf((along - edge) / 0.12 + 0.5, 0.0, 1.0)
			var light: float = (darkest + (1.0 - darkest) * s) * (0.88 + 0.12 * along)
			var o: int = (y * w + x) * 3
			data[o] = int(data[o] * light)
			data[o + 1] = int(data[o + 1] * light)
			data[o + 2] = int(data[o + 2] * light)
	img.set_data(w, h, false, Image.FORMAT_RGB8, data)
	return "shadow down to %.0f%%" % (darkest * 100.0)


func _blur(img: Image, factor: float) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	img.resize(roundi(w / factor), roundi(h / factor), Image.INTERPOLATE_BILINEAR)
	img.resize(w, h, Image.INTERPOLATE_CUBIC)


## Glare (washes ink out) and pen strokes (adds ink), a few cells wide, anywhere.
func _smudge(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var unit: float = mini(w, h) / 10.0
	var data: PackedByteArray = img.get_data()
	for patch: int in 8:
		var centre := Vector2(_rng.randf_range(0.0, w), _rng.randf_range(0.0, h))
		var radius: float = unit * _rng.randf_range(0.5, 1.1)
		for y: int in range(maxi(int(centre.y - radius), 0), mini(int(centre.y + radius), h)):
			for x: int in range(maxi(int(centre.x - radius), 0), mini(int(centre.x + radius), w)):
				var strength: float = 1.0 - Vector2(x, y).distance_to(centre) / radius
				if strength > 0.0:
					strength = minf(strength * 2.0, 0.9)
					var o: int = (y * w + x) * 3
					for c: int in 3:
						data[o + c] = int(data[o + c] + (250 - data[o + c]) * strength)
	img.set_data(w, h, false, Image.FORMAT_RGB8, data)
	for stroke: int in 5:
		var a := Vector2(_rng.randf_range(0.0, w), _rng.randf_range(0.0, h))
		var b: Vector2 = a + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * unit * _rng.randf_range(0.8, 1.8)
		var steps: int = int(a.distance_to(b))
		for i: int in steps:
			var p: Vector2 = a.lerp(b, float(i) / steps)
			img.fill_rect(Rect2i(Vector2i(p) - Vector2i(1, 1), Vector2i(3, 3)), Color(0.1, 0.1, 0.25))


func _noise(img: Image, sigma: float) -> void:
	var data: PackedByteArray = img.get_data()
	for i: int in data.size():
		data[i] = clampi(data[i] + roundi(_rng.randfn(0.0, sigma)), 0, 255)
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGB8, data)
