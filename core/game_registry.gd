class_name GameRegistry
## The list of all games, in the order the home screen shows them.


static func all() -> Array[GameDefinition]:
	return [
		preload("res://games/memory/memory_definition.tres"),
	]
