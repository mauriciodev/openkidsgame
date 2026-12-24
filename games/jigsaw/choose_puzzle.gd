extends PanelContainer
## Pick a picture, then how many pieces to cut it into.

signal chosen(picture: Texture2D, grid: Vector2i)

const PICTURES: Array[Texture2D] = [
	preload("res://games/jigsaw/pictures/bath.jpg"),
	preload("res://games/jigsaw/pictures/kitchen.jpg"),
	preload("res://games/jigsaw/pictures/laundry.jpg"),
	preload("res://games/jigsaw/pictures/shopping.jpg"),
]
const GRIDS: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3), Vector2i(4, 3)]
const BUTTON_SIZE := 280.0
const GAP := 20.0
const INK := Color("1d1a26")
const CELL_COLORS: Array[Color] = [
	Color("ffd6a5"), Color("b5e3fb"), Color("caf0b8"), Color("dcc8f7"), Color("fdf3a7"),
]

var _picture: Texture2D

@onready var _question: Label = %Question
@onready var _options: GridContainer = %Options


func _ready() -> void:
	resized.connect(_layout)
	_layout()


func open() -> void:
	_clear()
	_question.text = "JIGSAW_PICTURE"
	for picture in PICTURES:
		var button := _add_button()
		button.icon = picture
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.pressed.connect(_choose_picture.bind(picture))
	show()


func _choose_picture(picture: Texture2D) -> void:
	_picture = picture
	_clear()
	_question.text = "JIGSAW_PIECES"
	for grid in GRIDS:
		var button := _add_button()
		button.draw.connect(_draw_grid.bind(button, grid))
		button.pressed.connect(_choose_grid.bind(grid))


func _choose_grid(grid: Vector2i) -> void:
	hide()
	chosen.emit(_picture, grid)


func _add_button() -> Button:
	var button := Button.new()
	button.custom_minimum_size = Vector2.ONE * BUTTON_SIZE
	_options.add_child(button)
	return button


func _clear() -> void:
	for option in _options.get_children():
		_options.remove_child(option)
		option.queue_free()


func _layout() -> void:
	_options.columns = 4 if size.x > (BUTTON_SIZE + GAP) * 4.0 + 20.0 else 2


## Shows the number of pieces as a picture and as a number.
func _draw_grid(button: Button, grid: Vector2i) -> void:
	var area := Vector2(168, 168)
	var origin := Vector2((button.size.x - area.x) / 2.0, 24.0)
	var cell := area / Vector2(grid)
	for y in grid.y:
		for x in grid.x:
			var rect := Rect2(origin + Vector2(x, y) * cell, cell)
			button.draw_rect(rect, CELL_COLORS[(x + y * 2) % CELL_COLORS.size()])
			button.draw_rect(rect, INK, false, 5.0)
	button.draw_string(
		button.get_theme_font("font"), Vector2(0, button.size.y - 24.0), str(grid.x * grid.y),
		HORIZONTAL_ALIGNMENT_CENTER, button.size.x, 56, INK
	)
