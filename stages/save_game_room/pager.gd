extends StaticBumpingBlock

func _ready() -> void:
	super()
	_animated_sprite_2d.animation = &"empty" if !active else &"default"


func _physics_process(delta):
	super(delta)
	if !Thunder._current_player: return
	_animated_sprite_2d.animation = &"empty" if !active else &"default"


func got_bumped(by_player: bool = false, trigger_hit_attacker: bool = true) -> void:
	if _triggered: return
	if !by_player: return
	var pl := Thunder._current_player
	if pl && pl.warp != Player.Warp.NONE: return
	bump(false, 0, trigger_hit_attacker)
