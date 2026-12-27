extends Command

var SPIKEROOF = load("res://stages/extra/hardcore_2/objects/spike_roof.tscn")
var _roof: Parallax2D
const SCENE_PATHS_1: Array[StringName] = [
	&"level_1-3",
	&"level_8-4_boss",
	&"level_f1-4",
	&"level_f2-2",
	&"level_f2-4",
	&"level_f3-3",
	&"level_f4-4",
	&"level_u-3",
	&"level_u-4-3",
	&"level_10-3",
	&"level_9-5",
	&"level_s1-3",
	&"level_s2-2",
	&"level_s2-3",
	&"level_s2-4",
	&"level_s3-1",
	&"level_s3-4",
	&"level_s4-3",
	&"level_ny_3",
	&"level_ny_4-2",
	&"lost_map_1",
	&"human_lab2-2",
	&"human_lab2-4",
	&"otherworld/level_3",
	&"level_u-1_e",
	&"level_u-1_n",
	&"level_u-1_h",
	&"extralevel_4",
]
const SCENE_PATHS_2: Array[StringName] = [
	#&"expert_level_4-3",
	&"level_1-4",
	&"level_2-5",
	&"level_3-4",
	&"level_6-4",
	&"level_f4-2",
	&"stupidity-3",
	&"level_10-4",
	&"level_s1-4",
	&"devastator",
	&"lost_map_6",
	&"human_lab2-5",
	&"hardcore_2-4",
	&"level_13-3-2",
]
const SCENE_PATHS_3: Array[StringName] = [
	&"level_8-1",
	&"expert_level_5-2",
	&"koopa_troopa_liberation",
	&"expert_level_8-2",
]
const SCENE_PATHS_4: Array[StringName] = [
	&"level_f2-1",
	&"level_ny_4",
]
const SCENE_PATHS_5: Array[StringName] = [
	&"human_lab-4",
	&"human_lab-jeansowaty",
]
const SCENE_PATHS_6: Array[StringName] = [
	&"level_s4-4",
	&"level_9-3",
	&"level_6-2",
	&"level_12-3",
	&"extralevel_1",
	&"level_f4-5",
	&"hardcore_1-3",
	&"otherworld/level_6",
	&"otherworld/level_5",
	&"otherworld/level_4",
	&"world_9/level_9-2",
	&"level_2-4",
	&"level_4-3",
	&"level_4-4",
	&"/level_5-2",
	&"level_7-4",
	&"/level_8-2",
	&"level_8-4.",
	&"hardcore_1-1",
	&"hardcore_1-4",
	&"hardcore_2-1",
	&"human_lab-1",
	&"human_lab-3",
	&"lost_map_3",
	&"lost_map_5",
	&"otherworld/level_2",
	&"level_f2-3",
	&"level_f3-4",
	&"level_f4-1",
	&"level_s3-3",
	&"level_s4-2",
	&"world_9/level_9-4",
	&"level_ny_2",
	&"level_10-1",
	&"level_10-4",
	&"level_12-1",
	&"level_12-2",
	&"level_13-1",
	&"level_13-2",
	&"level_13-3.",
	&"level_u-4_e",
	&"level_u-4_n",
	&"level_u-4_h",
	&"extralevel_3",
]
const SCENE_PATHS_7: Array[StringName] = [
	&"save_game_room",
	&"main_menu",
	&"level_4-2",
	&"expert_level_8-3",
	&"level_12-4",
	&"otherworld/level_7",
	&"funny_tanks",
	&"starman_running",
	&"level_s3-2",
	&"world_9_syzx/level_9-4",
	&"level_10-2",
]
const SCENE_PATHS_8: Array[StringName] = [
	&"/level_8-3",
]
const SCENE_PATHS_9: Array[StringName] = [
	&"level_u-4-2_e",
	&"level_u-4-2_n",
	&"level_u-4-2_h",
	&"climbing_lava_run",
	&"human_lava_run",
	&"level_s4-5",
]
const SCENE_PATHS_10: Array[StringName] = [
	&"lost_map_2",
	&"lost_map_4",
]
const SCENE_PATHS_11: Array[StringName] = [
	&"level_u-2_e",
	&"level_u-2_n",
	&"level_u-2_h",
]
const SCENE_PATCHES: Dictionary[Array, float] = {
	SCENE_PATHS_1: 288.0,
	SCENE_PATHS_2: 224.0,
	SCENE_PATHS_3: 160.0,
	SCENE_PATHS_4: 352.0,
	SCENE_PATHS_10: 344.0,
}

