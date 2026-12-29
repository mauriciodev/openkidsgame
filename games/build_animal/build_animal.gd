extends Control
## Build the animal: the card shows who to build. Drag its parts onto the body.
##
## Everything on the table is measured like the drawings in AnimalKit. The table
## node is scaled to the screen.

## How many animals there are to build, one for each star.
const ROUNDS := 3
const GAP := 16.0
const CARD_GAP := 12.0
## How close to its place a part must be dropped, in drawing units.
const REACH := 150.0
## Stands for the mouse among the finger numbers.
const MOUSE := -1

var _round := 0
var _animal := 0
var _building := false
## The animals to build in this game.
var _queue: Array = []
var _parts: Array[AnimalPart] = []
## The places that still need a part.
var _free: Array[AnimalKit.PartSpot] = []
## The part each finger holds, and where on the part it holds it.
var _held: Dictionary[int, AnimalPart] = {}
var _grips: Dictionary[int, Vector2] = {}
## Where the animal stands and where the loose parts wait, on the stage.
var _board := Rect2()
var _tray := Rect2()

@onready var _stage: Control = %Stage
@onready var _table: Node2D = %Table
## The animal with everything it wears.
@onready var _figure: Node2D = %Figure
@onready var _base: Sprite2D = %Base
@onready var _model: TextureRect = %Model
@onready var _stars: BoxContainer = %Stars
@onready var _replay: Button = %Replay
@onready var _confetti: CPUParticles2D = %Confetti


func _ready() -> void:
	_base.position = AnimalKit.BASE_CENTER
	_base.z_index = AnimalKit.BASE_LAYER
	_stage.draw.connect(_draw_stage)
	_stage.gui_input.connect(_on_stage_input)
	_stage.resized.connect(_layout)
	resized.connect(_turn)
	_turn()
	_replay.pressed.connect(_start)
	_start.call_deferred()


func _start() -> void:
	Sound.stop_tune()
	_replay.hide()
	_queue = range(Animals.ALL.size())
	_queue.shuffle()
	_round = 0
	_begin_round()


func _begin_round() -> void:
	_animal = _queue[_round]
	_model.texture = Animals.ALL[_animal]
	_base.texture = AnimalKit.BASES[_animal]
	_show_stars()
	for part in _parts:
		part.queue_free()
	_parts.clear()
	_held.clear()
	_grips.clear()
	_free = AnimalKit.spots_of(_animal)
	for spot in _free:
		_parts.append(AnimalPart.new(spot))
	# The order decides the cards.
	_parts.shuffle()
	for part in _parts:
		_table.add_child(part)
	_building = true
	_layout()
	for part in _parts:
		part.position = part.slot.get_center()
		part.scale = Vector2.ONE * part.slot_scale()


func _show_stars() -> void:
	for star in _stars.get_children():
		star.modulate = Color.WHITE if star.get_index() < _round else Color(1, 1, 1, 0.35)


## The model goes above the stage, or beside it on wide screens.
func _turn() -> void:
	var portrait := size.y > size.x
	%Column.vertical = portrait
	%Bar.vertical = not portrait
	_stars.vertical = not portrait


func _layout() -> void:
	if _parts.is_empty():
		return
	var area := _stage.size
	if area.y > area.x:
		var height := minf(area.x, area.y * 0.6)
		_board = Rect2(0, 0, area.x, height)
		_tray = Rect2(0, height + GAP, area.x, area.y - height - GAP)
	else:
		var width := minf(area.y, area.x * 0.5)
		_board = Rect2(0, 0, width, area.y)
		_tray = Rect2(width + GAP, 0, area.x - width - GAP, area.y)
	var side := minf(_board.size.x, _board.size.y)
	_table.scale = Vector2.ONE * side / AnimalKit.AREA.size.x
	_table.position = _board.get_center() - AnimalKit.AREA.get_center() * _table.scale
	_arrange_cards()
	_stage.queue_redraw()


