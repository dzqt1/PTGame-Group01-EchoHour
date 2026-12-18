class_name ConfirmDialog
extends Control

signal confirmed

@onready var title_label: Label = $CenterContainer/Panel/Margin/VBox/TitleLabel
@onready var message_label: Label = $CenterContainer/Panel/Margin/VBox/MessageLabel
@onready var cancel_button: Button = $CenterContainer/Panel/Margin/VBox/Buttons/CancelButton
@onready var confirm_button: Button = $CenterContainer/Panel/Margin/VBox/Buttons/ConfirmButton

func _ready() -> void:
	visible = false
	cancel_button.pressed.connect(close)
	confirm_button.pressed.connect(_on_confirm_pressed)

func open(title: String, message: String, confirm_text: String = "") -> void:
	title_label.text = title
	message_label.text = message
	if confirm_text != "":
		confirm_button.text = confirm_text
	visible = true

func close() -> void:
	visible = false

func _on_confirm_pressed() -> void:
	close()
	confirmed.emit()
