extends RefCounted
## PROTOTYPE - NOT FOR PRODUCTION (story 028). Reads a sudoku from picture bytes:
## find the grid, warp it square, split into 81 cells, recognize each digit.
## Plain GDScript and the Image class only: no network, no external programs.
## Deliberately has no class_name, so it stays out of the project's global class list.

const DETECT_SIDE: int = 640   # longest side while looking for the grid
const DETAIL_SIDE: int = 1400  # longest side the warp samples from
const CELL: int = 36           # warped cell size in pixels
const GRID: int = CELL * 9
const CELL_MARGIN: int = 4     # pixels trimmed from each cell edge (grid line residue)
const INNER: int = CELL - 2 * CELL_MARGIN
const NORM: int = 24           # side of a normalized digit
const CLS: int = 12            # side of the classifier's input

const LIGHT_RATIO: float = 0.86  # darker than this share of the local mean = ink
const LINE_DROP: float = 0.10    # a grid line must be this share darker than the paper beside it
const LINE_REACH: int = 2        # warp error allowed when looking for a line, pixels
const LINE_AWAY: int = 3         # paper is sampled this far beyond the reach
const MIN_LINE_COVER: float = 0.6  # share of a line's length that must be dark
const MAX_MID_CELL_COVER: float = 0.8  # this much dark through mid-cell means the wrong grid

# Confidence rule. See README "Confidence rule" for what these came from.
const MIN_TEMPLATE_SCORE: float = 0.70
const MIN_TEMPLATE_MARGIN: float = 0.08
const MIN_CLASS_PROB: float = 0.90
const BLANK_CONTRAST: float = 0.30  # below this share of the board's ink contrast: not ink
const SURE_CONTRAST: float = 0.50   # below this share: a digit guess, but unsure
const BLANK_HEIGHT: float = 0.25    # shorter than this share of the cell interior: not a digit
const SURE_HEIGHT: float = 0.38     # shorter than this: a digit guess, but unsure

var _templates: PackedFloat32Array = PackedFloat32Array()  # NORM^2 values per template, zero mean unit norm
var _template_digits: PackedInt32Array = PackedInt32Array()
var _weights: Array[PackedFloat32Array] = []  # 9 classes, CLS^2 + 1 weights each


## Loads the glyph atlas (templates) and classifier weights from [param dir].
func load_assets(dir: String) -> void:
	var atlas: Image = decode(read_bytes(dir.path_join("glyphs.png")))
	atlas.convert(Image.FORMAT_L8)
	var side: int = atlas.get_width() / 9
	for row: int in atlas.get_height() / side:
		for d: int in 9:
			var glyph: Image = atlas.get_region(Rect2i(d * side, row * side, side, side))
			glyph.resize(CELL, CELL, Image.INTERPOLATE_LANCZOS)
			var v: PackedFloat32Array = digit_vector(glyph.get_data())
			_templates.append_array(_unit(v))
			_template_digits.append(d + 1)
	var weights_path: String = dir.path_join("classifier_weights.json")
	if FileAccess.file_exists(weights_path):
		for row: Array in JSON.parse_string(FileAccess.get_file_as_string(weights_path))["weights"]:
			_weights.append(PackedFloat32Array(row))


## File bytes. The Android bench pack stores pictures with a .bin suffix so Godot
## exports them as they are (see android_bench.sh).
static func read_bytes(path: String) -> PackedByteArray:
	if FileAccess.file_exists(path):
		return FileAccess.get_file_as_bytes(path)
	return FileAccess.get_file_as_bytes(path + ".bin")


## Decodes PNG, JPEG or WebP by content, applying a JPEG's EXIF rotation. Null if unreadable.
static func decode(bytes: PackedByteArray) -> Image:
	if bytes.size() < 12:
		return null
	var img := Image.new()
	var err: Error = ERR_FILE_UNRECOGNIZED
	if bytes[0] == 0x89 and bytes[1] == 0x50:
		err = img.load_png_from_buffer(bytes)
	elif bytes[0] == 0xFF and bytes[1] == 0xD8:
		err = img.load_jpg_from_buffer(bytes)
		match _exif_orientation(bytes):
			3:
				img.rotate_180()
			6:
				img.rotate_90(CLOCKWISE)
			8:
				img.rotate_90(COUNTERCLOCKWISE)
	elif bytes.slice(0, 4).get_string_from_ascii() == "RIFF":
		err = img.load_webp_from_buffer(bytes)
	return img if err == OK else null


