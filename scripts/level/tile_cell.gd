class_name TileCell
extends RefCounted

var coords: Vector2i
var type: String = "empty"
var properties: Dictionary = {}

func _init(p_coords: Vector2i, p_type: String = "empty", p_props: Dictionary = {}) -> void:
	coords = p_coords
	type = p_type
	properties = p_props.duplicate(true)

# 1. Kiểm tra ô này có cho phép nhân vật bước ngang vào không
func allows_horizontal_entry() -> bool:
	if type == "door":
		return properties.get("is_open", false) == true
	return true

# 2. Kiểm tra ô này có thể đỡ chân nhân vật khi nằm ở bên dưới không
func can_support_from_below() -> bool:
	match type:
		"normal", "ladder", "button", "goal":
			return true
		"trapdoor":
			# Cửa sập chỉ đỡ được nhân vật khi đang đóng
			return properties.get("is_open", false) == false
		"door":
			return properties.get("is_open", false) == true
		_:
			return false

# 3. Kiểm tra ô này có phải thang không
func is_ladder() -> bool:
	return type == "ladder"

func get_prop(key: String, default_value = null):
	return properties.get(key, default_value)

func set_prop(key: String, value) -> void:
	properties[key] = value
