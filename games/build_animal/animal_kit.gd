class_name AnimalKit
## The shared animals taken apart. If an animal's picture in core/ changes, its
## pieces here must change too.
##
## All pictures use the same coordinates, those of the original drawings, where
## every head and body is in about the same place. So any part has a sensible
## place on any animal.

enum Kind { EARS, EYES, MOUTH, TAIL, WINGS, FEET }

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
const BASE_LAYER := 1
## Parts below BASE_LAYER go behind the animal.
const LAYERS: Dictionary[Kind, int] = {
	Kind.EARS: 0, Kind.TAIL: 0, Kind.WINGS: 0, Kind.EYES: 2, Kind.FEET: 2, Kind.MOUTH: 3,
}

const ROUND_EYES := preload("res://games/build_animal/art/round_eyes.svg")
## The parts of each animal, in the order of Animals.ALL. "center" is the
## middle of the picture's viewBox.
const PARTS: Array[Array] = [
	[
		{
			kind = Kind.EARS, center = Vector2(384, 177),
			picture = preload("res://games/build_animal/art/cat_ears.svg"),
		},
		{kind = Kind.EYES, center = Vector2(384, 284), picture = ROUND_EYES},
		{
			kind = Kind.MOUTH, center = Vector2(384, 339),
			picture = preload("res://games/build_animal/art/cat_mouth.svg"),
		},
		{
			kind = Kind.TAIL, center = Vector2(245, 562),
			picture = preload("res://games/build_animal/art/cat_tail.svg"),
		},
	],
	[
		{
			# These hang in front of the head.
			kind = Kind.EARS, center = Vector2(384, 271), layer = 2,
			picture = preload("res://games/build_animal/art/dog_ears.svg"),
		},
		{kind = Kind.EYES, center = Vector2(384, 268), picture = ROUND_EYES},
		{
			kind = Kind.MOUTH, center = Vector2(384, 352),
			picture = preload("res://games/build_animal/art/dog_mouth.svg"),
		},
		{
			kind = Kind.TAIL, center = Vector2(548, 536),
			picture = preload("res://games/build_animal/art/dog_tail.svg"),
		},
	],
	[
		{
			kind = Kind.EARS, center = Vector2(384, 116),
			picture = preload("res://games/build_animal/art/rabbit_ears.svg"),
		},
		{kind = Kind.EYES, center = Vector2(384, 284), picture = ROUND_EYES},
		{
			kind = Kind.MOUTH, center = Vector2(384, 353),
			picture = preload("res://games/build_animal/art/rabbit_mouth.svg"),
		},
		{
			kind = Kind.TAIL, center = Vector2(540, 590),
			picture = preload("res://games/build_animal/art/rabbit_tail.svg"),
		},
	],
	[
		{
			kind = Kind.EYES, center = Vector2(384, 181),
			picture = preload("res://games/build_animal/art/frog_eyes.svg"),
		},
		{
			kind = Kind.MOUTH, center = Vector2(384, 324),
			picture = preload("res://games/build_animal/art/frog_mouth.svg"),
		},
		{
			kind = Kind.FEET, center = Vector2(384, 644),
			picture = preload("res://games/build_animal/art/frog_feet.svg"),
		},
	],
	[
		{
			kind = Kind.EARS, center = Vector2(384, 266),
			picture = preload("res://games/build_animal/art/elephant_ears.svg"),
		},
		{kind = Kind.EYES, center = Vector2(384, 264), picture = ROUND_EYES},
		{
			kind = Kind.MOUTH, center = Vector2(402, 404),
			picture = preload("res://games/build_animal/art/elephant_trunk.svg"),
		},
	],
	[
		{
			kind = Kind.EYES, center = Vector2(384, 278),
			picture = preload("res://games/build_animal/art/penguin_eyes.svg"),
		},
		{
			kind = Kind.MOUTH, center = Vector2(384, 326),
			picture = preload("res://games/build_animal/art/penguin_beak.svg"),
		},
		{
			kind = Kind.WINGS, center = Vector2(384, 500),
			picture = preload("res://games/build_animal/art/penguin_wings.svg"),
		},
	],
]


## Parts of other animals to mix in. None looks the same as another, or as a
## part the animal needs. Those that compete with a needed part come first.
static func decoys_for(animal: int, count: int) -> Array[Dictionary]:
	var seen := {}
	var kinds := []
	for part: Dictionary in PARTS[animal]:
		seen[part.picture] = true
		kinds.append(part.kind)
	var others: Array[Dictionary] = []
	for parts in PARTS:
		for part: Dictionary in parts:
			if not seen.has(part.picture):
				seen[part.picture] = true
				others.append(part)
	others.shuffle()
	kinds.shuffle()
	var decoys: Array[Dictionary] = []
	for kind: Kind in kinds:
		for part in others:
			if part.kind == kind:
				decoys.append(part)
				break
	for part in others:
		if not decoys.has(part):
			decoys.append(part)
	return decoys.slice(0, count)
