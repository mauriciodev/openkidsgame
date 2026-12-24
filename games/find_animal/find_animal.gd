extends Control
## Find the animal: the card shows who to look for in the crowd. Only one animal
## looks exactly like that; the others share its hat or its kind, or neither.
## The game is about looking patiently, so hints come only from the hint button,
## which wakes up after a while in each round.

## How big the animals are in each round. Smaller ones make a bigger crowd.
const SIZES: Array[float] = [190.0, 150.0, 122.0]
## How long to look before the hint button can be used.
const HINT_SECONDS := 20.0
const CARD_SIDE := 118.0

var _round := 0
var _looking := false
## Looks that were already searched for in this game.
var _used: Array[Vector2i] = []
var _target: Critter
var _crowd: Array[Critter] = []

@onready var _meadow: Panel = %Meadow
@onready var _card: Control = %Card
@onready var _stars: HBoxContainer = %Stars
@onready var _replay: Button = %Replay
@onready var _confetti: CPUParticles2D = %Confetti
@onready var _hint: Button = %Hint
@onready var _hint_timer: Timer = %HintTimer


func _ready() -> void:
	_meadow.gui_input.connect(_on_meadow_input)
	_meadow.resized.connect(_on_meadow_resized)
	resized.connect(_layout)
	_layout()
	_replay.pressed.connect(_start)
	_hint.pressed.connect(_give_hint)
	_hint_timer.timeout.connect(_hint.set_disabled.bind(false))
	_start.call_deferred()


func _start() -> void:
	Sound.stop_tune()
	_replay.hide()
	_used.clear()
	_round = 0
	_begin_round()


func _begin_round() -> void:
	var look := _random_look()
	while look.y == Critter.NO_HAT or _used.has(look):
		look = _random_look()
	_used.append(look)
	_gather(look)
	_show_stars()
	_hint_timer.start(HINT_SECONDS)


func _show_stars() -> void:
	for star in _stars.get_children():
		star.modulate = Color.WHITE if star.get_index() < _round else Color(1, 1, 1, 0.35)


static func _random_look() -> Vector2i:
	return Vector2i(
		randi_range(0, Animals.ALL.size() - 1),
		randi_range(Critter.NO_HAT, Critter.HATS.size() - 1)
	)


## Fills the meadow with a new crowd that has exactly one animal to find.
func _gather(look: Vector2i) -> void:
	for critter in _crowd:
		critter.queue_free()
	_crowd.clear()
	var side := SIZES[_round]
	var spots := spread(_meadow.size, side)
	var chosen := randi_range(0, spots.size() - 1)
	for index in spots.size():
		var other := look
		while index != chosen and other == look:
			other = _random_look()
		var critter := Critter.new(other, side)
		critter.position = spots[index]
		_meadow.add_child(critter)
		_crowd.append(critter)
	_target = _crowd[chosen]

	for old in _card.get_children():
		old.queue_free()
	_card.add_child(Critter.new(look, CARD_SIDE))
	_place_picture()
	_looking = true


## Places for a crowd, from back to front, in rows close enough to overlap while
## every head still shows.
static func spread(area: Vector2, side: float) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var margin := side * 0.5
	var columns := maxi(2, int((area.x - side) / (side * 0.84)) + 1)
	# The back row needs room above it for hats.
	var top := side * 1.2
	var rows := maxi(1, int((area.y - top - side * 0.08) / (side * 0.72)) + 1)
	var step := Vector2(
		(area.x - side) / (columns - 1), (area.y - top - side * 0.08) / maxi(rows - 1, 1)
	)
	for row in rows:
		var shifted := row % 2
		for column in columns - shifted:
			var spot := Vector2(margin + (column + shifted * 0.5) * step.x, top + row * step.y)
			spots.append(spot + Vector2(randf_range(-0.05, 0.05), randf_range(-0.04, 0.04)) * side)
	return spots


## The card goes above the meadow, or beside it on wide screens.
func _layout() -> void:
	var portrait := size.y > size.x
	%Column.vertical = portrait
	%Bar.vertical = not portrait


## A new crowd for the new shape, still with the same animal to find.
func _on_meadow_resized() -> void:
	if _looking:
		_gather(_target.look)
		# The card may have moved in the same change.
		_place_picture.call_deferred()


func _place_picture() -> void:
	_card.get_child(-1).position = Vector2(_card.size.x / 2.0, _card.size.y - 6.0)


func _on_meadow_input(event: InputEvent) -> void:
	# As in the balloon game, touches are read directly, and the mouse events
	# made from them are ignored.
	if event is InputEventScreenTouch and event.pressed:
		_tap(event.position)
	elif event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION:
		_tap(event.position)


func _tap(point: Vector2) -> void:
	if not _looking:
		return
	# The right one wins ties, since its neighbors may cover part of it.
	if point.distance_to(_target.head()) < _target.side * 0.42:
		_find()
		return
	for index in range(_crowd.size() - 1, -1, -1):
		if _crowd[index].covers(point):
			if _crowd[index] == _target:
				_find()
			else:
				_crowd[index].shake()
				Sound.knock()
			return


## The animal to find hops once.
func _give_hint() -> void:
	if _looking:
		_target.hop()


func _find() -> void:
	_looking = false
	_hint_timer.stop()
	_hint.disabled = true
	_round += 1
	_show_stars()
	for critter in _crowd:
		if critter != _target:
			critter.create_tween().tween_property(critter, "modulate:a", 0.25, 0.3)
	_target.z_index = 1
	_target.hop()
	Sound.sparkle()
	var tween := create_tween()
	tween.tween_interval(1.5)
	if _round < SIZES.size():
		tween.tween_callback(_begin_round)
	else:
		tween.tween_callback(_celebrate)


func _celebrate() -> void:
	Sound.win()
	_confetti.position = Vector2(size.x / 2.0, 0.0)
	_confetti.restart()
	_replay.show()
