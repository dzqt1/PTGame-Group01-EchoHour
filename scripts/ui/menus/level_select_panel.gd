extends Control

signal level_selected(level_path: String)
signal closed

const LEVEL_BUTTON_SIZE := Vector2(68, 42)
const LEVEL_BUTTON_FONT_SIZE := 20
const LOCK_ICON_SIZE := 22.0

class LockIcon:
	extends Control

	var color: Color = Color(0.55, 0.55, 0.6, 1.0)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var icon_scale := minf(size.x, size.y) / 22.0
		var center_x := size.x * 0.5
		var top_y := (size.y - 22.0 * icon_scale) * 0.5
		var stroke := 2.2 * icon_scale
		var shackle_radius := 4.5 * icon_scale
		var shackle_center_y := top_y + 9.5 * icon_scale

		draw_arc(
			Vector2(center_x, shackle_center_y),
			shackle_radius,
			PI,
			TAU,
			16,
			color,
			stroke,
			true
		)
		draw_line(
			Vector2(center_x - shackle_radius, shackle_center_y),
			Vector2(center_x - shackle_radius, top_y + 11.5 * icon_scale),
			color,
			stroke,
			true
		)
		draw_line(
			Vector2(center_x + shackle_radius, shackle_center_y),
			Vector2(center_x + shackle_radius, top_y + 11.5 * icon_scale),
			color,
			stroke,
			true
		)

		var body_style := StyleBoxFlat.new()
		body_style.bg_color = color
		body_style.anti_aliasing = true
		var corner_radius := int(round(2.0 * icon_scale))
		body_style.corner_radius_top_left = corner_radius
		body_style.corner_radius_top_right = corner_radius
		body_style.corner_radius_bottom_right = corner_radius
		body_style.corner_radius_bottom_left = corner_radius
		draw_style_box(
			body_style,
			Rect2(center_x - 7.0 * icon_scale, top_y + 10.5 * icon_scale, 14.0 * icon_scale, 9.5 * icon_scale)
		)

		var keyhole_color := Color(0.063, 0.063, 0.157, 1.0)
		draw_circle(Vector2(center_x, top_y + 14.4 * icon_scale), 1.5 * icon_scale, keyhole_color, true, -1.0, true)
		draw_rect(
			Rect2(center_x - 0.8 * icon_scale, top_y + 14.4 * icon_scale, 1.6 * icon_scale, 3.0 * icon_scale),
			keyhole_color,
			true
		)

@onready var chapters_container: VBoxContainer = $CenterContainer/Panel/VBox/Chapters
@onready var back_button: Button = $CenterContainer/Panel/VBox/BackButton

var _level_buttons: Dictionary = {}
var _chapter_titles: Dictionary = {}

func _ready() -> void:
	back_button.pressed.connect(close)
	_build_chapters()
	visible = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_texts()

func _update_texts() -> void:
	for chapter in _chapter_titles:
		var title_label: Label = _chapter_titles[chapter]
		title_label.text = tr("LEVEL_CHAPTER") % chapter
	for button in _level_buttons.values():
		if button.disabled:
			button.tooltip_text = tr("LEVEL_LOCKED_TOOLTIP")

func open() -> void:
	visible = true
	_focus_resume_level()

func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		close()

func _build_chapters() -> void:
	var chapter_levels: Dictionary = {}
	var chapter_order: Array[String] = []
	for path in GameSession.official_levels:
		if not FileAccess.file_exists(path):
			continue
		var level_id := _level_id_from_path(path)
		var chapter := level_id.get_slice("-", 0)
		if not chapter_levels.has(chapter):
			chapter_levels[chapter] = []
			chapter_order.append(chapter)
		chapter_levels[chapter].append({"level_id": level_id, "path": path})
	for chapter in chapter_order:
		chapters_container.add_child(_create_chapter_section(chapter, chapter_levels[chapter]))

func _create_chapter_section(chapter: String, levels: Array) -> VBoxContainer:
	var section := VBoxContainer.new()
	section.name = "Chapter%s" % chapter
	section.add_theme_constant_override("separation", 4)

	var title := Label.new()
	title.name = "Title"
	title.text = tr("LEVEL_CHAPTER") % chapter
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", get_theme_font("font", "Button"))
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	section.add_child(title)
	_chapter_titles[chapter] = title

	var row := HBoxContainer.new()
	row.name = "Levels"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	for entry in levels:
		var button := Button.new()
		button.name = "Level%s" % str(entry["level_id"]).replace("-", "_")
		button.text = entry["level_id"]
		button.custom_minimum_size = LEVEL_BUTTON_SIZE
		button.theme_type_variation = &"MainMenuButton"
		button.add_theme_font_size_override("font_size", LEVEL_BUTTON_FONT_SIZE)
		button.pressed.connect(_on_level_button_pressed.bind(entry["path"]))
		_apply_level_state(button, entry["path"], entry["level_id"])
		row.add_child(button)
		_level_buttons[entry["path"]] = button
	section.add_child(row)
	return section

func _apply_level_state(button: Button, level_path: String, level_id: String) -> void:
	if GameSession.is_level_unlocked(level_path):
		button.text = level_id
		return
	button.text = ""
	button.disabled = true
	button.tooltip_text = tr("LEVEL_LOCKED_TOOLTIP")

	var lock_icon := LockIcon.new()
	lock_icon.color = get_theme_color("font_disabled_color", "Button")
	lock_icon.custom_minimum_size = Vector2(LOCK_ICON_SIZE, LOCK_ICON_SIZE)
	lock_icon.anchor_left = 0.5
	lock_icon.anchor_top = 0.5
	lock_icon.anchor_right = 0.5
	lock_icon.anchor_bottom = 0.5
	lock_icon.offset_left = -LOCK_ICON_SIZE * 0.5
	lock_icon.offset_top = -LOCK_ICON_SIZE * 0.5
	lock_icon.offset_right = LOCK_ICON_SIZE * 0.5
	lock_icon.offset_bottom = LOCK_ICON_SIZE * 0.5
	button.add_child(lock_icon)

func _focus_resume_level() -> void:
	var resume_path := GameSession.get_resume_level_path()
	if _level_buttons.has(resume_path) and not _level_buttons[resume_path].disabled:
		_level_buttons[resume_path].call_deferred("grab_focus")
		return
	for button in _level_buttons.values():
		if not button.disabled:
			button.call_deferred("grab_focus")
			return

func _on_level_button_pressed(level_path: String) -> void:
	level_selected.emit(level_path)

func _level_id_from_path(path: String) -> String:
	var stem := path.get_file().get_basename()
	if stem.begins_with("level_"):
		stem = stem.substr("level_".length())
	return stem
