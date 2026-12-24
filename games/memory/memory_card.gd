class_name MemoryCard
extends Button
## One card, animated from still images only.

const BACK := preload("res://games/memory/art/back.svg")
const BACK_COLOR := Color("7c6fd6")
const FACE_COLOR := Color.WHITE

var _face: Texture2D
var _style: StyleBoxFlat


func _init(face: Texture2D) -> void:
	_face = face
	expand_icon = true
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_to_group(Sound.OWN_SOUND)


func _ready() -> void:
	_style = get_theme_stylebox("normal").duplicate()
	for state in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, _style)
	_show_side(false)


func flip(face_up: bool) -> void:
	pivot_offset = size / 2.0
	var tween := create_tween()
	tween.tween_property(self, "scale:x", 0.0, 0.1)
	tween.tween_callback(_show_side.bind(face_up))
	tween.tween_property(self, "scale:x", 1.0, 0.1)


func bounce(delay: float) -> void:
	pivot_offset = size / 2.0
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "scale", Vector2.ONE * 1.12, 0.12)
	tween.tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)


func _show_side(face_up: bool) -> void:
	icon = _face if face_up else BACK
	_style.bg_color = FACE_COLOR if face_up else BACK_COLOR
