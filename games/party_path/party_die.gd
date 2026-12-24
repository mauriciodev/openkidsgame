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

const HAND := preload("res://games/party_path/art/hand.svg")
const HAND_SIZE := 100.0
## Where the hand waits and where its finger touches, as fractions of the die.
const HAND_AWAY := Vector2(0.66, 0.62)
const HAND_TOUCHING := Vector2(0.42, 0.42)
const GLOW := Color("ffb300")
const INVITE_SECONDS := 1.1

var _face := 6
var _invitation: Tween
## How far the hand is pressing the die, from 0 to 1.
var _press := 0.0
var _hand := TextureRect.new()


func _init() -> void:
	add_to_group(Sound.OWN_SOUND)
	_hand.texture = HAND
	_hand.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_hand.size = Vector2.ONE * HAND_SIZE
	_hand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand.hide()
	add_child(_hand)


## Lets the player roll: a hand taps the glowing die until they do.
func invite() -> void:
	disabled = false
	_hand.show()
	_animate_invitation(0.0)
	_invitation = create_tween().set_loops()
	_invitation.tween_method(_animate_invitation, 0.0, 1.0, INVITE_SECONDS)


func _animate_invitation(time: float) -> void:
	_press = pow(sin(PI * time), 2.0)
	_hand.position = HAND_AWAY.lerp(HAND_TOUCHING, _press) * size
	pivot_offset = size / 2.0
	scale = Vector2.ONE * lerpf(1.06, 0.96, _press)
	queue_redraw()


func _stop_invitation() -> void:
	if _invitation:
		_invitation.kill()
	_hand.hide()
	scale = Vector2.ONE
	queue_redraw()


func roll(value: int) -> void:
	disabled = true
	_stop_invitation()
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
	if _hand.visible:
		var ring := StyleBoxFlat.new()
		ring.draw_center = false
		ring.border_color = GLOW
		ring.set_border_width_all(int(lerpf(8.0, 13.0, _press)))
		ring.set_corner_radius_all(40)
		draw_style_box(ring, Rect2(Vector2.ZERO, size).grow(10.0))
	for pip: Vector2 in PIPS[_face]:
		draw_circle(pip * size, size.x * 0.09, INK)
