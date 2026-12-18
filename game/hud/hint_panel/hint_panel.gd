class_name HintPanel
extends PanelContainer

@onready var rows: VBoxContainer = $Rows

func _ready() -> void:
	visible = false

func set_hints(hints: Array) -> void:
	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()

	var has_rows := false
	for hint in hints:
		var key_text := ""
		var text := ""
		if typeof(hint) == TYPE_DICTIONARY:
			key_text = str(hint.get("key", ""))
			text = str(hint.get("text", ""))
		elif typeof(hint) == TYPE_STRING:
			text = str(hint)
		if key_text == "" and text == "":
			continue

		has_rows = true
		rows.add_child(_create_hint_row(key_text, text))

	visible = has_rows

func _create_hint_row(key_text: String, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if key_text != "":
		var key_panel := PanelContainer.new()
		key_panel.theme_type_variation = &"KeycapPanel"
		key_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		key_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var key_label := Label.new()
		key_label.text = key_text
		key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key_label.add_theme_font_size_override("font_size", 20)
		key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key_panel.add_child(key_label)
		row.add_child(key_panel)

	if text != "":
		var label := Label.new()
		label.text = tr(text)
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)

	return row
