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
	await _test_memory_playthrough()
	await _test_balloons_playthrough()
	_test_party_rules()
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


## Opens a game inside the real game frame.
func _open_frame(id: StringName) -> Control:
	for definition in GameRegistry.all():
		if definition.id == id:
			Navigator.current_game = definition
	var frame: Control = load("res://core/game_frame.tscn").instantiate()
	add_child(frame)
	return frame


func _test_party_rules() -> void:
	var spaces := PartyBoard.spaces()
	_check(spaces.size() == PartyRules.FINISH + 1, "the path has 33 spaces after the start")
	_check(spaces[18] == Vector2i(4, 0) and spaces[30] == Vector2i(5, 3), "path matches the paper")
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
	var die: Button = game.get_node("%Die")
	var proceed: Button = game.get_node("%ContinueButton")
	var deadline := Time.get_ticks_msec() + 25000
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if party.visible:
			if not proceed.visible:
				break
			proceed.pressed.emit()
		elif visit.visible:
			visits += 1
			visit.get_node("%Places").get_child(visits % 6).pressed.emit()
			visit.get_node("%DoneButton").pressed.emit()
		elif not die.disabled:
			die.pressed.emit()
	_check(party.visible and game._rules.is_over(), "all players reach the party")
	_check(visits == picks.size() * PartyRules.HEARTS.size(), "each player visits on every heart")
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
