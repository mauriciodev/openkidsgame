class_name PartyDie
extends Button
## A six-sided die to tap.

const INK := Color("1d1a26")
const TUMBLES := 9
const TUMBLE_SECONDS := 0.07
## Pip positions for each face, as fractions of the die.
const LOW := 0.27
const MID := 0.5
const HIGH := 0.73
const PIPS := {
	1: [Vector2(MID, MID)],
	2: [Vector2(LOW, LOW), Vector2(HIGH, HIGH)],
	3: [Vector2(LOW, LOW), Vector2(MID, MID), Vector2(HIGH, HIGH)],
	4: [Vector2(LOW, LOW), Vector2(HIGH, LOW), Vector2(LOW, HIGH), Vector2(HIGH, HIGH)],
	5: [
		Vector2(LOW, LOW), Vector2(HIGH, LOW), Vector2(MID, MID),
		Vector2(LOW, HIGH), Vector2(HIGH, HIGH),
	],
	6: [
		Vector2(LOW, LOW), Vector2(HIGH, LOW), Vector2(LOW, MID),
		Vector2(HIGH, MID), Vector2(LOW, HIGH), Vector2(HIGH, HIGH),
	],
}

var _face := 6
var _invitation: Tween


func _init() -> void:
	add_to_group(Sound.OWN_SOUND)


## Lets the player roll, wobbling to show that it's waiting.
func invite() -> void:
	disabled = false
	modulate = Color.WHITE
	pivot_offset = size / 2.0
	_invitation = create_tween().set_loops()
	_invitation.tween_interval(0.8)
	for angle: float in [0.12, -0.12, 0.08, 0.0]:
		_invitation.tween_property(self, "rotation", angle, 0.1)


func roll(value: int) -> void:
	disabled = true
	if _invitation:
		_invitation.kill()
	pivot_offset = size / 2.0
	var tween := create_tween()
	for tumble in TUMBLES:
		tween.tween_callback(_show_face.bind(randi_range(1, 6)))
		tween.tween_callback(Sound.knock)
		tween.tween_property(self, "rotation", TAU * (tumble + 1) / TUMBLES, TUMBLE_SECONDS)
	tween.tween_callback(_show_face.bind(value))
	tween.tween_property(self, "scale", Vector2.ONE * 1.15, 0.1)
	tween.tween_property(self, "scale", Vector2.ONE, 0.2)
	tween.tween_interval(0.25)
	await tween.finished
	rotation = 0.0


func _show_face(face: int) -> void:
	_face = face
	queue_redraw()


func _draw() -> void:
	for pip: Vector2 in PIPS[_face]:
		draw_circle(pip * size, size.x * 0.09, INK)
