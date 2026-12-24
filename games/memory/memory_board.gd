class_name MemoryBoard
extends RefCounted
## Rules of the memory game, with no UI.

enum Result { IGNORED, FIRST, MATCH, MISS }

## Picture number of each card; every number appears twice.
var cards: Array[int] = []
var matched: Array[bool] = []
## The card waiting for its pair, or -1.
var first := -1


func _init(pairs: int) -> void:
	for picture in pairs:
		cards.append_array([picture, picture])
	cards.shuffle()
	matched.resize(cards.size())
	matched.fill(false)


func flip(index: int) -> Result:
	if matched[index] or index == first:
		return Result.IGNORED
	if first == -1:
		first = index
		return Result.FIRST
	var other := first
	first = -1
	if cards[index] != cards[other]:
		return Result.MISS
	matched[index] = true
	matched[other] = true
	return Result.MATCH


func is_complete() -> bool:
	return not matched.has(false)
