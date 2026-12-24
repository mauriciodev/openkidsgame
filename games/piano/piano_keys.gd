class_name PianoKeys
extends Control
## One octave of piano keys, from C to C. Takes several fingers at once, and
## sliding a finger plays each key it reaches. Also played from a computer
## keyboard: A to K are the white keys, and the row above has the black ones.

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
## The letter for each semitone, by its place on the keyboard.
const LETTERS: Array[Key] = [
	KEY_A, KEY_W, KEY_S, KEY_E, KEY_D, KEY_F, KEY_T, KEY_G, KEY_Y, KEY_H, KEY_U, KEY_J, KEY_K,
]
const INK := Color("1d1a26")
const BLACK_FACE := Color("464056")
const WHITE_EDGE := Color("c9c4d8")
const LETTER_ON_WHITE := Color("8a849c")
const GLOW := Color("ffc93c")
const PRESSED := Color("dcd6f7")
const BLACK_PRESSED := Color("7c6fd6")
const NOBODY := -1
## Stands for the mouse among the finger numbers.
const MOUSE := -1
## Keyboard letters count as fingers, numbered from here.
const FIRST_LETTER := 1000
## How thick a key looks at the front, and how far it sinks.
const EDGE := 16.0
const SINK := 11.0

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
## Tablets and phones have no use for the letters.
var _show_letters := not DisplayServer.is_touchscreen_available()
var _base := _make_box(4)
var _face := _make_box(0)


func _ready() -> void:
	set_process(false)
	resized.connect(queue_redraw)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _notification(what: int) -> void:
	# A letter released in another window is never heard of.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_held.clear()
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
			_hold(event.index, key_at(event.position))
		else:
			_lift(event.index)
	elif event is InputEventScreenDrag:
		_hold(event.index, key_at(event.position))
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:
			# Browsers also send mouse movements after touches, with the button
			# apparently down, so only follow a mouse that really clicked.
			if _held.has(MOUSE):
				_hold(MOUSE, key_at(event.position))
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_hold(MOUSE, key_at(event.position))
			else:
				_lift(MOUSE)


func _unhandled_key_input(event: InputEvent) -> void:
	# The physical key, so that the letters stay in a row on any keyboard.
	var semitone := LETTERS.find(event.physical_keycode)
	if semitone < 0 or event.echo:
		return
	if not event.pressed:
		_lift(FIRST_LETTER + semitone)
	elif not (event.ctrl_pressed or event.alt_pressed or event.meta_pressed):
		_show_letters = true
		_hold(FIRST_LETTER + semitone, semitone)


func _hold(finger: int, key: int) -> void:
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
	for index in WHITE.size():
		var semitone := WHITE[index]
		var face := _draw_key(semitone, Color.WHITE, WHITE_EDGE)
		var radius := minf(face.size.x * 0.34, size.y * 0.11)
		var center := Vector2(face.get_center().x, face.end.y - radius - 12.0)
		draw_circle(center, radius, INK)
		draw_circle(center, radius - 3.0, DOT_COLORS[index])
		_write(tr(NOTE_NAMES[index]), center, 28, INK)
		_write_letter(semitone, Vector2(center.x, center.y - radius - 20.0), LETTER_ON_WHITE)
	for semitone in BLACK:
		var face := _draw_key(semitone, BLACK_FACE, INK)
		_write_letter(semitone, Vector2(face.get_center().x, face.end.y - 28.0), Color.WHITE)
	if hint != NOBODY:
		_draw_hand()


## Draws one key and returns its top, which sinks while the key is held.
func _draw_key(semitone: int, color: Color, edge: Color) -> Rect2:
	var rect := key_rect(semitone)
	var held := _held.values().has(semitone)
	if semitone == hint:
		color = GLOW if held else color.lerp(GLOW, 0.75 + 0.25 * sin(_time * 5.0))
	elif held:
		color = PRESSED if WHITE.has(semitone) else BLACK_PRESSED
	_base.bg_color = edge
	draw_style_box(_base, rect)
	var side := 4.0 if WHITE.has(semitone) else 8.0
	var face := Rect2(rect.position + Vector2(side, 4), rect.size - Vector2(side * 2.0, 4.0 + EDGE))
	if held:
		face.size.y += SINK
	_face.bg_color = color
	draw_style_box(_face, face)
	return face


func _write(text: String, center: Vector2, font_size: int, color: Color) -> void:
	var font := get_theme_default_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := center + Vector2(-width / 2.0, font_size * 0.36)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _write_letter(semitone: int, center: Vector2, color: Color) -> void:
	if _show_letters:
		_write(OS.get_keycode_string(LETTERS[semitone]), center, 26, color)


## A hand that keeps tapping the key to play next.
func _draw_hand() -> void:
	var rect := key_rect(hint)
	var side := minf(rect.size.y * 0.4, 110.0)
	var lift := absf(sin(_time * 4.0)) * side * 0.2
	# The fingertip is a little left of the middle of the picture.
	var tip := Vector2(rect.get_center().x, rect.end.y - minf(rect.size.y * 0.35, 270.0))
	if rect.size.x > side:
		# Beside the note's name instead of over it.
		tip.x += rect.size.x * 0.3
	var corner := tip + Vector2(-side * 0.37, lift)
	corner.x = minf(corner.x, size.x - side)
	draw_texture_rect(HAND, Rect2(corner, Vector2.ONE * side), false)


static func _make_box(border: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.border_color = INK
	box.set_border_width_all(border)
	box.corner_radius_bottom_left = 16
	box.corner_radius_bottom_right = 16
	return box
