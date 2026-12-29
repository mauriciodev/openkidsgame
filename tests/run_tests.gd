extends Node
## Run with: godot --headless --path . res://tests/run_tests.tscn

const MemoryGame := preload("res://games/memory/memory.gd")

var _checks := 0
var _failures := 0


func _ready() -> void:
	_test_registry()
	_test_home_columns()
	_test_memory_rules()
	_test_memory_layout()
	await _test_sound()
	await _test_memory_playthrough()
	await _test_balloons_playthrough()
	_test_party_rules()
	_test_links()
	_test_jigsaw_cut()
	await _test_jigsaw_playthrough()
	await _test_piano()
	_test_find_animal_crowds()
	await _test_find_animal_playthrough()
	_test_animal_kit()
	await _test_build_animal_playthrough()
	await _test_party_drag()
	await _test_party_playthrough([3])
	await _test_party_playthrough([2, 4])
	print("%d checks, %d failed" % [_checks, _failures])
	get_tree().quit(1 if _failures else 0)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAILED: " + message)


func _test_registry() -> void:
	var ids := {}
	for game in GameRegistry.all():
		_check(game.id != &"" and not ids.has(game.id), "unique id: %s" % game.id)
		ids[game.id] = true
		_check(game.icon != null, "%s has an icon" % game.id)
		_check(ResourceLoader.exists(game.scene_path), "%s scene exists" % game.id)
		for locale in TranslationServer.get_loaded_locales():
			var translation := TranslationServer.get_translation_object(locale)
			var title := translation.get_message(game.title_key)
			_check(title != &"", "%s title in %s" % [game.id, locale])
	_check(TranslationServer.get_loaded_locales().size() == 2, "both languages load")


func _test_home_columns() -> void:
	_check(HomeScreen.columns_for_width(300) == 2, "narrow screens keep 2 columns")
	_check(HomeScreen.columns_for_width(672) == 2, "phone portrait has 2 columns")
	_check(HomeScreen.columns_for_width(1500) == 5, "phone landscape has 5 columns")
	_check(HomeScreen.columns_for_width(5000) == 6, "very wide screens stop at 6")


func _test_memory_rules() -> void:
	var board := MemoryBoard.new(2)
	board.cards = [0, 1, 0, 1]
	_check(board.flip(0) == MemoryBoard.Result.FIRST, "first card")
	_check(board.flip(0) == MemoryBoard.Result.IGNORED, "same card twice")
	_check(board.flip(1) == MemoryBoard.Result.MISS, "different pictures")
	_check(board.flip(0) == MemoryBoard.Result.FIRST, "new turn after a miss")
	_check(board.flip(2) == MemoryBoard.Result.MATCH, "same pictures")
	_check(board.flip(2) == MemoryBoard.Result.IGNORED, "matched cards stay")
	_check(not board.is_complete(), "not complete yet")
	board.flip(1)
	board.flip(3)
	_check(board.is_complete(), "complete")


func _test_memory_layout() -> void:
	_check(MemoryGame.best_columns(12, Vector2(672, 1100)) == 3, "portrait is 3 wide")
	_check(MemoryGame.best_columns(12, Vector2(1500, 520)) == 6, "landscape is 6 wide")


