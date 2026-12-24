extends PanelContainer
## Players pick an animal each. The order they pick in is the order they play in.

signal chosen(animals: Array[Texture2D])

const MIN_PLAYERS := 1
const MAX_PLAYERS := 4
const BUTTON_SIZE := 180.0
const BADGE_COLOR := Color("f0637c")

var _picked: Array[int] = []

@onready var _grid: GridContainer = %Animals
@onready var _next: Button = %StartButton


func _ready() -> void:
	for index in Animals.ALL.size():
		var button := Button.new()
		button.icon = Animals.ALL[index]
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.custom_minimum_size = Vector2.ONE * BUTTON_SIZE
		button.pressed.connect(_toggle.bind(index))
		button.add_child(_make_badge())
		_grid.add_child(button)
	_next.pressed.connect(_finish)
	resized.connect(_layout)
	_layout()


func open() -> void:
	_picked.clear()
	_refresh()
	show()


func _layout() -> void:
	_grid.columns = 6 if size.x > (BUTTON_SIZE + 24.0) * 6.0 else 3


func _toggle(index: int) -> void:
	if _picked.has(index):
		_picked.erase(index)
	elif _picked.size() < MAX_PLAYERS:
		_picked.append(index)
	_refresh()


func _refresh() -> void:
	for index in _grid.get_child_count():
		var badge: Label = _grid.get_child(index).get_child(0)
		badge.visible = _picked.has(index)
		badge.text = str(_picked.find(index) + 1)
	# Kept in place while hidden, so the animals don't move.
	var ready_to_play := _picked.size() >= MIN_PLAYERS
	_next.disabled = not ready_to_play
	_next.modulate.a = 1.0 if ready_to_play else 0.0


func _finish() -> void:
	var animals: Array[Texture2D] = []
	for index in _picked:
		animals.append(Animals.ALL[index])
	hide()
	chosen.emit(animals)


func _make_badge() -> Label:
	var badge := Label.new()
	var style := StyleBoxFlat.new()
	style.bg_color = BADGE_COLOR
	style.set_corner_radius_all(28)
	badge.add_theme_stylebox_override("normal", style)
	badge.add_theme_color_override("font_color", Color.WHITE)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.position = Vector2(-6, -6)
	badge.size = Vector2(56, 56)
	return badge
