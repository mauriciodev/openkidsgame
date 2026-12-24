class_name GameDefinition
extends Resource
## Everything the hub needs to know about a game.

enum Category { PUZZLE, ACTION, CREATIVE, LEARNING, BOARD }

## Stable identifier, also meant as the key for saved progress. Never change it.
@export var id: StringName
## Translation key from i18n/strings.csv, not display text.
@export var title_key: String
@export var icon: Texture2D
@export var color := Color.WHITE
@export var category := Category.PUZZLE
@export var min_age := 3
## A path rather than a PackedScene, so the hub doesn't load every game.
@export_file("*.tscn") var scene_path: String