func _test_sound() -> void:
	# Keep the player's own setting out of the tests.
	var real_path: String = Sound.settings_path
	var was_muted: bool = Sound.muted
	Sound.settings_path = "user://test_settings.cfg"
	Sound.muted = false
	for stream: AudioStreamWAV in [
		Sound._bell, Sound._pop, Sound._tap, Sound._flip, Sound._knock, Sound._boing,
	]:
		var peak := 0
		for index in stream.data.size() / 2:
			peak = maxi(peak, absi(stream.data.decode_s16(index * 2)))
		_check(peak > 3000 and peak < 32000, "sound is audible and not distorted: %d" % peak)

	var beats := 0.0
	for note: Vector2 in Sound.BIRTHDAY:
		beats += note.y
	_check(Sound.BIRTHDAY.size() == 25 and beats == 24.0, "birthday tune is 25 notes in 8 bars")

	var button: Button = load("res://core/mute_button.tscn").instantiate()
	add_child(button)
	var started: int = Sound._next_voice
	button.pressed.emit()
	_check(Sound.muted, "the mute button mutes")
	started = Sound._next_voice
	Sound.pop()
	Sound.birthday()
	await get_tree().create_timer(0.1).timeout
	_check(Sound._next_voice == started, "nothing plays while muted")
	var saved := ConfigFile.new()
	saved.load(Sound.settings_path)
	_check(saved.get_value("sound", "muted", false), "mute is remembered")
	button.pressed.emit()
	started = Sound._next_voice
	Sound.pop()
	_check(not Sound.muted and Sound._next_voice != started, "sound comes back")
	button.queue_free()
	DirAccess.remove_absolute(Sound.settings_path)
	Sound.settings_path = real_path
	Sound.muted = was_muted


## Opens a game inside the real game frame.
func _open_frame(id: StringName) -> Control:
	for definition in GameRegistry.all():
		if definition.id == id:
			Navigator.current_game = definition
	var frame: Control = load("res://core/game_frame.tscn").instantiate()
	add_child(frame)
	return frame


func _test_links() -> void:
	for game in GameRegistry.all():
		_check(GameRegistry.find(game.id) == game, "link finds %s" % game.id)
		_check(String(game.id).uri_encode() == String(game.id), "%s works in a link" % game.id)
	_check(GameRegistry.find(&"nothing") == null, "unknown links find no game")
	_check(GameRegistry.find(&"") == null, "an empty link finds no game")


func _test_jigsaw_cut() -> void:
	var picture := Vector2(768, 768)
	for grid: Vector2i in preload("res://games/jigsaw/choose_puzzle.gd").GRIDS:
		var cut := JigsawCut.new(grid, picture)
		var area := 0.0
		var valid := true
		for y in grid.y:
			for x in grid.x:
				var outline := cut.outline_of(Vector2i(x, y))
				valid = valid and not Geometry2D.triangulate_polygon(outline).is_empty()
				for index in outline.size():
					area += outline[index - 1].cross(outline[index]) / 2.0
		_check(valid, "%s pieces have clean shapes" % grid)
		_check(absf(area - picture.x * picture.y) < 10.0, "%s pieces cover the picture" % grid)


