extends AnimatedSprite2D

var grid_pos: Vector2i
var game_manager: Node2D
var is_moving: bool = false
var is_falling_step: bool = false

var prev_grid_pos: Vector2i

@export_range(0.0, 2.0, 0.05) var input_cooldown_seconds := 0.3
var input_allowed_at_msec: int = 0

const MOVE_DURATION = 0.15

func _ready() -> void:
	sprite_frames = SpriteAnimationHelper.build_sprite_frames("res://assets/entities/sprites/player")
	play("idle")

func init_position(start_coords: Vector2i, manager: Node2D) -> void:
	grid_pos = start_coords
	game_manager = manager
	is_moving = false
	is_falling_step = false
	modulate = Color.WHITE
	play("idle")
	position = game_manager.grid_to_world(grid_pos)
	prev_grid_pos = start_coords

func _process(_delta: float) -> void:
	if is_moving or game_manager == null or	 game_manager.is_game_over:
		return
		
	# 1. Kiểm tra rơi tự do (nếu trapdoor bên dưới vừa mở ra, nhân vật sẽ rơi ngay lập tức)
	if should_fall():
		var below_pos = grid_pos + Vector2i.DOWN
		if game_manager.is_within_bounds(below_pos):
			is_falling_step = true
			move_to(below_pos)
		else:
			game_manager.trigger_game_over("You fell off the map!")
		return
	
	if Time.get_ticks_msec() < input_allowed_at_msec:
		return
		
	# 2. Nhận phím di chuyển
	var input_dir = Vector2i.ZERO
	if Input.is_action_pressed("ui_left"):
		input_dir = Vector2i.LEFT
	elif Input.is_action_pressed("ui_right"):
		input_dir = Vector2i.RIGHT
	elif Input.is_action_pressed("ui_up"):
		input_dir = Vector2i.UP
	elif Input.is_action_pressed("ui_down"):
		input_dir = Vector2i.DOWN
		
	if input_dir != Vector2i.ZERO:
		is_falling_step = false
		try_move(input_dir)

func should_fall() -> bool:
	# Đang bám trên thang thì không rơi
	if game_manager.is_ladder(grid_pos):
		return false
		
	# Kiểm tra chính ô hiện tại có mặt sàn đỡ (normal hoặc trapdoor đóng) hay không
	if game_manager.has_ground_support(grid_pos):
		return false
		
	# Ngoài ra, nếu ngay bên dưới là đỉnh thang thì cũng đứng vững
	var below_pos = grid_pos + Vector2i.DOWN
	if game_manager.is_ladder(below_pos):
		return false
		
	return true

func try_move(dir: Vector2i) -> void:
	var target_pos = grid_pos + dir
	if not game_manager.is_within_bounds(target_pos):
		return
		
	# Đi ngang (Trái / Phải)
	if dir == Vector2i.LEFT or dir == Vector2i.RIGHT:
		if game_manager.can_player_attempt_move_to(target_pos):
			move_to(target_pos)
			
	# Leo lên (Chỉ leo được khi ô hiện tại là thang và ô trên không bị cửa đóng chặn)
	elif dir == Vector2i.UP:
		if game_manager.is_ladder(grid_pos) and game_manager.can_player_attempt_move_to(target_pos):
			move_to(target_pos)
			
	# Leo xuống (Chỉ leo xuống được khi ô bên dưới là thang)
	elif dir == Vector2i.DOWN:
		if game_manager.is_ladder(target_pos):
			if game_manager.can_player_attempt_move_to(target_pos):
				move_to(target_pos)

func move_to(target_pos: Vector2i) -> void:
	if not is_falling_step:
		game_manager.capture_undo_snapshot()
		input_allowed_at_msec = Time.get_ticks_msec() + int(input_cooldown_seconds * 1000.0)

	var destination_is_door: bool = (
		not is_falling_step and game_manager.get_cell_at(target_pos).type == "door"
	)

	is_moving = true
	var old_pos = grid_pos
	var move_dir = target_pos - old_pos
	prev_grid_pos = old_pos
	grid_pos = target_pos
	
	# Lật sprite theo hướng
	if move_dir.x != 0:
		flip_h = move_dir.x < 0

	if is_falling_step:
		play("fall")
	elif move_dir.y != 0:
		play("climb")
	elif move_dir.x != 0:
		play("walk")

	# Kiểm tra va chạm ngay khi vừa xác định tọa độ đích (bắt được cả trường hợp đi xuyên qua nhau)
	if game_manager.check_echo_collision():
		is_moving = false
		return

	game_manager.on_entity_left_cell(old_pos, self)
	
	var target_world_pos = game_manager.grid_to_world(grid_pos)
	var tween = create_tween()
	var trans_type := Tween.TRANS_LINEAR if is_falling_step else Tween.TRANS_SINE
	tween.tween_property(self, "position", target_world_pos, MOVE_DURATION).set_trans(trans_type)
	
	game_manager.on_entity_entered_cell(grid_pos, self)
	
	# Chỉ ghi nhận vào lịch sử nếu là bước đi chủ động (không tính lúc rơi tự do vì Echo tự tính trọng lực riêng)
	if not is_falling_step:
		await game_manager.register_player_step(move_dir)
		AudioManager.play_move()

	if tween.is_running():
		await tween.finished

	if game_manager.is_game_over:
		is_moving = false
		return

	if destination_is_door and not game_manager.can_move_horizontally_to(grid_pos):
		game_manager.on_entity_left_cell(grid_pos, self)
		grid_pos = old_pos
		prev_grid_pos = old_pos
		game_manager.restore_entity_to_cell(old_pos, self)

		var return_tween = create_tween()
		return_tween.tween_property(self, "position", game_manager.grid_to_world(old_pos), MOVE_DURATION).set_trans(Tween.TRANS_SINE)
		await return_tween.finished
		game_manager.check_echo_collision()
		is_moving = false
		return

	is_moving = false
	play("idle")

	# Kiểm tra lại lần nữa sau khi Echo cũng vừa thực hiện xong bước đi tương ứng
	game_manager.check_echo_collision()

func play_death() -> void:
	is_moving = false
	play("death")
	await animation_finished
