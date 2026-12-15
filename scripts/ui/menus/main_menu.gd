extends Control

func _on_play_official_btn_pressed() -> void:
	GameSession.play_official_level("res://levels/level_0-1.json")

func _on_play_custom_btn_pressed() -> void:
	pass # Replace with function body.

func _on_editor_btn_pressed() -> void:
	GameSession.open_editor()
