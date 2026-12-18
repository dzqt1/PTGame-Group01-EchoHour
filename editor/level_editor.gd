extends Node2D

const BASE_TILE_SIZE = LevelVisuals.TILE_SIZE
const UI_PANEL_WIDTH := 360.0
const PLAYER_SPAWN_BRUSH := "player_spawn"
const DEFAULT_LEVEL_NAME := "Màn chơi mới"
const DEFAULT_FILE_NAME := "my_level.json"

const BRUSH_TYPES: Array[String] = [
	TileCell.TYPE_EMPTY,
	TileCell.TYPE_NORMAL,
	TileCell.TYPE_LADDER,
	TileCell.TYPE_BUTTON,
	TileCell.TYPE_DOOR,
	TileCell.TYPE_TRAPDOOR,
	TileCell.TYPE_GOAL,
	PLAYER_SPAWN_BRUSH,
]

@onready var map_container: Node2D = $MapContainer
@onready var tile_map: TileMapLayer = $MapContainer/TileMapLayer
@onready var player_marker: Sprite2D = $MapContainer/PlayerMarker

@onready var level_name_input: LineEdit = $CanvasLayer/SidePanel/VBox/LevelNameInput
@onready var width_spin: SpinBox = $CanvasLayer/SidePanel/VBox/SizeBox/WidthSpin
@onready var height_spin: SpinBox = $CanvasLayer/SidePanel/VBox/SizeBox/HeightSpin
@onready var brush_selector: OptionButton = $CanvasLayer/SidePanel/VBox/BrushSelector
@onready var resize_button: Button = $CanvasLayer/SidePanel/VBox/SizeBox/ResizeBtn
@onready var test_play_button: Button = $CanvasLayer/SidePanel/VBox/TestPlayBtn
@onready var save_button: Button = $CanvasLayer/SidePanel/VBox/SaveBtn
@onready var load_button: Button = $CanvasLayer/SidePanel/VBox/LoadBtn
@onready var back_menu_button: Button = $CanvasLayer/SidePanel/VBox/BackMenuBtn

@onready var props_container: VBoxContainer = $CanvasLayer/SidePanel/VBox/PropsContainer
@onready var color_option: OptionButton = $CanvasLayer/SidePanel/VBox/PropsContainer/ColorOption
@onready var mode_option: OptionButton = $CanvasLayer/SidePanel/VBox/PropsContainer/ModeOption
@onready var start_closed_check: CheckBox = $CanvasLayer/SidePanel/VBox/PropsContainer/StartClosedCheck
@onready var file_dialog: FileDialog = $CanvasLayer/FileDialog

@onready var echo_check: CheckBox = $CanvasLayer/SidePanel/VBox/EchoSection/EchoCheck
@onready var echo_params_box: HBoxContainer = $CanvasLayer/SidePanel/VBox/EchoSection/EchoParamsBox
@onready var delay_spin: SpinBox = $CanvasLayer/SidePanel/VBox/EchoSection/EchoParamsBox/DelaySpin
@onready var turn_spin: SpinBox = $CanvasLayer/SidePanel/VBox/EchoSection/EchoParamsBox/TurnSpin
@onready var confirm_dialog: ConfirmDialog = $CanvasLayer/ConfirmDialog

var current_level: LevelData
var visuals: LevelVisuals
var is_saving_mode: bool = true
var is_painting: bool = false
var last_painted_coords: Vector2i = Vector2i(-1, -1)

func _ready() -> void:
	visuals = LevelVisuals.new(tile_map, map_container)
	_setup_options()

	brush_selector.item_selected.connect(_on_brush_changed)
	resize_button.pressed.connect(_on_resize_pressed)
	test_play_button.pressed.connect(_on_test_play_pressed)
	save_button.pressed.connect(_on_save_pressed)
	load_button.pressed.connect(_on_load_pressed)
	back_menu_button.pressed.connect(_on_back_menu_pressed)
	confirm_dialog.confirmed.connect(GameSession.go_to_main_menu)
	file_dialog.file_selected.connect(_on_file_selected)

	get_viewport().size_changed.connect(_fit_map_to_workspace)
	_on_brush_changed(brush_selector.selected)

	echo_check.toggled.connect(_on_echo_toggled)
	_on_echo_toggled(echo_check.button_pressed)

	if GameSession.current_level_path != "" and FileAccess.file_exists(GameSession.current_level_path):
		_load_level_into_editor(GameSession.current_level_path)
	else:
		_init_blank_level(int(width_spin.value), int(height_spin.value))

