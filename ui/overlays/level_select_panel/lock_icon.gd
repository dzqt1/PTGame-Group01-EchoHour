class_name LockIcon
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
