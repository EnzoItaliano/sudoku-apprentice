class_name GridLocator
extends RefCounted
## Finds a sudoku grid in a grayscale picture and warps it to a square.
##
## Steps: mark ink with an adaptive threshold, take the large connected ink regions as
## candidates, fit the four corners of each, warp it to a [constant GRID] square and
## accept the first one whose lines look like a sudoku (thick lines at every third
## position, none through the middle of cells). All functions are static and safe on a
## worker thread.

## Warped cell edge in pixels.
const CELL: int = 36
## Warped grid edge in pixels.
const GRID: int = CELL * 9
## Longest picture side used to look for the grid.
const DETECT_SIDE: int = 640
## Longest picture side the warp samples from.
const DETAIL_SIDE: int = 1400
## A pixel is ink when darker than this share of its neighbourhood's mean. A ratio, so
## a shadow (which multiplies the light) does not change the result.
const INK_RATIO: float = 0.86
## Neighbourhood radius of the threshold, as a divisor of the longest side.
const INK_RADIUS_DIVISOR: int = 24
## A candidate region must span at least this fraction of the shorter side...
const MIN_REGION_FRACTION: float = 0.2
## ...and its longer side may be at most this many times its shorter side.
const MAX_REGION_ASPECT: float = 2.0
## Candidate regions tried, largest first.
const MAX_CANDIDATES: int = 6
## A grid line must be this share darker than the paper beside it.
const LINE_DROP: float = 0.10
## Warp error allowed when looking for a line, in warped pixels.
const LINE_REACH: int = 2
## Paper is sampled this far beyond [constant LINE_REACH].
const LINE_AWAY: int = 3
## Share of a line's length that must be dark for it to count as a line.
const MIN_LINE_COVER: float = 0.6
## This much dark length through the middle of cells means a wrong grid (for example a
## grid cropped to 9 x 6 cells).
const MAX_MID_CELL_COVER: float = 0.8
## Thick-line positions (of 8 inner and outer ones) that must be found.
const MIN_THICK_LINES: int = 7
## Lines (of 20) that must be found in total.
const MIN_TOTAL_LINES: int = 12
## Corner points of a side are fitted from this many samples along it.
const SIDE_SAMPLES: int = 40
## Fewest points that can fit a side.
const MIN_SIDE_POINTS: int = 10
## Corner shift (as a share of the side) above which a refitted corner is rejected.
const MAX_CORNER_SHIFT: float = 0.1
## Distance from the fitted line within which a point counts as on the line.
const FIT_TOLERANCE: float = 1.5


## Reduces [param gray] (FORMAT_L8) so its longest side is at most [param side].
## Returns the same image, resized in place when it was larger.
static func limited(gray: Image, side: int) -> Image:
	var longest: int = maxi(gray.get_width(), gray.get_height())
	if longest > side:
		var scale: float = float(side) / longest
		gray.resize(roundi(gray.get_width() * scale), roundi(gray.get_height() * scale), Image.INTERPOLATE_LANCZOS)
	return gray


## Looks for a sudoku grid. [param detail] is the picture at up to [constant DETAIL_SIDE]
## and [param detect] a copy at up to [constant DETECT_SIDE], both FORMAT_L8. Returns
## the warped grid as [code]{"warped": PackedByteArray, "quad": Array[Vector2]}[/code]
## (quad corners TL, TR, BR, BL in [param detail] pixels), or an empty Dictionary.
static func locate(detail: Image, detect: Image) -> Dictionary:
	var w: int = detect.get_width()
	var h: int = detect.get_height()
	if w < 1 or h < 1:
		return {}
	var ink: PackedByteArray = _adaptive_threshold(detect.get_data(), w, h, maxi(w, h) / INK_RADIUS_DIVISOR)
	var labels := PackedInt32Array()
	labels.resize(w * h)
	var to_detail: float = float(detail.get_width()) / w
	var detail_gray: PackedByteArray = detail.get_data()
	for candidate: Dictionary in _components(ink, labels, w, h):
		var quad: Array[Vector2] = _refine_corners(candidate, labels, w, h)
		for i: int in 4:
			quad[i] *= to_detail
		var warped: PackedByteArray = _warp(detail_gray, detail.get_width(), detail.get_height(), quad)
		if not warped.is_empty() and _looks_like_sudoku(warped):
			return {"warped": warped, "quad": quad}
	return {}


# 1 where a pixel is darker than INK_RATIO of its neighbourhood's mean (integral image).
static func _adaptive_threshold(gray: PackedByteArray, w: int, h: int, radius: int) -> PackedByteArray:
	var stride: int = w + 1
	var sums := PackedInt32Array()
	sums.resize(stride * (h + 1))
	for y: int in h:
		var row_sum: int = 0
		var above: int = y * stride + 1
		var here: int = above + stride
		for x: int in w:
			row_sum += gray[y * w + x]
			sums[here + x] = sums[above + x] + row_sum
	var ink := PackedByteArray()
	ink.resize(w * h)
	for y: int in h:
		var y0: int = maxi(y - radius, 0)
		var y1: int = mini(y + radius + 1, h)
		var rows: int = y1 - y0
		for x: int in w:
			var x0: int = maxi(x - radius, 0)
			var x1: int = mini(x + radius + 1, w)
			var total: int = sums[y1 * stride + x1] - sums[y1 * stride + x0] - sums[y0 * stride + x1] + sums[y0 * stride + x0]
			if gray[y * w + x] * (x1 - x0) * rows < total * INK_RATIO:
				ink[y * w + x] = 1
	return ink