## Solves a puzzle with real touch events sent through the window.
func _test_jigsaw_playthrough() -> void:
	var frame := _open_frame(&"jigsaw")
	var game: Control = frame.get_node("%GameHolder").get_child(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var options: Node = game.get_node("%ChoosePuzzle").get_node("%Options")
	options.get_child(1).pressed.emit()
	options.get_child(2).pressed.emit()
	_check(game._pieces.size() == 9, "nine pieces")
	await get_tree().create_timer(0.3).timeout
	var tray_clear := true
	for piece: JigsawPiece in game._pieces:
		var spot: Vector2 = game._table.position + piece.position * game._table.scale
		tray_clear = tray_clear and Rect2(Vector2.ZERO, game.size).has_point(spot)
	_check(tray_clear, "all pieces start on screen")

	var first: JigsawPiece = game._pieces[0]
	_drag_piece(game, first, first.home + Vector2(game._cut.cell.x, 0))
	_check(not first.is_placed, "a piece in the wrong place isn't kept")
	await get_tree().create_timer(0.3).timeout
	_check(first.position.is_equal_approx(first.slot), "and goes back to its spot")
	for piece: JigsawPiece in game._pieces:
		_drag_piece(game, piece, piece.home + Vector2(20, -20))
	_check(game._placed == 9, "all pieces snap in")
	await get_tree().create_timer(2.8).timeout
	_check(game.get_node("%Replay").visible, "jigsaw replay button appears")
	game.get_node("%Replay").pressed.emit()
	_check(game._pieces.is_empty() and options.get_child_count() == 4, "jigsaw starts again")
	Navigator.current_game = null
	frame.queue_free()


## Plays with real touch events sent through the window.
func _test_piano() -> void:
	var tune := Sound.BIRTHDAY.map(func(note: Vector2) -> int: return int(note.x) + 5)
	_check(tune == Array(PianoSongs.BIRTHDAY), "the piano has the same birthday tune")
	var frame := _open_frame(&"piano")
	var game: Control = frame.get_node("%GameHolder").get_child(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var keys: PianoKeys = game.get_node("%Keys")
	var heard: Array[int] = []
	keys.played.connect(func(semitone: int) -> void: heard.append(semitone))
	for semitone in 13:
		_touch_key(keys, semitone, true, semitone)
	for semitone in 13:
		_touch_key(keys, semitone, false, semitone)
	_check(heard == Array(range(13), TYPE_INT, &"", null), "13 fingers play 13 keys")
	var stray := InputEventMouseMotion.new()
	stray.button_mask = MOUSE_BUTTON_MASK_LEFT
	stray.position = keys.global_position + keys.key_rect(0).get_center()
	get_viewport().push_input(stray, true)
	_check(keys._held.is_empty(), "a mouse that didn't click holds no key")
	heard.clear()
	for letter: Key in [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K, KEY_W, KEY_Q]:
		_press_letter(letter, true)
		_press_letter(letter, true, true)
		_press_letter(letter, false)
	var scale: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12, 1]
	_check(heard == scale, "a row of letters plays the scale")
	_check(keys._held.is_empty(), "letters let go of their keys")

	for index in PianoSongs.ALL.size():
		var button: Button = game.get_node("%Songs").get_child(index)
		var notes := PianoSongs.ALL[index]
		_check(notes.min() >= 0 and notes.max() <= 12, "song %d fits the keys" % index)
		button.pressed.emit()
		_touch_key(keys, (notes[0] + 1) % 13)
		_check(game._step == 0 and keys.hint == notes[0], "song %d waits for its note" % index)
		for note: int in notes:
			_touch_key(keys, note)
		_check(game._step == notes.size(), "song %d can be finished" % index)
		await get_tree().create_timer(0.9).timeout
		_check(game._song == game.NO_SONG, "song %d ends in free play" % index)
	var first: Button = game.get_node("%Songs").get_child(0)
	first.pressed.emit()
	first.pressed.emit()
	_check(game._song == game.NO_SONG, "tapping a song again stops it")
	Navigator.current_game = null
	frame.queue_free()


func _test_find_animal_crowds() -> void:
	var game := preload("res://games/find_animal/find_animal.gd")
	for area: Vector2 in [Vector2(672, 900), Vector2(1392, 390), Vector2(900, 900)]:
		var last := 0
		for side in game.SIZES:
			var spots: Array[Vector2] = game.spread(area, side)
			_check(spots.size() > last, "%s: smaller animals make a bigger crowd" % area)
			last = spots.size()
			var inside := true
			for spot in spots:
				# Allows for the small random shifts.
				var body := Rect2(spot - Vector2(side * 0.4, side), Vector2(side * 0.8, side))
				inside = inside and Rect2(Vector2.ZERO, area).encloses(body)
			_check(inside, "%s: everyone of size %d fits" % [area, side])


## Finds everyone with real touch events sent through the window.
func _test_find_animal_playthrough() -> void:
	var frame := _open_frame(&"find_animal")
	var game: Control = frame.get_node("%GameHolder").get_child(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var searched := {}
	for turn in game.SIZES.size():
		var target: Critter = game._target
		var twins: Array = game._crowd.filter(
			func(critter: Critter) -> bool: return critter.look == target.look
		)
		_check(twins.size() == 1, "round %d has exactly one to find" % turn)
		_check(target.look.y != Critter.NO_HAT, "round %d looks for a hat" % turn)
		_check(game._card.get_child(-1).look == target.look, "round %d shows who to find" % turn)
		searched[target.look] = true
		for critter: Critter in game._crowd:
			if critter.head().distance_to(target.head()) > target.side:
				_touch_meadow(game, critter.head())
				break
		_check(game._round == turn, "the wrong animal changes nothing")
		_check(target._motion == null, "round %d gives no hint by itself" % turn)
		var hint: Button = game.get_node("%Hint")
		var timer: Timer = game.get_node("%HintTimer")
		_check(hint.disabled and timer.time_left > 10.0, "round %d starts without hints" % turn)
		timer.start(0.05)
		await timer.timeout
		_check(not hint.disabled, "the timer wakes the hint button in round %d" % turn)
		hint.pressed.emit()
		await get_tree().create_timer(0.1).timeout
		_check(target.offset_y < 0.0, "the hint button makes it hop in round %d" % turn)
		await get_tree().create_timer(0.7).timeout
		_check(is_zero_approx(target.offset_y), "it lands again in round %d" % turn)
		_touch_meadow(game, target.head())
		_check(game._round == turn + 1, "round %d is won by touching it" % turn)
		_touch_meadow(game, target.head())
		_check(game._round == turn + 1, "touching it again counts once")
		await get_tree().create_timer(1.7).timeout
	_check(searched.size() == game.SIZES.size(), "each round looks for someone new")
	var replay: Button = game.get_node("%Replay")
	_check(replay.visible, "find the animal replay button appears")
	replay.pressed.emit()
	_check(game._round == 0 and not replay.visible, "find the animal starts again")
	Navigator.current_game = null
	frame.queue_free()


func _test_animal_kit() -> void:
	_check(AnimalKit.BASES.size() == Animals.ALL.size(), "every animal has a body")
	_check(AnimalKit.PARTS.size() == Animals.ALL.size(), "every animal has parts")
	var view_box := RegEx.create_from_string('viewBox="(\\S+) (\\S+) (\\S+) (\\S+)"')
	for animal in AnimalKit.PARTS.size():
		var needed := {}
		for part: Dictionary in AnimalKit.PARTS[animal]:
			needed[part.picture] = true
			var path: String = part.picture.resource_path
			var box := view_box.search(FileAccess.get_file_as_string(path))
			var from := Vector2(box.get_string(1).to_float(), box.get_string(2).to_float())
			var extent := Vector2(box.get_string(3).to_float(), box.get_string(4).to_float())
			_check(part.picture.get_size() == extent, "%s has the right size" % path)
			# The same eyes go on several animals, a little higher or lower.
			if part.picture != AnimalKit.ROUND_EYES:
				_check(part.center == from + extent / 2.0, "%s is in its place" % path)
		for game in 10:
			var looks := needed.duplicate()
			var decoys := AnimalKit.decoys_for(animal, 4)
			for part in decoys:
				looks[part.picture] = true
			_check(decoys.size() == 4, "animal %d gets 4 wrong parts" % animal)
			_check(looks.size() == needed.size() + 4, "animal %d: no two look the same" % animal)


## Builds every animal with real touch events sent through the window.
func _test_build_animal_playthrough() -> void:
	var frame := _open_frame(&"build_animal")
	var game: Control = frame.get_node("%GameHolder").get_child(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var built := {}
	# A phone both ways and a tablet, turned in the middle of the game.
	var screens: Array[Vector2] = [Vector2(720, 1280), Vector2(720, 960), Vector2(1280, 720)]
	frame.set_anchors_preset(Control.PRESET_TOP_LEFT)
	for turn in game.DECOYS.size():
		frame.size = screens[turn]
		await get_tree().create_timer(0.3).timeout
		built[game._animal] = true
		var needed: Array = game._parts.filter(
			func(part: AnimalPart) -> bool: return part.is_needed
		)
		var wrong: Array = game._parts.filter(
			func(part: AnimalPart) -> bool: return not part.is_needed
		)
		_check(wrong.size() == game.DECOYS[turn], "round %d has wrong parts" % turn)
		var stage := Rect2(Vector2.ZERO, game._stage.size).grow(1.0)
		for part: AnimalPart in game._parts:
			var card := Rect2(_on_stage(game, part.slot.position), part.slot.size * game._table.scale)
			_check(stage.encloses(card), "round %d: every card is on screen" % turn)
			_check(minf(card.size.x, card.size.y) >= 120.0, "round %d: cards are large" % turn)

		var decoy: AnimalPart = wrong[0]
		_drag_part(game, decoy, decoy.home)
		_check(decoy.is_worn and game._round == turn, "a wrong part is tried on")
		await get_tree().create_timer(1.3).timeout
		_check(not decoy.is_worn, "and given back")
		_check(decoy.position.is_equal_approx(decoy.slot.get_center()), "to its own card")

		var first: AnimalPart = needed[0]
		_drag_part(game, first, first.home + Vector2(0, 300))
		_check(not first.is_worn, "a part far from its place isn't kept")
		await get_tree().create_timer(0.3).timeout
		# Two people drag at once.
		_touch_part(game, first, 0)
		_touch_part(game, needed[1], 1)
		_check(game._held.size() == 2, "two fingers hold two parts")
		_release_part(game, first, first.home, 0)
		_release_part(game, needed[1], needed[1].home, 1)
		for part: AnimalPart in needed.slice(2):
			_check(game._round == turn, "round %d needs every part" % turn)
			_drag_part(game, part, part.home + Vector2(40, -40))
		_check(game._round == turn + 1, "round %d ends with the last part" % turn)
		await get_tree().create_timer(2.3).timeout
	_check(built.size() == game.DECOYS.size(), "each round builds another animal")
	var replay: Button = game.get_node("%Replay")
	_check(replay.visible, "build the animal replay button appears")
	replay.pressed.emit()
	_check(game._round == 0 and not replay.visible, "build the animal starts again")
	Navigator.current_game = null
	frame.queue_free()


func _on_stage(game: Control, point: Vector2) -> Vector2:
	return game._table.position + point * game._table.scale


func _drag_part(game: Control, part: AnimalPart, target: Vector2) -> void:
	_touch_part(game, part, 0)
	_release_part(game, part, target, 0)


func _touch_part(game: Control, part: AnimalPart, finger: int) -> void:
	var press := InputEventScreenTouch.new()
	press.index = finger
	press.pressed = true
	press.position = game._stage.global_position + _on_stage(game, part.slot.get_center())
	get_viewport().push_input(press, true)


func _release_part(game: Control, _part: AnimalPart, target: Vector2, finger: int) -> void:
	var drag := InputEventScreenDrag.new()
	drag.index = finger
	drag.position = game._stage.global_position + _on_stage(game, target)
	get_viewport().push_input(drag, true)
	var release := InputEventScreenTouch.new()
	release.index = finger
	release.position = drag.position
	get_viewport().push_input(release, true)


func _touch_meadow(game: Control, point: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = game.get_node("%Meadow").global_position + point
	get_viewport().push_input(touch, true)
	var release: InputEventScreenTouch = touch.duplicate()
	release.pressed = false
	get_viewport().push_input(release, true)


func _press_letter(letter: Key, pressed: bool, echo := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = letter
	event.pressed = pressed
	event.echo = echo
	get_viewport().push_input(event, true)


## Touches a key near its bottom, where no black key covers it.
func _touch_key(keys: PianoKeys, semitone: int, pressed := true, finger := -1) -> void:
	var rect := keys.key_rect(semitone)
	var touch := InputEventScreenTouch.new()
	touch.index = maxi(finger, 0)
	touch.pressed = pressed
	touch.position = keys.global_position + Vector2(rect.get_center().x, rect.end.y - 20)
	get_viewport().push_input(touch, true)
	if finger < 0:
		var release: InputEventScreenTouch = touch.duplicate()
		release.pressed = false
		get_viewport().push_input(release, true)


func _drag_piece(game: Control, piece: JigsawPiece, target: Vector2) -> void:
	var to_screen := func(point: Vector2) -> Vector2:
		return game.global_position + game._table.position + point * game._table.scale
	var press := InputEventScreenTouch.new()
	press.pressed = true
	press.position = to_screen.call(piece.position)
	get_viewport().push_input(press, true)
	var drag := InputEventScreenDrag.new()
	drag.position = to_screen.call(target)
	get_viewport().push_input(drag, true)
	var release := InputEventScreenTouch.new()
	release.position = drag.position
	get_viewport().push_input(release, true)


func _test_party_rules() -> void:
	var spaces := PartyBoard.spaces()
	_check(spaces.size() == PartyRules.FINISH + 1, "the path has 33 spaces after the start")
	_check(spaces[18] == Vector2i(4, 0) and spaces[30] == Vector2i(5, 3), "path matches the paper")
	var orders := {}
	for game in 20:
		var names: Array = PartyPlaces.deal().values().map(
			func(place: Dictionary) -> String: return place.name_key
		)
		orders[names] = true
		var unique := {}
		for place_name: String in names:
			unique[place_name] = true
		if unique.size() != PartyRules.HEARTS.size():
			_check(false, "every heart has a different place")
	_check(orders.size() > 1, "places are shuffled for each game")
	var rules := PartyRules.new(3)
	rules.places = [32, 0, 0]
	_check(rules.step() == PartyRules.FINISH, "reaches the party")
	_check(rules.step() == PartyRules.FINISH, "never goes past the party")
	_check(rules.arrived == [0] and not rules.is_over(), "one arrival, game goes on")
	rules.next_turn()
	rules.next_turn()
	rules.next_turn()
	_check(rules.current == 1, "players at the party are skipped")
	for player: int in [1, 2]:
		rules.current = player
		while rules.step() < PartyRules.FINISH:
			pass
	_check(rules.is_over() and rules.arrived == [0, 1, 2], "over when everyone arrives")


## Looks around the board with real touch events sent through the window.
func _test_party_drag() -> void:
	var frame := _open_frame(&"party_path")
	# A phone in portrait, where half of the board is off screen.
	frame.set_anchors_preset(Control.PRESET_TOP_LEFT)
	frame.size = Vector2(720, 1280)
	var game: Control = frame.get_node("%GameHolder").get_child(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var choose: Control = game.get_node("%ChoosePlayers")
	choose.get_node("%Animals").get_child(0).pressed.emit()
	choose.get_node("%StartButton").pressed.emit()
	await get_tree().create_timer(0.5).timeout
	var board: PartyBoard = game.get_node("%Board")
	_check(board.position.x == 0.0, "the board begins at the start")
	_drag_board(game, -100)
	_check(is_equal_approx(board.position.x, -100), "the board follows the finger")
	_drag_board(game, -5000)
	var finish := PartyBoard.center_of(PartyRules.FINISH).x * board.scale.x + board.position.x
	_check(finish > 0 and finish < game.size.x, "the party can be seen")
	_drag_board(game, 9000)
	_check(board.position.x == 0.0, "the board stops at its edge")
	_drag_board(game, -5000)
	game.get_node("%Die").pressed.emit()
	await get_tree().create_timer(0.4).timeout
	_check(board.position.x == 0.0, "rolling goes back to the player")
	_drag_board(game, -100)
	_check(board.position.x == 0.0, "the board can't be dragged during a move")
	Navigator.current_game = null
	frame.queue_free()


func _drag_board(game: Control, distance: float) -> void:
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = game.global_position + Vector2(300, 300)
	get_viewport().push_input(touch, true)
	var drag := InputEventScreenDrag.new()
	drag.position = touch.position
	drag.relative = Vector2(distance, 0)
	get_viewport().push_input(drag, true)
	var release: InputEventScreenTouch = touch.duplicate()
	release.pressed = false
	get_viewport().push_input(release, true)


## Players with these animals press everything offered until all are at the party.
func _test_party_playthrough(picks: Array[int]) -> void:
	Engine.time_scale = 20.0
	var frame := _open_frame(&"party_path")
	var game: Control = frame.get_node("%GameHolder").get_child(0)
	var choose: Control = game.get_node("%ChoosePlayers")
	var visit: Control = game.get_node("%VisitPanel")
	var party: Control = game.get_node("%PartyPanel")
	var start: Button = choose.get_node("%StartButton")
	var animals := choose.get_node("%Animals").get_children()
	await get_tree().process_frame
	_check(start.disabled, "can't start without players")
	var expected: Array[Texture2D] = []
	for pick in picks:
		animals[pick].pressed.emit()
		expected.append(Animals.ALL[pick])
	_check(not start.disabled, "%d players can start" % picks.size())
	start.pressed.emit()
	_check(game._animals == expected, "players go in picking order")

	var visits := 0
	var wrong_places := 0
	var die: Button = game.get_node("%Die")
	var proceed: Button = game.get_node("%ContinueButton")
	var deadline := Time.get_ticks_msec() + 25000
	var wrong_cues := 0
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if die._hand.visible == die.disabled:
			wrong_cues += 1
		if party.visible:
			if not proceed.visible:
				break
			proceed.pressed.emit()
		elif visit.visible:
			visits += 1
			var here: int = game._rules.places[game._rules.current]
			if visit.get_node("%PlaceName").text != game._places[here].name_key:
				wrong_places += 1
			visit.get_node("%DoneButton").pressed.emit()
		elif not die.disabled:
			die.pressed.emit()
	_check(party.visible and game._rules.is_over(), "all players reach the party")
	_check(visits == picks.size() * PartyRules.HEARTS.size(), "each player visits on every heart")
	_check(wrong_cues == 0, "the hand shows exactly when it's time to roll")
	_check(wrong_places == 0, "each visit shows the place on that heart")
	game.get_node("%Replay").pressed.emit()
	_check(choose.visible and not party.visible, "party replay chooses players again")
	Engine.time_scale = 1.0
	Navigator.current_game = null
	frame.queue_free()


## Wins the game by popping balloons with touches.
func _test_balloons_playthrough() -> void:
	var frame := _open_frame(&"balloons")
	var game: Control = frame.get_node("%GameHolder").get_child(0)
	await get_tree().process_frame

	# Two balloons in the same place: one touch, plus the mouse click Godot
	# makes from it, must pop only one.
	game._spawn(0.5)
	game._spawn(0.5)
	game._balloons[-1].position = game._balloons[-2].position
	var touch := InputEventScreenTouch.new()
	touch.position = game._balloons[-1].position
	touch.pressed = true
	var click := InputEventMouseButton.new()
	click.position = touch.position
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.device = InputEvent.DEVICE_ID_EMULATION
	game._gui_input(touch)
	game._gui_input(click)
	_check(game._popped == 1, "one touch pops one balloon")
	game._tap(Vector2(-5000, 0))
	_check(game._popped == 1, "touching the sky does nothing")

	var missed: Balloon = game._balloons[0]
	missed.progress = 0.9999
	await get_tree().create_timer(0.3).timeout
	_check(not is_instance_valid(missed), "missed balloons are removed")
	_check(game._popped == 1, "missed balloons don't cost anything")

	while game._popped < game.GOAL:
		if game._balloons.is_empty():
			game._spawn(0.5)
		game._tap(game._balloons[-1].position)
	await get_tree().create_timer(2.5).timeout
	var replay: Button = game.get_node("%Replay")
	_check(replay.visible, "balloons replay button appears")
	_check(game._balloons.is_empty(), "no balloons left after winning")
	replay.pressed.emit()
	_check(game._popped == 0 and not replay.visible, "balloons replay starts again")
	Navigator.current_game = null
	frame.queue_free()


## Wins the game by pressing the cards.
func _test_memory_playthrough() -> void:
	var frame := _open_frame(&"memory")
	var game: Control = frame.get_node("%GameHolder").get_child(0)
	var board: MemoryBoard = game._board
	for index in board.cards.size():
		if not board.matched[index]:
			game._cards[index].pressed.emit()
			game._cards[board.cards.find(board.cards[index], index + 1)].pressed.emit()
	_check(board.is_complete(), "playthrough completes the board")
	await get_tree().create_timer(2.5).timeout
	var replay: Button = game.get_node("%Replay")
	_check(replay.visible, "replay button appears")
	replay.pressed.emit()
	_check(not game._board.is_complete() and not replay.visible, "replay starts a new board")
	Navigator.current_game = null
	frame.queue_free()
