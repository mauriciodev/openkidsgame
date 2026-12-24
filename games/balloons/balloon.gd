class_name Balloon
extends Node2D
## One balloon with an animal inside. Its origin is the middle of the round part.

const SHELL := preload("res://games/balloons/art/balloon.svg")
const SHELL_CENTER := Vector2(110, 120)
const ANIMAL_SIZE := 140.0
## A little larger than the drawing, to forgive small fingers.
const TOUCH_RADIUS := Vector2(112, 126)

## Horizontal position, from 0 (left) to 1 (right).
var across := 0.5
## Way up the screen, from 0 (start) to 1 (gone).
var progress := 0.0
var speed := randf_range(150.0, 210.0)

var _sway := randf() * TAU
var _shell := Sprite2D.new()
var _animal := Sprite2D.new()


func _init(animal: Texture2D, color: Color) -> void:
	_shell.texture = SHELL
	_shell.centered = false
	_shell.offset = -SHELL_CENTER
	_shell.modulate = color
	_animal.texture = animal
	_animal.scale = Vector2.ONE * ANIMAL_SIZE / animal.get_width()
	add_child(_shell)
	add_child(_animal)


func float_at(point: Vector2) -> void:
	var angle := _sway + progress * TAU * 3.0
	position = point + Vector2(sin(angle) * 14.0, 0.0)
	rotation = cos(angle) * 0.06


func is_touched(point: Vector2) -> bool:
	return ((point - position) / TOUCH_RADIUS).length_squared() <= 1.0


## Bursts, lets the animal jump out and fall, then removes itself.
func pop() -> void:
	_shell.hide()
	Sound.pop()
	var bits := CPUParticles2D.new()
	bits.one_shot = true
	bits.explosiveness = 1.0
	bits.amount = 16
	bits.lifetime = 0.6
	bits.spread = 180.0
	bits.gravity = Vector2(0, 600)
	bits.initial_velocity_min = 200.0
	bits.initial_velocity_max = 420.0
	bits.scale_amount_min = 8.0
	bits.scale_amount_max = 16.0
	bits.color = _shell.modulate
	add_child(bits)
	bits.emitting = true

	var jump := create_tween()
	jump.tween_property(_animal, "position:y", -80.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_OUT
	)
	jump.tween_property(_animal, "position:y", 1800.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_IN
	)
	jump.tween_callback(queue_free)
	var turn := create_tween().set_parallel()
	turn.tween_property(_animal, "scale", _animal.scale * 1.35, 0.3)
	turn.tween_property(_animal, "rotation", [-TAU, TAU].pick_random(), 1.4)
