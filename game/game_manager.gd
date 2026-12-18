class_name GameManager
extends Node2D

const BASE_TILE_SIZE = 32.0   # Kích thước gốc của 1 tile trong TileSet
const TARGET_TILE_SIZE = 72.0 # Kích thước hiển thị mong muốn

@export var echo_scene: PackedScene

# Ánh xạ loại/trạng thái tile sang source_id trong TileSet (mỗi ảnh rời 32x32 là 1 source_id)
const TILE_SOURCE_MAP = {
	"normal": 0,
	"ladder": 1,
	"button_released": 2,
	"button_pressed": 3,
	"door_closed": 4,
	"door_open": 5,
	"trapdoor_closed": 6,
	"trapdoor_open": 7,
	"goal": 8
}

@onready var map_container: Node2D = $MapContainer
@onready var tile_map: TileMapLayer = $MapContainer/TileMapLayer
@onready var player: Node2D = $MapContainer/Player
@onready var result_panel: LevelResultPanel = $CanvasLayer/HudRoot/LevelResultPanel
@onready var pause_menu: PauseMenu = $CanvasLayer/HudRoot/PauseMenu
@onready var echo_timeline: EchoTimeline = $CanvasLayer/HudRoot/EchoTimeline
@onready var hint_panel: HintPanel = $CanvasLayer/HudRoot/HintPanel

var current_level: LevelData
var map_loader: BaseMapLoader

# Echo interaction manage variables
var move_history: Array[Vector2i] = []
var active_echo: EchoEntity = null
var cell_occupants: Dictionary = {} # Key: Vector2i -> Value: Array của các Node2D đang đứng trên ô đó
var undo_history: Array[Dictionary] = []

# Game over (skill issue detected)
var is_game_over: bool = false
var device_sprites: Dictionary = {} # Vector2i -> Sprite2D

func _ready() -> void:
	get_tree().paused = false
	map_loader = JsonMapLoader.new()
	start_level(GameSession.current_level_path)
	get_viewport().size_changed.connect(center_and_scale_map)
	
	var pause_btn: Button = $CanvasLayer/PauseButton
	pause_btn.pressed.connect(_on_pause_pressed)
	pause_menu.resume_pressed.connect(_on_resume_pressed)
	pause_menu.main_menu_pressed.connect(_on_pause_main_menu_pressed)

	result_panel.retry_pressed.connect(func(): start_level(GameSession.current_level_path))
	result_panel.next_level_pressed.connect(func(): GameSession.go_to_next_level())
	result_panel.main_menu_pressed.connect(_on_back_pressed)
  
func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo:
		if player.is_moving:
			return
		if event.keycode == KEY_R:
			start_level(GameSession.current_level_path)
		elif event.keycode == KEY_Z:
			undo_last_turn()

func undo_last_turn() -> void:
	if is_game_over or player.is_moving or undo_history.is_empty():
		return

	var snapshot: Dictionary = undo_history.pop_back()
	player.grid_pos = snapshot["player_grid_pos"]
	player.position = grid_to_world(player.grid_pos)
	player.flip_h = snapshot["player_flip_h"]
	player.is_falling_step = false
	move_history.assign(snapshot["move_history"])

	if snapshot["echo_exists"]:
		if active_echo == null or not is_instance_valid(active_echo) or active_echo.is_queued_for_deletion():
			active_echo = echo_scene.instantiate() as EchoEntity
			map_container.add_child(active_echo)
		active_echo.grid_pos = snapshot["echo_grid_pos"]
		active_echo.prev_grid_pos = snapshot["echo_prev_grid_pos"]
		active_echo.remaining_turns = snapshot["echo_remaining_turns"]
		active_echo.game_manager = self
		active_echo.position = grid_to_world(active_echo.grid_pos)
		active_echo.flip_h = snapshot["echo_flip_h"]
		active_echo.is_moving = false
		active_echo.modulate = Color(1, 1, 1, 0.7)
	else:
		if active_echo != null and is_instance_valid(active_echo):
			active_echo.queue_free()
		active_echo = null

	var saved_cell_properties: Dictionary = snapshot["cell_properties"]
	for coords in saved_cell_properties:
		var cell: TileCell = current_level.get_cell(coords)
		cell.properties = saved_cell_properties[coords].duplicate(true)
		update_cell_visual(cell)

	cell_occupants.clear()
	_add_entity_to_occupants(player.grid_pos, player)
	if active_echo != null and is_instance_valid(active_echo) and not active_echo.is_queued_for_deletion():
		_add_entity_to_occupants(active_echo.grid_pos, active_echo)
	_update_echo_timeline()
	AudioManager.play_undo()

