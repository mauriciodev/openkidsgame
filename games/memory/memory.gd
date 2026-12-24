extends Control
## Memory match: find the two cards with the same picture.

const FACES: Array[Texture2D] = [
	preload("res://games/memory/art/cat.svg"),
	preload("res://games/memory/art/dog.svg"),
	preload("res://games/memory/art/rabbit.svg"),
	preload("res://games/memory/art/frog.svg"),
	preload("res://games/memory/art/elephant.svg"),
	preload("res://games/memory/art/penguin.svg"),
]
const GAP := 16.0
const MISS_SECONDS := 0.9
const FLIP_SECONDS := 0.25

var _board: MemoryBoard
var _cards: Array[MemoryCard] = []
var _busy := false

@onready var _replay: Button = %Replay


## The column count that gives the largest square cards without gaps in the grid.
static func best_columns(count: int, area: Vector2) -> int:
	var best := 1
	var best_size := 0.0
	for columns in range(1, count + 1):
		if count % columns != 0:
			continue
		var card_size := _card_size(count, columns, area)
		if card_size > best_size:
			best = columns
			best_size = card_size
	return best


static func _card_size(count: int, columns: int, area: Vector2) -> float:
	@warning_ignore("integer_division")
	var rows := count / columns
	return minf(
		(area.x - GAP * (columns - 1)) / columns,
		(area.y - GAP * (rows - 1)) / rows,
	)


func _ready() -> void:
	_replay.pressed.connect(_start)
	resized.connect(_layout)
	_start()


func _start() -> void:
	for card in _cards:
		card.queue_free()
	_cards.clear()
	_replay.hide()
	_busy = false
	_board = MemoryBoard.new(FACES.size())
	for index in _board.cards.size():
		var card := MemoryCard.new(FACES[_board.cards[index]])
		card.pressed.connect(_on_card_pressed.bind(index))
		add_child(card)
		_cards.append(card)
	move_child(_replay, -1)
	_layout()


func _layout() -> void:
	var count := _cards.size()
	if count == 0:
		return
	var columns := best_columns(count, size)
	@warning_ignore("integer_division")
	var rows := count / columns
	var card_size := maxf(0.0, _card_size(count, columns, size))
	var step := card_size + GAP
	var origin := (size - Vector2(columns, rows) * step + Vector2.ONE * GAP) / 2.0
	for index in count:
		@warning_ignore("integer_division")
		var cell := Vector2(index % columns, index / columns)
		_cards[index].position = origin + cell * step
		_cards[index].size = Vector2.ONE * card_size


func _on_card_pressed(index: int) -> void:
	if _busy:
		return
	var other := _board.first
	var result := _board.flip(index)
	if result == MemoryBoard.Result.IGNORED:
		return
	_cards[index].flip(true)
	match result:
		MemoryBoard.Result.MISS:
			_busy = true
			await get_tree().create_timer(MISS_SECONDS).timeout
			_cards[index].flip(false)
			_cards[other].flip(false)
			_busy = false
		MemoryBoard.Result.MATCH:
			_cards[index].bounce(FLIP_SECONDS)
			_cards[other].bounce(FLIP_SECONDS)
			if _board.is_complete():
				_celebrate()


func _celebrate() -> void:
	await get_tree().create_timer(1.0).timeout
	for index in _cards.size():
		_cards[index].bounce(index * 0.05)
	await get_tree().create_timer(1.0).timeout
	_replay.show()
