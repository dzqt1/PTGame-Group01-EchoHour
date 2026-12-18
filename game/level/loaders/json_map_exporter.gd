class_name JsonMapExporter
extends RefCounted

static func save_to_file(level_data: LevelData, file_path: String) -> bool:
	var coords_list := level_data.cells.keys()
	coords_list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y if a.y != b.y else a.x < b.x
	)

	var tiles_array: Array = []
	for coords in coords_list:
		var cell: TileCell = level_data.cells[coords]
		if cell.type == TileCell.TYPE_EMPTY:
			continue
		var tile_dict := {
			"x": cell.coords.x,
			"y": cell.coords.y,
			"type": cell.type,
		}
		if not cell.properties.is_empty():
			tile_dict["properties"] = cell.properties
		tiles_array.append(tile_dict)

	var root_dict := {
		"level_name": level_data.level_name,
		"echo_config": {
			"enabled": level_data.echo_enabled,
			"echo_delay": level_data.echo_delay,
			"echo_turn": level_data.echo_turn,
		},
		"hints": level_data.hints.duplicate(true),
		"width": level_data.width,
		"height": level_data.height,
		"player_spawn": {
			"x": level_data.player_start_pos.x,
			"y": level_data.player_start_pos.y,
		},
		"tiles": tiles_array,
	}

	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_error("JSON exporter: cannot write file: %s" % file_path)
		return false
	file.store_string(JSON.stringify(root_dict, "\t", false))
	return true
