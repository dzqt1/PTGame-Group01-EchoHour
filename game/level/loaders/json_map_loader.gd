class_name JsonMapLoader
extends BaseMapLoader

func load_from_file(file_path: String) -> LevelData:
	if not FileAccess.file_exists(file_path):
		push_error("JSON Loader: Không tìm thấy file " + file_path)
		return null
		
	var file = FileAccess.open(file_path, FileAccess.READ)
	var parsed = JSON.parse_string(file.get_as_text())
	
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("tiles"):
		push_error("JSON Loader: Sai cấu trúc dữ liệu trong " + file_path)
		return null
		
	var data = LevelData.new()
	data.level_name = parsed.get("level_name", "Unknown")
	data.width = int(parsed.get("width", 10))
	data.height = int(parsed.get("height", 10))
	
	var spawn = parsed.get("player_spawn", {"x": 0, "y": 0})
	data.player_start_pos = Vector2i(int(spawn["x"]), int(spawn["y"]))
	
	# Khởi tạo toàn bộ lưới là các ô "empty" mặc định
	for y in range(data.height):
		for x in range(data.width):
			var pos = Vector2i(x, y)
			data.set_cell(TileCell.new(pos, "empty"))
			
	# Ghi đè các ô có dữ liệu từ mảng tiles
	var tiles_array: Array = parsed["tiles"]
	for item in tiles_array:
		var pos = Vector2i(int(item["x"]), int(item["y"]))
		var tile_type: String = item.get("type", "empty")
		var props: Dictionary = item.get("properties", {})
		
		var cell = TileCell.new(pos, tile_type, props)
		data.set_cell(cell)
	
	if parsed.has("echo_config"):
		var ec: Dictionary = parsed["echo_config"]
		data.echo_enabled = ec.get("enabled", false)
		data.echo_delay = int(ec.get("echo_delay", 3))
		data.echo_turn = int(ec.get("echo_turn", 5))

	if parsed.has("hints"):
		var hints_array = parsed["hints"]
		if typeof(hints_array) == TYPE_ARRAY:
			for hint in hints_array:
				if typeof(hint) == TYPE_DICTIONARY:
					var key_text := str(hint.get("key", ""))
					var text := str(hint.get("text", ""))
					if key_text != "" or text != "":
						data.hints.append({"key": key_text, "text": text})
				elif typeof(hint) == TYPE_STRING and hint != "":
					data.hints.append({"key": "", "text": hint})

	return data
