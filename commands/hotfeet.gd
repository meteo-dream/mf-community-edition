extends Command

const BURNING_SURFACE = preload("res://objects/burning_surface_modifier/burning_surface.tscn")
const BURNING_SURFACE_MODIFIER = preload("res://objects/burning_surface_modifier/burning_surface_modifier.tscn")

var _surface: Node
var _modifier: PlayerPhysicsModifier
var _owns_modifier: bool
var _original_group: String

static func register() -> Command:
	return new().set_name("hotfeet").set_description("All surfaces act like magma. Keep jumping!")

func execute(args:Array) -> Command.ExecuteResult:
	if !Scenes.scene_ready.is_connected(patch_level):
		Thunder._connect(Scenes.scene_ready, patch_level)
		patch_level()
		return Command.ExecuteResult.new("It Burns! Ow! Stop! Help Me! It Burns!")
	else:
		Thunder._disconnect(Scenes.scene_ready, patch_level)
		_remove_patch()
		return Command.ExecuteResult.new("Success, OFF")
		

func patch_level() -> void:
	_apply_patch.call_deferred()

func _apply_patch() -> void:
	if !Scenes.is_inside_tree() || !Scenes.scene_ready.is_connected(patch_level):
		return
	var pl: Player = Thunder._current_player
	if !pl || (is_instance_valid(_modifier) && _modifier.get_parent() == pl):
		return
	_remove_patch()
	_modifier = pl.get_node_or_null(^"BurningSurfaceModifier") as PlayerPhysicsModifier
	_owns_modifier = !_modifier
	if _owns_modifier:
		if !pl.has_node(^"BurningSurface"):
			_surface = BURNING_SURFACE.instantiate()
			pl.add_child(_surface)
		_modifier = BURNING_SURFACE_MODIFIER.instantiate()
		pl.add_child(_modifier)
	else:
		_original_group = _modifier.scene_group_name
	_modifier.scene_group_name = ""

func _remove_patch() -> void:
	if is_instance_valid(_modifier):
		if _owns_modifier:
			_modifier.queue_free()
		else:
			_modifier.scene_group_name = _original_group
	if is_instance_valid(_surface):
		_surface.queue_free()
	_modifier = null
	_surface = null
