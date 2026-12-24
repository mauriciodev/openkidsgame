class_name HomeScreen
extends Control
## Shows one card per registered game, in as many columns as fit.

const CARD_SCENE := preload("res://hub/game_card.tscn")
const MIN_CARD_SIZE := 260.0
const MAX_CARD_SIZE := 340.0
const GAP := 24

@onready var _scroll: ScrollContainer = %Scroll
@onready var _grid: GridContainer = %Grid


static func columns_for_width(width: float) -> int:
	return clampi(int((width + GAP) / (MIN_CARD_SIZE + GAP)), 2, 6)


func _ready() -> void:
	for game in GameRegistry.all():
		var card: GameCard = CARD_SCENE.instantiate()
		_grid.add_child(card)
		card.setup(game)
		card.pressed.connect(Navigator.open_game.bind(game))
	_scroll.resized.connect(_update_grid)
	_update_grid()


func _update_grid() -> void:
	var width := _scroll.size.x
	var columns := columns_for_width(width)
	var card_size := clampf((width - GAP * (columns - 1)) / columns, 0.0, MAX_CARD_SIZE)
	_grid.columns = columns
	for card: Control in _grid.get_children():
		card.custom_minimum_size = Vector2.ONE * floorf(card_size)
