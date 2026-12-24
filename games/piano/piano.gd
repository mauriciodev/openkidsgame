extends Control
## Piano: play anything, or pick a song and follow the glowing keys. A wrong
## key still makes its sound, and the song simply waits.

const NO_SONG := -1

var _song := NO_SONG
var _step := 0
var _animals: Array[TextureRect] = []
var _bounces: Dictionary[TextureRect, Tween] = {}

@onready var _keys: PianoKeys = %Keys
@onready var _songs: HBoxContainer = %Songs
@onready var _stage: HBoxContainer = %Stage
@onready var _progress: ProgressBar = %Progress
@onready var _confetti: CPUParticles2D = %Confetti


func _ready() -> void:
	for texture in Animals.ALL:
		var animal := TextureRect.new()
		animal.texture = texture
		animal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		animal.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		animal.size_flags_horizontal = SIZE_EXPAND_FILL
		_stage.add_child(animal)
		_animals.append(animal)
	for index in _songs.get_child_count():
		_songs.get_child(index).pressed.connect(_choose_song.bind(index))
	_keys.played.connect(_on_key_played)
	_set_song(NO_SONG)


## Tapping the current song again goes back to free play.
func _choose_song(index: int) -> void:
	_set_song(NO_SONG if index == _song else index)


func _set_song(index: int) -> void:
	_song = index
	_step = 0
	for button in _songs.get_children():
		var faded := _song != NO_SONG and button.get_index() != _song
		button.modulate.a = 0.4 if faded else 1.0
	# Stays in the layout, so the keys don't move.
	_progress.modulate.a = 0.0 if _song == NO_SONG else 1.0
	_show_step()


func _show_step() -> void:
	if _song == NO_SONG:
		_keys.hint = PianoKeys.NOBODY
		return
	var notes := PianoSongs.ALL[_song]
	_progress.max_value = notes.size()
	_progress.value = _step
	_keys.hint = notes[_step] if _step < notes.size() else PianoKeys.NOBODY


func _on_key_played(semitone: int) -> void:
	Sound.piano(semitone)
	@warning_ignore("integer_division")
	_bounce(_animals[semitone * _animals.size() / 13])
	if _song == NO_SONG or semitone != _keys.hint:
		return
	_step += 1
	_show_step()
	if _step == PianoSongs.ALL[_song].size():
		_celebrate()


func _bounce(animal: TextureRect) -> void:
	if _bounces.has(animal):
		_bounces[animal].kill()
	animal.pivot_offset = Vector2(animal.size.x / 2.0, animal.size.y)
	animal.scale = Vector2(0.88, 1.18)
	var tween := create_tween()
	tween.tween_property(animal, "scale", Vector2.ONE, 0.5) \
		.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_bounces[animal] = tween


func _celebrate() -> void:
	var finished := _song
	var tween := create_tween()
	tween.tween_interval(0.7)
	tween.tween_callback(func() -> void:
		# A child may already have picked another song.
		if _song != finished or _step < PianoSongs.ALL[finished].size():
			return
		Sound.win()
		_confetti.position = Vector2(size.x / 2.0, 0.0)
		_confetti.restart()
		for animal in _animals:
			_bounce(animal)
		_set_song(NO_SONG))
