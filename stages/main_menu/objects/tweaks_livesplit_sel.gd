extends MenuSelection

#@onready var valu = get_node_or_null(^"Value")
#var _timer: float

@onready var window: Window = $Window
@onready var _split_on = %split_on
@onready var _start_on = %start_on
@onready var _reset_on = %reset_on
@onready var config = Thunder.autosplitter.config.duplicate(true)

var _game_focus_time: float = 0.0
const GAME_FOCUS_CLOSE_DELAY := 0.15

#func _physics_process(delta: float) -> void:
	#super(delta)
	#if !valu:
		#return
	#if focused:
		#_timer += delta * 10
		#valu.modulate.a = min((cos(_timer) / 2.5) + 0.6, 1.0)
	#else:
		#valu.modulate.a = 0.0

func _ready() -> void:
	update_checkboxes()
	window.visibility_changed.connect(_on_window_visibility_changed)
	window.window_input.connect(_on_window_input)


## Escape is eaten by an open tooltip (it only closes the tooltip, which then shows up again while the
## mouse stays over the control), so the window never reaches the Cancel button shortcut.
## `window_input` is emitted before the GUI (and the tooltip) sees the event.
func _on_window_input(event: InputEvent) -> void:
	if !window.visible: return
	if event.is_action_pressed(&"ui_cancel"):
		window.set_input_as_handled()
		_on_window_close_requested()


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


## The game window kept the focus (the player went back to the game): close the settings window
## (discarding unsaved changes, like Cancel) so the menu gets the control back instead of staying
## blocked behind the game. Short focus blips are ignored: the game window must stay focused for a while.
func _watch_game_focus(delta: float) -> void:
	if !window.visible:
		_game_focus_time = 0.0
		return
	if window.has_focus() || !get_tree().root.has_focus():
		_game_focus_time = 0.0
		return
	_game_focus_time += delta
	if _game_focus_time < GAME_FOCUS_CLOSE_DELAY:
		return
	_game_focus_time = 0.0
	_on_window_close_requested()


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

func update_checkboxes() -> void:
	%cb_enabled.button_pressed = bool(config.get("enabled", false))
	%cb_pause_load.button_pressed = bool(config.get("pause_on_loading", true))
	%cb_restart.button_pressed = bool(config.get("restart_hotkey", false))
	for i in _split_on.get_children():
		if !i is CheckBox: continue
		i.button_pressed = config.split_on.has(i.name)
	for i in _start_on.get_children():
		if !i is CheckBox: continue
		i.button_pressed = config.start_on.has(i.name)
	for i in _reset_on.get_children():
		if !i is CheckBox: continue
		i.button_pressed = config.reset_on.has(i.name)

func save_checkboxes() -> void:
	config.enabled = %cb_enabled.button_pressed
	config.pause_on_loading = %cb_pause_load.button_pressed
	config.restart_hotkey = %cb_restart.button_pressed
	config.split_on = []
	for i in _split_on.get_children():
		if !i is CheckBox: continue
		if i.button_pressed:
			config.split_on.append(i.name)
	config.start_on = []
	for i in _start_on.get_children():
		if !i is CheckBox: continue
		if i.button_pressed:
			config.start_on.append(i.name)
	config.reset_on = []
	for i in _reset_on.get_children():
		if !i is CheckBox: continue
		if i.button_pressed:
			config.reset_on.append(i.name)

func _on_window_close_requested() -> void:
	config = Thunder.autosplitter.config.duplicate(true)
	update_checkboxes()
	window.hide()


func _on_apply_btn_pressed() -> void:
	save_checkboxes()
	Thunder.autosplitter.config = config
	Thunder.autosplitter.save_config()
	window.hide()
	if config.enabled:
		_on_reconnect_pressed()


func _on_reconnect_pressed() -> void:
	Thunder.autosplitter.ws.poll()
	var state = Thunder.autosplitter.ws.get_ready_state()
	if state != WebSocketPeer.STATE_OPEN:
		Thunder.autosplitter.has_closed = false
		Thunder.autosplitter.has_connected = false
		var err = Thunder.autosplitter.connect_websocket()
		if err: print(err)
