extends Node


func _ready() -> void:
	set_process_unhandled_key_input(Thunder.is_single_threaded())


func _unhandled_key_input(event: InputEvent) -> void:
	if !(event is InputEventKey) || !event.is_pressed():
		return

	match event.keycode:
		KEY_BRACKETLEFT, KEY_MINUS:
			Thunder.rng.get_randf()
		KEY_BRACKETRIGHT, KEY_EQUAL:
			for i in 3:
				Thunder.rng.get_randf()
		KEY_SEMICOLON:
			randf()
		KEY_APOSTROPHE:
			for i in 3:
				randf()