# Connected ink regions big enough to be a grid, largest bounding box first. Writes
# each pixel's region number into [param labels]. Each result holds "label", "area"
# and the diagonal extreme points "corners" (TL, TR, BR, BL).
static func _components(ink: PackedByteArray, labels: PackedInt32Array, w: int, h: int) -> Array[Dictionary]:
	var min_side: int = int(mini(w, h) * MIN_REGION_FRACTION)
	var stack := PackedInt32Array()
	stack.resize(w * h)
	var found: Array[Dictionary] = []
	var next_label: int = 0
	for start: int in w * h:
		if ink[start] == 0 or labels[start] != 0:
			continue
		next_label += 1
		var top: int = 1
		stack[0] = start
		labels[start] = next_label
		var min_x: int = w
		var max_x: int = 0
		var min_y: int = h
		var max_y: int = 0
		# Extreme pixels along both diagonals: x+y smallest/largest, x-y largest/smallest.
		var extreme: PackedInt32Array = PackedInt32Array([start, start, start, start])
		var extreme_value: PackedInt32Array = PackedInt32Array([1 << 30, -(1 << 30), -(1 << 30), 1 << 30])
		while top > 0:
			top -= 1
			var p: int = stack[top]
			var y: int = p / w
			var x: int = p - y * w
			min_x = mini(min_x, x)
			max_x = maxi(max_x, x)
			min_y = mini(min_y, y)
			max_y = maxi(max_y, y)
			var sum: int = x + y
			var diff: int = x - y
			if sum < extreme_value[0]:
				extreme_value[0] = sum
				extreme[0] = p
			if sum > extreme_value[2]:
				extreme_value[2] = sum
				extreme[2] = p
			if diff > extreme_value[1]:
				extreme_value[1] = diff
				extreme[1] = p
			if diff < extreme_value[3]:
				extreme_value[3] = diff
				extreme[3] = p
			for ny: int in range(maxi(y - 1, 0), mini(y + 2, h)):
				for nx: int in range(maxi(x - 1, 0), mini(x + 2, w)):
					var q: int = ny * w + nx
					if ink[q] != 0 and labels[q] == 0:
						labels[q] = next_label
						stack[top] = q
						top += 1
		var box_w: int = max_x - min_x + 1
		var box_h: int = max_y - min_y + 1
		if box_w >= min_side and box_h >= min_side and maxi(box_w, box_h) <= MAX_REGION_ASPECT * mini(box_w, box_h):
			found.append({"label": next_label, "area": box_w * box_h, "corners": [
				Vector2(extreme[0] % w, extreme[0] / w), Vector2(extreme[1] % w, extreme[1] / w),
				Vector2(extreme[2] % w, extreme[2] / w), Vector2(extreme[3] % w, extreme[3] / w)]})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["area"] > b["area"])
	return found.slice(0, MAX_CANDIDATES)


