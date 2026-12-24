class_name PartyPlaces
## The places to tell stories about: as many as there are heart spaces.

const ALL: Array[Dictionary] = [
	{"name_key": "PLACE_SCHOOL", "art": preload("res://games/party_path/art/school.svg")},
	{"name_key": "PLACE_GRANDMA", "art": preload("res://games/party_path/art/grandma.svg")},
	{"name_key": "PLACE_PLAYGROUND", "art": preload("res://games/party_path/art/playground.svg")},
	{"name_key": "PLACE_GRANDPA", "art": preload("res://games/party_path/art/grandpa.svg")},
	{"name_key": "PLACE_BEACH", "art": preload("res://games/party_path/art/beach.svg")},
	{"name_key": "PLACE_AUNT", "art": preload("res://games/party_path/art/aunt.svg")},
	{"name_key": "PLACE_UNCLE", "art": preload("res://games/party_path/art/uncle.svg")},
]


## Gives every heart space a different place, in a new order each time.
static func deal() -> Dictionary[int, Dictionary]:
	var places := ALL.duplicate()
	places.shuffle()
	var dealt: Dictionary[int, Dictionary] = {}
	for index in PartyRules.HEARTS.size():
		dealt[PartyRules.HEARTS[index]] = places[index]
	return dealt
