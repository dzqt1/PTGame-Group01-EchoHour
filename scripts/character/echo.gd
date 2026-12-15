class_name EchoEntity
extends AnimatedSprite2D

const MOVE_DURATION = 0.15

var grid_pos: Vector2i
var game_manager: Node2D
var remaining_turns: int = 0
var is_moving: bool = false

var prev_grid_pos: Vector2i

func _ready() -> void:
	sprite_frames = SpriteAnimationHelper.build_sprite_frames("res://assets/entities/sprites/echo")
	play("idle")

func setup(start_coords: Vector2i, max_turns: int, manager: Node2D) -> void:
	grid_pos = start_coords
	remaining_turns = max_turns
	game_manager = manager
	position = game_manager.grid_to_world(grid_pos)
	
	# Tạo hiệu ứng bóng ma (màu xanh ngọc bán trong suốt) để phân biệt với Player
	modulate = Color(0.3, 0.85, 1.0, 0.65)
	
	# Kích hoạt ô ngay tại vị trí xuất hiện (nếu spawn đè lên nút bấm)
	game_manager.on_entity_entered_cell(grid_pos, self)

	if game_manager.check_echo_collision():
		return
		
	while _should_fall():
		if game_manager.is_game_over:
			return
		var below_pos = grid_pos + Vector2i.DOWN
		if game_manager.is_within_bounds(below_pos):
			await _move_to(below_pos, true)
		else:
			await _vanish()
			return

# Hàm được GameManager gọi mỗi khi Player thực hiện xong 1 bước đi
func execute_recorded_step(recorded_dir: Vector2i) -> void:
	if remaining_turns <= 0 or is_moving:
		return
		
	remaining_turns -= 1
	
	# 1. Kiểm tra xem tại thời điểm này Echo có đang bị rơi tự do không
	if _should_fall():
		var below_pos = grid_pos + Vector2i.DOWN
		if game_manager.is_within_bounds(below_pos):
			await _move_to(below_pos, true)
		else:
			await _vanish()
			return
	# 2. Nếu đứng vững, thực hiện hướng đi được ghi lại từ Player
	elif recorded_dir != Vector2i.ZERO:
		await _try_move(recorded_dir)
		
	# 3. Kiểm tra sau khi đi xong bước này thì có bị hụt chân rơi xuống không
	while _should_fall():
		var below_pos = grid_pos + Vector2i.DOWN
		if game_manager.is_within_bounds(below_pos):
			await _move_to(below_pos, true)
		# else:
			_vanish()
			return

	if remaining_turns <= 0:
		await _vanish()

func _should_fall() -> bool:
	if game_manager.is_ladder(grid_pos):
		return false
	# Sửa thành grid_pos nếu bạn đang dùng cơ chế đứng trùng ô với tile sàn:
	if game_manager.has_ground_support(grid_pos):
		return false
	var below_pos = grid_pos + Vector2i.DOWN
	if game_manager.is_ladder(below_pos):
		return false
	return true

func _try_move(dir: Vector2i) -> void:
	var target_pos = grid_pos + dir
	if not game_manager.is_within_bounds(target_pos):
		return
		
	if dir == Vector2i.LEFT or dir == Vector2i.RIGHT:
		if game_manager.can_move_horizontally_to(target_pos):
			await _move_to(target_pos)
	elif dir == Vector2i.UP:
		if game_manager.is_ladder(grid_pos) and game_manager.can_move_horizontally_to(target_pos):
			await _move_to(target_pos)
	elif dir == Vector2i.DOWN:
		if game_manager.is_ladder(grid_pos) or game_manager.is_ladder(target_pos):
			if game_manager.can_move_horizontally_to(target_pos):
				await _move_to(target_pos)

func _move_to(target_pos: Vector2i, is_falling: bool = false) -> void:
	is_moving = true
	var old_pos = grid_pos
	var move_dir = target_pos - old_pos
	prev_grid_pos = old_pos
	grid_pos = target_pos
	
	# Lật sprite theo hướng
	if move_dir.x != 0:
		flip_h = move_dir.x < 0

	if is_falling:
		play("fall")
	elif move_dir.y != 0:
		play("climb")
	elif move_dir.x != 0:
		play("walk")
	
	# Kiểm tra va chạm ngay khi Echo bắt đầu bước vào ô mới hoặc giao nhau với Player
	if game_manager.check_echo_collision():
		is_moving = false
		return

	game_manager.on_entity_left_cell(old_pos, self)
	
	var tween = create_tween()
	var trans_type := Tween.TRANS_LINEAR if is_falling else Tween.TRANS_SINE
	tween.tween_property(self, "position", game_manager.grid_to_world(grid_pos), MOVE_DURATION).set_trans(trans_type)
	await tween.finished
	
	is_moving = false
	
	if game_manager.is_game_over:
		return

	play("idle")

	game_manager.on_entity_entered_cell(grid_pos, self)
	game_manager.check_echo_collision()

func _vanish() -> void:
	# Rời khỏi ô hiện tại trước khi biến mất (nhả nút bấm nếu đang đứng trên nút hold)
	game_manager.on_entity_left_cell(grid_pos, self)
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	await tween.finished
	queue_free()