func _add_entity_to_occupants(coords: Vector2i, entity: Node2D) -> void:
	if not cell_occupants.has(coords):
		cell_occupants[coords] = []
	cell_occupants[coords].append(entity)

func capture_undo_snapshot() -> void:
	var cell_properties: Dictionary = {}
	for coords in current_level.cells:
		cell_properties[coords] = current_level.cells[coords].properties.duplicate(true)

	var snapshot: Dictionary = {
		"player_grid_pos": player.grid_pos,
		"player_flip_h": player.flip_h,
		"move_history": move_history.duplicate(),
		"cell_properties": cell_properties,
		"echo_exists": active_echo != null and is_instance_valid(active_echo) and not active_echo.is_queued_for_deletion()
	}
	if snapshot["echo_exists"]:
		snapshot["echo_grid_pos"] = active_echo.grid_pos
		snapshot["echo_prev_grid_pos"] = active_echo.prev_grid_pos
		snapshot["echo_remaining_turns"] = active_echo.remaining_turns
		snapshot["echo_flip_h"] = active_echo.flip_h
	undo_history.append(snapshot)

func _on_pause_pressed() -> void:
	if is_game_over or pause_menu.visible:
		return
	pause_menu.visible = true
	get_tree().paused = true

func _on_resume_pressed() -> void:
	pause_menu.visible = false
	get_tree().paused = false

func _on_pause_main_menu_pressed() -> void:
	pause_menu.visible = false
	get_tree().paused = false
	_on_back_pressed()

func _on_back_pressed() -> void:
	get_tree().paused = false
	if GameSession.is_testing_from_editor:
		GameSession.open_editor(GameSession.TEMP_TEST_PATH)
	else:
		get_tree().change_scene_to_file("res://ui/screens/main_menu/main_menu.tscn")

func start_level(file_path: String) -> void:
	is_game_over = false
	if result_panel != null:
		result_panel.visible = false
	current_level = map_loader.load_from_file(file_path)
	if current_level == null:
		return
	hint_panel.set_hints(current_level.hints)
		
	# Reset dữ liệu Echo và lịch sử mỗi khi bắt đầu/reset màn chơi
	move_history.clear()
	undo_history.clear()
	cell_occupants.clear()
	if active_echo != null and is_instance_valid(active_echo):
		active_echo.queue_free()
		active_echo = null
		
	build_visual_map()
	player.init_position(current_level.player_start_pos, self)
	on_entity_entered_cell(current_level.player_start_pos, player)
	center_and_scale_map()
	_update_echo_timeline()

func _update_echo_timeline() -> void:
	if current_level == null:
		return
	var highlighted_slot := -1
	if active_echo != null and is_instance_valid(active_echo) and not active_echo.is_queued_for_deletion():
		var steps_taken := current_level.echo_turn - active_echo.remaining_turns
		if steps_taken > 0:
			highlighted_slot = clampi(steps_taken - 1, -1, current_level.echo_turn - 1)
			var echo_finished := active_echo.remaining_turns <= 0 and move_history.size() > current_level.echo_delay + current_level.echo_turn
			if echo_finished:
				highlighted_slot = -1
	echo_timeline.update_state(current_level.echo_enabled, current_level.echo_delay, current_level.echo_turn, move_history, highlighted_slot)

func build_visual_map() -> void:
	tile_map.clear()
	for sprite in device_sprites.values():
		if is_instance_valid(sprite):
			sprite.queue_free()
	device_sprites.clear()
	for coords in current_level.cells:
		update_cell_visual(current_level.cells[coords])

func update_cell_visual(cell: TileCell) -> void:
	var visual_key = cell.type
	
	match cell.type:
		"button":
			visual_key = "button_pressed" if cell.get_prop("is_pressed", false) else "button_released"
		"door":
			visual_key = "door_open" if cell.get_prop("is_open", false) else "door_closed"
		"trapdoor":
			visual_key = "trapdoor_open" if cell.get_prop("is_open", false) else "trapdoor_closed"

	if cell.type in ["button", "door", "trapdoor"]:
		tile_map.erase_cell(cell.coords)
		var color_key: String = cell.get_prop("target_id", "blue") if cell.type == "button" else cell.get_prop("id", "blue")
		var sprite: Sprite2D = device_sprites.get(cell.coords)
		if sprite == null or not is_instance_valid(sprite):
			sprite = Sprite2D.new()
			sprite.position = grid_to_world(cell.coords)
			sprite.z_index = -1
			map_container.add_child(sprite)
			device_sprites[cell.coords] = sprite
		sprite.texture = LinkColorHelper.get_visual_texture(visual_key)
		sprite.material = LinkColorHelper.create_color_material(color_key)
	elif TILE_SOURCE_MAP.has(visual_key):
		# Với các ảnh rời 32x32, tọa độ atlas luôn là Vector2i(0, 0)
		tile_map.set_cell(cell.coords, TILE_SOURCE_MAP[visual_key], Vector2i(0, 0))
	else:
		tile_map.erase_cell(cell.coords)

