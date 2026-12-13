class_name BaseMapLoader
extends RefCounted

# Hàm ảo (virtual) bắt buộc các lớp con phải ghi đè
func load_from_file(file_path: String) -> LevelData:
	push_error("Hàm load_from_file() chưa được cài đặt ở lớp con!")
	return null
