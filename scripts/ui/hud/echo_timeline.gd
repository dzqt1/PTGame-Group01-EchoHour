class_name EchoTimeline
extends Control

const ARROW_FONT = preload("res://assets/fonts/peaberry - kinda bit-y/PeaberryBase.ttf")
const SLOT_SEPARATION := 8.0
const SLOT_MAX_DIAMETER := 52.0
const SLOT_MIN_DIAMETER := 22.0
const MAX_BAR_WIDTH := 840.0
const BAR_HORIZONTAL_SPACE := 110.0

@onready var countdown_label: Label = $TopCenter/BarPanel/HBox/CountdownCircle/Overlay/CountdownBadge
@onready var countdown_circle: PanelContainer = $TopCenter/BarPanel/HBox/CountdownCircle
@onready var slots_container: HBoxContainer = $TopCenter/BarPanel/HBox/SlotsContainer

var _slot_panels: Array[PanelContainer] = []
var _slot_labels: Array[Label] = []
var _empty_style: StyleBoxFlat
var _filled_style: StyleBoxFlat
var _highlighted_style: StyleBoxFlat
var _countdown_normal_style: StyleBox
var _countdown_glow_style: StyleBoxFlat
var _slot_diameter: float = 0.0


func _ready() -> void:
	slots_container.add_theme_constant_override("separation", int(SLOT_SEPARATION))
	_countdown_normal_style = countdown_circle.get_theme_stylebox("panel")
	if _countdown_normal_style is StyleBoxFlat:
		var glow := _countdown_normal_style.duplicate() as StyleBoxFlat
		glow.bg_color = Color(0.14, 0.22, 0.38, 0.98)
		glow.border_color = Color(1.0, 0.92, 0.62, 1.0)
		glow.border_width_left = 3
		glow.border_width_top = 3
		glow.border_width_right = 3
		glow.border_width_bottom = 3
		glow.shadow_color = Color(1.0, 0.84, 0.38, 0.9)
		glow.shadow_size = 3
		glow.expand_margin_left = 1.5
		glow.expand_margin_top = 1.5
		glow.expand_margin_right = 1.5
		glow.expand_margin_bottom = 1.5
		_countdown_glow_style = glow
	visible = false


func update_state(echo_enabled: bool, echo_delay: int, echo_turn: int, move_history: Array[Vector2i], highlighted_slot: int = -1) -> void:
	var delay := maxi(echo_delay, 0)
	var turn := maxi(echo_turn, 0)
	visible = echo_enabled and delay > 0 and turn > 0
	if not visible:
		return

	var diameter := floorf(_compute_slot_diameter(turn))
	if _slot_panels.size() != turn or not is_equal_approx(diameter, _slot_diameter):
		_rebuild_slots(turn, diameter)

	var remaining_steps := delay - move_history.size()
	countdown_label.visible = remaining_steps > 0
	countdown_label.text = str(maxi(remaining_steps, 0))
	if move_history.size() == delay and _countdown_glow_style != null:
		countdown_circle.add_theme_stylebox_override("panel", _countdown_glow_style)
	elif _countdown_normal_style != null:
		countdown_circle.add_theme_stylebox_override("panel", _countdown_normal_style)

	var filled_count := mini(move_history.size(), turn)
	for i in range(turn):
		var panel := _slot_panels[i]
		var label := _slot_labels[i]
		if i < filled_count:
			var direction: Vector2i = move_history[i]
			label.text = _direction_arrow(direction)
			if i == highlighted_slot:
				label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.78, 1.0))
				panel.add_theme_stylebox_override("panel", _highlighted_style)
			else:
				label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.52, 1.0))
				panel.add_theme_stylebox_override("panel", _filled_style)
		else:
			label.text = ""
			panel.add_theme_stylebox_override("panel", _empty_style)


func _compute_slot_diameter(slot_count: int) -> float:
	var viewport_width := get_viewport_rect().size.x
	var bar_max_width := minf(viewport_width - 80.0, MAX_BAR_WIDTH)
	var available := bar_max_width - BAR_HORIZONTAL_SPACE - maxi(slot_count - 1, 0) * SLOT_SEPARATION
	return clampf(available / maxf(slot_count, 1.0), SLOT_MIN_DIAMETER, SLOT_MAX_DIAMETER)


func _rebuild_slots(slot_count: int, diameter: float) -> void:
	for child in slots_container.get_children():
		slots_container.remove_child(child)
		child.queue_free()
	_slot_panels.clear()
	_slot_labels.clear()
	_slot_diameter = diameter
	_empty_style = _make_slot_style(diameter, false)
	_filled_style = _make_slot_style(diameter, true)
	_highlighted_style = _make_slot_style(diameter, true, true)

	var font_size := clampi(int(roundf(diameter * 0.58)), 12, 30)
	for i in range(slot_count):
		var panel := PanelContainer.new()
		panel.name = "Slot%d" % i
		panel.custom_minimum_size = Vector2(diameter, diameter)
		panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", _empty_style)

		var label := Label.new()
		label.name = "Direction"
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font", ARROW_FONT)
		label.add_theme_font_size_override("font_size", font_size)
		label.add_theme_color_override("font_color", Color(0.95, 0.84, 0.52, 1.0))
		label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 2)
		label.add_theme_constant_override("outline_size", 0)
		panel.add_child(label)

		slots_container.add_child(panel)
		_slot_panels.append(panel)
		_slot_labels.append(label)


func _make_slot_style(diameter: float, filled: bool, highlighted: bool = false) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	var radius := int(ceilf(diameter * 0.5))
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_detail = 10
	style.anti_aliasing = true
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.content_margin_left = 2.0
	style.content_margin_right = 0.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 0.0
	if highlighted:
		style.bg_color = Color(0.14, 0.22, 0.38, 0.98)
		style.border_color = Color(1.0, 0.92, 0.62, 1.0)
		style.border_width_left = 3
		style.border_width_top = 3
		style.border_width_right = 3
		style.border_width_bottom = 3
		style.shadow_color = Color(1.0, 0.84, 0.38, 0.9)
		style.shadow_size = 3
		style.expand_margin_left = 1.5
		style.expand_margin_top = 1.5
		style.expand_margin_right = 1.5
		style.expand_margin_bottom = 1.5
	elif filled:
		style.bg_color = Color(0.10, 0.17, 0.30, 0.95)
		style.border_color = Color(0.85, 0.67, 0.34, 1.0)
	else:
		style.bg_color = Color(0.05, 0.08, 0.16, 0.85)
		style.border_color = Color(0.38, 0.41, 0.50, 0.75)
	return style


func _direction_arrow(direction: Vector2i) -> String:
	match direction:
		Vector2i.LEFT:
			return "←"
		Vector2i.RIGHT:
			return "→"
		Vector2i.UP:
			return "↑"
		Vector2i.DOWN:
			return "↓"
	return ""