# --- API truy vấn dành cho Player ---

func is_within_bounds(coords: Vector2i) -> bool:
	return coords.x >= 0 and coords.x < current_level.width and coords.y >= 0 and coords.y < current_level.height

func get_cell_at(coords: Vector2i) -> TileCell:
	if not is_within_bounds(coords):
		return null
	return current_level.get_cell(coords)

func can_move_horizontally_to(coords: Vector2i) -> bool:
	if not is_within_bounds(coords):
		return false
	return get_cell_at(coords).allows_horizontal_entry()

func can_player_attempt_move_to(coords: Vector2i) -> bool:
	if can_move_horizontally_to(coords):
		return true

	var cell = get_cell_at(coords)
	return cell != null and cell.type == "door" and _echo_will_take_next_step()

func _echo_will_take_next_step() -> bool:
	if current_level == null or not current_level.echo_enabled:
		return false

	var next_total_steps = move_history.size() + 1
	if next_total_steps == current_level.echo_delay:
		return current_level.echo_turn > 0
	if next_total_steps <= current_level.echo_delay:
		return false

	return (
		active_echo != null
		and is_instance_valid(active_echo)
		and not active_echo.is_queued_for_deletion()
		and active_echo.remaining_turns > 0
		and not active_echo.is_moving
	)

func has_ground_support(coords: Vector2i) -> bool:
	# Nếu rơi xuống đáy màn hình thì không có sàn đỡ (có thể xử lý thua/reset tại đây)
	if not is_within_bounds(coords):
		return false
	return get_cell_at(coords).can_support_from_below()

func is_ladder(coords: Vector2i) -> bool:
	if not is_within_bounds(coords):
		return false
	return get_cell_at(coords).is_ladder()

# --- Xử lý sự kiện khi nhân vật rời/bước vào ô ---

func on_entity_left_cell(coords: Vector2i, entity: Node2D) -> void:
	if cell_occupants.has(coords):
		cell_occupants[coords].erase(entity)
		
	var cell = get_cell_at(coords)
	if cell == null:
		return
		
	# Chỉ nhả nút "hold" khi KHÔNG CÒN thực thể nào đứng trên ô đó
	if cell.type == "button" and cell.get_prop("mode", "toggle") == "hold":
		if cell_occupants.get(coords, []).is_empty():
			cell.set_prop("is_pressed", false)
			update_cell_visual(cell)
			_trigger_linked_objects(cell.get_prop("target_id", ""))

func on_entity_entered_cell(coords: Vector2i, entity: Node2D) -> void:
	if not cell_occupants.has(coords):
		cell_occupants[coords] = []
	if not cell_occupants[coords].has(entity):
		cell_occupants[coords].append(entity)
		
	var cell = get_cell_at(coords)
	if cell == null:
		return
		
	if cell.type == "button":
		var mode = cell.get_prop("mode", "toggle")
		# Với nút "hold", chỉ kích hoạt nếu trước đó nút chưa bị đè
		if mode == "hold":
			if not cell.get_prop("is_pressed", false):
				cell.set_prop("is_pressed", true)
				update_cell_visual(cell)
				_trigger_linked_objects(cell.get_prop("target_id", ""))
		else:
			var new_state = not cell.get_prop("is_pressed", false)
			cell.set_prop("is_pressed", new_state)
			update_cell_visual(cell)
			_trigger_linked_objects(cell.get_prop("target_id", ""))
			
	# Chỉ Player thực sự chạm Goal mới tính là qua màn (Echo chạm Goal không thắng)
	elif cell.type == "goal" and entity == player:
		trigger_victory()

func restore_entity_to_cell(coords: Vector2i, entity: Node2D) -> void:
	if not cell_occupants.has(coords):
		cell_occupants[coords] = []
	if not cell_occupants[coords].has(entity):
		cell_occupants[coords].append(entity)

	var cell = get_cell_at(coords)
	if (
		cell != null
		and cell.type == "button"
		and cell.get_prop("mode", "toggle") == "hold"
		and not cell.get_prop("is_pressed", false)
	):
		cell.set_prop("is_pressed", true)
		update_cell_visual(cell)
		_trigger_linked_objects(cell.get_prop("target_id", ""))