## Fills the tray with one card for each part, as square as possible.
func _arrange_cards() -> void:
	var count := _parts.size()
	var columns := 1
	var best := 0.0
	for option in range(1, count + 1):
		var cell := _tray.size / Vector2(option, ceili(float(count) / option))
		if minf(cell.x, cell.y) > best:
			best = minf(cell.x, cell.y)
			columns = option
	var cell := _tray.size / Vector2(columns, ceili(float(count) / columns))
	for index in count:
		@warning_ignore("integer_division")
		var at := Vector2(index % columns, index / columns)
		var card := Rect2(_tray.position + at * cell, cell).grow(-CARD_GAP / 2.0)
		var part := _parts[index]
		part.slot = Rect2(_to_table(card.position), card.size / _table.scale)
		if not part.is_worn and not _held.values().has(part):
			part.return_to_slot()


func _draw_stage() -> void:
	var paper := StyleBoxFlat.new()
	paper.set_corner_radius_all(32)
	paper.bg_color = Color("cdeefb")
	_stage.draw_style_box(paper, _board)
	if not _building:
		return
	paper.bg_color = Color("f7dca6")
	for part in _parts:
		var corner := _table.position + part.slot.position * _table.scale
		_stage.draw_style_box(paper, Rect2(corner, part.slot.size * _table.scale))


func _on_stage_input(event: InputEvent) -> void:
	# As in the jigsaw, touches are read directly so that two people can drag at
	# once, and the mouse events made from them are ignored.
	if event is InputEventScreenTouch:
		if event.pressed:
			_pick_up(event.index, event.position)
		else:
			_drop(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseMotion:
			_drag(MOUSE, event.position)
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pick_up(MOUSE, event.position)
			else:
				_drop(MOUSE)


func _to_table(point: Vector2) -> Vector2:
	return (point - _table.position) / _table.scale


## Touching anywhere on a card picks up its part.
func _pick_up(finger: int, point: Vector2) -> void:
	_drop(finger)
	if not _building:
		return
	for part in _parts:
		if part.is_worn or _held.values().has(part) or not part.slot.has_point(_to_table(point)):
			continue
		_held[finger] = part
		# Hold the same spot of the part after it grows to full size.
		var half := part.texture.get_size() / 2.0
		var grip := (_to_table(point) - part.slot.get_center()) / part.slot_scale()
		_grips[finger] = grip.clamp(-half, half)
		Sound.flip()
		_drag(finger, point)
		return


func _drag(finger: int, point: Vector2) -> void:
	if _held.has(finger):
		_held[finger].lift_to(_to_table(point) - _grips[finger])


func _drop(finger: int) -> void:
	if not _held.has(finger):
		return
	var part := _held[finger]
	_held.erase(finger)
	_grips.erase(finger)
	var spot := _closest_spot(part)
	if spot == null:
		part.return_to_slot()
		return
	Sound.knock()
	Sound.scale_note(_parts.size() - _free.size())
	_free.erase(spot)
	part.reparent(_figure)
	part.wear_at(spot)
	if _free.is_empty():
		_finish()


## The closest free place for a part, or null if none is near. Parts that look
## the same can go in each other's place.
func _closest_spot(part: AnimalPart) -> AnimalKit.PartSpot:
	var closest: AnimalKit.PartSpot = null
	var best := REACH
	for spot in _free:
		var distance := part.position.distance_to(spot.center)
		if spot.picture == part.texture and distance <= best:
			best = distance
			closest = spot
	return closest


func _finish() -> void:
	_building = false
	_round += 1
	_show_stars()
	_stage.queue_redraw()
	Sound.sparkle()
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(AnimalPart.GLIDE_SECONDS)
	for height: float in [70, 35]:
		tween.tween_property(_figure, "position:y", -height, 0.16).set_ease(Tween.EASE_OUT)
		tween.tween_property(_figure, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN)
	tween.tween_interval(1.2)
	tween.tween_callback(_begin_round if _round < ROUNDS else _celebrate)


## The button goes in the empty tray, so the animal stays visible.
func _celebrate() -> void:
	Sound.win()
	_confetti.position = Vector2(size.x / 2.0, 0.0)
	_confetti.restart()
	_replay.global_position = _stage.global_position + _tray.get_center() - _replay.size / 2.0
	_replay.show()
