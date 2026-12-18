class_name LevelVisuals
extends RefCounted

const TILE_SIZE := 32.0

const TILE_SOURCE_MAP := {
	"normal": 0,
	"ladder": 1,
	"button_released": 2,
	"button_pressed": 3,
	"door_closed": 4,
	"door_open": 5,
	"trapdoor_closed": 6,
	"trapdoor_open": 7,
	"goal": 8,
}

var tile_map: TileMapLayer
var container: Node2D
var device_sprites: Dictionary = {} # Vector2i -> Sprite2D

func _init(p_tile_map: TileMapLayer, p_container: Node2D) -> void:
	tile_map = p_tile_map
	container = p_container

static func grid_to_world(coords: Vector2i) -> Vector2:
	return Vector2(coords) * TILE_SIZE + Vector2(TILE_SIZE, TILE_SIZE) * 0.5

func refresh(level: LevelData) -> void:
	tile_map.clear()
	for sprite in device_sprites.values():
		if is_instance_valid(sprite):
			sprite.queue_free()
	device_sprites.clear()
	for cell in level.cells.values():
		update_cell(cell)

func update_cell(cell: TileCell) -> void:
	var visual_key := _visual_key(cell)
	if LinkColorHelper.VISUAL_TEXTURES.has(visual_key):
		_update_device_sprite(cell, visual_key)
		tile_map.erase_cell(cell.coords)
	else:
		_remove_device_sprite(cell.coords)
		if TILE_SOURCE_MAP.has(visual_key):
			tile_map.set_cell(cell.coords, TILE_SOURCE_MAP[visual_key], Vector2i.ZERO)
		else:
			tile_map.erase_cell(cell.coords)

func _visual_key(cell: TileCell) -> String:
	match cell.type:
		TileCell.TYPE_BUTTON:
			return "button_pressed" if cell.is_pressed() else "button_released"
		TileCell.TYPE_DOOR:
			return "door_open" if cell.is_open() else "door_closed"
		TileCell.TYPE_TRAPDOOR:
			return "trapdoor_open" if cell.is_open() else "trapdoor_closed"
	return cell.type

func _update_device_sprite(cell: TileCell, visual_key: String) -> void:
	var sprite: Sprite2D = device_sprites.get(cell.coords)
	if sprite == null or not is_instance_valid(sprite):
		sprite = Sprite2D.new()
		sprite.position = grid_to_world(cell.coords)
		sprite.z_index = -1
		container.add_child(sprite)
		device_sprites[cell.coords] = sprite
	sprite.texture = LinkColorHelper.get_visual_texture(visual_key)
	sprite.material = LinkColorHelper.create_color_material(cell.link_color_key())

func _remove_device_sprite(coords: Vector2i) -> void:
	if not device_sprites.has(coords):
		return
	var sprite: Sprite2D = device_sprites[coords]
	if is_instance_valid(sprite):
		sprite.queue_free()
	device_sprites.erase(coords)