func register_player_step(dir: Vector2i) -> void:
	if not current_level.echo_enabled:
		return
		
	move_history.append(dir)
	_update_echo_timeline()
	var total_steps = move_history.size()
	
	# 1. Đúng thời điểm đủ echo_delay -> Triệu hồi Echo tại vị trí xuất phát ban đầu của Player
	if total_steps == current_level.echo_delay and current_level.echo_turn > 0:
		await _spawn_echo()
		
	# 2. Từ bước tiếp theo trở đi -> Ra lệnh cho Echo lặp lại bước đi tương ứng trong quá khứ
	elif total_steps > current_level.echo_delay and active_echo != null and is_instance_valid(active_echo):
		var history_index = total_steps - current_level.echo_delay - 1
		if history_index < move_history.size():
			await active_echo.execute_recorded_step(move_history[history_index])
			_update_echo_timeline()

func _spawn_echo() -> void:
	if echo_scene == null:
		push_error("GameManager: echo_scene is not assigned")
		return
	active_echo = echo_scene.instantiate() as EchoEntity
	map_container.add_child(active_echo)
	await active_echo.setup(current_level.player_start_pos, current_level.echo_turn, self)
	check_echo_collision() # Kiểm tra va chạm ngay khi Echo vừa xuất hiện

func _trigger_linked_objects(target_id: String) -> void:
	if target_id == "":
		return

	var should_open := false
	for coords in current_level.cells:
		var cell: TileCell = current_level.cells[coords]
		if (
			cell.type == "button"
			and cell.get_prop("target_id", "") == target_id
			and cell.get_prop("is_pressed", false)
		):
			should_open = true
			break

	for coords in current_level.cells:
		var cell: TileCell = current_level.cells[coords]
		if (
			(cell.type == "door" or cell.type == "trapdoor")
			and cell.get_prop("id", "") == target_id
		):
			var start_closed: bool = cell.get_prop("start_closed", true)
			cell.set_prop("is_open", should_open if start_closed else not should_open)
			update_cell_visual(cell)
			
# --- Kiểm tra va chạm giữa Player và Echo ---

func check_echo_collision() -> bool:
	if is_game_over or active_echo == null or not is_instance_valid(active_echo):
		return false
		
	# Trường hợp 1: Cả hai đang đứng hoặc cùng hướng tới 1 ô tọa độ
	if player.grid_pos == active_echo.grid_pos:
		trigger_game_over("You collided with your Echo!")
		return true
		
	# Trường hợp 2: Đi ngược chiều xuyên qua nhau (hoán đổi vị trí cũ và mới trong cùng 1 nhịp)
	if player.grid_pos == active_echo.prev_grid_pos and active_echo.grid_pos == player.prev_grid_pos:
		trigger_game_over("You collided with your Echo!")
		return true
		
	return false

func trigger_game_over(reason: String = "Game Over") -> void:
	if is_game_over:
		return
	is_game_over = true
	print("GAME OVER: ", reason)
	
	# Echo biến mất khi va chạm với Player
	if active_echo != null and is_instance_valid(active_echo):
		active_echo.queue_free()
		active_echo = null
	_update_echo_timeline()

	# Player chạy animation chết theo death_sheet rồi hiện bảng thất bại
	await player.play_death()
	AudioManager.play_lose()
	result_panel.show_defeat(reason)

func trigger_victory() -> void:
	if is_game_over:
		return
	is_game_over = true
	print("Hoàn thành màn chơi: ", current_level.level_name)
	GameSession.mark_level_cleared(GameSession.current_level_path)
	AudioManager.play_win()
	result_panel.show_victory(current_level.level_name, GameSession.has_next_level())

func grid_to_world(coords: Vector2i) -> Vector2:
	return Vector2(coords.x * BASE_TILE_SIZE + BASE_TILE_SIZE / 2.0, coords.y * BASE_TILE_SIZE + BASE_TILE_SIZE / 2.0)

func center_and_scale_map() -> void:
	if current_level == null:
		return
		
	# 1. Tính hệ số phóng đại (192 / 32 = 6.0)
	var scale_factor: float = TARGET_TILE_SIZE / BASE_TILE_SIZE
	map_container.scale = Vector2(scale_factor, scale_factor)
	
	# 2. Tính tổng chiều rộng và chiều cao thực tế của bản đồ sau khi phóng to (tính bằng pixel)
	var map_pixel_width: float = current_level.width * TARGET_TILE_SIZE
	var map_pixel_height: float = current_level.height * TARGET_TILE_SIZE
	
	# 3. Lấy kích thước khung hình (Viewport) hiện tại và đặt MapContainer vào chính giữa
	var viewport_size: Vector2 = get_viewport_rect().size
	map_container.position = Vector2(
		(viewport_size.x - map_pixel_width) / 2.0,
		(viewport_size.y - map_pixel_height) / 2.0
	)
