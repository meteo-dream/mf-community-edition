extends Command

var GENERATOR_TRIGGER = load("res://stages/extra/expert_mode/objects/bowserflame_gen_trigger.tscn")
var _trigger: Path2D

static func register() -> Command:
	return new().set_name("firewall").set_description("Make every level an Expert Bowser appearance") \
	.set_debug() # command is unfinished, so only debug builds can access it

func execute(args:Array) -> Command.ExecuteResult:
	if !Scenes.scene_ready.is_connected(patch_level):
		Thunder._connect(Scenes.scene_ready, patch_level)
		patch_level()
		return Command.ExecuteResult.new("Firewall! (Run this command again to disable)")
	else:
		Thunder._disconnect(Scenes.scene_ready, patch_level)
		if is_instance_valid(_trigger):
			# BowserTrigger reparents the level camera while scrolling.
			var cam := Thunder._current_camera
			var original_parent: Node = _trigger._cam_parent
			if is_instance_valid(cam) && is_instance_valid(original_parent) && cam.get_parent() == _trigger.route_follower:
				cam.reparent(original_parent)
				cam.par = cam.get_parent()
				cam.reset_physics_interpolation()
				cam.force_update_scroll()
			_trigger.set_physics_process(false)
			_trigger.remove_from_group(&"bowser_flame_gen")
			_trigger.queue_free()
			_trigger = null
		return Command.ExecuteResult.new("Success, OFF")
		

func patch_level() -> void:
	if !Scenes.is_inside_tree() || !Scenes.current_scene is Level:
		return
	if Scenes.get_tree().get_node_count_in_group(&"bowser_flame_gen") > 0:
		return
	var scene_path: String = Scenes.current_scene.scene_file_path
	if "save_game_room" in scene_path || "main_menu" in scene_path:
		return
	
	# The trigger already owns a generator connected to bowser_triggered.
	_trigger = GENERATOR_TRIGGER.instantiate()
	Scenes.current_scene.add_child(_trigger)