func _setup_options() -> void:
	brush_selector.clear()
	for brush_type in BRUSH_TYPES:
		_add_option(brush_selector, tr(brush_type.capitalize()), brush_type)

	mode_option.clear()
	for mode in [TileCell.BUTTON_MODE_TOGGLE, TileCell.BUTTON_MODE_HOLD]:
		_add_option(mode_option, tr(mode.capitalize()), mode)

	color_option.clear()
	for color_key in LinkColorHelper.COLOR_KEYS:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(LinkColorHelper.get_color(color_key))
		color_option.add_icon_item(ImageTexture.create_from_image(img), tr(color_key.capitalize()))
		color_option.set_item_metadata(color_option.item_count - 1, color_key)

	brush_selector.select(0)
	mode_option.select(0)
	color_option.select(0)

func _add_option(option: OptionButton, label: String, value: String) -> void:
	option.add_item(label)
	option.set_item_metadata(option.item_count - 1, value)

func _sync_ui_to_level_data() -> void:
	current_level.level_name = level_name_input.text if level_name_input.text != "" else "Untitled"
	current_level.echo_enabled = echo_check.button_pressed
	current_level.echo_delay = int(delay_spin.value)
	current_level.echo_turn = int(turn_spin.value)

func _init_blank_level(w: int, h: int) -> void:
	current_level = LevelData.new()
	current_level.level_name = DEFAULT_LEVEL_NAME
	current_level.width = w
	current_level.height = h
	current_level.player_start_pos = Vector2i(1, h - 2)

	echo_check.button_pressed = false
	delay_spin.value = 3
	turn_spin.value = 5

	for y in range(h):
		for x in range(w):
			var tile_type := TileCell.TYPE_NORMAL if y == h - 1 else TileCell.TYPE_EMPTY
			current_level.set_cell(TileCell.new(Vector2i(x, y), tile_type))

	_refresh_visuals()

# --- Map fitting ---

func _fit_map_to_workspace() -> void:
	if current_level == null:
		return
	var viewport_size := get_viewport_rect().size
	var avail_w := maxf(viewport_size.x - UI_PANEL_WIDTH - 80.0, 200.0)
	var avail_h := maxf(viewport_size.y - 80.0, 200.0)

	var scale_x := avail_w / (current_level.width * BASE_TILE_SIZE)
	var scale_y := avail_h / (current_level.height * BASE_TILE_SIZE)
	var final_scale: float = minf(minf(scale_x, scale_y), 6.0)

	map_container.scale = Vector2(final_scale, final_scale)
	var map_size := Vector2(current_level.width, current_level.height) * BASE_TILE_SIZE * final_scale
	map_container.position = Vector2(
		(avail_w + 80.0 - map_size.x) / 2.0,
		(viewport_size.y - map_size.y) / 2.0
	)
	queue_redraw()

# --- Mouse painting ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		is_painting = event.pressed
		if not is_painting:
			last_painted_coords = Vector2i(-1, -1)
			return
		_try_paint_at_mouse()
	elif event is InputEventMouseMotion and is_painting:
		_try_paint_at_mouse()

func _try_paint_at_mouse() -> void:
	var local_pos := map_container.to_local(get_global_mouse_position())
	var grid_coords := Vector2i(floori(local_pos.x / BASE_TILE_SIZE), floori(local_pos.y / BASE_TILE_SIZE))
	if not current_level.in_bounds(grid_coords):
		return
	if grid_coords == last_painted_coords:
		return
	last_painted_coords = grid_coords
	_paint_cell(grid_coords)

