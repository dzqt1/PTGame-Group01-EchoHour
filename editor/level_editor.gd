extends Node2D

const BASE_TILE_SIZE = 32.0
# Chừa khoảng trống bên phải 360px cho bảng công cụ UI
const UI_PANEL_WIDTH = 360.0

const TILE_SOURCE_MAP = {
	"normal": 0,
	"ladder": 1,
	"button": 2,
	"door": 4,
	"trapdoor": 6,
	"goal": 8
}

const BRUSH_TYPES = ["empty", "normal", "ladder", "button", "door", "trapdoor", "goal", "player_spawn"]

@onready var map_container: Node2D = $MapContainer
@onready var tile_map: TileMapLayer = $MapContainer/TileMapLayer
@onready var player_marker: Sprite2D = $MapContainer/PlayerMarker

@onready var level_name_input: LineEdit = $CanvasLayer/SidePanel/VBox/LevelNameInput
@onready var width_spin: SpinBox = $CanvasLayer/SidePanel/VBox/SizeBox/WidthSpin
@onready var height_spin: SpinBox = $CanvasLayer/SidePanel/VBox/SizeBox/HeightSpin
@onready var brush_selector: OptionButton = $CanvasLayer/SidePanel/VBox/BrushSelector

@onready var props_container: VBoxContainer = $CanvasLayer/SidePanel/VBox/PropsContainer
@onready var color_option: OptionButton = $CanvasLayer/SidePanel/VBox/PropsContainer/ColorOption
@onready var mode_option: OptionButton = $CanvasLayer/SidePanel/VBox/PropsContainer/ModeOption
@onready var start_closed_check: CheckBox = $CanvasLayer/SidePanel/VBox/PropsContainer/StartClosedCheck
@onready var file_dialog: FileDialog = $CanvasLayer/FileDialog

@onready var echo_check: CheckBox = $CanvasLayer/SidePanel/VBox/EchoSection/EchoCheck
@onready var echo_params_box: HBoxContainer = $CanvasLayer/SidePanel/VBox/EchoSection/EchoParamsBox
@onready var delay_spin: SpinBox = $CanvasLayer/SidePanel/VBox/EchoSection/EchoParamsBox/DelaySpin
@onready var turn_spin: SpinBox = $CanvasLayer/SidePanel/VBox/EchoSection/EchoParamsBox/TurnSpin

var current_level: LevelData
var exporter := JsonMapExporter.new()
var loader := JsonMapLoader.new()
var is_saving_mode: bool = true
var is_painting: bool = false
var last_painted_coords: Vector2i = Vector2i(-1, -1)
var device_sprites: Dictionary = {} # Vector2i -> Sprite2D
var back_confirm_overlay: Control

func _ready() -> void:
	brush_selector.clear()
	for b_type in BRUSH_TYPES:
		brush_selector.add_item(b_type.capitalize())
		
	mode_option.clear()
	mode_option.add_item("Toggle")
	mode_option.add_item("Hold")

	color_option.clear()
	for color_key in LinkColorHelper.COLOR_KEYS:
		var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
		img.fill(LinkColorHelper.get_color(color_key))
		var icon := ImageTexture.create_from_image(img)
		color_option.add_icon_item(icon, color_key.capitalize())
	
	brush_selector.item_selected.connect(_on_brush_changed)
	$CanvasLayer/SidePanel/VBox/SizeBox/ResizeBtn.pressed.connect(_on_resize_pressed)
	$CanvasLayer/SidePanel/VBox/TestPlayBtn.pressed.connect(_on_test_play_pressed)
	$CanvasLayer/SidePanel/VBox/SaveBtn.pressed.connect(_on_save_pressed)
	$CanvasLayer/SidePanel/VBox/LoadBtn.pressed.connect(_on_load_pressed)
	$CanvasLayer/SidePanel/VBox/BackMenuBtn.pressed.connect(_on_back_menu_pressed)
	file_dialog.file_selected.connect(_on_file_selected)

	_build_back_confirm_dialog()
	get_viewport().size_changed.connect(_fit_map_to_workspace)
	
	_on_brush_changed(0)
	
	echo_check.toggled.connect(_on_echo_toggled)
	_on_echo_toggled(echo_check.button_pressed)
	
	# Nếu quay lại từ chế độ Test Play, nạp lại màn đang làm dở
	if GameSession.current_level_path != "" and FileAccess.file_exists(GameSession.current_level_path):
		_load_level_into_editor(GameSession.current_level_path)
	else:
		_init_blank_level(int(width_spin.value), int(height_spin.value))