static func _exif_orientation(b: PackedByteArray) -> int:
	var pos: int = 2
	while pos + 4 < b.size() and b[pos] == 0xFF and b[pos + 1] != 0xDA:
		var length: int = b[pos + 2] << 8 | b[pos + 3]
		if b[pos + 1] == 0xE1 and b.slice(pos + 4, pos + 8).get_string_from_ascii() == "Exif":
			var tiff: int = pos + 10
			var little: bool = b[tiff] == 0x49
			var ifd: int = tiff + _u32(b, tiff + 4, little)
			for i: int in _u16(b, ifd, little):
				var e: int = ifd + 2 + 12 * i
				if _u16(b, e, little) == 0x0112:
					return _u16(b, e + 8, little)
			return 1
		pos += 2 + length
	return 1


static func _u16(b: PackedByteArray, p: int, little: bool) -> int:
	return (b[p] | b[p + 1] << 8) if little else (b[p] << 8 | b[p + 1])


static func _u32(b: PackedByteArray, p: int, little: bool) -> int:
	return (_u16(b, p, true) | _u16(b, p + 2, true) << 16) if little else (_u16(b, p, false) << 16 | _u16(b, p + 2, false))


## Reads one picture. [param method] is "template" or "classifier". Returns grid_found,
## puzzle (81 chars, '.' empty), unsure_mask (81 chars, '?' unsure, '.' sure), corners
## (TL, TR, BR, BL in picture pixels), usec (per phase).
func read_picture(bytes: PackedByteArray, method: String) -> Dictionary:
	var t0: int = Time.get_ticks_usec()
	var img: Image = decode(bytes)
	if img == null:
		return _failed("unreadable image", t0)
	img.convert(Image.FORMAT_L8)
	var full_side: int = maxi(img.get_width(), img.get_height())
	var detail: Image = _limited(img, DETAIL_SIDE)
	var detect: Image = _limited(detail.duplicate(), DETECT_SIDE)
	var t1: int = Time.get_ticks_usec()
	var found: Dictionary = _find_grid(detail, detect)
	var t2: int = Time.get_ticks_usec()
	if found.is_empty():
		return _failed("no grid found", t0)
	var result: Dictionary = _read_cells(found["warped"], method)
	var to_picture: float = float(full_side) / maxi(detail.get_width(), detail.get_height())
	var corners: Array[Vector2] = []
	for p: Vector2 in found["quad"]:
		corners.append(p * to_picture)
	result["grid_found"] = true
	result["corners"] = corners
	result["line_score"] = found["line_score"]
	result["usec"] = {"decode": t1 - t0, "grid": t2 - t1, "cells": Time.get_ticks_usec() - t2, "total": Time.get_ticks_usec() - t0}
	return result


func _failed(reason: String, t0: int) -> Dictionary:
	return {"grid_found": false, "reason": reason, "puzzle": ".".repeat(81), "unsure_mask": "?".repeat(81),
		"corners": [], "usec": {"total": Time.get_ticks_usec() - t0}}


static func _limited(img: Image, side: int) -> Image:
	var longest: int = maxi(img.get_width(), img.get_height())
	if longest > side:
		var s: float = float(side) / longest
		img.resize(roundi(img.get_width() * s), roundi(img.get_height() * s), Image.INTERPOLATE_LANCZOS)
	return img


# ---- grid finding -----------------------------------------------------------

func _find_grid(detail: Image, detect: Image) -> Dictionary:
	var w: int = detect.get_width()
	var h: int = detect.get_height()
	var gray: PackedByteArray = detect.get_data()
	var ink: PackedByteArray = _adaptive_threshold(gray, w, h, maxi(w, h) / 24)
	var labels: PackedInt32Array = PackedInt32Array()
	labels.resize(w * h)
	var candidates: Array[Dictionary] = _components(ink, labels, w, h)
	var to_detail: float = float(detail.get_width()) / w
	var detail_gray: PackedByteArray = detail.get_data()
	for c: Dictionary in candidates:
		var quad: Array[Vector2] = _refine_corners(c, labels, w, h)
		for i: int in 4:
			quad[i] *= to_detail
		var warped: PackedByteArray = _warp(detail_gray, detail.get_width(), detail.get_height(), quad)
		var line_score: int = _line_score(warped)
		if line_score >= 0:
			return {"quad": quad, "warped": warped, "line_score": line_score}
	return {}


