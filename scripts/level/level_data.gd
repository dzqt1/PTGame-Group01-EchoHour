class_name LevelData
extends RefCounted

var level_name: String = "Untitled"
var width: int = 0
var height: int = 0
var player_start_pos: Vector2i = Vector2i.ZERO

# Key: Vector2i(x, y) -> Value: TileCell
var cells: Dictionary = {}

# Echo config
var echo_enabled: bool = false
var echo_delay: int = 0
var echo_turn: int = 0

# Per-level HUD hints: Array of { "key": String, "text": String }
var hints: Array = []

func set_cell(cell: TileCell) -> void:
	cells[cell.coords] = cell

func get_cell(coords: Vector2i) -> TileCell:
	return cells.get(coords, null)
