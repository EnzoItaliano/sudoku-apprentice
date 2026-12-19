class_name LineIcon
extends Control
## A small original icon drawn in code, centred in its rect. Used by the tab bar, the
## lesson path's XP and streak cards and the daily challenge screen.
##
## Example:
## [codeblock]
## var icon := LineIcon.new()
## icon.kind = LineIcon.Kind.PACKS
## icon.color = UiPalette.current().muted_text
## [/codeblock]

## Which picture is drawn.
enum Kind { LEARN, DAILY, PACKS, SOLVER, SETTINGS, STAR, FLAME, CHECK, PENCIL, UNDO, CLEAR, TARGET }

## Points per curve segment.
const CURVE_STEPS: int = 12
## Edge of the square the shapes below are designed in, in pixels.
const DESIGN_SIZE: float = 32.0

## The picture to draw.
@export var kind: Kind = Kind.LEARN:
	set(value):
		kind = value
		queue_redraw()
## The color it is drawn in.
var color: Color = Color.WHITE:
	set(value):
		color = value
		queue_redraw()
## Size multiplier on the 32 pixel design.
@export var icon_scale: float = 1.0:
	set(value):
		icon_scale = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_set_transform(size / 2.0, 0.0, Vector2.ONE * icon_scale)
	match kind:
		Kind.LEARN:
			_draw_learn()
		Kind.DAILY:
			_draw_daily()
		Kind.PACKS:
			_draw_packs()
		Kind.SOLVER:
			_draw_solver()
		Kind.SETTINGS:
			_draw_settings()
		Kind.STAR:
			_draw_star()
		Kind.FLAME:
			_draw_flame()
		Kind.PENCIL:
			_draw_pencil()
		Kind.UNDO:
			_draw_undo()
		Kind.CLEAR:
			_draw_clear()
		Kind.TARGET:
			_draw_target()
		Kind.CHECK:
			draw_circle(Vector2.ZERO, DESIGN_SIZE / 2.0 - 2.0, color, false, 3.0, true)
			draw_polyline(PackedVector2Array([Vector2(-7, 0), Vector2(-2, 5), Vector2(7, -5)]), color, 3.5, true)


# A target: two rings and a dot (the daily drill).
func _draw_target() -> void:
	draw_circle(Vector2.ZERO, 13.0, color, false, 3.0, true)
	draw_circle(Vector2.ZERO, 6.5, color, false, 3.0, true)
	draw_circle(Vector2.ZERO, 2.0, color, true, -1.0, true)


# A pencil pointing down and to the left.
func _draw_pencil() -> void:
	draw_set_transform(size / 2.0, PI / 4.0, Vector2.ONE * icon_scale)
	var body := PackedVector2Array([Vector2(-5, -13), Vector2(5, -13), Vector2(5, 5),
			Vector2(0, 13), Vector2(-5, 5), Vector2(-5, -13)])
	draw_polyline(body, color, 3.0, true)
	draw_line(Vector2(-5, 5), Vector2(5, 5), color, 2.5, true)
	draw_line(Vector2(-5, -8), Vector2(5, -8), color, 2.5, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-2, 9), Vector2(2, 9), Vector2(0, 13)]), color)


# An arrow curving back to the left.
func _draw_undo() -> void:
	draw_arc(Vector2(1, 3), 10.0, -PI, 0.5, 20, color, 3.0, true)
	_polygon(PackedVector2Array([Vector2(-15, 2), Vector2(-5, 2), Vector2(-10, 10)]))


# A cross.
func _draw_clear() -> void:
	draw_line(Vector2(-9, -9), Vector2(9, 9), color, 3.5, true)
	draw_line(Vector2(9, -9), Vector2(-9, 9), color, 3.5, true)