## 1 where a pixel is darker than LIGHT_RATIO of its neighbourhood's mean. A ratio,
## not a difference, so a shadow (multiplies the light) does not change the result.
static func _adaptive_threshold(gray: PackedByteArray, w: int, h: int, radius: int) -> PackedByteArray:
	var stride: int = w + 1
	var sums: PackedInt32Array = PackedInt32Array()
	sums.resize(stride * (h + 1))
	for y: int in h:
		var row: int = 0
		var src: int = y * w
		var up: int = y * stride + 1
		var cur: int = up + stride
		for x: int in w:
			row += gray[src + x]
			sums[cur + x] = sums[up + x] + row
	var out: PackedByteArray = PackedByteArray()
	out.resize(w * h)
	for y: int in h:
		var y0: int = maxi(y - radius, 0)
		var y1: int = mini(y + radius + 1, h)
		var top: int = y0 * stride
		var bottom: int = y1 * stride
		var rows: int = y1 - y0
		var src: int = y * w
		for x: int in w:
			var x0: int = x - radius if x > radius else 0
			var x1: int = x + radius + 1 if x + radius + 1 < w else w
			var total: int = sums[bottom + x1] - sums[bottom + x0] - sums[top + x1] + sums[top + x0]
			if gray[src + x] * (x1 - x0) * rows < total * LIGHT_RATIO:
				out[src + x] = 1
	return out


## Connected ink regions big enough to be a grid, largest bounding box first.
static func _components(ink: PackedByteArray, labels: PackedInt32Array, w: int, h: int) -> Array[Dictionary]:
	var min_side: int = mini(w, h) / 5
	var stack: PackedInt32Array = PackedInt32Array()
	stack.resize(w * h)
	var found: Array[Dictionary] = []
	var next_label: int = 0
	for start: int in w * h:
		if ink[start] == 0 or labels[start] != 0:
			continue
		next_label += 1
		var sp: int = 1
		stack[0] = start
		labels[start] = next_label
		var min_x: int = w
		var max_x: int = 0
		var min_y: int = h
		var max_y: int = 0
		var tl: int = start
		var br: int = start
		var tr: int = start
		var bl: int = start
		var tl_v: int = 1 << 30
		var br_v: int = -(1 << 30)
		var tr_v: int = -(1 << 30)
		var bl_v: int = 1 << 30
		while sp > 0:
			sp -= 1
			var p: int = stack[sp]
			var y: int = p / w
			var x: int = p - y * w
			if x < min_x:
				min_x = x
			if x > max_x:
				max_x = x
			if y < min_y:
				min_y = y
			if y > max_y:
				max_y = y
			var s: int = x + y
			var d: int = x - y
			if s < tl_v:
				tl_v = s
				tl = p
			if s > br_v:
				br_v = s
				br = p
			if d > tr_v:
				tr_v = d
				tr = p
			if d < bl_v:
				bl_v = d
				bl = p
			for ny: int in range(maxi(y - 1, 0), mini(y + 2, h)):
				for nx: int in range(maxi(x - 1, 0), mini(x + 2, w)):
					var q: int = ny * w + nx
					if ink[q] != 0 and labels[q] == 0:
						labels[q] = next_label
						stack[sp] = q
						sp += 1
		var bw: int = max_x - min_x + 1
		var bh: int = max_y - min_y + 1
		if bw >= min_side and bh >= min_side and maxi(bw, bh) <= 2 * mini(bw, bh):
			found.append({"label": next_label, "area": bw * bh,
				"corners": [_point(tl, w), _point(tr, w), _point(br, w), _point(bl, w)]})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["area"] > b["area"])
	return found.slice(0, 6)


static func _point(p: int, w: int) -> Vector2:
	return Vector2(p % w, p / w)


