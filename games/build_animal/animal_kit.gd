class_name AnimalKit
## The shared animals taken apart. If an animal's picture in core/ changes, its
## pieces here must change too.
##
## All pictures use the coordinates of the original drawings.

## How many of a part there are. A pair has one on each side of MIDDLE, and
## MIRRORED ones face each other.
enum Count { ONE, PAIR, MIRRORED }

const MIDDLE := 384.0
## The part of the drawings that all the animals fit in.
const AREA := Rect2(44, 6, 680, 680)
const BASE_CENTER := Vector2(384, 386)
## What is left without the parts, in the order of Animals.ALL.
const BASES: Array[Texture2D] = [
	preload("res://games/build_animal/art/cat_base.svg"),
	preload("res://games/build_animal/art/dog_base.svg"),
	preload("res://games/build_animal/art/rabbit_base.svg"),
	preload("res://games/build_animal/art/frog_base.svg"),
	preload("res://games/build_animal/art/elephant_base.svg"),
	preload("res://games/build_animal/art/penguin_base.svg"),
]
const BEHIND := 0
const BASE_LAYER := 1
const FRONT := 2

const ROUND_EYE := preload("res://games/build_animal/art/round_eye.svg")
## The parts of each animal, in the order of Animals.ALL. "center" is the
## middle of the picture's viewBox: for two parts, that of the left one.
const PARTS: Array[Array] = [
	[
		{
			center = Vector2(293, 177), count = Count.MIRRORED, layer = BEHIND,
			picture = preload("res://games/build_animal/art/cat_ear.svg"),
		},
		{center = Vector2(312, 284), count = Count.PAIR, layer = FRONT, picture = ROUND_EYE},
		{
			center = Vector2(384, 339), count = Count.ONE, layer = FRONT,
			picture = preload("res://games/build_animal/art/cat_mouth.svg"),
		},
		{
			center = Vector2(322, 640), count = Count.PAIR, layer = FRONT,
			picture = preload("res://games/build_animal/art/cat_paw.svg"),
		},
		{
			center = Vector2(245, 562), count = Count.ONE, layer = BEHIND,
			picture = preload("res://games/build_animal/art/cat_tail.svg"),
		},
	],
	[
		{
			center = Vector2(228, 271), count = Count.MIRRORED, layer = FRONT,
			picture = preload("res://games/build_animal/art/dog_ear.svg"),
		},
		{center = Vector2(318, 268), count = Count.PAIR, layer = FRONT, picture = ROUND_EYE},
		{
			center = Vector2(384, 352), count = Count.ONE, layer = FRONT,
			picture = preload("res://games/build_animal/art/dog_mouth.svg"),
		},
		{
			center = Vector2(322, 640), count = Count.PAIR, layer = FRONT,
			picture = preload("res://games/build_animal/art/dog_paw.svg"),
		},
		{
			center = Vector2(548, 536), count = Count.ONE, layer = BEHIND,
			picture = preload("res://games/build_animal/art/dog_tail.svg"),
		},
	],
	[
		{
			center = Vector2(302, 116), count = Count.MIRRORED, layer = BEHIND,
			picture = preload("res://games/build_animal/art/rabbit_ear.svg"),
		},
		{center = Vector2(312, 284), count = Count.PAIR, layer = FRONT, picture = ROUND_EYE},
		{
			center = Vector2(384, 353), count = Count.ONE, layer = FRONT,
			picture = preload("res://games/build_animal/art/rabbit_mouth.svg"),
		},
		{
			center = Vector2(322, 640), count = Count.PAIR, layer = FRONT,
			picture = preload("res://games/build_animal/art/rabbit_paw.svg"),
		},
		{
			center = Vector2(540, 590), count = Count.ONE, layer = BEHIND,
			picture = preload("res://games/build_animal/art/rabbit_tail.svg"),
		},
	],
	[
		{
			center = Vector2(290, 184), count = Count.PAIR, layer = FRONT,
			picture = preload("res://games/build_animal/art/frog_eye.svg"),
		},
		{
			center = Vector2(384, 324), count = Count.ONE, layer = FRONT,
			picture = preload("res://games/build_animal/art/frog_mouth.svg"),
		},
		{
			center = Vector2(236, 580), count = Count.PAIR, layer = BEHIND,
			picture = preload("res://games/build_animal/art/frog_leg.svg"),
		},
		{
			center = Vector2(270, 644), count = Count.MIRRORED, layer = FRONT,
			picture = preload("res://games/build_animal/art/frog_foot.svg"),
		},
	],
	[
		{
			center = Vector2(194, 266), count = Count.MIRRORED, layer = BEHIND,
			picture = preload("res://games/build_animal/art/elephant_ear.svg"),
		},
		{center = Vector2(308, 264), count = Count.PAIR, layer = FRONT, picture = ROUND_EYE},
		{
			center = Vector2(402, 404), count = Count.ONE, layer = FRONT,
			picture = preload("res://games/build_animal/art/elephant_trunk.svg"),
		},
		{
			center = Vector2(316, 634), count = Count.PAIR, layer = FRONT,
			picture = preload("res://games/build_animal/art/elephant_foot.svg"),
		},
	],
	[
		{center = Vector2(318, 270), count = Count.PAIR, layer = FRONT, picture = ROUND_EYE},
		{
			center = Vector2(384, 326), count = Count.ONE, layer = FRONT,
			picture = preload("res://games/build_animal/art/penguin_beak.svg"),
		},
		{
			center = Vector2(224, 500), count = Count.MIRRORED, layer = BEHIND,
			picture = preload("res://games/build_animal/art/penguin_wing.svg"),
		},
		{
			center = Vector2(316, 650), count = Count.PAIR, layer = FRONT,
			picture = preload("res://games/build_animal/art/penguin_foot.svg"),
		},
	],
]


## Every place on an animal that needs a part.
static func spots_of(animal: int) -> Array[PartSpot]:
	var spots: Array[PartSpot] = []
	for part: Dictionary in PARTS[animal]:
		spots.append(PartSpot.new(part.picture, part.center, part.layer, false))
		if part.count != Count.ONE:
			var other := Vector2(MIDDLE * 2.0 - part.center.x, part.center.y)
			var flipped: bool = part.count == Count.MIRRORED
			spots.append(PartSpot.new(part.picture, other, part.layer, flipped))
	return spots


class PartSpot:
	var picture: Texture2D
	var center: Vector2
	var layer: int
	var flipped: bool

	func _init(
		new_picture: Texture2D, new_center: Vector2, new_layer: int, new_flipped: bool
	) -> void:
		picture = new_picture
		center = new_center
		layer = new_layer
		flipped = new_flipped