static func register() -> Command:
	return new().set_name("spikeroof").set_description("Make every level have a Hardcore 2-3 spike roof")

func execute(args:Array) -> Command.ExecuteResult:
	if !Scenes.scene_ready.is_connected(patch_level):
		Thunder._connect(Scenes.scene_ready, patch_level)
		patch_level()
		return Command.ExecuteResult.new("Heavy skies... (Run this command again to disable)")
	else:
		Thunder._disconnect(Scenes.scene_ready, patch_level)
		if is_instance_valid(_roof):
			_roof.queue_free()
			_roof = null
		return Command.ExecuteResult.new("Success, OFF")
		

func patch_level() -> void:
	if !Scenes.is_inside_tree() || !Scenes.current_scene is Level:
		return
	if Scenes.get_tree().get_node_count_in_group(&"spikeroof") > 0:
		return
	var scene_path: String = Scenes.current_scene.scene_file_path
	if SCENE_PATHS_7.any(func(path: StringName):
		return path in scene_path
	):
		return
	
	var spawner: Parallax2D = SPIKEROOF.instantiate()
	_roof = spawner
	var spike_ceiling: VBoxContainer = spawner.get_child(0)
	_disable_spike_hazard(spike_ceiling)
	spike_ceiling.activated_area = Rect2(-65536, -65536, 131072, 131072)
	
	var keys: Array = SCENE_PATCHES.keys()
	var values: Array = SCENE_PATCHES.values()
	for i in SCENE_PATCHES.size():
		if keys[i].any(_is_in_scene_path.bind(scene_path)):
			spike_ceiling.bottom_line_position = values[i]
	
	if SCENE_PATHS_5.any(_is_in_scene_path.bind(scene_path)):
		var left_spike_wall = _set_side_spikes(spawner, spike_ceiling)
		spawner.scroll_scale.x = 1
		spike_ceiling.position.x += 160
		spike_ceiling.bottom_line_position += 160 - 32
		left_spike_wall.bottom_line_position += 32
	
	if SCENE_PATHS_8.any(_is_in_scene_path.bind(scene_path)):
		var left_spike_wall = _set_side_spikes(spawner, spike_ceiling)
		left_spike_wall.position.x -= 32
		spawner.scroll_scale.x = 1
		spike_ceiling.position.x = 576
		spike_ceiling.bottom_line_position += 160 - 32
		left_spike_wall.bottom_line_position += 32
			
	if SCENE_PATHS_9.any(_is_in_scene_path.bind(scene_path)):
		var left_spike_wall = _set_side_spikes(spawner, spike_ceiling)
		spawner.scroll_scale.x = 1
		spike_ceiling.position.x = 496
		spike_ceiling.bottom_line_position += 160 - 32
		left_spike_wall.bottom_line_position -= 64
			
	if SCENE_PATHS_6.any(_is_in_scene_path.bind(scene_path)):
		spike_ceiling.rotation_degrees = 180
		spike_ceiling.position.y = 448
		spike_ceiling.bottom_line_position = 320
		spawner.z_index = 10
		if "level_8-4." in scene_path:
			spike_ceiling.activated_area = Rect2(0.0,0.0,5856.0,1440.0)
		#spawner.scroll_scale.y = 1
	
	if SCENE_PATHS_10.any(_is_in_scene_path.bind(scene_path)):
		spike_ceiling.activation_time = 6.0
		
	if SCENE_PATHS_11.any(_is_in_scene_path.bind(scene_path)):
		spike_ceiling.bottom_line_position = 1280.0
		spike_ceiling.activated_area = Rect2(-15000.0,480.0,30000.0,1440.0)
		spawner.scroll_scale.y = 1
		spike_ceiling.position.y = 608.0
		spike_ceiling.size.y = 384.0
	
	# Override the stop only in sections with limited clearance.
	var scene_name := scene_path.get_file().get_basename()
	match scene_name:
		"hardcore_2-3", "expert_level_5-3":
			var chooser := Scenes.current_scene.get_node_or_null(^"Node2D2")
			var upper := chooser.get_node_or_null(^"SpikeCeiling" if !KevinGlobal.activated else ^"VBoxContainer") as Control if chooser else null
			spawner.scroll_scale.y = 1
			spike_ceiling.rotation_degrees = 180
			spike_ceiling.position.y = 448
			spike_ceiling.bottom_line_position = 356 if scene_name == "expert_level_5-3" else 264
			spike_ceiling.reabilitation_delay = 2.0 if scene_name == "expert_level_5-3" else 1.5
			if upper:
				spike_ceiling.follow_upper_ceiling(upper)
			spike_ceiling.activated_area = Rect2(0.0, -1280.0, 14200.0, 20000.0)
			if scene_name == "hardcore_2-3":
				var layer := Scenes.current_scene.get_node_or_null(^"Layer0") as TileMapLayer
				if layer:
					_patch_cell(layer, Vector2i(283, 8), 7, Vector2i.ZERO, 3)
		"expert_level_3-2":
			spike_ceiling.room_stops[Rect2(0, -512, 640, 480)] = 288.0
		"level_6-2", "expert_level_6-2":
			spike_ceiling.room_stops[Rect2(0, -3712, 3584, 1856)] = 384.0
		"level_9-4":
			# The hanging wall ends at Y 352 just before the falling platform.
			spike_ceiling.room_stops[Rect2(15360, 0, 896, 480)] = 416.0
		"human_lab2-3":
			spike_ceiling.room_stops[Rect2(0, 4000, 9056, 480)] = 224.0
		"level_ny_4":
			spike_ceiling.room_stops[Rect2(0, 864, 832, 1536)] = 160.0
			spike_ceiling.room_stops[Rect2(832, 1600, 2368, 480)] = 224.0
		"level_ny_4-2":
			spike_ceiling.room_stops[Rect2(0, 1280, 896, 736)] = 160.0

	spawner.add_to_group(&"spikeroof")
	Scenes.current_scene.add_child(spawner)

