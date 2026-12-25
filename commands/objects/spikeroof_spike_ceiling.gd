extends "res://engine/objects/enemies/spike_ceiling/spike_ceiling.gd"

const _ENTRANCE_SLIDE_SPEED: float = 280.0
const _SPAWN_CLEAR_MARGIN: float = 8.0
const _FALL_DELAY_AFTER_RETURN: float = 0.1

var room_stops: Dictionary[Rect2, float] = {}
var _level_finished: bool
var _entrance_tween: Tween
var _upper_ceiling: Control
var _waiting_for_return: bool

@onready var _default_stop: float = bottom_line_position

func _ready() -> void:
	super()
	_set_hazard_enabled(false)
	visible = false
	var scene: Node = Scenes.current_scene
	if scene && scene.has_signal(&"level_completed"):
		scene.level_completed.connect(_on_level_finished)
	get_tree().physics_frame.connect(_run_safe_entrance, CONNECT_ONE_SHOT)


func follow_upper_ceiling(upper: Control) -> void:
	_upper_ceiling = upper
	var original: Rect2 = upper.activated_area
	upper.activated_area = Rect2(original.position.x - 1000, original.position.y, original.size.x + 1000, original.size.y)
	tree_exiting.connect(_restore_upper_ceiling_area.bind(upper.get_instance_id(), original), CONNECT_ONE_SHOT)


func _restore_upper_ceiling_area(upper_id: int, original: Rect2) -> void:
	var upper := instance_from_id(upper_id) as Control
	if is_instance_valid(upper):
		upper.activated_area = original


func _physics_process(delta: float) -> void:
	if !_level_finished:
		var player: Player = Thunder._current_player
		if player && player.completed:
			_on_level_finished()
	if _level_finished:
		_process_finished(delta)
		return
	var has_upper := is_instance_valid(_upper_ceiling)
	if has_upper && _state == 0:
		if _upper_ceiling._state != 4:
			return
		var max_distance: float = _upper_ceiling.reabilitation_speed * (activation_time - _FALL_DELAY_AFTER_RETURN)
		if max_distance <= 0.0 || _upper_ceiling.position.distance_squared_to(_upper_ceiling.init_pos) > max_distance * max_distance:
			return
		_waiting_for_return = true
		_state = 1
		timer.start(activation_time)
	if _waiting_for_return:
		if !has_upper:
			_waiting_for_return = false
		elif _upper_ceiling._state == 0:
			# The running physics timer also counts the current return frame.
			_waiting_for_return = false
			timer.start(_FALL_DELAY_AFTER_RETURN + delta)
	super(delta)
	if has_upper && _state == 0:
		# The base ceiling restarts its own cycle when it reaches home.
		timer.stop()


func _on_activation_timeout() -> void:
	# Pick the stop once as the warning ends so it stays fixed during the fall.
	if _state == 1 && !room_stops.is_empty():
		bottom_line_position = _default_stop
		var player: Player = Thunder._current_player
		if player:
			for room: Rect2 in room_stops:
				if room.has_point(player.global_position):
					bottom_line_position = room_stops[room]
					break
	super()


func _run_safe_entrance() -> void:
	if !_can_continue_entrance():
		return
	_set_hazard_enabled(false)
	visible = false
	var tree := get_tree()
	while _can_continue_entrance() && tree.paused:
		await tree.physics_frame
	if !_can_continue_entrance():
		return
	var rest_pos: Vector2 = init_pos
	position = rest_pos - _fall_dir() * _entrance_slide_distance()
	reset_physics_interpolation()
	
	var scene: Node = Scenes.current_scene
	if scene && scene.has_signal(&"stage_ready") && !scene.get(&"_is_stage_ready"):
		await scene.stage_ready
	if !_can_continue_entrance():
		return
	# CamArea / parallax can still settle a frame or two after stage_ready.
	for i in 3:
		await tree.physics_frame
		if !_can_continue_entrance():
			return
	
	while _can_continue_entrance() && _player_blocks_rest_pose():
		await tree.physics_frame
	if !_can_continue_entrance():
		return
	
	visible = true
	reset_physics_interpolation()
	var duration: float = maxf(position.distance_to(rest_pos) / _ENTRANCE_SLIDE_SPEED, 0.05)
	_entrance_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_entrance_tween.tween_property(self, "position", rest_pos, duration)
	await _entrance_tween.finished
	if !_can_continue_entrance():
		return
	position = rest_pos
	reset_physics_interpolation()
	_set_hazard_enabled(true)


func _on_level_finished() -> void:
	if _level_finished:
		return
	_level_finished = true
	if is_instance_valid(_entrance_tween) && _entrance_tween.is_running():
		_entrance_tween.kill()
	timer.stop()
	_sine = 0
	_falling_vel = 0
	_set_kill_area_enabled(false)
	visible = true
	if position.is_equal_approx(init_pos):
		_state = 0
	else:
		_state = 4
	set_physics_process(true)


func _process_finished(delta: float) -> void:
	if _state != 4:
		return
	position = position.move_toward(init_pos, reabilitation_speed * delta)
	if position.is_equal_approx(init_pos):
		position = init_pos
		_state = 0


func _can_continue_entrance() -> bool:
	return is_instance_valid(self) && is_inside_tree() && !_level_finished


func _set_hazard_enabled(enabled: bool) -> void:
	if !enabled:
		timer.stop()
	_set_kill_area_enabled(enabled)
	set_physics_process(enabled)


func _set_kill_area_enabled(enabled: bool) -> void:
	area.monitoring = enabled
	area.set_physics_process(enabled)


func _player_blocks_rest_pose() -> bool:
	var player: Player = Thunder._current_player
	if !is_instance_valid(player) || player.is_dying:
		return true
	return _rest_spike_aabb().grow(_SPAWN_CLEAR_MARGIN).intersects(_player_aabb(player))


func _entrance_slide_distance() -> float:
	return maxf(spike.size.y, 32.0) + 96.0


func _rest_spike_aabb() -> Rect2:
	var rest_xf: Transform2D = get_transform()
	rest_xf.origin = init_pos
	var parent_node := get_parent() as Node2D
	var xf: Transform2D = parent_node.global_transform * rest_xf if parent_node else rest_xf
	var spike_h: float = maxf(spike.size.y, 32.0)
	var top_left := Vector2(0, size.y - spike_h)
	var rect := Rect2(xf * top_left, Vector2.ZERO)
	rect = rect.expand(xf * (top_left + Vector2(size.x, 0)))
	rect = rect.expand(xf * (top_left + Vector2(size.x, spike_h)))
	return rect.expand(xf * (top_left + Vector2(0, spike_h)))


func _player_aabb(player: Player) -> Rect2:
	if is_instance_valid(player.collision_shape) && player.collision_shape.shape is RectangleShape2D:
		return _collision_aabb(player.collision_shape)
	return Rect2(player.global_position - Vector2(16, 32), Vector2(32, 64))


func _collision_aabb(cs: CollisionShape2D) -> Rect2:
	var rect_shape := cs.shape as RectangleShape2D
	var half := rect_shape.size * 0.5
	var xf: Transform2D = cs.global_transform
	var rect := Rect2(xf * -half, Vector2.ZERO)
	rect = rect.expand(xf * Vector2(half.x, -half.y))
	rect = rect.expand(xf * half)
	return rect.expand(xf * Vector2(-half.x, half.y))
