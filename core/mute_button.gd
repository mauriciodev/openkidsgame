extends Button
## Turns all sound off and on. The choice is remembered.

const ON := preload("res://core/art/sound_on.svg")
const OFF := preload("res://core/art/sound_off.svg")


func _ready() -> void:
	pressed.connect(_toggle)
	Sound.muted_changed.connect(_refresh)
	_refresh()


func _toggle() -> void:
	Sound.muted = not Sound.muted


func _refresh() -> void:
	icon = OFF if Sound.muted else ON
