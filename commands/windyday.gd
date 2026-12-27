extends Command

var WIND_NODE = load("res://stages/extra/expert_mode/objects/world4_3wind.tscn")
var WIND_FX_NODE = load("res://stages/extra/expert_mode/objects/world4_3wind_fx.tscn")
var _wind: Node

static func register() -> Command:
	return new().set_name("windyday").set_description("Make every level windy")

func execute(args:Array) -> Command.ExecuteResult:
	if !Scenes.scene_ready.is_connected(patch_level):
		Thunder._connect(Scenes.scene_ready, patch_level)
		patch_level()
		return Command.ExecuteResult.new("Windy Day! (Run this command again to disable)")
	else:
		Thunder._disconnect(Scenes.scene_ready, patch_level)
		if is_instance_valid(_wind):
			_wind.queue_free()
			_wind = null
		return Command.ExecuteResult.new("Fan is off!")
		

func patch_level() -> void:
	if !Scenes.is_inside_tree() || !Scenes.current_scene is Level:
		return
	if Scenes.get_tree().get_node_count_in_group(&"the_wind") > 0:
		return
	# The wind script expects its sibling to be named CanvasLayer.
	_wind = Node.new()
	_wind.add_child(WIND_FX_NODE.instantiate())
	_wind.add_child(WIND_NODE.instantiate())
	Scenes.current_scene.add_child(_wind)
