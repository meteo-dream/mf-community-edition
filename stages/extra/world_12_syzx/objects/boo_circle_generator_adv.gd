@tool
extends "res://engine/objects/enemies/paratroopas/paratroopa_circle_generator.gd"

var _tweak: bool

func _ready() -> void:
	if Engine.is_editor_hint() || !troopa || !troopa.can_instantiate(): return
	_tweak = ProfileManager.current_profile.data.get("advanced_edition", false)
	for i in amount:
		var angle: float = float(i) * (360 / float(amount))
		var troopa_ins := troopa.instantiate()
		if !troopa_ins: return
		if !_is_circle_member(troopa_ins):
			troopa_ins.free()
			return
		troopa_ins.random_phase = false
		troopa_ins.amplitude = amplitude
		troopa_ins.phase = angle
		if _tweak:
			troopa_ins.frequency = frequency + (wrapi(i, 0, 3) / 2.0 * signf(frequency))
		else:
			troopa_ins.frequency = frequency
		add_child.call_deferred(troopa_ins)
