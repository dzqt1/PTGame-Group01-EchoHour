class_name TileCell
extends RefCounted

const TYPE_EMPTY := "empty"
const TYPE_NORMAL := "normal"
const TYPE_LADDER := "ladder"
const TYPE_BUTTON := "button"
const TYPE_DOOR := "door"
const TYPE_TRAPDOOR := "trapdoor"
const TYPE_GOAL := "goal"

const PROP_MODE := "mode"
const PROP_TARGET_ID := "target_id"
const PROP_ID := "id"
const PROP_START_CLOSED := "start_closed"
const PROP_IS_OPEN := "is_open"
const PROP_IS_PRESSED := "is_pressed"

const BUTTON_MODE_TOGGLE := "toggle"
const BUTTON_MODE_HOLD := "hold"

var coords: Vector2i
var type: String = TYPE_EMPTY
var properties: Dictionary = {}

func _init(p_coords: Vector2i, p_type: String = TYPE_EMPTY, p_props: Dictionary = {}) -> void:
	coords = p_coords
	type = p_type
	properties = p_props.duplicate(true)

func allows_horizontal_entry() -> bool:
	if type == TYPE_DOOR:
		return is_open()
	return true

func can_support_from_below() -> bool:
	match type:
		TYPE_NORMAL, TYPE_LADDER, TYPE_BUTTON, TYPE_GOAL:
			return true
		TYPE_TRAPDOOR:
			return not is_open()
		TYPE_DOOR:
			return is_open()
		_:
			return false

func is_ladder() -> bool:
	return type == TYPE_LADDER

func is_button() -> bool:
	return type == TYPE_BUTTON

func is_hold_button() -> bool:
	return is_button() and get_prop(PROP_MODE, BUTTON_MODE_TOGGLE) == BUTTON_MODE_HOLD

func is_pressed() -> bool:
	return get_prop(PROP_IS_PRESSED, false) == true

func is_open() -> bool:
	return get_prop(PROP_IS_OPEN, false) == true

func link_color_key() -> String:
	var prop_name: String = PROP_TARGET_ID if is_button() else PROP_ID
	return str(get_prop(prop_name, LinkColorHelper.DEFAULT_COLOR_KEY))

func get_prop(key: String, default_value = null):
	return properties.get(key, default_value)

func set_prop(key: String, value) -> void:
	properties[key] = value
