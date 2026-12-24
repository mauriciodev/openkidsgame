class_name GameRegistry
## The list of all games, in the order the home screen shows them.


static func all() -> Array[GameDefinition]:
	return [
		preload("res://games/memory/memory_definition.tres"),
		preload("res://games/balloons/balloons_definition.tres"),
		preload("res://games/party_path/party_path_definition.tres"),
	]