## The diagonal extremes are thrown off by rounded corners and specks, so each side
## is re-fitted through the outer edge of the region, and the corners become the
## intersections of those four lines.
static func _refine_corners(c: Dictionary, labels: PackedInt32Array, w: int, h: int) -> Array[Vector2]:
	var quad: Array[Vector2] = []
	quad.assign(c["corners"])
	var centre: Vector2 = (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
	var lines: Array[Array] = []
	for i: int in 4:
		var line: Array = _fit_side(quad[i], quad[(i + 1) % 4], centre, c["label"], labels, w, h)
		if line.is_empty():
			return quad
		lines.append(line)
	var out: Array[Vector2] = []
	var side: float = quad[0].distance_to(quad[2]) / 1.414
	for i: int in 4:
		var hit: Variant = Geometry2D.line_intersects_line(lines[(i + 3) % 4][0], lines[(i + 3) % 4][1], lines[i][0], lines[i][1])
		if hit == null or (hit as Vector2).distance_to(quad[i]) > side * 0.1:
			return quad
		out.append(hit)
	return out


static func _fit_side(a: Vector2, b: Vector2, centre: Vector2, label: int, labels: PackedInt32Array, w: int, h: int) -> Array:
	var along: Vector2 = (b - a).normalized()
	var outward: Vector2 = along.orthogonal()
	if outward.dot((a + b) / 2.0 - centre) < 0.0:
		outward = -outward
	var reach: int = maxi(int(a.distance_to(b) * 0.05), 4)
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in range(1, 40):
		var base: Vector2 = a.lerp(b, k / 40.0)
		for s: int in range(reach, -reach, -1):
			var p: Vector2i = Vector2i((base + outward * s).round())
			if p.x >= 0 and p.y >= 0 and p.x < w and p.y < h and labels[p.y * w + p.x] == label:
				points.append(p)
				break
	if points.size() < 10:
		return []
	var line: Array = _least_squares(points)
	var kept: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		if absf((p - line[0]).dot(line[1].orthogonal())) <= 1.5:
			kept.append(p)
	if kept.size() >= 10:
		line = _least_squares(kept)
	return [line[0], line[1]]


## Total least squares: returns [point on the line, unit direction].
static func _least_squares(points: PackedVector2Array) -> Array:
	var mean: Vector2 = Vector2.ZERO
	for p: Vector2 in points:
		mean += p
	mean /= points.size()
	var xx: float = 0.0
	var xy: float = 0.0
	var yy: float = 0.0
	for p: Vector2 in points:
		var q: Vector2 = p - mean
		xx += q.x * q.x
		xy += q.x * q.y
		yy += q.y * q.y
	var angle: float = 0.5 * atan2(2.0 * xy, xx - yy)
	return [mean, Vector2(cos(angle), sin(angle))]


## Perspective warp of quad (TL, TR, BR, BL) to a GRID x GRID image, bilinear.
static func _warp(src: PackedByteArray, w: int, h: int, q: Array[Vector2]) -> PackedByteArray:
	var dx1: float = q[1].x - q[2].x
	var dx2: float = q[3].x - q[2].x
	var sx: float = q[0].x - q[1].x + q[2].x - q[3].x
	var dy1: float = q[1].y - q[2].y
	var dy2: float = q[3].y - q[2].y
	var sy: float = q[0].y - q[1].y + q[2].y - q[3].y
	var den: float = dx1 * dy2 - dx2 * dy1
	var g: float = (sx * dy2 - dx2 * sy) / den
	var e: float = (dx1 * sy - sx * dy1) / den
	var a: float = q[1].x - q[0].x + g * q[1].x
	var b: float = q[3].x - q[0].x + e * q[3].x
	var d: float = q[1].y - q[0].y + g * q[1].y
	var f: float = q[3].y - q[0].y + e * q[3].y
	var out: PackedByteArray = PackedByteArray()
	out.resize(GRID * GRID)
	var step: float = 1.0 / GRID
	for oy: int in GRID:
		var v: float = (oy + 0.5) * step
		var row: int = oy * GRID
		for ox: int in GRID:
			var u: float = (ox + 0.5) * step
			var z: float = g * u + e * v + 1.0
			var x: float = (a * u + b * v + q[0].x) / z
			var y: float = (d * u + f * v + q[0].y) / z
			var ix: int = int(x)
			var iy: int = int(y)
			if ix < 0 or iy < 0 or ix >= w - 1 or iy >= h - 1:
				continue
			var fx: float = x - ix
			var fy: float = y - iy
			var p: int = iy * w + ix
			var top: float = src[p] + (src[p + 1] - src[p]) * fx
			var bot: float = src[p + w] + (src[p + w + 1] - src[p + w]) * fx
			out[row + ox] = int(top + (bot - top) * fy)
	return out


## Counts the 20 expected grid lines that are really there, as lines: dark along most
## of their length compared with the pixels a few steps to either side. -1 when this is
## not a sudoku grid: at least 7 of the 8 thick-line positions and 12 of the 20 in total.
## (A page outline around a grid fails here: its inner positions cross no line.)
static func _line_score(g: PackedByteArray) -> int:
	var total: int = 0
	var thick: int = 0
	for i: int in 10:
		var at: int = i * CELL
		var across_rows: int = 0
		var across_cols: int = 0
		for k: int in GRID:
			if _dark_across(g, k, at, GRID, 1):
				across_rows += 1
			if _dark_across(g, k, at, 1, GRID):
				across_cols += 1
		for hits: int in [across_rows, across_cols]:
			if hits >= GRID * MIN_LINE_COVER:
				total += 1
				thick += 1 if i % 3 == 0 else 0
	# A cropped grid (9 x 6 cells) can land lines on those positions, but it also puts
	# lines through the middle of cells. A digit row does not cover that much length.
	for i: int in 9:
		var at: int = i * CELL + CELL / 2
		var across_rows: int = 0
		var across_cols: int = 0
		for k: int in GRID:
			if _dark_across(g, k, at, GRID, 1):
				across_rows += 1
			if _dark_across(g, k, at, 1, GRID):
				across_cols += 1
		if across_rows >= GRID * MAX_MID_CELL_COVER or across_cols >= GRID * MAX_MID_CELL_COVER:
			return -1
	return total if thick >= 7 and total >= 12 else -1


## True when a pixel within LINE_REACH of position at (along step) is darker than the
## brighter of the pixels LINE_AWAY further out, which sit on paper even beside a digit.
## On the outer lines only the inner side is paper. k is the position along the line.
static func _dark_across(g: PackedByteArray, k: int, at: int, step: int, along: int) -> bool:
	var base: int = k * along
	var far: int = LINE_REACH + LINE_AWAY
	var paper: int = 0
	if at - far >= 0:
		paper = g[base + (at - far) * step]
	if at + far < GRID:
		paper = maxi(paper, g[base + (at + far) * step])
	var line: int = 255
	for p: int in range(maxi(at - LINE_REACH, 0), mini(at + LINE_REACH + 1, GRID)):
		line = mini(line, g[base + p * step])
	return line < paper * (1.0 - LINE_DROP)


# ---- cells ------------------------------------------------------------------

func _read_cells(g: PackedByteArray, method: String) -> Dictionary:
	var cells: Array[Dictionary] = []
	var contrasts: Array[float] = []
	for i: int in 81:
		var cell: Dictionary = _analyze_cell(g, GRID, i % 9 * CELL + CELL_MARGIN, i / 9 * CELL + CELL_MARGIN)
		cells.append(cell)
		if cell["height"] >= BLANK_HEIGHT:
			contrasts.append(cell["contrast"])
	contrasts.sort()
	var ink_contrast: float = contrasts[int(contrasts.size() * 0.9)] if not contrasts.is_empty() else 1.0

	var digits: PackedInt32Array = PackedInt32Array()
	var unsure: PackedByteArray = PackedByteArray()
	digits.resize(81)
	unsure.resize(81)
	for i: int in 81:
		var cell: Dictionary = cells[i]
		var relative: float = cell["contrast"] / ink_contrast
		if cell["height"] < BLANK_HEIGHT or relative < BLANK_CONTRAST:
			continue
		var read: Dictionary = _classify(_normalize(g, GRID, cell), method)
		digits[i] = read["digit"]
		if not read["sure"] or relative < SURE_CONTRAST or cell["height"] < SURE_HEIGHT:
			unsure[i] = 1
	# Two equal digits in a row, column or box: at least one is wrong, both become unsure.
	for i: int in 81:
		if digits[i] == 0:
			continue
		for j: int in range(i + 1, 81):
			if digits[j] == digits[i] and (i / 9 == j / 9 or i % 9 == j % 9 or (i / 27 == j / 27 and i % 9 / 3 == j % 9 / 3)):
				unsure[i] = 1
				unsure[j] = 1
	var puzzle: String = ""
	var mask: String = ""
	for i: int in 81:
		puzzle += str(digits[i]) if digits[i] > 0 else "."
		mask += "?" if unsure[i] else "."
	return {"puzzle": puzzle, "unsure_mask": mask}


## Finds the digit in one cell interior (INNER x INNER at x0, y0). Otsu separates ink
## from paper inside the cell, so light that varies across the picture does not matter.
static func _analyze_cell(g: PackedByteArray, stride: int, x0: int, y0: int) -> Dictionary:
	var hist: PackedInt32Array = PackedInt32Array()
	hist.resize(256)
	for y: int in INNER:
		var row: int = (y0 + y) * stride + x0
		for x: int in INNER:
			hist[g[row + x]] += 1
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

	# Share of the paper's brightness, so a digit in shadow counts the same as one in light.
	var contrast: float = (high_mean - low_mean) / maxf(high_mean, 1.0)
	var mask: PackedByteArray = PackedByteArray()
	mask.resize(count)
	for y: int in INNER:
		var row: int = (y0 + y) * stride + x0
		for x: int in INNER:
			if g[row + x] <= threshold:
				mask[y * INNER + x] = 1
	_clear_edge_lines(mask)

	# Blobs: drop anything off-centre or filling the whole interior (line residue, shadow edges).
	var labels: PackedInt32Array = PackedInt32Array()
	labels.resize(count)
	var stack: PackedInt32Array = PackedInt32Array()
	stack.resize(count)
	var blobs: Array[Dictionary] = []
	for start: int in count:
		if mask[start] == 0 or labels[start] != 0:
			continue
		var label: int = blobs.size() + 1
		var sp: int = 1
		stack[0] = start
		labels[start] = label
		var area: int = 0
		var rect := Rect2i(start % INNER, start / INNER, 1, 1)
		while sp > 0:
			sp -= 1
			var p: int = stack[sp]
			area += 1
			var py: int = p / INNER
			var px: int = p % INNER
			rect = rect.expand(Vector2i(px, py)).expand(Vector2i(px + 1, py + 1))
			for ny: int in range(maxi(py - 1, 0), mini(py + 2, INNER)):
				for nx: int in range(maxi(px - 1, 0), mini(px + 2, INNER)):
					var q: int = ny * INNER + nx
					if mask[q] != 0 and labels[q] == 0:
						labels[q] = label
						stack[sp] = q
						sp += 1
		blobs.append({"area": area, "rect": rect})
	var biggest: int = 0
	var kept: Array[Rect2i] = []
	var areas: Array[int] = []
	for blob: Dictionary in blobs:
		var r: Rect2i = blob["rect"]
		var centre: Vector2 = Vector2(r.position) + Vector2(r.size) / 2.0
		var central: bool = centre.x >= INNER * 0.2 and centre.x <= INNER * 0.8 and centre.y >= INNER * 0.2 and centre.y <= INNER * 0.8
		var filling: bool = r.size.x >= INNER * 0.85 and r.size.y >= INNER * 0.85
		if central and not filling:
			kept.append(r)
			areas.append(blob["area"])
			biggest = maxi(biggest, blob["area"])
	if biggest == 0:
		return {"contrast": contrast, "height": 0.0}
	var union: Rect2i = Rect2i()
	for i: int in kept.size():
		if areas[i] * 100 >= biggest * 15:
			union = kept[i] if union.size == Vector2i.ZERO else union.merge(kept[i])
	return {"contrast": contrast, "height": float(union.size.y) / INNER, "rect": union,
		"x0": x0, "y0": y0, "low": low_mean, "high": high_mean}


## Removes rows and columns at the interior's edges that are mostly ink: a grid line
## that the warp left inside the crop, which could otherwise fuse with the digit.
static func _clear_edge_lines(mask: PackedByteArray) -> void:
	for depth: int in 6:
		var far: int = INNER - 1 - depth
		for line: int in [depth, far]:
			var row_ink: int = 0
			var col_ink: int = 0
			for k: int in INNER:
				row_ink += mask[line * INNER + k]
				col_ink += mask[k * INNER + line]
			if row_ink * 10 >= INNER * 7:
				for k: int in INNER:
					mask[line * INNER + k] = 0
			if col_ink * 10 >= INNER * 7:
				for k: int in INNER:
					mask[k * INNER + line] = 0


## The digit as soft ink (0..1), scaled to fit NORM x NORM with its aspect kept.
static func _normalize(g: PackedByteArray, stride: int, cell: Dictionary) -> PackedFloat32Array:
	var r: Rect2i = cell["rect"]
	var high: float = cell["high"]
	var scale: float = 255.0 / maxf(high - cell["low"], 1.0)
	var crop: PackedByteArray = PackedByteArray()
	crop.resize(r.size.x * r.size.y)
	for y: int in r.size.y:
		var row: int = (cell["y0"] + r.position.y + y) * stride + cell["x0"] + r.position.x
		for x: int in r.size.x:
			crop[y * r.size.x + x] = clampi(int((high - g[row + x]) * scale), 0, 255)
	var fit: float = float(NORM - 2) / maxi(r.size.x, r.size.y)
	var nw: int = maxi(roundi(r.size.x * fit), 1)
	var nh: int = maxi(roundi(r.size.y * fit), 1)
	var img: Image = Image.create_from_data(r.size.x, r.size.y, false, Image.FORMAT_L8, crop)
	img.resize(nw, nh, Image.INTERPOLATE_BILINEAR)
	var data: PackedByteArray = img.get_data()
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(NORM * NORM)
	var ox: int = (NORM - nw) / 2
	var oy: int = (NORM - nh) / 2
	for y: int in nh:
		for x: int in nw:
			out[(oy + y) * NORM + ox + x] = data[y * nw + x] / 255.0
	return out


## Normalized digit for a stand-alone CELL x CELL gray image; empty when it holds no digit.
static func digit_vector(cell_gray: PackedByteArray) -> PackedFloat32Array:
	var cell: Dictionary = _analyze_cell(cell_gray, CELL, CELL_MARGIN, CELL_MARGIN)
	if cell["height"] < BLANK_HEIGHT:
		return PackedFloat32Array()
	return _normalize(cell_gray, CELL, cell)


static func _unit(v: PackedFloat32Array) -> PackedFloat32Array:
	var mean: float = 0.0
	for x: float in v:
		mean += x
	mean /= v.size()
	var norm: float = 0.0
	var out: PackedFloat32Array = v.duplicate()
	for i: int in out.size():
		out[i] -= mean
		norm += out[i] * out[i]
	norm = sqrt(maxf(norm, 1e-6))
	for i: int in out.size():
		out[i] /= norm
	return out


func _classify(v: PackedFloat32Array, method: String) -> Dictionary:
	return _classify_template(v) if method == "template" else classify_softmax(v)


## Normalized correlation against every template. Sure when the best is high enough
## and clearly above the best template of any other digit.
func _classify_template(v: PackedFloat32Array) -> Dictionary:
	var unit: PackedFloat32Array = _unit(v)
	var best: PackedFloat32Array = PackedFloat32Array()
	best.resize(10)
	best.fill(-1.0)
	var size: int = NORM * NORM
	for t: int in _template_digits.size():
		var base: int = t * size
		var score: float = 0.0
		for i: int in size:
			score += unit[i] * _templates[base + i]
		var d: int = _template_digits[t]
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
	return {"digit": digit, "score": best[digit], "sure": best[digit] >= MIN_TEMPLATE_SCORE and best[digit] - other >= MIN_TEMPLATE_MARGIN}


## Softmax over CLS x CLS input. Sure when the top probability is high enough.
func classify_softmax(v: PackedFloat32Array) -> Dictionary:
	var x: PackedFloat32Array = downsample(v)
	var logits: PackedFloat32Array = PackedFloat32Array()
	logits.resize(9)
	var top: float = -INF
	var digit: int = 0
	for c: int in 9:
		var w: PackedFloat32Array = _weights[c]
		var s: float = w[CLS * CLS]
		for i: int in CLS * CLS:
			s += w[i] * x[i]
		logits[c] = s
		if s > top:
			top = s
			digit = c
	var total: float = 0.0
	for c: int in 9:
		total += exp(logits[c] - top)
	var p: float = 1.0 / total
	return {"digit": digit + 1, "score": p, "sure": p >= MIN_CLASS_PROB}


## NORM x NORM to CLS x CLS by averaging 2 x 2 blocks.
static func downsample(v: PackedFloat32Array) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(CLS * CLS)
	for y: int in CLS:
		for x: int in CLS:
			var p: int = y * 2 * NORM + x * 2
			out[y * CLS + x] = (v[p] + v[p + 1] + v[p + NORM] + v[p + NORM + 1]) / 4.0
	return out
