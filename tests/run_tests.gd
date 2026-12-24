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


## Opens the game in the real frame and wins it by pressing the cards.
func _test_memory_playthrough() -> void:
	Navigator.current_game = GameRegistry.all()[0]
	var frame: Control = load("res://core/game_frame.tscn").instantiate()
	add_child(frame)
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
