class_name PauseMenu
extends Control

signal resume_pressed
signal main_menu_pressed

const LEVEL_SELECT_SCENE = preload("res://ui/overlays/level_select_panel/level_select_panel.tscn")

@onready var backdrop: ColorRect = $Backdrop
@onready var center_container: CenterContainer = $CenterContainer
@onready var resume_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/ResumeButton
@onready var level_select_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/LevelSelectButton
@onready var main_menu_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ButtonBox/MainMenuButton

var _level_select_panel: Control

func _ready() -> void:
	visible = false
	main_menu_button.text = "Back to Editor" if GameSession.is_testing_from_editor else "Main Menu"
	resume_button.pressed.connect(func(): resume_pressed.emit())
	level_select_button.pressed.connect(_show_level_select)
	main_menu_button.pressed.connect(func(): main_menu_pressed.emit())

func _show_level_select() -> void:
	if _level_select_panel == null:
		_level_select_panel = LEVEL_SELECT_SCENE.instantiate()
		add_child(_level_select_panel)
		_level_select_panel.connect("level_selected", _on_level_selected)
		_level_select_panel.connect("closed", _on_level_select_closed)
	backdrop.visible = false
	center_container.visible = false
	_level_select_panel.open()

func _on_level_selected(level_path: String) -> void:
	visible = false
	get_tree().paused = false
	GameSession.play_official_level(level_path)

func _on_level_select_closed() -> void:
	backdrop.visible = true
	center_container.visible = true