func _sync_ui_to_level_data() -> void:
	current_level.level_name = level_name_input.text if level_name_input.text != "" else "Untitled"
	current_level.echo_enabled = echo_check.button_pressed
	current_level.echo_delay = int(delay_spin.value)
	current_level.echo_turn = int(turn_spin.value)

func _init_blank_level(w: int, h: int) -> void:
	current_level = LevelData.new()
	current_level.level_name = "Màn chơi mới"
	current_level.width = w
	current_level.height = h
	current_level.player_start_pos = Vector2i(1, h - 2)
	
	echo_check.button_pressed = false
	delay_spin.value = 3
	turn_spin.value = 5
	
	for y in range(h):
		for x in range(w):
			var pos = Vector2i(x, y)
			var tile_type = "normal" if y == h - 1 else "empty"
			current_level.set_cell(TileCell.new(pos, tile_type))
			
	_refresh_visuals()

# --- Tự động phóng to và căn giữa lưới vào vùng làm việc bên trái UI ---

func _fit_map_to_workspace() -> void:
	if current_level == null:
		return
	var viewport_size = get_viewport_rect().size
	var avail_w = max(viewport_size.x - UI_PANEL_WIDTH - 80.0, 200.0)
	var avail_h = max(viewport_size.y - 80.0, 200.0)
	
	var scale_x = avail_w / (current_level.width * BASE_TILE_SIZE)
	var scale_y = avail_h / (current_level.height * BASE_TILE_SIZE)
	var final_scale = min(scale_x, scale_y, 6.0) # Giới hạn phóng tối đa 192x192 (6x)
	
	map_container.scale = Vector2(final_scale, final_scale)
	var map_w = current_level.width * BASE_TILE_SIZE * final_scale
	var map_h = current_level.height * BASE_TILE_SIZE * final_scale
	
	map_container.position = Vector2(
		(avail_w + 80.0 - map_w) / 2.0,
		(viewport_size.y - map_h) / 2.0
	)
	queue_redraw()

# --- Vẽ / Xóa tile bằng chuột ---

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
	var local_pos = map_container.to_local(get_global_mouse_position())
	var grid_coords = Vector2i(floor(local_pos.x / BASE_TILE_SIZE), floor(local_pos.y / BASE_TILE_SIZE))
	if grid_coords.x < 0 or grid_coords.x >= current_level.width or grid_coords.y < 0 or grid_coords.y >= current_level.height:
		return
	if grid_coords == last_painted_coords:
		return
	last_painted_coords = grid_coords
	_paint_cell(grid_coords)

func _paint_cell(coords: Vector2i) -> void:
	var selected_type = BRUSH_TYPES[brush_selector.selected]
	
	if selected_type == "player_spawn":
		current_level.player_start_pos = coords
		player_marker.position = _grid_to_local(coords)
		return
		
	var props: Dictionary = {}
	var link_id := LinkColorHelper.COLOR_KEYS[color_option.selected]
		
	match selected_type:
		"button":
			props = {
				"target_id": link_id,
				"mode": mode_option.get_item_text(mode_option.selected).to_lower(),
				"is_pressed": false
			}
		"door", "trapdoor":
			var start_closed := start_closed_check.button_pressed
			props = {
				"id": link_id,
				"start_closed": start_closed,
				"is_open": not start_closed
			}
			
	var cell = TileCell.new(coords, selected_type, props)
	current_level.set_cell(cell)
	_update_cell_visual(cell)

func _erase_cell(coords: Vector2i) -> void:
	var cell = TileCell.new(coords, "empty")
	current_level.set_cell(cell)
	_update_cell_visual(cell)

# --- Xử lý sự kiện UI ---

func _on_brush_changed(index: int) -> void:
	var selected_type = BRUSH_TYPES[index]
	props_container.visible = selected_type in ["button", "door", "trapdoor"]
	mode_option.visible = (selected_type == "button")
	start_closed_check.visible = selected_type in ["door", "trapdoor"]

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
	file_dialog.current_file = "my_level.json"
	file_dialog.popup_centered(Vector2i(700, 450))

func _on_load_pressed() -> void:
	is_saving_mode = false
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.current_dir = GameSession.CUSTOM_LEVEL_DIR
	file_dialog.popup_centered(Vector2i(700, 450))

func _on_file_selected(path: String) -> void:
	if is_saving_mode:
		_sync_ui_to_level_data()
		exporter.save_to_file(current_level, path)
	else:
		_load_level_into_editor(path)