func _paint_cell(coords: Vector2i) -> void:
	var selected_type := str(brush_selector.get_item_metadata(brush_selector.selected))
	if selected_type == PLAYER_SPAWN_BRUSH:
		current_level.player_start_pos = coords
		player_marker.position = LevelVisuals.grid_to_world(coords)
		return

	var props := {}
	var link_id := str(color_option.get_item_metadata(color_option.selected))
	match selected_type:
		TileCell.TYPE_BUTTON:
			props = {
				TileCell.PROP_TARGET_ID: link_id,
				TileCell.PROP_MODE: str(mode_option.get_item_metadata(mode_option.selected)),
				TileCell.PROP_IS_PRESSED: false,
			}
		TileCell.TYPE_DOOR, TileCell.TYPE_TRAPDOOR:
			var start_closed := start_closed_check.button_pressed
			props = {
				TileCell.PROP_ID: link_id,
				TileCell.PROP_START_CLOSED: start_closed,
				TileCell.PROP_IS_OPEN: not start_closed,
			}

	var cell := TileCell.new(coords, selected_type, props)
	current_level.set_cell(cell)
	visuals.update_cell(cell)

# --- UI events ---

func _on_brush_changed(_index: int) -> void:
	var selected_type := str(brush_selector.get_item_metadata(brush_selector.selected))
	props_container.visible = selected_type in [TileCell.TYPE_BUTTON, TileCell.TYPE_DOOR, TileCell.TYPE_TRAPDOOR]
	mode_option.visible = selected_type == TileCell.TYPE_BUTTON
	start_closed_check.visible = selected_type in [TileCell.TYPE_DOOR, TileCell.TYPE_TRAPDOOR]

func _on_resize_pressed() -> void:
	_init_blank_level(int(width_spin.value), int(height_spin.value))

func _on_echo_toggled(enabled: bool) -> void:
	echo_params_box.visible = enabled

func _on_test_play_pressed() -> void:
	_sync_ui_to_level_data()
	GameSession.test_custom_level(current_level)

func _on_save_pressed() -> void:
	is_saving_mode = true
	file_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	file_dialog.current_dir = GameSession.CUSTOM_LEVEL_DIR
	file_dialog.current_file = DEFAULT_FILE_NAME
	file_dialog.popup_centered(Vector2i(700, 450))

func _on_load_pressed() -> void:
	is_saving_mode = false
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.current_dir = GameSession.CUSTOM_LEVEL_DIR
	file_dialog.popup_centered(Vector2i(700, 450))

func _on_file_selected(path: String) -> void:
	if is_saving_mode:
		_sync_ui_to_level_data()
		JsonMapExporter.save_to_file(current_level, path)
	else:
		_load_level_into_editor(path)

func _load_level_into_editor(path: String) -> void:
	var loaded := JsonMapLoader.load_from_file(path)
	if loaded == null:
		return
	current_level = loaded
	level_name_input.text = current_level.level_name
	width_spin.value = current_level.width
	height_spin.value = current_level.height

	echo_check.button_pressed = current_level.echo_enabled
	delay_spin.value = maxi(current_level.echo_delay, 1)
	turn_spin.value = maxi(current_level.echo_turn, 1)

	_refresh_visuals()

func _on_back_menu_pressed() -> void:
	confirm_dialog.open(
		tr("LEAVE EDITOR?"),
		tr("Your current level data will be lost.\nAre you sure you want to go back?"),
		tr("Leave")
	)

# --- Visuals ---

func _refresh_visuals() -> void:
	visuals.refresh(current_level)
	player_marker.position = LevelVisuals.grid_to_world(current_level.player_start_pos)
	_fit_map_to_workspace()

func _draw() -> void:
	if current_level == null:
		return
	var cell_size := map_container.scale.x * BASE_TILE_SIZE
	var origin := map_container.position
	var grid_color := Color(1, 1, 1, 0.2)
	for x in range(current_level.width + 1):
		draw_line(origin + Vector2(x * cell_size, 0), origin + Vector2(x * cell_size, current_level.height * cell_size), grid_color)
	for y in range(current_level.height + 1):
		draw_line(origin + Vector2(0, y * cell_size), origin + Vector2(current_level.width * cell_size, y * cell_size), grid_color)
