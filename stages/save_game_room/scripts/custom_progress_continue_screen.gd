extends "res://engine/components/progress_continue/scripts/progress_continue_screen.gd"

@onready var cursed_preview: AnimatedSprite2D = $CursedPreview
var loop_offset_behavior_script_2: GDScript

func _ready() -> void:
	if ProfileManager.profiles.has("suspended") && ProfileManager.profiles.suspended.get("executed"):
		if !SecretsManager.is_console_enabled():
			animation_player.play(&"init")
			trigger_pipe()
			Data.technical_values.impulse_progress_continue = false
			return
	super()


func suspended_game_logic() -> void:
	var player: Player = Thunder._current_player
	player.no_movement = true
	player.hide()
	# A crossfade transition pauses the tree: open the screen only after it ends.
	await _wait_for_crossfade()
	
	profile = ProfileManager.profiles.suspended.data
	scene = profile.scene
	var label_text: String = profile.title_prefix.replacen("\\n", "
")
	label_text += profile.title_level
	level_label.text = label_text
	
	if profile.saved_profile_data.get("executed"):
		level_label.add_theme_color_override(&"font_color", "#ff6060")
	
	if profile.get(&"advanced_edition"):
		ProfileManager.current_profile.data.advanced_edition = true
	
	var saved_player_state = profile.get(&"saved_player_state", "small")
	var _suit: PlayerSuit = CharacterManager.get_suit(
		saved_player_state,
		"Mario" if !!profile.get("saved_profile_data").get("mario_forever_expert") else ""
	)
	var suit_frames: SpriteFrames = SkinsManager.apply_player_skin(_suit).duplicate()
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
		if actual_profile && actual_profile.data.get(&"lives"):
			profile.saved_profile_data.lives = actual_profile.data.lives
			profile.saved_values.lives = actual_profile.data.lives
		if actual_profile && actual_profile.data.get(&"deaths"):
			profile.saved_profile_data.deaths = actual_profile.data.deaths
			profile.saved_values.deaths = actual_profile.data.deaths
			profile.saved_profile_data.died = true
	Scenes.custom_scenes.pause.open_blocked = true
	
	
	animation_player.play(&"init")
	toggle()
