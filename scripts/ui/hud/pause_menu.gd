class_name PauseMenu
extends Control

signal resume_pressed
signal main_menu_pressed

@onready var resume_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/ResumeButton
@onready var main_menu_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/MainMenuButton

func _ready() -> void:
	visible = false
	main_menu_button.text = "Back to Editor" if GameSession.is_testing_from_editor else "Main Menu"
	resume_button.pressed.connect(func(): resume_pressed.emit())
	main_menu_button.pressed.connect(func(): main_menu_pressed.emit())