# A winding path through three nodes.
func _draw_learn() -> void:
	var points := PackedVector2Array()
	_curve(points, Vector2(-9, 10), Vector2(4, 10), Vector2(12, 7), Vector2(8, 2))
	_curve(points, Vector2(8, 2), Vector2(4, -3), Vector2(-8, -1), Vector2(-7, -6))
	_curve(points, Vector2(-7, -6), Vector2(-6, -10), Vector2(0, -10), Vector2(9, -10))
	points.append(Vector2(9, -10))
	draw_polyline(points, color, 3.0, true)
	for point: Vector2 in [Vector2(-10, 10), Vector2(8, 2), Vector2(10, -10)]:
		draw_circle(point, 4.5, color, true, -1.0, true)


# A calendar with today marked.
func _draw_daily() -> void:
	_outline(Rect2(-13, -11, 26, 25), 4)
	draw_rect(Rect2(-12, -8, 24, 5), color)
	draw_line(Vector2(-7, -15), Vector2(-7, -9), color, 3.0)
	draw_line(Vector2(7, -15), Vector2(7, -9), color, 3.0)
	draw_style_box(UiStyle.flat_box(color, 2), Rect2(-4, 2, 8, 8))


# Three stacked cards.
func _draw_packs() -> void:
	_outline(Rect2(-13, -2, 26, 16), 4)
	draw_line(Vector2(-9, -7), Vector2(9, -7), color, 3.0, true)
	draw_line(Vector2(-5, -12), Vector2(5, -12), color, 3.0, true)


# A magnifier over a small grid.
func _draw_solver() -> void:
	var lens := Vector2(-3, -3)
	draw_circle(lens, 11.0, color, false, 3.0, true)
	for offset: float in [-3.5, 3.5]:
		draw_line(lens + Vector2(offset, -7), lens + Vector2(offset, 7), color, 1.5)
		draw_line(lens + Vector2(-7, offset), lens + Vector2(7, offset), color, 1.5)
	draw_line(Vector2(5, 5), Vector2(13, 13), color, 4.5, true)


# Three sliders.
func _draw_settings() -> void:
	var knobs: Array[float] = [5.0, -6.0, 2.0]
	for i: int in knobs.size():
		var y: float = -10.0 + i * 10.0
		draw_line(Vector2(-14, y), Vector2(14, y), color, 2.5, true)
		draw_circle(Vector2(knobs[i], y), 4.5, color, true, -1.0, true)


func _draw_star() -> void:
	var points := PackedVector2Array()
	for i: int in 10:
		var radius: float = 20.0 if i % 2 == 0 else 9.0
		points.append(Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * radius)
	_polygon(points)


func _draw_flame() -> void:
	var points := PackedVector2Array()
	var tip := Vector2(2, -22)
	_curve(points, tip, Vector2(4, -10), Vector2(17, -6), Vector2(16, 6))
	_curve(points, Vector2(16, 6), Vector2(15, 26), Vector2(-15, 26), Vector2(-16, 6))
	_curve(points, Vector2(-16, 6), Vector2(-16, -2), Vector2(-12, -7), Vector2(-9, -10))
	_curve(points, Vector2(-9, -10), Vector2(-7, -5), Vector2(-5, -3), Vector2(-3, -3))
	_curve(points, Vector2(-3, -3), Vector2(-5, -11), Vector2(-3, -17), tip)
	points.remove_at(points.size() - 1)  # the curve ends where the polygon starts
	_polygon(points)


# Appends a cubic curve from [param a] up to, not including, [param d].
func _curve(into: PackedVector2Array, a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> void:
	for i: int in CURVE_STEPS:
		into.append(a.bezier_interpolate(b, c, d, float(i) / CURVE_STEPS))


# A filled polygon with an antialiased edge.
func _polygon(points: PackedVector2Array) -> void:
	draw_colored_polygon(points, color)
	var loop: PackedVector2Array = points.duplicate()
	loop.append(points[0])
	draw_polyline(loop, color, 1.0, true)


func _outline(rect: Rect2, radius: int) -> void:
	var box := UiStyle.flat_box(color, radius)
	box.draw_center = false
	box.set_border_width_all(3)
	box.border_color = color
	draw_style_box(box, rect)
