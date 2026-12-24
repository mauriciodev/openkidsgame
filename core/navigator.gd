extends Node
## Autoload that moves between the home screen and games.

const HOME_SCENE := "res://hub/home.tscn"
const GAME_FRAME_SCENE := "res://core/game_frame.tscn"

var current_game: GameDefinition


func open_game(game: GameDefinition) -> void:
	current_game = game
	get_tree().change_scene_to_file(GAME_FRAME_SCENE)


func go_home() -> void:
	current_game = null
	Sound.stop_tune()
	get_tree().change_scene_to_file(HOME_SCENE)


func _notification(what: int) -> void:
	# Android back button: leave the game first, then the app.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if current_game:
			go_home()
		else:
			get_tree().quit()
