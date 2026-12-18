class_name GameManager
extends Node2D

const BASE_TILE_SIZE = LevelVisuals.TILE_SIZE
const TARGET_TILE_SIZE := 72.0

@export var echo_scene: PackedScene

@onready var map_container: Node2D = $MapContainer
@onready var tile_map: TileMapLayer = $MapContainer/TileMapLayer
@onready var player: Node2D = $MapContainer/Player
@onready var pause_button: Button = $CanvasLayer/PauseButton
@onready var result_panel: LevelResultPanel = $CanvasLayer/HudRoot/LevelResultPanel
@onready var pause_menu: PauseMenu = $CanvasLayer/HudRoot/PauseMenu
@onready var echo_timeline: EchoTimeline = $CanvasLayer/HudRoot/EchoTimeline
@onready var hint_panel: HintPanel = $CanvasLayer/HudRoot/HintPanel

var current_level: LevelData
var visuals: LevelVisuals

var move_history: Array[Vector2i] = []
var active_echo: EchoEntity = null
var cell_occupants: Dictionary = {} # Vector2i -> Array[Node2D]
var undo_history: Array[Dictionary] = []

var is_game_over: bool = false

func _ready() -> void:
	get_tree().paused = false
	visuals = LevelVisuals.new(tile_map, map_container)
	start_level(GameSession.current_level_path)
	get_viewport().size_changed.connect(center_and_scale_map)

	pause_button.pressed.connect(_on_pause_pressed)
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
	_restore_player_snapshot(snapshot)
	_restore_echo_snapshot(snapshot)

	var saved_cell_properties: Dictionary = snapshot["cell_properties"]
	for coords in saved_cell_properties:
		var cell: TileCell = current_level.get_cell(coords)
		cell.properties = saved_cell_properties[coords].duplicate(true)
		visuals.update_cell(cell)

	cell_occupants.clear()
	_add_occupant(player.grid_pos, player)
	if has_active_echo():
		_add_occupant(active_echo.grid_pos, active_echo)
	_update_echo_timeline()
	AudioManager.play_undo()

func _restore_player_snapshot(snapshot: Dictionary) -> void:
	player.grid_pos = snapshot["player_grid_pos"]
	player.position = grid_to_world(player.grid_pos)
	player.flip_h = snapshot["player_flip_h"]
	player.is_falling_step = false
	move_history.assign(snapshot["move_history"])

func _restore_echo_snapshot(snapshot: Dictionary) -> void:
	if snapshot["echo_exists"]:
		if not has_active_echo() and _spawn_echo_node() == null:
			return
		active_echo.grid_pos = snapshot["echo_grid_pos"]
		active_echo.prev_grid_pos = snapshot["echo_prev_grid_pos"]
		active_echo.remaining_turns = snapshot["echo_remaining_turns"]
		active_echo.game_manager = self
		active_echo.position = grid_to_world(active_echo.grid_pos)
		active_echo.flip_h = snapshot["echo_flip_h"]
		active_echo.is_moving = false
		active_echo.modulate = EchoEntity.TINT
	else:
		_despawn_echo()

func capture_undo_snapshot() -> void:
	var cell_properties: Dictionary = {}
	for coords in current_level.cells:
		cell_properties[coords] = current_level.cells[coords].properties.duplicate(true)

	var echo_exists := has_active_echo()
	var snapshot := {
		"player_grid_pos": player.grid_pos,
		"player_flip_h": player.flip_h,
		"move_history": move_history.duplicate(),
		"cell_properties": cell_properties,
		"echo_exists": echo_exists,
	}
	if echo_exists:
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
	_on_back_pressed()

func _on_back_pressed() -> void:
	if GameSession.is_testing_from_editor:
		GameSession.open_editor(GameSession.TEMP_TEST_PATH)
	else:
		GameSession.go_to_main_menu()

func start_level(file_path: String) -> void:
	is_game_over = false
	result_panel.visible = false
	current_level = JsonMapLoader.load_from_file(file_path)
	if current_level == null:
		return
	hint_panel.set_hints(current_level.hints)

	move_history.clear()
	undo_history.clear()
	cell_occupants.clear()
	_despawn_echo()

	visuals.refresh(current_level)
	player.init_position(current_level.player_start_pos, self)
	on_entity_entered_cell(current_level.player_start_pos, player)
	center_and_scale_map()
	_update_echo_timeline()

func _update_echo_timeline() -> void:
	if current_level == null:
		return
	var highlighted_slot := -1
	if has_active_echo():
		var steps_taken := current_level.echo_turn - active_echo.remaining_turns
		if steps_taken > 0:
			highlighted_slot = clampi(steps_taken - 1, -1, current_level.echo_turn - 1)
			var echo_finished := active_echo.remaining_turns <= 0 and move_history.size() > current_level.echo_delay + current_level.echo_turn
			if echo_finished:
				highlighted_slot = -1
	echo_timeline.update_state(current_level.echo_enabled, current_level.echo_delay, current_level.echo_turn, move_history, highlighted_slot)

func has_active_echo() -> bool:
	return active_echo != null and is_instance_valid(active_echo) and not active_echo.is_queued_for_deletion()

# --- Grid queries for Player and Echo ---

func is_within_bounds(coords: Vector2i) -> bool:
	return current_level.in_bounds(coords)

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

	var cell := get_cell_at(coords)
	return cell != null and cell.type == TileCell.TYPE_DOOR and _echo_will_take_next_step()

func _echo_will_take_next_step() -> bool:
	if current_level == null or not current_level.echo_enabled:
		return false

	var next_total_steps := move_history.size() + 1
	if next_total_steps == current_level.echo_delay:
		return current_level.echo_turn > 0
	if next_total_steps <= current_level.echo_delay:
		return false

	return has_active_echo() and active_echo.remaining_turns > 0 and not active_echo.is_moving

