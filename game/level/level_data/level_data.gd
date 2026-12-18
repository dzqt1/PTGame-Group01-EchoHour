class_name LevelData
extends RefCounted

var level_name: String = "Untitled"
var width: int = 0
var height: int = 0
var player_start_pos: Vector2i = Vector2i.ZERO

var cells: Dictionary = {} # Vector2i -> TileCell

var echo_enabled: bool = false
var echo_delay: int = 0
var echo_turn: int = 0

var hints: Array = [] # Array of {"key": String, "text": String}

func set_cell(cell: TileCell) -> void:
	cells[cell.coords] = cell

func get_cell(coords: Vector2i) -> TileCell:
	return cells.get(coords, null)

func in_bounds(coords: Vector2i) -> bool:
	return coords.x >= 0 and coords.x < width and coords.y >= 0 and coords.y < height
