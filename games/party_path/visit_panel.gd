extends PanelContainer
## A heart space: tell a story that happened in its place.

signal finished

@onready var _story: BoxContainer = %Story


func _ready() -> void:
	%DoneButton.pressed.connect(_finish)
	resized.connect(_layout)
	_layout()


func open(place: Dictionary) -> void:
	%Picture.texture = place.art
	%PlaceName.text = place.name_key
	show()


func _layout() -> void:
	_story.vertical = size.y > size.x


func _finish() -> void:
	hide()
	finished.emit()
