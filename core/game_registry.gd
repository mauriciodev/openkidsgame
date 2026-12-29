class_name GameRegistry
## The list of all games, in the order the home screen shows them.


static func all() -> Array[GameDefinition]:
	return [
		preload("res://games/party_path/party_path_definition.tres"),
		preload("res://games/memory/memory_definition.tres"),
		preload("res://games/balloons/balloons_definition.tres"),
		preload("res://games/jigsaw/jigsaw_definition.tres"),
		preload("res://games/piano/piano_definition.tres"),
		preload("res://games/find_animal/find_animal_definition.tres"),
		preload("res://games/build_animal/build_animal_definition.tres"),
	]


## The game with this id, or null.
static func find(id: StringName) -> GameDefinition:
	for game in all():
		if game.id == id:
			return game
	return null