func _load_level_into_editor(path: String) -> void:
	var loaded = loader.load_from_file(path)
	if loaded != null:
		current_level = loaded
		level_name_input.text = current_level.level_name
		width_spin.value = current_level.width
		height_spin.value = current_level.height
		
		echo_check.button_pressed = current_level.echo_enabled
		delay_spin.value = max(current_level.echo_delay, 1)
		turn_spin.value = max(current_level.echo_turn, 1)
		
		_refresh_visuals()

func _build_back_confirm_dialog() -> void:
	back_confirm_overlay = Control.new()
	back_confirm_overlay.visible = false
	back_confirm_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	back_confirm_overlay.theme = preload("res://assets/art/ui/styles/ui_theme.tres")
	$CanvasLayer.add_child(back_confirm_overlay)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0, 0, 0, 0.65)
	back_confirm_overlay.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	back_confirm_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(400, 0)
	panel.theme_type_variation = &"HudPanel"
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "LEAVE EDITOR?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	vbox.add_child(title)

	var msg := Label.new()
	msg.text = "Your current level data will be lost.\nAre you sure you want to go back?"
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.add_theme_font_size_override("font_size", 20)
	vbox.add_child(msg)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	vbox.add_child(hbox)

	var cancel_btn := Button.new()
	cancel_btn.text = "Cancel"
	cancel_btn.add_theme_font_size_override("font_size", 20)
	cancel_btn.pressed.connect(func(): back_confirm_overlay.visible = false)
	hbox.add_child(cancel_btn)

	var leave_btn := Button.new()
	leave_btn.text = "Leave"
	leave_btn.add_theme_font_size_override("font_size", 20)
	leave_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://ui/screens/main_menu/main_menu.tscn"))
	hbox.add_child(leave_btn)

func _on_back_menu_pressed() -> void:
	back_confirm_overlay.visible = true

# --- Vẽ hiển thị và Lưới ---

func _refresh_visuals() -> void:
	tile_map.clear()
	for sprite in device_sprites.values():
		if is_instance_valid(sprite):
			sprite.queue_free()
	device_sprites.clear()
	for coords in current_level.cells:
		_update_cell_visual(current_level.cells[coords])
	player_marker.position = _grid_to_local(current_level.player_start_pos)
	_fit_map_to_workspace()

func _update_cell_visual(cell: TileCell) -> void:
	if device_sprites.has(cell.coords):
		var old_sprite: Sprite2D = device_sprites[cell.coords]
		if is_instance_valid(old_sprite):
			old_sprite.queue_free()
		device_sprites.erase(cell.coords)

	if cell.type in ["button", "door", "trapdoor"]:
		tile_map.erase_cell(cell.coords)
		var visual_key := "button_released"
		var color_key := "blue"
		if cell.type == "button":
			visual_key = "button_released"
			color_key = cell.get_prop("target_id", "blue")
		elif cell.type == "door":
			visual_key = "door_open" if cell.get_prop("is_open", false) else "door_closed"
			color_key = cell.get_prop("id", "blue")
		elif cell.type == "trapdoor":
			visual_key = "trapdoor_open" if cell.get_prop("is_open", false) else "trapdoor_closed"
			color_key = cell.get_prop("id", "blue")

		var sprite := Sprite2D.new()
		sprite.texture = LinkColorHelper.get_visual_texture(visual_key)
		sprite.material = LinkColorHelper.create_color_material(color_key)
		sprite.position = _grid_to_local(cell.coords)
		map_container.add_child(sprite)
		device_sprites[cell.coords] = sprite
	elif TILE_SOURCE_MAP.has(cell.type):
		tile_map.set_cell(cell.coords, TILE_SOURCE_MAP[cell.type], Vector2i(0, 0))
	else:
		tile_map.erase_cell(cell.coords)

func _grid_to_local(coords: Vector2i) -> Vector2:
	return Vector2(coords.x * BASE_TILE_SIZE + BASE_TILE_SIZE / 2.0, coords.y * BASE_TILE_SIZE + BASE_TILE_SIZE / 2.0)

func _draw() -> void:
	if current_level == null:
		return
	var s = map_container.scale.x * BASE_TILE_SIZE
	var origin = map_container.position
	var grid_color = Color(1, 1, 1, 0.2)
	for x in range(current_level.width + 1):
		draw_line(origin + Vector2(x * s, 0), origin + Vector2(x * s, current_level.height * s), grid_color)
	for y in range(current_level.height + 1):
		draw_line(origin + Vector2(0, y * s), origin + Vector2(current_level.width * s, y * s), grid_color)
