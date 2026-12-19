class_name DigitReader
extends RefCounted
## Reads the 81 cells of a warped grid by template matching and decides which readings
## are unsure.
##
## Each cell interior is split into ink and paper with Otsu's threshold (so uneven light
## does not matter), stray lines and off-centre blobs are dropped, and the digit is
## scaled to [constant NORM] x [constant NORM] soft ink and compared (normalised
## correlation) with the templates of a [GlyphTemplates].
##
## A cell is [b]unsure[/b] when: the best match is below [constant MIN_TEMPLATE_SCORE]
## or less than [constant MIN_TEMPLATE_MARGIN] above the best match of any other digit;
## its ink contrast or height is low ([constant SURE_CONTRAST], [constant SURE_HEIGHT]);
## or the same digit stands twice in a row, column or box (both cells).
## A cell with almost no ink counts as empty and is [b]not[/b] flagged: a printed digit
## lost to glare can read as an empty cell, which is why the correction step asks the
## player to compare the whole grid.

## Cell edge of the warped grid, in pixels.
const CELL: int = GridLocator.CELL
## Pixels trimmed from each cell edge (grid line residue).
const CELL_MARGIN: int = 4
## Cell interior edge after trimming.
const INNER: int = CELL - 2 * CELL_MARGIN
## Edge of a normalised digit.
const NORM: int = 24
## Best template correlation below this makes a reading unsure.
const MIN_TEMPLATE_SCORE: float = 0.70
## The best digit must beat the best other digit by this much, or the reading is unsure.
const MIN_TEMPLATE_MARGIN: float = 0.08
## Ink contrast below this share of the board's strong-ink contrast: the cell is empty. A
## thin page shows the digits of its back faintly (0.3 to 0.6 on real photos); printed digits
## measured 0.54 and up, so this cuts most of the show-through without losing a real digit.
const BLANK_CONTRAST: float = 0.45
## Ink contrast below this share: a digit is guessed but marked unsure.
const SURE_CONTRAST: float = 0.50
## Digit height below this share of the cell interior: the cell is empty.
const BLANK_HEIGHT: float = 0.25
## Digit height below this share: a digit is guessed but marked unsure.
const SURE_HEIGHT: float = 0.38
## Percentile of the cells' contrasts taken as "strong ink" (0..1).
const STRONG_INK_PERCENTILE: float = 0.9
## A blob whose centre is outside this central band of the interior is not the digit.
const CENTRE_BAND: float = 0.2
## A blob this wide and tall is a line residue or shadow edge, not a digit.
const FILLING_BLOB: float = 0.85
## A blob smaller than this share of the biggest blob is a speck and is ignored.
const MIN_BLOB_SHARE: float = 0.15
## A row or column at the interior edge with this share of ink is a grid line residue.
const EDGE_LINE_SHARE: float = 0.7
## Interior edge rows and columns searched for line residue.
const EDGE_LINE_DEPTH: int = 6

var _templates: GlyphTemplates


## Creates a reader that compares against [param templates].
func _init(templates: GlyphTemplates) -> void:
	_templates = templates


## Reads a warped grid ([constant GridLocator.GRID] square, FORMAT_L8 bytes). Returns
## [code]{"digits": PackedInt32Array, "unsure": PackedByteArray}[/code], 81 entries each
## (digit 0 = empty, unsure 1 = check this cell), plus [code]"fit"[/code]: the mean best
## template correlation over the cells that hold a digit (0 when none does). A grid read
## the wrong way round gives a clearly lower fit than the same grid read upright.
func read_grid(warped: PackedByteArray) -> Dictionary:
	var stride: int = GridLocator.GRID
	var cells: Array[Dictionary] = []
	var contrasts: Array[float] = []
	for i: int in 81:
		var cell: Dictionary = _analyze_cell(warped, stride, i % 9 * CELL + CELL_MARGIN, i / 9 * CELL + CELL_MARGIN)
		cells.append(cell)
		if cell["height"] >= BLANK_HEIGHT:
			contrasts.append(cell["contrast"])
	contrasts.sort()
	var strong: float = contrasts[int(contrasts.size() * STRONG_INK_PERCENTILE)] if not contrasts.is_empty() else 1.0
	strong = maxf(strong, 1e-6)

	var digits := PackedInt32Array()
	var unsure := PackedByteArray()
	digits.resize(81)
	unsure.resize(81)
	var fit_sum: float = 0.0
	var filled: int = 0
	for i: int in 81:
		var cell: Dictionary = cells[i]
		var relative: float = cell["contrast"] / strong
		if cell["height"] < BLANK_HEIGHT or relative < BLANK_CONTRAST:
			continue
		var match_result: Dictionary = _match(_normalize(warped, stride, cell))
		digits[i] = match_result["digit"]
		fit_sum += match_result["score"]
		filled += 1
		if not match_result["sure"] or relative < SURE_CONTRAST or cell["height"] < SURE_HEIGHT:
			unsure[i] = 1
	_flag_repeats(digits, unsure)
	return {"digits": digits, "unsure": unsure, "fit": fit_sum / filled if filled > 0 else 0.0}


