extends Control
## Jigsaw: drag the pieces into the picture.
##
## Everything on the table is measured in picture pixels. The table node is
## scaled to the screen, so pieces never need to be cut again after a resize.

const GAP := 24.0
const FRAME := Color("1d1a26")
const PAPER := Color("fffdf6")
const GHOST := Color(1, 1, 1, 0.28)
## How close a piece must be dropped, compared with the shorter side of a cell.
const SNAP_REACH := 0.45
## Stands for the mouse among the finger numbers.
const MOUSE := -1

var _picture: Texture2D
var _cut: JigsawCut
var _pieces: Array[JigsawPiece] = []
var _placed := 0
## The piece each finger holds, and where on the piece it holds it.
var _held: Dictionary[int, JigsawPiece] = {}
var _grips: Dictionary[int, Vector2] = {}

@onready var _table: Node2D = %Table
@onready var _choose: Control = %ChoosePuzzle
@onready var _replay: Button = %Replay
@onready var _confetti: CPUParticles2D = %Confetti


func _ready() -> void:
	_table.draw.connect(_draw_table)
	_choose.chosen.connect(_begin)
	_replay.pressed.connect(_start)
	resized.connect(_layout)
	_start()


func _start() -> void:
	Sound.stop_tune()
	_replay.hide()
	_table.hide()
	for piece in _pieces:
		piece.queue_free()
	_pieces.clear()
	_held.clear()
	_grips.clear()
	_choose.open()


func _begin(picture: Texture2D, grid: Vector2i) -> void:
	_picture = picture
	_cut = JigsawCut.new(grid, picture.get_size())
	_placed = 0
	for y in grid.y:
		for x in grid.x:
			var at := Vector2i(x, y)
			_pieces.append(JigsawPiece.new(picture, _cut.outline_of(at), _cut.center_of(at)))
	# The order decides the waiting places.
	_pieces.shuffle()
	for piece in _pieces:
		_table.add_child(piece)
	_layout()
	for piece in _pieces:
		piece.position = piece.slot
		piece.scale = Vector2.ONE * piece.slot_scale
	_table.queue_redraw()
	_table.show()


func _layout() -> void:
	if _pieces.is_empty():
		return
	var portrait := size.y > size.x
	var side := minf(size.x, size.y * 0.58) if portrait else minf(size.y, size.x * 0.5)
	var tray := Rect2(0, side + GAP, size.x, size.y - side - GAP)
	_table.position = Vector2((size.x - side) / 2.0, 0)
	if not portrait:
		tray = Rect2(side + GAP, 0, size.x - side - GAP, size.y)
		_table.position = Vector2.ZERO
	_table.scale = Vector2.ONE * side / _picture.get_width()
	_arrange_tray(Rect2(_to_table(tray.position), tray.size / _table.scale))


## Spreads the waiting pieces over the tray, as large as they fit.
func _arrange_tray(tray: Rect2) -> void:
	var count := _pieces.size()
	var extent := _cut.extent()
	var best_scale := 0.0
	var columns := 1
	for option in range(1, count + 1):
		var cell := tray.size / Vector2(option, ceili(float(count) / option))
		var fit := minf(cell.x / extent.x, cell.y / extent.y)
		if fit > best_scale:
			best_scale = fit
			columns = option
	var cell := tray.size / Vector2(columns, ceili(float(count) / columns))
	for index in count:
		var piece := _pieces[index]
		@warning_ignore("integer_division")
		var at := Vector2(index % columns, index / columns)
		piece.slot = tray.position + (at + Vector2(0.5, 0.5)) * cell
		piece.slot_scale = minf(best_scale * 0.93, 1.0)
		if not piece.is_placed and not _held.values().has(piece):
			piece.return_to_slot()


func _gui_input(event: InputEvent) -> void:
	# As in the balloon game, touches are read directly so that several
	# children can drag at once, and the mouse events made from them are ignored.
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


func _pick_up(finger: int, point: Vector2) -> void:
	_drop(finger)
	var piece := _find_piece(_to_table(point))
	if piece == null:
		return
	_held[finger] = piece
	# Hold the same spot of the piece after it grows to full size.
	_grips[finger] = (_to_table(point) - piece.position) / piece.scale
	_table.move_child(piece, -1)
	Sound.flip()
	_drag(finger, point)


## The closest loose piece under a point. The whole space around it counts.
func _find_piece(point: Vector2) -> JigsawPiece:
	var closest: JigsawPiece = null
	for piece in _pieces:
		if piece.is_placed or _held.values().has(piece):
			continue
		var distance := (point - piece.position).abs()
		var reach := _cut.extent() * piece.scale / 2.0
		if distance.x > reach.x or distance.y > reach.y:
			continue
		if closest == null or distance.length() < (point - closest.position).length():
			closest = piece
	return closest


func _drag(finger: int, point: Vector2) -> void:
	if _held.has(finger):
		_held[finger].lift_to(_to_table(point) - _grips[finger])


func _drop(finger: int) -> void:
	if not _held.has(finger):
		return
	var piece := _held[finger]
	_held.erase(finger)
	_grips.erase(finger)
	if piece.position.distance_to(piece.home) > minf(_cut.cell.x, _cut.cell.y) * SNAP_REACH:
		piece.return_to_slot()
		return
	piece.place()
	# Below the loose pieces, so it can't cover them.
	_table.move_child(piece, 0)
	Sound.knock()
	Sound.scale_note(_placed)
	_placed += 1
	if _placed == _pieces.size():
		_celebrate()


func _celebrate() -> void:
	for piece in _pieces:
		piece.fade_line()
	var tween := create_tween()
	tween.tween_interval(0.5)
	tween.tween_callback(_throw_confetti)
	tween.tween_interval(1.8)
	tween.tween_callback(_show_replay)


func _throw_confetti() -> void:
	Sound.win()
	_confetti.position = Vector2(size.x / 2.0, 0.0)
	_confetti.restart()


## Puts the button in the empty tray, so the picture stays visible.
func _show_replay() -> void:
	var side := _picture.get_width() * _table.scale.x
	var center := Vector2(size.x / 2.0, (side + GAP + size.y) / 2.0)
	if size.x >= size.y:
		center = Vector2((side + GAP + size.x) / 2.0, size.y / 2.0)
	_replay.position = center - _replay.size / 2.0
	_replay.show()


## The frame, with a faint copy of the picture to follow.
func _draw_table() -> void:
	if _picture == null:
		return
	var board := Rect2(Vector2.ZERO, _picture.get_size())
	_table.draw_rect(board, PAPER)
	_table.draw_texture_rect(_picture, board, false, GHOST)
	_table.draw_rect(board, FRAME, false, 6.0)
