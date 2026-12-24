extends Control
## Wraps every game with the same title bar and exit button.

@onready var _title: FitLabel = %Title
@onready var _game_holder: Control = %GameHolder


func _ready() -> void:
	%ExitButton.pressed.connect(Navigator.go_home)
	var game := Navigator.current_game
	if game == null:
		push_error("GameFrame opened without a game; use Navigator.open_game().")
		return
	_title.show_text(game.title_key)
	var scene: PackedScene = load(game.scene_path)
	var instance: Control = scene.instantiate()
	_game_holder.add_child(instance)
	instance.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
