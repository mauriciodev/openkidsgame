extends Control
## Piano: play anything, or pick a song and follow the glowing keys. A wrong
## key still makes its sound, and the song simply waits.

const NO_SONG := -1

var _song := NO_SONG
var _step := 0

@onready var _keys: PianoKeys = %Keys
@onready var _songs: HBoxContainer = %Songs
@onready var _progress: ProgressBar = %Progress
@onready var _confetti: CPUParticles2D = %Confetti


func _ready() -> void:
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
	if _song == NO_SONG or semitone != _keys.hint:
		return
	_step += 1
	_show_step()
	if _step == PianoSongs.ALL[_song].size():
		_celebrate()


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
		_set_song(NO_SONG))
