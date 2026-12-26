extends Node

const CUSTOM_LEVEL_DIR = "user://custom_levels/"
const TEMP_TEST_PATH = "user://custom_levels/_temp_test.json"
const PROGRESS_PATH = "user://progress.cfg"
const SETTINGS_PATH = "user://settings.cfg"

const SUPPORTED_LOCALES: Array[String] = ["en", "vi"]

var current_level_path: String = "res://levels/level_0-1.json"
var is_testing_from_editor: bool = false
var resume_level_path: String = ""
var cleared_levels: Array[String] = []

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
	_load_settings()
	_load_progress()

func _load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	var saved_locale := str(cfg.get_value("localization", "locale", "en"))
	if saved_locale in SUPPORTED_LOCALES:
		TranslationServer.set_locale(saved_locale)

func set_locale(locale: String) -> void:
	if locale not in SUPPORTED_LOCALES:
		return
	TranslationServer.set_locale(locale)
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("localization", "locale", locale)
	var err := cfg.save(SETTINGS_PATH)
	if err != OK:
		push_error("Could not save settings: %s" % error_string(err))

func _load_progress() -> void:
	cleared_levels.clear()
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) != OK:
		resume_level_path = official_levels[0] if not official_levels.is_empty() else ""
		return
	var has_cleared_data := cfg.has_section_key("progress", "cleared_levels")
	var saved_cleared = cfg.get_value("progress", "cleared_levels", [])
	if saved_cleared is Array or saved_cleared is PackedStringArray:
		for saved_path in saved_cleared:
			var path_str := str(saved_path)
			if path_str in official_levels and path_str not in cleared_levels:
				cleared_levels.append(path_str)
	var saved := str(cfg.get_value("progress", "current_level_path", ""))
	if not has_cleared_data and saved in official_levels:
		# Hồ sơ cũ chỉ lưu level đang chơi: coi các level trước đó đã hoàn thành.
		var saved_idx := official_levels.find(saved)
		for i in range(saved_idx):
			if official_levels[i] not in cleared_levels:
				cleared_levels.append(official_levels[i])
	if saved in official_levels and FileAccess.file_exists(saved) and is_level_unlocked(saved):
		resume_level_path = saved
	else:
		resume_level_path = official_levels[0] if not official_levels.is_empty() else ""

func _save_progress() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "current_level_path", resume_level_path)
	cfg.set_value("progress", "cleared_levels", cleared_levels)
	var err := cfg.save(PROGRESS_PATH)
	if err != OK:
		push_error("Could not save progress: %s" % error_string(err))

func is_level_unlocked(path: String) -> bool:
	var idx := official_levels.find(path)
	if idx == -1:
		return false
	if idx == 0:
		return true
	return official_levels[idx - 1] in cleared_levels

func mark_level_cleared(path: String) -> void:
	if path not in official_levels:
		return
	if path not in cleared_levels:
		cleared_levels.append(path)
		_save_progress()

func get_resume_level_path() -> String:
	if resume_level_path in official_levels and FileAccess.file_exists(resume_level_path) and is_level_unlocked(resume_level_path):
		return resume_level_path
	if not official_levels.is_empty() and FileAccess.file_exists(official_levels[0]):
		return official_levels[0]
	return ""

func play_official_level(path: String) -> void:
	if path in official_levels and not is_level_unlocked(path):
		return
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
