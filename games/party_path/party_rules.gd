class_name PartyRules
extends RefCounted
## Rules of the party path board game, with no UI.

const START := 0
const FINISH := 33
## Passing or landing on these means stopping for a visit.
const HEARTS: Array[int] = [5, 10, 13, 17, 21, 25, 29]

## The space each player is on.
var places: Array[int] = []
## Players who reached the party, in order of arrival.
var arrived: Array[int] = []
## The player whose turn it is.
var current := 0


func _init(players: int) -> void:
	places.resize(players)
	places.fill(START)


## Moves the current player one space and returns the new space.
func step() -> int:
	if places[current] < FINISH:
		places[current] += 1
		if places[current] == FINISH:
			arrived.append(current)
	return places[current]


## Passes the turn to the next player still on the way.
func next_turn() -> void:
	if is_over():
		return
	current = (current + 1) % places.size()
	while arrived.has(current):
		current = (current + 1) % places.size()


func is_over() -> bool:
	return arrived.size() == places.size()