## The normalised ink vector of a stand-alone [constant CELL] x [constant CELL] cell
## image (FORMAT_L8 bytes, dark digit on light paper); empty when it holds no digit.
## Used to build templates the same way cells are read.
static func glyph_vector(cell_gray: PackedByteArray) -> PackedFloat32Array:
	var cell: Dictionary = _analyze_cell(cell_gray, CELL, CELL_MARGIN, CELL_MARGIN)
	if cell["height"] < BLANK_HEIGHT:
		return PackedFloat32Array()
	return _normalize(cell_gray, CELL, cell)


## Subtracts the mean and scales to unit length, so a dot product is a correlation.
static func unit_vector(v: PackedFloat32Array) -> PackedFloat32Array:
	var mean: float = 0.0
	for x: float in v:
		mean += x
	mean /= maxi(v.size(), 1)
	var out: PackedFloat32Array = v.duplicate()
	var norm: float = 0.0
	for i: int in out.size():
		out[i] -= mean
		norm += out[i] * out[i]
	norm = sqrt(maxf(norm, 1e-6))
	for i: int in out.size():
		out[i] /= norm
	return out


# Both cells of any pair with the same digit in a row, column or box become unsure.
static func _flag_repeats(digits: PackedInt32Array, unsure: PackedByteArray) -> void:
	for i: int in 81:
		if digits[i] == 0:
			continue
		for j: int in range(i + 1, 81):
			if digits[j] != digits[i]:
				continue
			var same_box: bool = i / 27 == j / 27 and i % 9 / 3 == j % 9 / 3
			if i / 9 == j / 9 or i % 9 == j % 9 or same_box:
				unsure[i] = 1
				unsure[j] = 1


# Normalised correlation against every template. Returns digit, score and sure.
func _match(v: PackedFloat32Array) -> Dictionary:
	var unit: PackedFloat32Array = unit_vector(v)
	var best := PackedFloat32Array()
	best.resize(10)
	best.fill(-1.0)
	var size: int = NORM * NORM
	var vectors: PackedFloat32Array = _templates.vectors
	for t: int in _templates.digits.size():
		var base: int = t * size
		var score: float = 0.0
		for i: int in size:
			score += unit[i] * vectors[base + i]
		var d: int = _templates.digits[t]
		if score > best[d]:
			best[d] = score
	var digit: int = 1
	for d: int in range(2, 10):
		if best[d] > best[digit]:
			digit = d
	var other: float = -1.0
	for d: int in range(1, 10):
		if d != digit and best[d] > other:
			other = best[d]
	return {"digit": digit, "score": best[digit],
			"sure": best[digit] >= MIN_TEMPLATE_SCORE and best[digit] - other >= MIN_TEMPLATE_MARGIN}


# Finds the digit in the INNER x INNER interior at (x0, y0) of an image with the given
# stride. Returns "contrast" and "height" (0 when no digit), plus what _normalize needs.
static func _analyze_cell(g: PackedByteArray, stride: int, x0: int, y0: int) -> Dictionary:
	var hist := PackedInt32Array()
	hist.resize(256)
	for y: int in INNER:
		var row: int = (y0 + y) * stride + x0
		for x: int in INNER:
			hist[g[row + x]] += 1
	# Otsu's threshold.
	var count: int = INNER * INNER
	var sum_all: int = 0
	for v: int in 256:
		sum_all += v * hist[v]
	var low_n: int = 0
	var low_sum: int = 0
	var best: float = -1.0
	var threshold: int = 0
	var low_mean: float = 0.0
	var high_mean: float = 0.0
	for v: int in 255:
		low_n += hist[v]
		low_sum += v * hist[v]
		if low_n == 0 or low_n == count:
			continue
		var m0: float = float(low_sum) / low_n
		var m1: float = float(sum_all - low_sum) / (count - low_n)
		var between: float = float(low_n) * (count - low_n) * (m1 - m0) * (m1 - m0)
		if between > best:
			best = between
			threshold = v
			low_mean = m0
			high_mean = m1
	# Share of the paper's brightness, so a digit in shadow counts like one in light.
	var contrast: float = (high_mean - low_mean) / maxf(high_mean, 1.0)
	var mask := PackedByteArray()
	mask.resize(count)
	for y: int in INNER:
		var row: int = (y0 + y) * stride + x0
		for x: int in INNER:
			if g[row + x] <= threshold:
				mask[y * INNER + x] = 1
	_clear_edge_lines(mask)
	var rect: Rect2i = _digit_rect(mask)
	if rect.size == Vector2i.ZERO:
		return {"contrast": contrast, "height": 0.0}
	return {"contrast": contrast, "height": float(rect.size.y) / INNER, "rect": rect,
			"x0": x0, "y0": y0, "low": low_mean, "high": high_mean}


