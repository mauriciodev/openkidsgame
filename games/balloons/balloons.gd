extends Control
## Pop the balloons: every pop fills a star. Missed balloons just float away.

const STAR := preload("res://core/art/star.svg")
const COLORS: Array[Color] = [
	Color("ff7b7b"), Color("ffb84d"), Color("ffe05c"),
	Color("7fd88b"), Color("74c0fc"), Color("c79bf2"),
]
const GOAL := 10
const SPAWN_SECONDS := 1.0
const LANE_WIDTH := 200.0
## How far balloons travel past the play area, so they appear and leave off screen.
const BELOW := 200.0
const ABOVE := 480.0
const EMPTY_STAR := Color(1, 1, 1, 0.25)

var _balloons: Array[Balloon] = []
var _popped := 0
var _last_lane := -1
var _spawn_wait := 0.0

@onready var _sky: Node2D = %Sky
@onready var _stars: HBoxContainer = %Stars
@onready var _replay: Button = %Replay


func _ready() -> void:
	for index in GOAL:
		var star := TextureRect.new()
		star.texture = STAR
		star.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		star.custom_minimum_size = Vector2(56, 56)
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stars.add_child(star)
	_replay.pressed.connect(_start)
	_start()


func _start() -> void:
	_replay.hide()
	_popped = 0
	_spawn_wait = SPAWN_SECONDS
	for star: Control in _stars.get_children():
		star.modulate = EMPTY_STAR
	# Start with some already on their way up, so there's no wait.
	for progress: float in [0.4, 0.25, 0.1]:
		_spawn(progress)


func _process(delta: float) -> void:
	if not _is_finished():
		_spawn_wait -= delta
		if _spawn_wait <= 0.0:
			_spawn_wait += SPAWN_SECONDS
			_spawn(0.0)
	var travel := size.y + BELOW + ABOVE
	for balloon: Balloon in _balloons.duplicate():
		balloon.progress += balloon.speed * delta / travel
		if balloon.progress >= 1.0:
			_balloons.erase(balloon)
			balloon.queue_free()
		else:
			_place(balloon)


func _gui_input(event: InputEvent) -> void:
	# Read touches directly, so several fingers work at once. Godot also turns
	# the first finger into a mouse click, which must not count as a second tap.
	if event is InputEventScreenTouch:
		if event.pressed:
			_tap(event.position)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_tap(event.position)


func _spawn(progress: float) -> void:
	var lanes := maxi(2, int(size.x / LANE_WIDTH))
	var lane := randi() % lanes
	if lane == _last_lane:
		lane = (lane + 1) % lanes
	_last_lane = lane
	var balloon := Balloon.new(Animals.ALL.pick_random(), COLORS.pick_random())
	balloon.across = (lane + 0.5) / lanes
	balloon.progress = progress
	_sky.add_child(balloon)
	_balloons.append(balloon)
	_place(balloon)


## Positions come from the current size, so rotating the screen just works.
func _place(balloon: Balloon) -> void:
	var y := lerpf(size.y + BELOW, -ABOVE, balloon.progress)
	balloon.float_at(Vector2(balloon.across * size.x, y))


func _tap(point: Vector2) -> void:
	if _is_finished():
		return
	# The newest balloon is drawn on top, so it's checked first.
	for index in range(_balloons.size() - 1, -1, -1):
		var balloon := _balloons[index]
		if balloon.is_touched(point):
			_balloons.remove_at(index)
			balloon.pop()
			_fill_star()
			return


func _fill_star() -> void:
	var star: Control = _stars.get_child(_popped)
	Sound.scale_note(_popped)
	_popped += 1
	star.modulate = Color.WHITE
	star.pivot_offset = star.size / 2.0
	var tween := star.create_tween()
	tween.tween_property(star, "scale", Vector2.ONE * 1.5, 0.12)
	tween.tween_property(star, "scale", Vector2.ONE, 0.25)
	if _is_finished():
		_celebrate()


func _is_finished() -> bool:
	return _popped >= GOAL


func _celebrate() -> void:
	var tween := create_tween()
	for balloon in _balloons:
		tween.tween_callback(balloon.pop).set_delay(0.12)
	_balloons.clear()
	tween.tween_callback(Sound.win).set_delay(0.3)
	tween.tween_interval(0.7)
	tween.tween_callback(_replay.show)
