class_name JigsawPiece
extends Node2D
## One piece of the picture. Its origin is the middle of its cell.

const INK := Color("1d1a26")
const GLIDE_SECONDS := 0.2

## Where it belongs on the board.
var home: Vector2
## Where it waits beside the board, and how small it is there.
var slot: Vector2
var slot_scale := 1.0
var is_placed := false

var _line := Line2D.new()
var _glide: Tween


func _init(picture: Texture2D, outline: PackedVector2Array, center: Vector2) -> void:
	home = center
	var shape := Polygon2D.new()
	shape.texture = picture
	shape.polygon = outline
	var uv := PackedVector2Array()
	for point in outline:
		uv.append(point + center)
	shape.uv = uv
	add_child(shape)
	_line.points = outline
	_line.closed = true
	_line.width = 4.0
	_line.default_color = INK
	_line.joint_mode = Line2D.LINE_JOINT_ROUND
	add_child(_line)


func glide_to(point: Vector2, new_scale: float) -> void:
	_stop()
	_glide = create_tween().set_parallel()
	_glide.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_glide.tween_property(self, "position", point, GLIDE_SECONDS)
	_glide.tween_property(self, "scale", Vector2.ONE * new_scale, GLIDE_SECONDS)


func return_to_slot() -> void:
	glide_to(slot, slot_scale)


## Follows a finger at full size.
func lift_to(point: Vector2) -> void:
	_stop()
	scale = Vector2.ONE
	position = point


func place() -> void:
	is_placed = true
	glide_to(home, 1.0)


## Hides the cut lines once the picture is complete.
func fade_line() -> void:
	create_tween().tween_property(_line, "modulate:a", 0.0, 0.6)


func _stop() -> void:
	if _glide:
		_glide.kill()
