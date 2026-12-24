class_name Critter
extends Node2D
## An animal that may wear a hat. Its origin is between its feet.

const NO_HAT := -1
const HATS: Array[Texture2D] = [
	preload("res://games/find_animal/art/party_hat.svg"),
	preload("res://games/find_animal/art/top_hat.svg"),
	preload("res://games/find_animal/art/cap.svg"),
	preload("res://games/find_animal/art/crown.svg"),
	preload("res://games/find_animal/art/bow.svg"),
]
## Where the top of each head is, from 0 at the top of the picture to 1, in the
## order of Animals.ALL.
const HEAD_TOPS: Array[float] = [0.115, 0.1, 0.235, 0.18, 0.095, 0.05]
const HAT_SIZE := Vector2(0.44, 0.33)
## How far a hat comes down over the head.
const HAT_OVERLAP := 0.05

## The animal's place in Animals.ALL and the hat's in HATS.
var look: Vector2i
var side: float
## How far it is from its place while hopping.
var offset_y := 0.0:
	set(value):
		position.y += value - offset_y
		offset_y = value

var _motion: Tween


func _init(new_look: Vector2i, new_side: float) -> void:
	look = new_look
	side = new_side


func _draw() -> void:
	var corner := Vector2(-side / 2.0, -side)
	draw_texture_rect(Animals.ALL[look.x], Rect2(corner, Vector2.ONE * side), false)
	if look.y != NO_HAT:
		var hat := HAT_SIZE * side
		var bottom := -side * (1.0 - HEAD_TOPS[look.x] - HAT_OVERLAP)
		draw_texture_rect(HATS[look.y], Rect2(Vector2(-hat.x / 2.0, bottom - hat.y), hat), false)


## The middle of the head, the part that shows in a crowd.
func head() -> Vector2:
	return position + Vector2(0, -side * 0.65)


func covers(point: Vector2) -> bool:
	return Rect2(-side * 0.36, -side * 0.95, side * 0.72, side * 0.95).has_point(point - position)


## Not the one: shakes its head.
func shake() -> void:
	_restart()
	for angle: float in [0.12, -0.12, 0.08, -0.08, 0.0]:
		_motion.tween_property(self, "rotation", angle, 0.07)


func hop() -> void:
	_restart()
	for height: float in [0.3, 0.15]:
		_motion.tween_property(self, "offset_y", -side * height, 0.14).set_ease(Tween.EASE_OUT)
		_motion.tween_property(self, "offset_y", 0.0, 0.14).set_ease(Tween.EASE_IN)


func _restart() -> void:
	if _motion:
		_motion.kill()
	rotation = 0.0
	offset_y = 0.0
	_motion = create_tween().set_trans(Tween.TRANS_QUAD)
