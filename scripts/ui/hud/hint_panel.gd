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
	var row_index := 0
	for hint in hints:
		var key_text := ""
		var text := ""
		if typeof(hint) == TYPE_DICTIONARY:
			key_text = tr(str(hint.get("key", "")))
			text = tr(str(hint.get("text", "")))
		elif typeof(hint) == TYPE_STRING:
			text = tr(str(hint))
		if key_text == "" and text == "":
			continue

		has_rows = true
		var row := HBoxContainer.new()
		row.name = "HintRow%d" % row_index
		row_index += 1
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rows.add_child(row)

		if key_text != "":
			var key_panel := PanelContainer.new()
			key_panel.name = "KeycapPanel"
			key_panel.theme_type_variation = &"KeycapPanel"
			key_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			key_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var key_label := Label.new()
			key_label.name = "KeyLabel"
			key_label.text = key_text
			key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			key_label.add_theme_font_size_override("font_size", 20)
			key_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			key_panel.add_child(key_label)
			row.add_child(key_panel)

		var label_wrap := Control.new()
		label_wrap.name = "HintLabelWrapper"
		label_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var label := Label.new()
		label.name = "HintLabel"
		label.text = text
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 0)
		label.add_theme_constant_override("shadow_outline_size", 0)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label_wrap.add_child(label)
		row.add_child(label_wrap)

		var label_min_size := label.get_minimum_size()
		label_wrap.custom_minimum_size = label_min_size
		label.set_anchors_preset(Control.PRESET_FULL_RECT)
		label.offset_left = 0.0
		label.offset_right = 0.0
		label.offset_top = -2.0
		label.offset_bottom = -2.0

	visible = has_rows
