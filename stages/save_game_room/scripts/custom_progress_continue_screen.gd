extends "res://engine/components/progress_continue/scripts/progress_continue_screen.gd"

@onready var cursed_preview: AnimatedSprite2D = $CursedPreview
var loop_offset_behavior_script_2: GDScript

func _ready() -> void:
	var suspended = ProfileManager.profiles.get("suspended")
	if Data.technical_values.impulse_progress_continue && ProfileManager.profiles.has("suspended"):
		if !(suspended is ProfileManager.Profile) || !_valid_suspended_data(suspended.data):
			push_warning("Ignoring incompatible suspended progress in Save Game Room.")
			Data.technical_values.impulse_progress_continue = false
		elif suspended.data.get("executed") && !SecretsManager.is_console_enabled():
			Data.technical_values.impulse_progress_continue = false
	super()


func _valid_suspended_data(data: Dictionary) -> bool:
	var saved_profile = data.get("saved_profile")
	if !(saved_profile is String) || saved_profile.is_empty() || saved_profile == "suspended":
		return false
	if !(ProfileManager.profiles.get(saved_profile) is ProfileManager.Profile):
		return false
	if !(data.get("saved_profile_data") is Dictionary) || !Data.valid_saved_values(data.get("saved_values")):
		return false
	if !(data.get("title_prefix") is String) || !(data.get("title_level") is String):
		return false
	var custom = data.get("custom_technical_values", {})
	if !(custom is Dictionary) || !(custom.get("mc_hit_ids", []) is Array):
		return false
	var continues = data.get("remaining_continues", 0)
	if !Data.is_save_integer(continues):
		return false
	var path = data.get("scene")
	if !(path is String) || path.is_empty():
		return false
	var scene_path := Scenes.get_scene_path(path)
	return scene_path.get_extension() in ["tscn", "scn"] && ResourceLoader.exists(scene_path, "PackedScene")


func suspended_game_logic() -> void:
	# Keep fallback changes local to this continue screen.
	profile = ProfileManager.profiles.suspended.data.duplicate(true)
	var character := "Mario" if profile.saved_profile_data.get("mario_forever_expert") else ""
	var state = profile.get("saved_player_state", "small")
	var _suit: PlayerSuit
	if state is String || state is StringName:
		_suit = CharacterManager.get_suit(state, character)
	if !_suit:
		_suit = CharacterManager.get_suit("small", character)
		profile.saved_player_state = "small"
	var frames := SkinsManager.apply_player_skin(_suit) if _suit else null
	if !frames || !frames.has_animation(&"walk"):
		push_warning("Cannot preview suspended player suit in Save Game Room.")
		trigger_pipe()
		return

	var player: Player = Thunder._current_player
	player.no_movement = true
	player.hide()
	# A crossfade transition pauses the tree: open the screen only after it ends.
	await _wait_for_crossfade()
	
	scene = profile.scene
	var label_text: String = profile.title_prefix.replacen("\\n", "
")
	label_text += profile.title_level
	level_label.text = label_text
	
	if profile.saved_profile_data.get("executed"):
		level_label.add_theme_color_override(&"font_color", "#ff6060")
	
	if profile.get(&"advanced_edition"):
		ProfileManager.current_profile.data.advanced_edition = true
	
	var suit_frames: SpriteFrames = frames.duplicate()
	state_preview.sprite_frames = suit_frames
	loop_offset_behavior_script = ByNodeScript.activate_script(
		LoopOffsetBehaviorScript, state_preview, {suit = _suit.name}
	)
	suit_frames.set_animation_loop_mode(&"walk", SpriteFrames.LoopMode.LOOP_LINEAR)
	state_preview.play(&"walk")
	if profile.saved_profile_data.get(&"kevin_mode_enabled"):
		cursed_preview.sprite_frames = suit_frames
		loop_offset_behavior_script_2 = ByNodeScript.activate_script(
			LoopOffsetBehaviorScript, cursed_preview, {suit = _suit.name}
		)
		cursed_preview.visible = true
		cursed_preview.play(&"walk")
		var actual_profile = ProfileManager.profiles.get(profile.get(&"saved_profile"))
		if actual_profile is ProfileManager.Profile && Data.is_save_integer(actual_profile.data.get(&"lives")):
			profile.saved_profile_data.lives = int(actual_profile.data.lives)
			profile.saved_values.lives = int(actual_profile.data.lives)
		if actual_profile is ProfileManager.Profile && Data.is_save_integer(actual_profile.data.get(&"deaths")):
			profile.saved_profile_data.deaths = int(actual_profile.data.deaths)
			profile.saved_values.deaths = int(actual_profile.data.deaths)
			if profile.saved_values.deaths > 0:
				profile.saved_profile_data.died = true
	Scenes.custom_scenes.pause.open_blocked = true
	
	
	animation_player.play(&"init")
	toggle()
