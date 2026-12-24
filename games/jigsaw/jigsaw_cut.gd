class_name JigsawCut
extends RefCounted
## Cuts a picture into interlocking pieces. Each cut is different.

## How far tabs stick out, compared with the shorter side of a cell.
const TAB_REACH := 0.25
const TAB_RADIUS := 0.1
const ARC_STEPS := 12

var grid: Vector2i
var cell: Vector2

## For every inner edge, which way its tab points: 1 or -1.
var _right_tabs: Dictionary[Vector2i, int] = {}
var _bottom_tabs: Dictionary[Vector2i, int] = {}


func _init(pieces: Vector2i, picture_size: Vector2) -> void:
	grid = pieces
	cell = picture_size / Vector2(grid)
	for y in grid.y:
		for x in grid.x:
			_right_tabs[Vector2i(x, y)] = [1, -1].pick_random() if x < grid.x - 1 else 0
			_bottom_tabs[Vector2i(x, y)] = [1, -1].pick_random() if y < grid.y - 1 else 0


func center_of(at: Vector2i) -> Vector2:
	return (Vector2(at) + Vector2(0.5, 0.5)) * cell


## The space a piece can take up, tabs included.
func extent() -> Vector2:
	return cell + Vector2.ONE * minf(cell.x, cell.y) * TAB_REACH * 2.0


## The shape of a piece, around its center.
func outline_of(at: Vector2i) -> PackedVector2Array:
	var half := cell / 2.0
	var corners: Array[Vector2] = [
		Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
		Vector2(half.x, half.y), Vector2(-half.x, half.y),
	]
	var tabs: Array[int] = [
		-_bottom_tabs.get(at + Vector2i.UP, 0), _right_tabs[at],
		_bottom_tabs[at], -_right_tabs.get(at + Vector2i.LEFT, 0),
	]
	var points := PackedVector2Array()
	for side in 4:
		_add_side(points, corners[side], corners[(side + 1) % 4], tabs[side])
	return points


## Adds one side, without its last point. The tab is symmetrical, so the piece
## on the other side gets exactly the same line.
func _add_side(points: PackedVector2Array, from: Vector2, to: Vector2, tab: int) -> void:
	points.append(from)
	if tab == 0:
		return
	var along := (to - from).normalized()
	# The corners go clockwise, so this points out of the piece.
	var out := Vector2(along.y, -along.x) * tab
	var unit := minf(cell.x, cell.y)
	var middle := (from + to) / 2.0
	var shape := PackedVector2Array([Vector2(-0.1, 0.0), Vector2(-0.075, 0.05)])
	for step in ARC_STEPS + 1:
		var angle := deg_to_rad(lerpf(220.0, -40.0, float(step) / ARC_STEPS))
		shape.append(Vector2(0.0, TAB_REACH - TAB_RADIUS) + Vector2.from_angle(angle) * TAB_RADIUS)
	shape.append_array([Vector2(0.075, 0.05), Vector2(0.1, 0.0)])
	for point in shape:
		points.append(middle + (along * point.x + out * point.y) * unit)