# The bounding box of the digit in [param mask]: connected blobs, minus off-centre ones
# and ones that fill the interior, minus specks. A zero-size Rect2i when none is left.
static func _digit_rect(mask: PackedByteArray) -> Rect2i:
	var count: int = INNER * INNER
	var labels := PackedInt32Array()
	labels.resize(count)
	var stack := PackedInt32Array()
	stack.resize(count)
	var rects: Array[Rect2i] = []
	var areas: Array[int] = []
	var biggest: int = 0
	var label: int = 0
	for start: int in count:
		if mask[start] == 0 or labels[start] != 0:
			continue
		label += 1
		var top: int = 1
		stack[0] = start
		labels[start] = label
		var area: int = 0
		var rect := Rect2i(start % INNER, start / INNER, 1, 1)
		while top > 0:
			top -= 1
			var p: int = stack[top]
			area += 1
			var py: int = p / INNER
			var px: int = p % INNER
			rect = rect.expand(Vector2i(px, py)).expand(Vector2i(px + 1, py + 1))
			for ny: int in range(maxi(py - 1, 0), mini(py + 2, INNER)):
				for nx: int in range(maxi(px - 1, 0), mini(px + 2, INNER)):
					var q: int = ny * INNER + nx
					if mask[q] != 0 and labels[q] == 0:
						labels[q] = label
						stack[top] = q
						top += 1
		var centre: Vector2 = Vector2(rect.position) + Vector2(rect.size) / 2.0
		var low: float = INNER * CENTRE_BAND
		var high: float = INNER * (1.0 - CENTRE_BAND)
		var central: bool = centre.x >= low and centre.x <= high and centre.y >= low and centre.y <= high
		var filling: bool = rect.size.x >= INNER * FILLING_BLOB and rect.size.y >= INNER * FILLING_BLOB
		if central and not filling:
			rects.append(rect)
			areas.append(area)
			biggest = maxi(biggest, area)
	var union := Rect2i()
	for i: int in rects.size():
		if areas[i] >= biggest * MIN_BLOB_SHARE:
			union = rects[i] if union.size == Vector2i.ZERO else union.merge(rects[i])
	return union


# Clears rows and columns at the interior's edges that are mostly ink: a grid line the
# warp left inside the crop, which could otherwise fuse with the digit.
static func _clear_edge_lines(mask: PackedByteArray) -> void:
	for depth: int in EDGE_LINE_DEPTH:
		for line: int in [depth, INNER - 1 - depth]:
			var row_ink: int = 0
			var col_ink: int = 0
			for k: int in INNER:
				row_ink += mask[line * INNER + k]
				col_ink += mask[k * INNER + line]
			if row_ink >= INNER * EDGE_LINE_SHARE:
				for k: int in INNER:
					mask[line * INNER + k] = 0
			if col_ink >= INNER * EDGE_LINE_SHARE:
				for k: int in INNER:
					mask[k * INNER + line] = 0


# The digit as soft ink (0..1), scaled to fit NORM x NORM with its aspect kept.
static func _normalize(g: PackedByteArray, stride: int, cell: Dictionary) -> PackedFloat32Array:
	var r: Rect2i = cell["rect"]
	var high: float = cell["high"]
	var scale: float = 255.0 / maxf(high - cell["low"], 1.0)
	var crop := PackedByteArray()
	crop.resize(r.size.x * r.size.y)
	for y: int in r.size.y:
		var row: int = (cell["y0"] + r.position.y + y) * stride + cell["x0"] + r.position.x
		for x: int in r.size.x:
			crop[y * r.size.x + x] = clampi(int((high - g[row + x]) * scale), 0, 255)
	var fit: float = float(NORM - 2) / maxi(r.size.x, r.size.y)
	var new_w: int = maxi(roundi(r.size.x * fit), 1)
	var new_h: int = maxi(roundi(r.size.y * fit), 1)
	var img: Image = Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_L8, crop)
	img.resize(new_w, new_h, Image.INTERPOLATE_BILINEAR)
	var data: PackedByteArray = img.get_data()
	var out := PackedFloat32Array()
	out.resize(NORM * NORM)
	var off_x: int = (NORM - new_w) / 2
	var off_y: int = (NORM - new_h) / 2
	for y: int in new_h:
		for x: int in new_w:
			out[(off_y + y) * NORM + off_x + x] = data[y * new_w + x] / 255.0
	return out
