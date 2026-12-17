class_name JsonMapExporter
extends RefCounted

func save_to_file(level_data: LevelData, file_path: String) -> bool:
	var tiles_array: Array = []
	
	# Sắp xếp tọa độ cho file JSON dễ đọc (từ trên xuống dưới, trái sang phải)
	var coords_list = level_data.cells.keys()
	coords_list.sort_custom(func(a: Vector2i, b: Vector2i):
		return a.y < b.y if a.y != b.y else a.x < b.x
	)
	
	for coords in coords_list:
		var cell: TileCell = level_data.cells[coords]
		# Chỉ lưu những ô có dữ liệu, bỏ qua ô trống
		if cell.type == "empty":
			continue
			
		var tile_dict: Dictionary = {
			"x": cell.coords.x,
			"y": cell.coords.y,
			"type": cell.type
		}
		
		# Chỉ ghi trường properties nếu ô đó có thuộc tính riêng
		if not cell.properties.is_empty():
			tile_dict["properties"] = cell.properties
			
		tiles_array.append(tile_dict)
		
	var root_dict := {
		"level_name": level_data.level_name,
		"width": level_data.width,
		"height": level_data.height,
		"player_spawn": {
			"x": level_data.player_start_pos.x,
			"y": level_data.player_start_pos.y
		},
		"echo_config": {
			"enabled": level_data.echo_enabled,
			"echo_delay": level_data.echo_delay,
			"echo_turn": level_data.echo_turn
		}
	}
	if not level_data.hints.is_empty():
		root_dict["hints"] = level_data.hints.duplicate(true)
	root_dict["tiles"] = tiles_array
	
	# Chuyển sang chuỗi JSON có thụt lề ("\t") để dễ đọc và chỉnh sửa bằng tay khi cần
	var json_string = JSON.stringify(root_dict, "\t")
	var file = FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		push_error("Không thể ghi file tại: " + file_path)
		return false
		
	file.store_string(json_string)
	return true