# Diagonal extremes are thrown off by rounded corners and specks, so each side is
# refitted through the outer edge of the region and the corners become the
# intersections of those four lines. Falls back to the extremes when a fit fails.
static func _refine_corners(candidate: Dictionary, labels: PackedInt32Array, w: int, h: int) -> Array[Vector2]:
	var quad: Array[Vector2] = []
	quad.assign(candidate["corners"])
	var centre: Vector2 = (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
	var lines: Array[Array] = []
	for i: int in 4:
		var line: Array = _fit_side(quad[i], quad[(i + 1) % 4], centre, candidate["label"], labels, w, h)
		if line.is_empty():
			return quad
		lines.append(line)
	var refined: Array[Vector2] = []
	var side: float = quad[0].distance_to(quad[2]) / sqrt(2.0)
	for i: int in 4:
		var previous: Array = lines[(i + 3) % 4]
		var hit: Variant = Geometry2D.line_intersects_line(previous[0], previous[1], lines[i][0], lines[i][1])
		if hit == null or (hit as Vector2).distance_to(quad[i]) > side * MAX_CORNER_SHIFT:
			return quad
		refined.append(hit)
	return refined


# A line (point, unit direction) through the region's outer edge between [param a] and
# [param b]; empty when too few edge points are found.
static func _fit_side(a: Vector2, b: Vector2, centre: Vector2, label: int, labels: PackedInt32Array, w: int, h: int) -> Array:
	var outward: Vector2 = (b - a).normalized().orthogonal()
	if outward.dot((a + b) / 2.0 - centre) < 0.0:
		outward = -outward
	var reach: int = maxi(int(a.distance_to(b) * 0.05), 4)
	var points := PackedVector2Array()
	for k: int in range(1, SIDE_SAMPLES):
		var base: Vector2 = a.lerp(b, float(k) / SIDE_SAMPLES)
		for s: int in range(reach, -reach, -1):
			var p := Vector2i((base + outward * s).round())
			if p.x >= 0 and p.y >= 0 and p.x < w and p.y < h and labels[p.y * w + p.x] == label:
				points.append(Vector2(p))
				break
	if points.size() < MIN_SIDE_POINTS:
		return []
	var line: Array = _least_squares(points)
	var kept := PackedVector2Array()
	for p: Vector2 in points:
		if absf((p - line[0]).dot((line[1] as Vector2).orthogonal())) <= FIT_TOLERANCE:
			kept.append(p)
	if kept.size() >= MIN_SIDE_POINTS:
		line = _least_squares(kept)
	return line


# Total least squares line: [point on the line, unit direction].
static func _least_squares(points: PackedVector2Array) -> Array:
	var mean := Vector2.ZERO
	for p: Vector2 in points:
		mean += p
	mean /= points.size()
	var xx: float = 0.0
	var xy: float = 0.0
	var yy: float = 0.0
	for p: Vector2 in points:
		var d: Vector2 = p - mean
		xx += d.x * d.x
		xy += d.x * d.y
		yy += d.y * d.y
	var angle: float = 0.5 * atan2(2.0 * xy, xx - yy)
	return [mean, Vector2(cos(angle), sin(angle))]


# Perspective warp of [param q] (TL, TR, BR, BL) to a GRID x GRID image, bilinear.
# Empty when the quad is degenerate.
static func _warp(src: PackedByteArray, w: int, h: int, q: Array[Vector2]) -> PackedByteArray:
	var dx1: float = q[1].x - q[2].x
	var dx2: float = q[3].x - q[2].x
	var sx: float = q[0].x - q[1].x + q[2].x - q[3].x
	var dy1: float = q[1].y - q[2].y
	var dy2: float = q[3].y - q[2].y
	var sy: float = q[0].y - q[1].y + q[2].y - q[3].y
	var den: float = dx1 * dy2 - dx2 * dy1
	if absf(den) < 1e-6:
		return PackedByteArray()
	var g: float = (sx * dy2 - dx2 * sy) / den
	var e: float = (dx1 * sy - sx * dy1) / den
	var a: float = q[1].x - q[0].x + g * q[1].x
	var b: float = q[3].x - q[0].x + e * q[3].x
	var d: float = q[1].y - q[0].y + g * q[1].y
	var f: float = q[3].y - q[0].y + e * q[3].y
	var out := PackedByteArray()
	out.resize(GRID * GRID)
	var step: float = 1.0 / GRID
	for oy: int in GRID:
		var v: float = (oy + 0.5) * step
		for ox: int in GRID:
			var u: float = (ox + 0.5) * step
			var z: float = g * u + e * v + 1.0
			if absf(z) < 1e-9:
				continue
			var x: float = (a * u + b * v + q[0].x) / z
			var y: float = (d * u + f * v + q[0].y) / z
			var ix: int = int(x)
			var iy: int = int(y)
			if x < 0.0 or y < 0.0 or ix >= w - 1 or iy >= h - 1:
				continue
			var fx: float = x - ix
			var fy: float = y - iy
			var p: int = iy * w + ix
			var upper: float = src[p] + (src[p + 1] - src[p]) * fx
			var lower: float = src[p + w] + (src[p + w + 1] - src[p + w]) * fx
			out[oy * GRID + ox] = int(upper + (lower - upper) * fy)
	return out


# True when enough of the 20 expected grid lines are really there: thick lines at
# positions 0, 3, 6, 9, and no line through the middle of cells.
static func _looks_like_sudoku(g: PackedByteArray) -> bool:
	var total: int = 0
	var thick: int = 0
	for i: int in 10:
		var hits: Array[int] = _line_hits(g, i * CELL)
		for count: int in hits:
			if count >= GRID * MIN_LINE_COVER:
				total += 1
				thick += 1 if i % 3 == 0 else 0
	for i: int in 9:
		for count: int in _line_hits(g, i * CELL + CELL / 2):
			if count >= GRID * MAX_MID_CELL_COVER:
				return false
	return thick >= MIN_THICK_LINES and total >= MIN_TOTAL_LINES


# [dark length of the row line, dark length of the column line] at position [param at].
static func _line_hits(g: PackedByteArray, at: int) -> Array[int]:
	var across_rows: int = 0
	var across_columns: int = 0
	for k: int in GRID:
		if _dark_across(g, k, at, GRID, 1):
			across_rows += 1
		if _dark_across(g, k, at, 1, GRID):
			across_columns += 1
	return [across_rows, across_columns]


# True when a pixel within LINE_REACH of position [param at] (stepping by [param step])
# is darker than the paper LINE_AWAY further out. [param k] is the position along the
# line and [param along] its stride. Outer lines have paper on the inner side only.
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
