extends PanelContainer
## A heart space: pick a place, then tell a story that happened there.

signal finished

const PLACES: Array[Dictionary] = [
	{"name_key": "PLACE_GRANDMA", "art": preload("res://games/party_path/art/grandma.svg")},
	{"name_key": "PLACE_PLAYGROUND", "art": preload("res://games/party_path/art/playground.svg")},
	{"name_key": "PLACE_GRANDPA", "art": preload("res://games/party_path/art/grandpa.svg")},
	{"name_key": "PLACE_BEACH", "art": preload("res://games/party_path/art/beach.svg")},
	{"name_key": "PLACE_AUNT", "art": preload("res://games/party_path/art/aunt.svg")},
	{"name_key": "PLACE_UNCLE", "art": preload("res://games/party_path/art/uncle.svg")},
]
const BUTTON_SIZE := Vector2(196, 220)

@onready var _choices: Control = %Choices
@onready var _grid: GridContainer = %Places
@onready var _story: BoxContainer = %Story


func _ready() -> void:
	for place in PLACES:
		var button := Button.new()
		button.text = place.name_key
		button.icon = place.art
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_font_size_override("font_size", 24)
		button.custom_minimum_size = BUTTON_SIZE
		button.pressed.connect(_choose.bind(place))
		_grid.add_child(button)
	%DoneButton.pressed.connect(_finish)
	resized.connect(_layout)
	_layout()


func open() -> void:
	_choices.show()
	_story.hide()
	show()


func _layout() -> void:
	_grid.columns = 6 if size.x > (BUTTON_SIZE.x + 20.0) * 6.0 else 3
	_story.vertical = size.y > size.x


func _choose(place: Dictionary) -> void:
	%Picture.texture = place.art
	%PlaceName.text = place.name_key
	_choices.hide()
	_story.show()


func _finish() -> void:
	hide()
	finished.emit()