func has_ground_support(coords: Vector2i) -> bool:
	if not is_within_bounds(coords):
		return false
	return get_cell_at(coords).can_support_from_below()

func is_ladder(coords: Vector2i) -> bool:
	if not is_within_bounds(coords):
		return false
	return get_cell_at(coords).is_ladder()

# --- Cell occupancy and devices ---

func on_entity_left_cell(coords: Vector2i, entity: Node2D) -> void:
	_remove_occupant(coords, entity)
	var cell := get_cell_at(coords)
	if cell != null and cell.is_hold_button() and cell_occupants.get(coords, []).is_empty():
		_set_button_pressed(cell, false)

func on_entity_entered_cell(coords: Vector2i, entity: Node2D) -> void:
	_add_occupant(coords, entity)
	var cell := get_cell_at(coords)
	if cell == null:
		return

	if cell.is_button():
		if cell.is_hold_button():
			if not cell.is_pressed():
				_set_button_pressed(cell, true)
		else:
			_set_button_pressed(cell, not cell.is_pressed())
	elif cell.type == TileCell.TYPE_GOAL and entity == player:
		trigger_victory()

func restore_entity_to_cell(coords: Vector2i, entity: Node2D) -> void:
	_add_occupant(coords, entity)
	var cell := get_cell_at(coords)
	if cell != null and cell.is_hold_button() and not cell.is_pressed():
		_set_button_pressed(cell, true)

func _add_occupant(coords: Vector2i, entity: Node2D) -> void:
	if not cell_occupants.has(coords):
		cell_occupants[coords] = []
	if not cell_occupants[coords].has(entity):
		cell_occupants[coords].append(entity)

func _remove_occupant(coords: Vector2i, entity: Node2D) -> void:
	if cell_occupants.has(coords):
		cell_occupants[coords].erase(entity)

func _set_button_pressed(cell: TileCell, pressed: bool) -> void:
	cell.set_prop(TileCell.PROP_IS_PRESSED, pressed)
	visuals.update_cell(cell)
	_trigger_linked_objects(str(cell.get_prop(TileCell.PROP_TARGET_ID, "")))

func register_player_step(dir: Vector2i) -> void:
	if not current_level.echo_enabled:
		return

	move_history.append(dir)
	_update_echo_timeline()
	var total_steps := move_history.size()

	if total_steps == current_level.echo_delay and current_level.echo_turn > 0:
		await _spawn_echo()
	elif total_steps > current_level.echo_delay and has_active_echo():
		var history_index := total_steps - current_level.echo_delay - 1
		if history_index < move_history.size():
			await active_echo.execute_recorded_step(move_history[history_index])
			_update_echo_timeline()

func _spawn_echo() -> void:
	var echo := _spawn_echo_node()
	if echo == null:
		return
	await echo.setup(current_level.player_start_pos, current_level.echo_turn, self)
	check_echo_collision()

func _spawn_echo_node() -> EchoEntity:
	if echo_scene == null:
		push_error("GameManager: echo_scene is not assigned")
		return null
	active_echo = echo_scene.instantiate() as EchoEntity
	map_container.add_child(active_echo)
	return active_echo

func _despawn_echo() -> void:
	if has_active_echo():
		active_echo.queue_free()
	active_echo = null

func _trigger_linked_objects(target_id: String) -> void:
	if target_id == "":
		return

	var should_open := false
	for cell: TileCell in current_level.cells.values():
		if cell.is_button() and str(cell.get_prop(TileCell.PROP_TARGET_ID, "")) == target_id and cell.is_pressed():
			should_open = true
			break

	for cell: TileCell in current_level.cells.values():
		if (
			(cell.type == TileCell.TYPE_DOOR or cell.type == TileCell.TYPE_TRAPDOOR)
			and str(cell.get_prop(TileCell.PROP_ID, "")) == target_id
		):
			var start_closed: bool = cell.get_prop(TileCell.PROP_START_CLOSED, true)
			cell.set_prop(TileCell.PROP_IS_OPEN, should_open if start_closed else not should_open)
			visuals.update_cell(cell)

# --- Echo collision, defeat, and victory ---

func check_echo_collision() -> bool:
	if is_game_over or not has_active_echo():
		return false

	var collided: bool = (
		player.grid_pos == active_echo.grid_pos
		or (
			player.grid_pos == active_echo.prev_grid_pos
			and active_echo.grid_pos == player.prev_grid_pos
		)
	)
	if collided:
		trigger_game_over("You collided with your Echo!")
	return collided

func trigger_game_over(reason: String = "Game Over") -> void:
	if is_game_over:
		return
	is_game_over = true
	_despawn_echo()
	_update_echo_timeline()

	await player.play_death()
	AudioManager.play_lose()
	result_panel.show_defeat(reason)

func trigger_victory() -> void:
	if is_game_over:
		return
	is_game_over = true
	GameSession.mark_level_cleared(GameSession.current_level_path)
	AudioManager.play_win()
	result_panel.show_victory(current_level.level_name, GameSession.has_next_level())

func grid_to_world(coords: Vector2i) -> Vector2:
	return LevelVisuals.grid_to_world(coords)

func center_and_scale_map() -> void:
	if current_level == null:
		return
	var scale_factor := TARGET_TILE_SIZE / BASE_TILE_SIZE
	map_container.scale = Vector2(scale_factor, scale_factor)
	var map_size := Vector2(current_level.width, current_level.height) * TARGET_TILE_SIZE
	map_container.position = (get_viewport_rect().size - map_size) / 2.0
