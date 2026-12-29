class_name AnimalPart
extends Sprite2D
## A part that can be dragged onto the animal.

const GLIDE_SECONDS := 0.2
## Above everything else while it isn't on the animal.
const LOOSE_LAYER := 10

var is_worn := false
## The card it waits on.
var slot: Rect2

var _glide: Tween


func _init(spot: AnimalKit.PartSpot) -> void:
	texture = spot.picture
	flip_h = spot.flipped
	z_index = LOOSE_LAYER


## Small enough for its card, but never larger than on the animal.
func slot_scale() -> float:
	var room := slot.size * 0.84 / texture.get_size()
	return minf(1.0, minf(room.x, room.y))


func return_to_slot() -> void:
	_glide_to(slot.get_center(), slot_scale())


## Follows a finger at full size.
func lift_to(point: Vector2) -> void:
	_stop()
	scale = Vector2.ONE
	position = point


## A left ear also fits on the right: it turns around.
func wear_at(spot: AnimalKit.PartSpot) -> void:
	is_worn = true
	flip_h = spot.flipped
	z_index = spot.layer
	_glide_to(spot.center, 1.0)


func _glide_to(point: Vector2, new_scale: float) -> void:
	_stop()
	_glide = create_tween().set_parallel()
	_glide.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_glide.tween_property(self, "position", point, GLIDE_SECONDS)
	_glide.tween_property(self, "scale", Vector2.ONE * new_scale, GLIDE_SECONDS)


func _stop() -> void:
	if _glide:
		_glide.kill()
