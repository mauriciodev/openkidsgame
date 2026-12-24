extends Node
## Autoload that makes and plays every sound. There are no audio files: a few
## short sounds are computed at startup, and tunes reuse one music-box note.
##
## Buttons get a tap sound by themselves. A button that plays its own sound
## joins the OWN_SOUND group instead.

signal muted_changed

const OWN_SOUND := &"own_sound"
const RATE := 22050
const VOICES := 12
## The pitch of the music-box note when it isn't shifted: C5.
const BASE_HZ := 523.25
const MAJOR_SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11]
## Tunes are pairs of semitones above C5 and length in beats.
const WIN: Array[Vector2] = [
	Vector2(0, 1), Vector2(4, 1), Vector2(7, 1), Vector2(12, 2), Vector2(7, 1), Vector2(12, 3),
]
const BIRTHDAY: Array[Vector2] = [
	Vector2(-5, 0.75), Vector2(-5, 0.25), Vector2(-3, 1), Vector2(-5, 1), Vector2(0, 1),
	Vector2(-1, 2),
	Vector2(-5, 0.75), Vector2(-5, 0.25), Vector2(-3, 1), Vector2(-5, 1), Vector2(2, 1),
	Vector2(0, 2),
	Vector2(-5, 0.75), Vector2(-5, 0.25), Vector2(7, 1), Vector2(4, 1), Vector2(0, 1),
	Vector2(-1, 1), Vector2(-3, 1),
	Vector2(5, 0.75), Vector2(5, 0.25), Vector2(4, 1), Vector2(0, 1), Vector2(2, 1),
	Vector2(0, 2),
]

var settings_path := "user://settings.cfg"
var muted := false:
	set(value):
		muted = value
		if muted:
			stop()
		_save()
		muted_changed.emit()

var _bell: AudioStreamWAV
var _piano: AudioStreamWAV
var _pop: AudioStreamWAV
var _tap: AudioStreamWAV
var _flip: AudioStreamWAV
var _knock: AudioStreamWAV
var _boing: AudioStreamWAV
var _voices: Array[AudioStreamPlayer] = []
var _next_voice := 0
var _tune: Tween


func _init() -> void:
	_bell = _make(0.9, func(t: float) -> float:
		var turn := TAU * BASE_HZ * t
		return 0.45 * sin(turn) * exp(-5.0 * t) \
			+ 0.16 * sin(turn * 3.0) * exp(-10.0 * t) \
			+ 0.06 * sin(turn * 5.4) * exp(-18.0 * t))
	_piano = _make(1.5, func(t: float) -> float:
		# One octave below the music box: C4.
		var turn := PI * BASE_HZ * t
		return 0.34 * sin(turn) * exp(-2.6 * t) \
			+ 0.17 * sin(turn * 2.0) * exp(-3.6 * t) \
			+ 0.09 * sin(turn * 3.0) * exp(-5.0 * t) \
			+ 0.05 * sin(turn * 4.0) * exp(-8.0 * t))
	_pop = _make(0.14,func(t: float) -> float:
		var turn := TAU * (240.0 * t + 22.0 * (1.0 - exp(-40.0 * t)))
		return 0.6 * sin(turn) * exp(-28.0 * t) + 0.3 * randf_range(-1, 1) * exp(-90.0 * t))
	_tap = _make(0.07, func(t: float) -> float:
		return 0.35 * sin(TAU * 660.0 * t) * exp(-55.0 * t))
	_flip = _make(0.12, func(t: float) -> float:
		return 0.22 * randf_range(-1, 1) * pow(sin(PI * t / 0.12), 2.0))
	_knock = _make(0.06, func(t: float) -> float:
		return 0.45 * sin(TAU * 900.0 * t) * exp(-80.0 * t) \
			+ 0.2 * randf_range(-1, 1) * exp(-200.0 * t))
	_boing = _make(0.2, func(t: float) -> float:
		return 0.4 * sin(TAU * (280.0 * t + 900.0 * t * t)) * exp(-11.0 * t))


func _ready() -> void:
	for index in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	var settings := ConfigFile.new()
	if settings.load(settings_path) == OK:
		muted = settings.get_value("sound", "muted", false)
	get_tree().node_added.connect(_on_node_added)


func pop() -> void:
	_play(_pop, randf_range(0.9, 1.15))


func flip() -> void:
	_play(_flip)


func hop() -> void:
	_play(_boing, randf_range(0.95, 1.05))


func knock() -> void:
	_play(_knock, randf_range(0.8, 1.25))


## Notes of a major scale, for things that count up.
func scale_note(step: int) -> void:
	@warning_ignore("integer_division")
	_note(MAJOR_SCALE[step % 7] + 12 * (step / 7))


## A piano key, in semitones above C4.
func piano(semitone: int) -> void:
	_play(_piano, pow(2.0, semitone / 12.0))


## Something nice happened.
func sparkle() -> void:
	play_tune([Vector2(7, 1), Vector2(12, 1), Vector2(16, 1)], 0.09)


## Not this time: two soft, low notes.
func try_again() -> void:
	play_tune([Vector2(-5, 1), Vector2(-8, 1)], 0.18, -8.0)


func win() -> void:
	play_tune(WIN, 0.13)


func birthday() -> void:
	play_tune(BIRTHDAY, 0.42)


func play_tune(notes: Array[Vector2], beat_seconds: float, volume_db := 0.0) -> void:
	stop_tune()
	if muted:
		return
	_tune = create_tween()
	for note in notes:
		_tune.tween_callback(_note.bind(note.x, volume_db))
		_tune.tween_interval(note.y * beat_seconds)


## Drops the rest of a tune, letting the last note fade.
func stop_tune() -> void:
	if _tune:
		_tune.kill()


## Silences everything at once.
func stop() -> void:
	stop_tune()
	for voice in _voices:
		voice.stop()


func _note(semitones: float, volume_db := 0.0) -> void:
	_play(_bell, pow(2.0, semitones / 12.0), volume_db)


func _play(stream: AudioStreamWAV, pitch := 1.0, volume_db := 0.0) -> void:
	if muted:
		return
	var voice := _voices[_next_voice]
	_next_voice = (_next_voice + 1) % VOICES
	voice.stream = stream
	voice.pitch_scale = pitch
	voice.volume_db = volume_db
	voice.play()


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not node.is_in_group(OWN_SOUND):
		var tap := _play.bind(_tap)
		if not node.pressed.is_connected(tap):
			node.pressed.connect(tap)


func _save() -> void:
	var settings := ConfigFile.new()
	settings.load(settings_path)
	if settings.get_value("sound", "muted", false) != muted:
		settings.set_value("sound", "muted", muted)
		settings.save(settings_path)


## Builds a sound from a function of time that returns values from -1 to 1.
func _make(seconds: float, wave: Callable) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	for index in count:
		# Short fades at both ends prevent clicks.
		var fade := minf(1.0, minf(index / 40.0, (count - index) / 100.0))
		var value: float = wave.call(float(index) / RATE)
		data.encode_s16(index * 2, int(clampf(value * fade, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	return stream
