extends Control
## Party path: a board game for one player, or up to 4 sharing one device.

const HUD_SIZE := 210.0
const CAMERA_SECONDS := 0.3

var _rules: PartyRules
var _animals: Array[Texture2D] = []
## The place on each heart space, dealt when the game begins.
var _places: Dictionary[int, Dictionary] = {}
## The part of the game area used by the board.
var _view := Vector2.ZERO
var _camera: Tween
var _mouse_down := false

@onready var _board: PartyBoard = %Board
@onready var _hud: BoxContainer = %Hud
@onready var _portrait: TextureRect = %Portrait
@onready var _die: PartyDie = %Die
@onready var _choose: Control = %ChoosePlayers
@onready var _visit: Control = %VisitPanel
@onready var _party: Control = %PartyPanel
@onready var _continue: Button = %ContinueButton


func _ready() -> void:
	_choose.chosen.connect(_on_players_chosen)
	_die.pressed.connect(_take_turn)
	_continue.pressed.connect(_on_continue)
	%Replay.pressed.connect(_start)
	resized.connect(_layout)
	_start()


func _start() -> void:
	Sound.stop_tune()
	_party.hide()
	_visit.hide()
	_show_board(false)
	_choose.open()


## The board is hidden behind panels, since it's wider than they are.
func _show_board(shown: bool) -> void:
	_board.visible = shown
	_hud.visible = shown


func _on_players_chosen(animals: Array[Texture2D]) -> void:
	_animals = animals
	_rules = PartyRules.new(animals.size())
	_places = PartyPlaces.deal()
	_board.set_places(_places)
	_board.set_pawns(animals)
	_show_board(true)
	_layout()
	_begin_turn()


func _begin_turn() -> void:
	_portrait.texture = _animals[_rules.current]
	_portrait.pivot_offset = _portrait.size / 2.0
	_portrait.scale = Vector2.ONE * 0.4
	var pop_up := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop_up.tween_property(_portrait, "scale", Vector2.ONE, 0.45)
	_board.bring_forward(_rules.current)
	_follow(true)
	_die.invite()


func _take_turn() -> void:
	_follow(true)
	var value := randi_range(1, 6)
	await _die.roll(value)
	for count in value:
		var space := _rules.step()
		_follow(true)
		Sound.hop()
		await _board.hop(_rules.current, space)
		if space == PartyRules.FINISH:
			_celebrate()
			return
		if PartyRules.HEARTS.has(space):
			_show_board(false)
			Sound.sparkle()
			_visit.open(_places[space])
			await _visit.finished
			_show_board(true)
	_rules.next_turn()
	_begin_turn()


func _celebrate() -> void:
	%Winner.texture = _animals[_rules.current]
	%Confetti.position = Vector2(size.x / 2.0, 0.0)
	%Confetti.restart()
	# The others may keep playing until everyone is at the party.
	_continue.visible = not _rules.is_over()
	_show_board(false)
	_party.show()
	Sound.birthday()


func _on_continue() -> void:
	Sound.stop_tune()
	_party.hide()
	_show_board(true)
	_rules.next_turn()
	_begin_turn()


## Shows the whole board when it's wide enough. Otherwise shows about half, like
## one sheet of the paper game, and follows the player.
func _layout() -> void:
	var portrait := size.y > size.x
	_view = size - (Vector2(0, HUD_SIZE) if portrait else Vector2(HUD_SIZE, 0))
	var columns := float(PartyBoard.SHEET_COLUMNS) if portrait else PartyBoard.EXTENT.x
	var cell := minf(_view.x / columns, _view.y / PartyBoard.EXTENT.y)
	_board.scale = Vector2.ONE * cell / PartyBoard.CELL
	_board.position.y = (_view.y - cell * PartyBoard.EXTENT.y) / 2.0
	_hud.vertical = not portrait
	_hud.position = Vector2(0, _view.y) if portrait else Vector2(_view.x, 0)
	_hud.size = Vector2(size.x, HUD_SIZE) if portrait else Vector2(HUD_SIZE, size.y)
	if _rules:
		_follow(false)


## Before rolling, players can drag the board to look around. The view goes back
## to the player as soon as they roll.
func _gui_input(event: InputEvent) -> void:
	# Mouse events made from touches are ignored, or they would count twice.
	# Browsers also send some of their own, so only follow a real click.
	var is_mouse := event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION
	if is_mouse and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_mouse_down = event.pressed
	if not _board.visible or _die.disabled:
		return
	var by_touch: bool = event is InputEventScreenDrag and event.index == 0
	var by_mouse := is_mouse and _mouse_down and event is InputEventMouseMotion
	if by_touch or by_mouse:
		if _camera:
			_camera.kill()
		_board.position.x = _keep_in_view(_board.position.x + event.relative.x)


## Limits the board's position so that it always fills the view, or centers it
## when all of it fits.
func _keep_in_view(x: float) -> float:
	var hidden := PartyBoard.EXTENT.x * PartyBoard.CELL * _board.scale.x - _view.x
	return clampf(x, -hidden, 0.0) if hidden > 0.0 else -hidden / 2.0


func _follow(animated: bool) -> void:
	if _camera:
		_camera.kill()
	var space := _rules.places[_rules.current]
	var x := _keep_in_view(_view.x / 2.0 - PartyBoard.center_of(space).x * _board.scale.x)
	if animated:
		_camera = create_tween()
		_camera.tween_property(_board, "position:x", x, CAMERA_SECONDS)
	else:
		_board.position.x = x
