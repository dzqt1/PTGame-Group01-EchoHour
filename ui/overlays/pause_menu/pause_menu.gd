class_name PauseMenu
extends Control

signal resume_pressed
signal main_menu_pressed

@onready var backdrop: ColorRect = $Backdrop
@onready var center_container: CenterContainer = $CenterContainer
@onready var resume_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/ResumeButton
@onready var level_select_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/LevelSelectButton
@onready var main_menu_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/MainMenuButton
@onready var level_select_panel: LevelSelectPanel = $LevelSelectPanel

func _ready() -> void:
	visible = false
	main_menu_button.text = tr("Back to Editor") if GameSession.is_testing_from_editor else tr("Main Menu")
	resume_button.pressed.connect(func(): resume_pressed.emit())
	level_select_button.pressed.connect(_show_level_select)
	main_menu_button.pressed.connect(func(): main_menu_pressed.emit())
	level_select_panel.level_selected.connect(_on_level_selected)
	level_select_panel.closed.connect(_on_level_select_closed)

func _show_level_select() -> void:
	backdrop.visible = false
	center_container.visible = false
	level_select_panel.open()

func _on_level_selected(level_path: String) -> void:
	visible = false
	GameSession.play_official_level(level_path)

func _on_level_select_closed() -> void:
	backdrop.visible = true
	center_container.visible = true
