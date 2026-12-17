extends Node

const CUSTOM_LEVEL_DIR = "user://custom_levels/"
const TEMP_TEST_PATH = "user://custom_levels/_temp_test.json"
const PROGRESS_PATH = "user://progress.cfg"

var current_level_path: String = "res://levels/level_0-1.json"
var is_testing_from_editor: bool = false
var resume_level_path: String = ""

# Danh sách màn chơi chính thức theo thứ tự (mở rộng bằng cách thêm đường dẫn vào mảng này)
var official_levels: Array[String] = [
	"res://levels/level_0-1.json",
	"res://levels/level_0-2.json",
	"res://levels/level_0-3.json",
	"res://levels/level_1-1.json",
	"res://levels/level_1-2.json",
	"res://levels/level_1-3.json",
	"res://levels/level_1-4.json",
	"res://levels/level_1-5.json",
	"res://levels/level_1-6.json",
	"res://levels/level_1-7.json",
]

func _ready() -> void:
	# Đảm bảo thư mục lưu level của người chơi luôn tồn tại
	if not DirAccess.dir_exists_absolute(CUSTOM_LEVEL_DIR):
		DirAccess.make_dir_recursive_absolute(CUSTOM_LEVEL_DIR)
	_load_progress()

func _load_progress() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) != OK:
		resume_level_path = official_levels[0] if not official_levels.is_empty() else ""
		return
	var saved := str(cfg.get_value("progress", "current_level_path", ""))
	if saved in official_levels and FileAccess.file_exists(saved):
		resume_level_path = saved
	else:
		resume_level_path = official_levels[0] if not official_levels.is_empty() else ""

func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "current_level_path", resume_level_path)
	var err := cfg.save(PROGRESS_PATH)
	if err != OK:
		push_error("Could not save progress: %s" % error_string(err))

func get_resume_level_path() -> String:
	if resume_level_path in official_levels and FileAccess.file_exists(resume_level_path):
		return resume_level_path
	if not official_levels.is_empty() and FileAccess.file_exists(official_levels[0]):
		return official_levels[0]
	return ""

func play_official_level(path: String) -> void:
	is_testing_from_editor = false
	current_level_path = path
	if path in official_levels:
		resume_level_path = path
		_save_progress()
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

func get_next_level_path() -> String:
	if is_testing_from_editor:
		return ""
	var idx := official_levels.find(current_level_path)
	if idx != -1 and idx + 1 < official_levels.size():
		return official_levels[idx + 1]
	return ""

func has_next_level() -> bool:
	return get_next_level_path() != ""

func go_to_next_level() -> void:
	var next_path := get_next_level_path()
	if next_path != "":
		play_official_level(next_path)
