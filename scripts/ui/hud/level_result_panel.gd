class_name LevelResultPanel
extends Control

signal retry_pressed
signal next_level_pressed
signal main_menu_pressed

@onready var title_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HeaderBox/TitleLabel
@onready var message_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/HeaderBox/MessageLabel
@onready var retry_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/RetryButton
@onready var next_level_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/NextLevelButton
@onready var main_menu_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/MainMenuButton

func _ready() -> void:
	visible = false
	main_menu_button.text = "Back to Editor" if GameSession.is_testing_from_editor else "Main Menu"
	retry_button.pressed.connect(func(): retry_pressed.emit())
	next_level_button.pressed.connect(func(): next_level_pressed.emit())
	main_menu_button.pressed.connect(func(): main_menu_pressed.emit())

func show_victory(level_name: String, can_next_level: bool) -> void:
	title_label.text = "VICTORY!"
	title_label.modulate = Color(0.45, 0.95, 0.55)
	message_label.text = "Completed\n" + level_name if level_name != "" else "Level Completed!"
	retry_button.visible = false
	next_level_button.visible = true
	next_level_button.disabled = not can_next_level
	main_menu_button.visible = true
	visible = true

func show_defeat(reason: String = "") -> void:
	title_label.text = "DEFEAT"
	title_label.modulate = Color(1.0, 0.4, 0.4)
	message_label.text = reason if reason != "" else "Time paradox! Try again."
	retry_button.visible = true
	next_level_button.visible = false
	main_menu_button.visible = true
	visible = true
