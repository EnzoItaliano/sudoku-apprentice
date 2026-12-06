class_name LessonPath
extends Control
## The winding path of the Learn page: one [PathNode] per technique, joined by a line
## that is solid up to the furthest unlocked node and dotted towards locked ones.
## It lays the nodes out and draws the line; what they show is set on each node.
##
## Example:
## [codeblock]
## path.build(10)
## path.node_at(0).show_technique(1, tr("Naked Single"), tr("Available"), ProgressState.Status.AVAILABLE)
## path.set_open(0, true)
## [/codeblock]

## Horizontal node centres, repeating down the path, on a path [member design_width] wide.
@export var node_columns: Array[float] = [112.0, 192.0, 428.0, 348.0]
## Width the columns are designed for; a wider area centres the path, a narrower one
## squeezes it.
@export var design_width: float = 540.0
## Vertical distance between node centres, in pixels.
@export var node_spacing: float = 128.0
## Distance from the top (and bottom) to the first (and last) node centre, in pixels.
@export var end_margin: float = 72.0
## Widest a node's label grows, in pixels.
@export var max_label_width: float = 270.0
## Space a label keeps from the sides of the path, in pixels.
@export var label_side_margin: float = 20.0
## Extra space kept on the right for the scrollbar, in pixels.
@export var scrollbar_clearance: float = 4.0
## Width of the solid line, in pixels.
@export var line_width: float = 10.0
## Distance between the dots of the dotted line, in pixels.
@export var dot_spacing: float = 16.0
## Radius of those dots, in pixels.
@export var dot_radius: float = 4.0
## Straight pieces each curve between two nodes is drawn with.
@export var curve_steps: int = 60

var _palette: UiPalette = UiPalette.current()
var _nodes: Array[PathNode] = []
## Per node: whether it is unlocked (the line leading to it is then solid).
var _open: Array[bool] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(_layout)
	_palette = UiPalette.current()
	UiPalette.watch(_on_palette_changed)


## Creates [param count] nodes, top to bottom, replacing any earlier ones.
func build(count: int) -> void:
	for node: PathNode in _nodes:
		node.queue_free()
	_nodes.clear()
	_open.clear()
	for i: int in count:
		var node := PathNode.new()
		add_child(node)
		_nodes.append(node)
		_open.append(false)
	custom_minimum_size.y = 2.0 * end_margin + maxi(count - 1, 0) * node_spacing
	_layout()


## The node at [param index] (0 = top).
func node_at(index: int) -> PathNode:
	return _nodes[index]


## The centre of the disc at [param index], in this control's coordinates.
func node_center(index: int) -> Vector2:
	var column: float = minf(size.x, design_width)
	var x: float = (size.x - column) / 2.0 + node_columns[index % node_columns.size()] * column / design_width
	return Vector2(roundf(x), end_margin + index * node_spacing)


## Marks the node at [param index] as unlocked or locked, which styles the line to it.
func set_open(index: int, open: bool) -> void:
	_open[index] = open
	queue_redraw()


func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	queue_redraw()


func _layout() -> void:
	var column: float = minf(size.x, design_width)
	var left: float = (size.x - column) / 2.0
	for i: int in _nodes.size():
		var node: PathNode = _nodes[i]
		var center: Vector2 = node_center(i)
		var on_right: bool = center.x < size.x / 2.0
		# The label takes the side of the node with the most room.
		var room: float = left + column - label_side_margin - scrollbar_clearance - center.x if on_right \
				else center.x - left - label_side_margin
		node.place(center, on_right, clampf(room - node.label_offset, 0.0, max_label_width))
	queue_redraw()


func _draw() -> void:
	for i: int in _nodes.size() - 1:
		var from: Vector2 = node_center(i)
		var to: Vector2 = node_center(i + 1)
		var points := PackedVector2Array()
		var bend := Vector2(0, node_spacing / 2.0)
		for step: int in curve_steps + 1:
			points.append(from.bezier_interpolate(from + bend, to - bend, to, float(step) / curve_steps))
		if _open[i + 1]:
			draw_polyline(points, _palette.path_line, line_width, true)
		else:
			_draw_dotted(points)


# Dots every [member dot_spacing] pixels along [param points].
func _draw_dotted(points: PackedVector2Array) -> void:
	var travelled: float = 0.0
	for i: int in range(1, points.size()):
		var from: Vector2 = points[i - 1]
		var length: float = from.distance_to(points[i])
		while travelled + length >= dot_spacing:
			var used: float = dot_spacing - travelled
			from = from.move_toward(points[i], used)
			length -= used
			travelled = 0.0
			draw_circle(from, dot_radius, _palette.path_line_locked, true, -1.0, true)
		travelled += length
