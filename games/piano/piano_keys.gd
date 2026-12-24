class_name PianoKeys
extends Control
## One octave of piano keys, from C to C. Takes several fingers at once, and
## sliding a finger plays each key it reaches.

signal played(semitone: int)

const HAND := preload("res://core/art/hand.svg")
const WHITE: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]
## Each black key, and how many white keys are to its left.
const BLACK: Dictionary[int, int] = {1: 1, 3: 2, 6: 4, 8: 5, 10: 6}
const NOTE_NAMES: Array[String] = [
	"NOTE_C", "NOTE_D", "NOTE_E", "NOTE_F", "NOTE_G", "NOTE_A", "NOTE_B", "NOTE_C",
]
const DOT_COLORS: Array[Color] = [
	Color("ff7b7b"), Color("ffa94d"), Color("ffd43b"), Color("7fd88b"),
	Color("66d9e8"), Color("74c0fc"), Color("b197fc"), Color("ff7b7b"),
]
const INK := Color("1d1a26")
const GLOW := Color("ffc93c")
const PRESSED := Color("dcd6f7")
const NOBODY := -1
## Stands for the mouse among the finger numbers.
const MOUSE := -1

## The key to point at, or NOBODY.
var hint := NOBODY:
	set(value):
		hint = value
		_time = 0.0
		set_process(hint != NOBODY)
		queue_redraw()

## The key under each finger.
var _held: Dictionary[int, int] = {}
var _time := 0.0
var _box := StyleBoxFlat.new()


func _ready() -> void:
	_box.border_color = INK
	_box.set_border_width_all(4)
	_box.corner_radius_bottom_left = 16
	_box.corner_radius_bottom_right = 16
	set_process(false)
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func key_rect(semitone: int) -> Rect2:
	var width := size.x / WHITE.size()
	if BLACK.has(semitone):
		var black_width := width * 0.66
		return Rect2(BLACK[semitone] * width - black_width / 2.0, 0, black_width, size.y * 0.56)
	return Rect2(WHITE.find(semitone) * width, 0, width, size.y)


## The key at a point, or NOBODY.
func key_at(point: Vector2) -> int:
	# Black keys lie on top of the white ones.
	for semitone in BLACK:
		if key_rect(semitone).has_point(point):
			return semitone
	for semitone in WHITE:
		if key_rect(semitone).has_point(point):
			return semitone
	return NOBODY


func _gui_input(event: InputEvent) -> void:
	# As in the balloon game, touches are read directly so that several fingers
	# work at once, and the mouse events made from them are ignored.
	if event is InputEventScreenTouch:
		if event.pressed:
			_move(event.index, event.position)
		else:
			_lift(event.index)
	elif event is InputEventScreenDrag:
		_move(event.index, event.position)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:
			# Browsers also send mouse movements after touches, with the button
			# apparently down, so only follow a mouse that really clicked.
			if _held.has(MOUSE):
				_move(MOUSE, event.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_move(MOUSE, event.position)
			else:
				_lift(MOUSE)


func _move(finger: int, point: Vector2) -> void:
	var key := key_at(point)
	if _held.get(finger, NOBODY) == key:
		return
	_held[finger] = key
	queue_redraw()
	if key != NOBODY:
		played.emit(key)


func _lift(finger: int) -> void:
	_held.erase(finger)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	for index in WHITE.size():
		var rect := key_rect(WHITE[index])
		_draw_key(WHITE[index], rect, Color.WHITE)
		# Small enough to stay clear of the black keys on short pianos.
		var radius := minf(rect.size.x * 0.34, rect.size.y * 0.15)
		var center := Vector2(rect.get_center().x, rect.end.y - radius - 14.0)
		draw_circle(center, radius, DOT_COLORS[index])
		draw_string(
			font, Vector2(rect.position.x, center.y + 9.0), tr(NOTE_NAMES[index]),
			HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 26, INK
		)
	for semitone in BLACK:
		_draw_key(semitone, key_rect(semitone), INK)
	if hint != NOBODY:
		_draw_hand()


func _draw_key(semitone: int, rect: Rect2, color: Color) -> void:
	_box.bg_color = color
	if semitone == hint:
		_box.bg_color = color.lerp(GLOW, 0.75 + 0.25 * sin(_time * 5.0))
	if _held.values().has(semitone):
		_box.bg_color = PRESSED if semitone != hint else GLOW
	draw_style_box(_box, rect)


## A hand that keeps tapping the key to play next.
func _draw_hand() -> void:
	var rect := key_rect(hint)
	var side := minf(rect.size.y * 0.4, 110.0)
	var lift := absf(sin(_time * 4.0)) * side * 0.2
	# The fingertip is a little left of the middle of the picture.
	var tip := Vector2(rect.get_center().x, rect.end.y - minf(rect.size.y * 0.35, 190.0))
	if rect.size.x > side:
		# Beside the note's name instead of over it.
		tip.x += rect.size.x * 0.3
	var corner := tip + Vector2(-side * 0.37, lift)
	corner.x = minf(corner.x, size.x - side)
	draw_texture_rect(HAND, Rect2(corner, Vector2.ONE * side), false)
