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
	main_menu_button.text = tr("Back to Editor") if GameSession.is_testing_from_editor else tr("Main Menu")
	retry_button.pressed.connect(func(): retry_pressed.emit())
	next_level_button.pressed.connect(func(): next_level_pressed.emit())
	main_menu_button.pressed.connect(func(): main_menu_pressed.emit())

func show_victory(level_name: String, can_next_level: bool) -> void:
	title_label.text = tr("VICTORY!")
	title_label.modulate = Color(0.45, 0.95, 0.55)
	if level_name != "":
		message_label.text = tr("Completed") + "\n" + tr(level_name)
	else:
		message_label.text = tr("Level Completed!")
	retry_button.visible = false
	next_level_button.visible = true
	next_level_button.disabled = not can_next_level
	main_menu_button.visible = true
	visible = true

func show_defeat(reason: String = "") -> void:
	title_label.text = tr("DEFEAT")
	title_label.modulate = Color(1.0, 0.4, 0.4)
	message_label.text = tr(reason) if reason != "" else tr("Time paradox! Try again.")
	retry_button.visible = true
	next_level_button.visible = false
	main_menu_button.visible = true
	visible = true