func _is_in_scene_path(path: StringName, scene_path: String) -> bool:
	return path in scene_path


func _patch_cell(
	layer: TileMapLayer, cell: Vector2i, source: int = -1,
	atlas: Vector2i = Vector2i(-1, -1), alternative: int = -1
) -> void:
	var old_source := layer.get_cell_source_id(cell)
	var old_atlas := layer.get_cell_atlas_coords(cell)
	var old_alternative := layer.get_cell_alternative_tile(cell)
	if old_source == source && old_atlas == atlas && old_alternative == alternative:
		return

	layer.set_cell(cell, source, atlas, alternative)
	_roof.tree_exiting.connect(func() -> void:
		# Keep any tile the level has since placed here.
		if !is_instance_valid(layer) || layer.get_cell_source_id(cell) != source:
			return
		if layer.get_cell_atlas_coords(cell) == atlas && layer.get_cell_alternative_tile(cell) == alternative:
			layer.set_cell(cell, old_source, old_atlas, old_alternative)
	, CONNECT_ONE_SHOT)


func _set_side_spikes(spawner: Parallax2D, spike_ceiling: VBoxContainer) -> VBoxContainer:
	var layer := Scenes.current_scene.get_node_or_null(^"Layer2") as TileMapLayer
	if layer:
		_patch_cell(layer, Vector2i(1, 107))
		_patch_cell(layer, Vector2i(2, 107))

	spawner.repeat_size.x = 0
	spike_ceiling.rotation_degrees = 90
	spike_ceiling.position = Vector2(496, -48)
	spike_ceiling.bottom_line_position = 384
	
	# Reinstantiating the nested scene during duplication loses Spike/Area2D.
	var left_spike_wall: VBoxContainer = spike_ceiling.duplicate(
		Node.DUPLICATE_SIGNALS | Node.DUPLICATE_GROUPS | Node.DUPLICATE_SCRIPTS
	)
	left_spike_wall.rotation_degrees = -90
	left_spike_wall.position = Vector2(-496, -48)
	left_spike_wall.bottom_line_position = 256
	_disable_spike_hazard(left_spike_wall)
	spawner.add_child.call_deferred(left_spike_wall)
	return left_spike_wall


func _disable_spike_hazard(spike_ceiling: Node) -> void:
	spike_ceiling.set_physics_process(false)
	var spike_area := spike_ceiling.get_node_or_null(^"Spike/Area2D") as Area2D
	if spike_area:
		spike_area.monitoring = false
		spike_area.set_physics_process(false)
	
