class_name SpriteAnimationHelper
extends RefCounted

const FRAME_SIZE = Vector2i(32, 32)

static func build_sprite_frames(sprite_dir: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	_add_sheet(frames, "idle", sprite_dir + "/base.png", 1, 5.0, true)
	_add_sheet(frames, "walk", sprite_dir + "/walk_sheet.png", 6, 12.0, true)
	_add_sheet(frames, "climb", sprite_dir + "/climb_sheet.png", 4, 8.0, true)
	_add_sheet(frames, "fall", sprite_dir + "/fall_sheet.png", 5, 10.0, true)
	_add_sheet(frames, "death", sprite_dir + "/death_sheet.png", 8, 12.0, false)
	_add_sheet(frames, "smoke", sprite_dir + "/smoke_effect.png", 6, 12.0, false)

	return frames

static func _add_sheet(
	frames: SpriteFrames,
	anim_name: String,
	texture_path: String,
	frame_count: int,
	fps: float,
	loop: bool
) -> void:
	var texture := load(texture_path) as Texture2D
	if texture == null:
		push_warning("Missing sprite sheet: " + texture_path)
		return

	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)

	for i in range(frame_count):
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * FRAME_SIZE.x, 0, FRAME_SIZE.x, FRAME_SIZE.y)
		frames.add_frame(anim_name, atlas)
