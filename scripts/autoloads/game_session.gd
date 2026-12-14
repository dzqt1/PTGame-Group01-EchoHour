extends Node

const CUSTOM_LEVEL_DIR = "user://custom_levels/"
const TEMP_TEST_PATH = "user://custom_levels/_temp_test.json"

var current_level_path: String = "res://levels/level_1.json"
var is_testing_from_editor: bool = false

func _ready() -> void:
	# Đảm bảo thư mục lưu level của người chơi luôn tồn tại
	if not DirAccess.dir_exists_absolute(CUSTOM_LEVEL_DIR):
		DirAccess.make_dir_recursive_absolute(CUSTOM_LEVEL_DIR)

func play_official_level(path: String) -> void:
	is_testing_from_editor = false
	current_level_path = path
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func test_custom_level(level_data: LevelData) -> void:
	var exporter = JsonMapExporter.new()
	if exporter.save_to_file(level_data, TEMP_TEST_PATH):
		is_testing_from_editor = true
		current_level_path = TEMP_TEST_PATH
		get_tree().change_scene_to_file("res://scenes/game.tscn")

func open_editor(edit_existing_path: String = "") -> void:
	is_testing_from_editor = false
	current_level_path = edit_existing_path
	get_tree().change_scene_to_file("res://scenes/ui/level_editor.tscn")
