class_name LinkColorHelper
extends RefCounted

const COLOR_SWAP_SHADER = preload("res://resources/shaders/color_swap.gdshader")

const COLOR_KEYS: Array[String] = [
	"blue",
	"red",
	"green",
	"yellow",
	"purple",
	"orange"
]

const COLOR_MAP = {
	"blue": Color(0.22, 0.58, 1.0),
	"red": Color(0.95, 0.25, 0.25),
	"green": Color(0.22, 0.85, 0.38),
	"yellow": Color(1.0, 0.82, 0.18),
	"purple": Color(0.75, 0.32, 0.95),
	"orange": Color(1.0, 0.52, 0.15)
}

const VISUAL_TEXTURES = {
	"button_released": preload("res://assets/tiles/sprites/button_blue.png"),
	"button_pressed": preload("res://assets/tiles/sprites/buttondown_blue.png"),
	"door_closed": preload("res://assets/tiles/sprites/doorclose_blue.png"),
	"door_open": preload("res://assets/tiles/sprites/dooropen_blue.png"),
	"trapdoor_closed": preload("res://assets/tiles/sprites/trapdoorclose_blue.png"),
	"trapdoor_open": preload("res://assets/tiles/sprites/trapdooropen_blue.png")
}

static func get_color(color_key: String) -> Color:
	return COLOR_MAP.get(color_key, COLOR_MAP["blue"])

static func create_color_material(color_key: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = COLOR_SWAP_SHADER
	mat.set_shader_parameter("enabled", color_key != "" and color_key != "blue")
	mat.set_shader_parameter("target_color", get_color(color_key))
	return mat

static func get_visual_texture(visual_key: String) -> Texture2D:
	return VISUAL_TEXTURES.get(visual_key, null)
