extends Label
## Shows which build is running. The file is added when the game is exported.

const VERSION_FILE := "res://version.txt"


func _ready() -> void:
	text = "dev"
	if FileAccess.file_exists(VERSION_FILE):
		text = FileAccess.get_file_as_string(VERSION_FILE)
