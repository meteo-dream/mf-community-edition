extends Node2D

const SECTION_MIN_Y: float = 640.0
const BULLET_BILL_SCRIPT = preload("res://engine/objects/enemies/bullet_bill/bill/bullet_bill.gd")

@onready var node_2d: Node2D = $Node2D

var _active: bool = false

func _physics_process(delta: float) -> void:
	var player = Thunder._current_player
	if !is_instance_valid(player): return
	
	var should_be_active: bool = player.global_position.y > SECTION_MIN_Y
	node_2d.process_mode = PROCESS_MODE_INHERIT if should_be_active else PROCESS_MODE_DISABLED
	
	# Leaving the section: remove every bullet fired by its launchers
	if _active && !should_be_active:
		_remove_section_bullets()
	_active = should_be_active


func _remove_section_bullets() -> void:
	# Bullets are added to the level root; launchers outside of this section are all above SECTION_MIN_Y
	for node in Scenes.current_scene.get_children():
		if node.get_script() == BULLET_BILL_SCRIPT && node.global_position.y > SECTION_MIN_Y:
			node.queue_free()
