extends Control

const LEVEL_SELECT_SCENE = preload("res://scenes/ui/menus/level_select_panel.tscn")

@onready var menu_panel: PanelContainer = $CenterContainer/Layout/MenuPanel
@onready var setting_panel: PanelContainer = $CenterContainer/Layout/SettingPanel

@onready var master_slider: HSlider = $CenterContainer/Layout/SettingPanel/VBoxContainer/MasterSlider
@onready var music_slider: HSlider = $CenterContainer/Layout/SettingPanel/VBoxContainer/MusicSlider
@onready var sfx_slider: HSlider = $CenterContainer/Layout/SettingPanel/VBoxContainer/SFXSlider
@onready var language_option: OptionButton = $CenterContainer/Layout/SettingPanel/VBoxContainer/LanguageOption

@onready var master_bus_idx: int = AudioServer.get_bus_index("Master")
@onready var music_bus_idx: int = AudioServer.get_bus_index("Music")
@onready var sfx_bus_idx: int = AudioServer.get_bus_index("SFX")

var _level_select_panel: Control

func _ready() -> void:
	master_slider.value = db_to_linear(AudioServer.get_bus_volume_db(master_bus_idx))
	music_slider.value = db_to_linear(AudioServer.get_bus_volume_db(music_bus_idx))
	sfx_slider.value = db_to_linear(AudioServer.get_bus_volume_db(sfx_bus_idx))
	var current_locale := TranslationServer.get_locale().get_slice("_", 0)
	var locale_idx := GameSession.SUPPORTED_LOCALES.find(current_locale)
	language_option.selected = locale_idx if locale_idx != -1 else 0
	
func _on_play_official_btn_pressed() -> void:
	_show_level_select()

func _show_level_select() -> void:
	if _level_select_panel == null:
		_level_select_panel = LEVEL_SELECT_SCENE.instantiate()
		add_child(_level_select_panel)
		_level_select_panel.connect("level_selected", _on_level_selected)
		_level_select_panel.connect("closed", _on_level_select_closed)
	menu_panel.visible = false
	setting_panel.visible = false
	_level_select_panel.open()

func _on_level_selected(level_path: String) -> void:
	GameSession.play_official_level(level_path)

func _on_level_select_closed() -> void:
	menu_panel.visible = true
	setting_panel.visible = false

func _on_play_custom_btn_pressed() -> void:
	pass #to be implemented

func _on_editor_btn_pressed() -> void:
	GameSession.open_editor()


func _on_setting_btn_pressed() -> void:
	menu_panel.visible = false
	setting_panel.visible = true

func _on_back_btn_pressed() -> void:
	menu_panel.visible = true
	setting_panel.visible = false

func _on_master_slider_value_changed(value: float) -> void:
	_set_bus_volume(master_bus_idx, value)

func _on_music_slider_value_changed(value: float) -> void:
	_set_bus_volume(music_bus_idx, value)

func _on_sfx_slider_value_changed(value: float) -> void:
	_set_bus_volume(sfx_bus_idx, value)

func _on_language_option_item_selected(index: int) -> void:
	if index >= 0 and index < GameSession.SUPPORTED_LOCALES.size():
		GameSession.set_locale(GameSession.SUPPORTED_LOCALES[index])

func _set_bus_volume(bus_index: int, linear_value: float) -> void:
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(linear_value))
	AudioServer.set_bus_mute(bus_index, linear_value <= 0.001)

func _on_quit_btn_pressed() -> void:
	get_tree().quit()
