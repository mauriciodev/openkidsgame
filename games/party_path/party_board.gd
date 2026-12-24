class_name PartyBoard
extends Node2D
## Draws the path and moves the pawns. One space is CELL units wide.

const CELL := 100.0
## Like the two sheets of the paper game, the halves only touch along the path.
const SHEET_COLUMNS := 5
const SHEET_GAP := 0.6
## The size of the whole board, in cells.
const EXTENT := Vector2(SHEET_COLUMNS * 2 + SHEET_GAP, 7)
const HOP_SECONDS := 0.32
const PAWN_SIZE := 96.0
const INK := Color("1d1a26")
const ROAD := Color("fffdf6")
const HEART_BORDER := Color("f0637c")
const TILE_COLORS: Array[Color] = [
	Color("ffd6a5"), Color("fdf3a7"), Color("caf0b8"), Color("b5e3fb"), Color("dcc8f7"),
]
## Where the path turns, from the start to the party.
const CORNERS: Array[Vector2i] = [
	Vector2i(0, 6), Vector2i(4, 6), Vector2i(4, 3), Vector2i(0, 3), Vector2i(0, 0),
	Vector2i(9, 0), Vector2i(9, 3), Vector2i(5, 3), Vector2i(5, 6),
]
## So that pawns on the same space stay visible.
const PAWN_OFFSETS: Array[Vector2] = [
	Vector2(-16, -20), Vector2(16, -20), Vector2(-16, 4), Vector2(16, 4),
]
const HEART := preload("res://games/party_path/art/heart.svg")
const STAR := preload("res://core/art/star.svg")
const SCENERY: Array[Dictionary] = [
	{"art": preload("res://games/party_path/art/school.svg"), "at": Vector2(0.1, 4.1)},
	{"art": preload("res://games/party_path/art/grandma.svg"), "at": Vector2(2.05, 4.1)},
	{"art": preload("res://games/party_path/art/playground.svg"), "at": Vector2(1.1, 1.1)},
	{"art": preload("res://games/party_path/art/grandpa.svg"), "at": Vector2(3.1, 1.1)},
	{"art": preload("res://games/party_path/art/uncle.svg"), "at": Vector2(5.1, 1.1)},
	{"art": preload("res://games/party_path/art/aunt.svg"), "at": Vector2(7.1, 1.1)},
	{"art": preload("res://games/party_path/art/cake.svg"), "at": Vector2(6.1, 4.6)},
	{"art": preload("res://games/party_path/art/beach.svg"), "at": Vector2(8.1, 4.6)},
]
const SCENERY_SIZE := 180.0

static var _spaces: Array[Vector2i] = []

var _pawns: Array[Sprite2D] = []
var _places: Dictionary[int, Dictionary] = {}


## The grid position of every space, in order.
static func spaces() -> Array[Vector2i]:
	if _spaces.is_empty():
		_spaces.append(CORNERS[0])
		for corner in CORNERS.slice(1):
			while _spaces[-1] != corner:
				_spaces.append(_spaces[-1] + (corner - _spaces[-1]).sign())
	return _spaces


static func center_of(space: int) -> Vector2:
	return _to_board(Vector2(spaces()[space])) + Vector2(0.5, 0.5) * CELL


static func _to_board(cell: Vector2) -> Vector2:
	if cell.x >= SHEET_COLUMNS:
		cell.x += SHEET_GAP
	return cell * CELL


## Shows a place on each heart space.
func set_places(places: Dictionary[int, Dictionary]) -> void:
	_places = places
	queue_redraw()


func set_pawns(animals: Array[Texture2D]) -> void:
	for pawn in _pawns:
		pawn.queue_free()
	_pawns.clear()
	for player in animals.size():
		var pawn := Sprite2D.new()
		pawn.texture = animals[player]
		pawn.scale = Vector2.ONE * PAWN_SIZE / animals[player].get_width()
		pawn.position = _pawn_position(player, PartyRules.START)
		add_child(pawn)
		_pawns.append(pawn)


## Puts this player's pawn in front of the others.
func bring_forward(player: int) -> void:
	move_child(_pawns[player], -1)


func hop(player: int, space: int) -> void:
	var pawn := _pawns[player]
	var from := pawn.position
	var to := _pawn_position(player, space)
	var tween := create_tween()
	tween.tween_method(
		func(t: float) -> void:
			pawn.position = from.lerp(to, t) + Vector2(0, -45.0 * sin(PI * t)),
		0.0, 1.0, HOP_SECONDS
	)
	await tween.finished


func _pawn_position(player: int, space: int) -> Vector2:
	return center_of(space) + PAWN_OFFSETS[player]


func _draw() -> void:
	var centers := PackedVector2Array()
	for space in spaces().size():
		centers.append(center_of(space))
	_draw_road(centers, CELL + 10.0, INK)
	_draw_road(centers, CELL, ROAD)
	for scene in SCENERY:
		draw_texture_rect(
			scene.art, Rect2(_to_board(scene.at), Vector2.ONE * SCENERY_SIZE), false
		)
	for space in centers.size():
		_draw_space(space, centers[space])


func _draw_road(centers: PackedVector2Array, width: float, color: Color) -> void:
	draw_polyline(centers, color, width)
	for center in centers:
		draw_circle(center, width / 2.0, color)


func _draw_space(space: int, center: Vector2) -> void:
	var is_heart := PartyRules.HEARTS.has(space)
	var is_end := space == PartyRules.START or space == PartyRules.FINISH
	var style := StyleBoxFlat.new()
	style.bg_color = Color.WHITE if is_heart or is_end else TILE_COLORS[space % TILE_COLORS.size()]
	style.set_corner_radius_all(18)
	style.set_border_width_all(7 if is_heart or is_end else 4)
	style.border_color = HEART_BORDER if is_heart else INK
	draw_style_box(style, Rect2(center - Vector2(44, 44), Vector2(88, 88)))
	if _places.has(space):
		draw_texture_rect(
			_places[space].art, Rect2(center - Vector2(33, 30), Vector2(66, 66)), false
		)
		draw_texture_rect(HEART, Rect2(center + Vector2(14, -52), Vector2(38, 38)), false)
	elif is_heart or is_end:
		var art: Texture2D = HEART if is_heart else STAR
		draw_texture_rect(art, Rect2(center - Vector2(29, 29), Vector2(58, 58)), false)
	else:
		draw_string(
			ThemeDB.fallback_font, center + Vector2(-44, 13), str(space),
			HORIZONTAL_ALIGNMENT_CENTER, 88, 34, Color(INK, 0.45)
		)
