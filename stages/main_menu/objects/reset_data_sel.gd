extends MenuSelection

@onready var window: Window = $Window
@onready var valu: Label = $Value
@onready var confirmation_dialog: ConfirmationDialog = $ConfirmationDialog
@onready var v_box_container: VBoxContainer = $Window/Control/VBoxContainer/VBoxContainer

var _timer: float
var stored_reset_type: String
var ctrl_buttons: Array[Button]
## Focus returning to the game window is ignored until this tick: closing the confirmation dialog
## hands the focus to the game window for a moment, which is not the player leaving.
var _ignore_game_focus_until_msec: int = 0
var _game_focus_time: float = 0.0
const GAME_FOCUS_CLOSE_DELAY := 0.15


func _ready() -> void:
	valu.modulate.a = 0.0
	_template = valu.text
	_update_text()
	SettingsManager.settings_saved.connect(_update_text)
	window.hide()
	window.visibility_changed.connect(_on_window_visibility_changed)
	confirmation_dialog.visibility_changed.connect(_on_confirmation_visibility_changed)
	for i in v_box_container.get_children():
		if !i is Button || !i.visible: continue
		if i is CheckBox: continue
		ctrl_buttons.append(i)
		Thunder._connect(i.pressed, _on_reset_btn_pressed.bind(i.name, i.text))

func _on_reset_btn_pressed(what: String, text: String) -> void:
	if !what: return
	stored_reset_type = what
	confirmation_dialog.dialog_text = "Really %s?" % [text]
	if what in ["Tweaks", "Settings"]:
		confirmation_dialog.dialog_text += "\nThe game will be restarted."
	confirmation_dialog.show()
	var win_scale = SettingsManager.get_ui_scale(confirmation_dialog)
	SettingsManager.scale_window(confirmation_dialog, win_scale)
	# Fit the dialog to its text (the text changes per reset type).
	confirmation_dialog.reset_size()
	confirmation_dialog.move_to_center()
	confirmation_dialog.grab_focus()

func _handle_select(mouse_input: bool = false) -> void:
	super(mouse_input)

	# Keys pressed in the window (Escape / Enter) are global input: the menu must ignore them while it is open.
	_set_menu_focused(false)
	# A minimized window would otherwise stay minimized in the taskbar when shown again.
	window.mode = Window.MODE_WINDOWED
	window.show()
	var win_scale = SettingsManager.get_ui_scale(window)
	SettingsManager.scale_window(window, win_scale)
	window.move_to_center()
	window.grab_focus()

func _physics_process(delta: float) -> void:
	super(delta)
	_watch_game_focus(delta)
	if window.visible || !focused:
		valu.modulate.a = 0
		return
	
	_timer += delta * 10
	valu.modulate.a = min((cos(_timer) / 2.5) + 0.6, 1.0)
	valu.remove_theme_color_override(&"font_color")
	_update_text()

var _template: String
func _update_text() -> void:
	var _events: Array[InputEvent] = InputMap.action_get_events(&"ui_accept")
	var _event: String = "enter"
	var _temp: String
	for i in _events:
		if i is InputEventKey:
			_temp = i.as_text().get_slice(' (', 0)
			#if SettingsManager.device_keyboard:
			_event = _temp
			break
		#elif i is InputEventJoypadButton:
		#	_temp = "Joy " + str(i.button_index)
		if _temp: _event = _temp
	
	valu.text = _template % [_event]


func _on_checkbox_toggled(toggled_on: bool) -> void:
	for i in ctrl_buttons:
		i.disabled = !toggled_on


## The game window kept the focus (the player went back to the game): close the reset window
## (and a pending confirmation) so the menu gets the control back instead of staying blocked
## behind the game. Short focus blips (closing the confirmation dialog) are ignored:
## the game window must stay focused for a while while no reset window has the focus.
func _watch_game_focus(delta: float) -> void:
	if !window.visible:
		_game_focus_time = 0.0
		return
	var root: Window = get_tree().root
	var reset_has_focus: bool = window.has_focus() || confirmation_dialog.has_focus() || confirmation_dialog.visible
	if reset_has_focus || !root.has_focus() || Time.get_ticks_msec() < _ignore_game_focus_until_msec:
		_game_focus_time = 0.0
		return
	_game_focus_time += delta
	if _game_focus_time < GAME_FOCUS_CLOSE_DELAY:
		return
	_game_focus_time = 0.0
	confirmation_dialog.hide()
	stored_reset_type = ""
	window.hide()


func _on_confirmation_visibility_changed() -> void:
	_ignore_game_focus_until_msec = Time.get_ticks_msec() + 500


func _on_close_btn_pressed() -> void:
	window.hide()
	Thunder.get_tree().root.grab_focus()


func _on_confirmation_dialog_confirmed() -> void:
	window.grab_focus.call_deferred()
	var path: String
	match stored_reset_type:
		"SavePipes":
			for i in ProfileManager.profiles.keys():
				ProfileManager.delete_profile(i)
			ProfileManager.profiles = {}
			SecretsManager.notify("All save profiles deleted")
		"Achievements":
			path = "user://achievements.thss"
			var err := OS.move_to_trash(ProjectSettings.globalize_path(path))
			if err != OK:
				SecretsManager.notify_error("File does not exist")
			else:
				SecretsManager.secrets = {}
				SettingsManager.set_tweak("console_enabled", false)
				if Console.is_visible():
					Console.hide()
				SecretsManager.notify("Achievements have been reset")
		"Tweaks":
			path = "user://tweaks.thss"
			var err := OS.move_to_trash(ProjectSettings.globalize_path(path))
			if err != OK:
				SecretsManager.notify_error("File does not exist")
			else:
				await get_tree().physics_frame
				SettingsManager.restart_application.call_deferred(false)
		"Settings":
			path = "user://settings.thss"
			var err := OS.move_to_trash(ProjectSettings.globalize_path(path))
			if err != OK:
				SecretsManager.notify_error("File does not exist")
			else:
				await get_tree().physics_frame
				SettingsManager.restart_application.call_deferred(false)
		"Minix":
			path = "user://minigames.thss"
			var err := OS.move_to_trash(ProjectSettings.globalize_path(path))
			if err != OK:
				SecretsManager.notify_error("File does not exist")
			else:
				SecretsManager.notify("Minix scores have been reset")
			
	stored_reset_type = ""


func _on_confirmation_dialog_canceled() -> void:
	confirmation_dialog.hide()
	window.grab_focus()
	stored_reset_type = ""
	# The OS may hand the focus to the game window first: take it back a few times.
	for delay in [0.05, 0.2]:
		await get_tree().create_timer(delay, true, false, true).timeout
		if window.visible && is_inside_tree():
			window.grab_focus()


func _set_menu_focused(value: bool) -> void:
	var menu: Node = get_parent()
	if is_instance_valid(menu) && "focused" in menu:
		menu.focused = value


## The menu gets the input back only after the key that closed the window has been released for a few frames,
## otherwise the same Escape / Enter press would also act on the tweaks screen.
func _on_window_visibility_changed() -> void:
	if window.visible:
		return
	for i in 3:
		await get_tree().physics_frame
	if !window.visible && is_inside_tree():
		_set_menu_focused(true)
