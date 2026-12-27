extends Node

const score_path: String = "user://minigames.thss"

@export var load_values_on_start: bool = true

var default_score_values: Dictionary = {
	_default = {
		last = 0,
		best = 0
	},
	settings = {
		minix_music = -1
	}
}
var score_values: Dictionary = default_score_values.duplicate(true)
var _save_blocked := false

@onready var node_2d: Node2D = $"../START/Node2D"
var leaderboard_client: LeaderboardSession

signal score_loaded
signal score_saved


func _enter_tree() -> void:
	_ensure_leaderboard_client()
	Thunder._connect(Data.score_added_arg, _on_score_added)


func _exit_tree() -> void:
	Thunder._disconnect(Data.score_added_arg, _on_score_added)


func _ensure_leaderboard_client() -> void:
	var _override_path = OS.get_executable_path().get_base_dir().path_join("override.cfg")
	if FileAccess.file_exists(_override_path):
		print(_override_path)
		return
	if is_instance_valid(leaderboard_client):
		return
	if !ClassDB.class_exists(&"LeaderboardClient"):
		print("[Minix Score Manager] Failed to load library!")
		return
	leaderboard_client = LeaderboardSession.new()
	add_child(leaderboard_client)


func _ready() -> void:
	Thunder._connect(score_loaded, _on_score_loaded)
	Thunder._connect(score_saved, _on_score_loaded)
	if load_values_on_start:
		load_score()


func load_score() -> void:
	var path: String = score_path
	if !FileAccess.file_exists(path):
		print("[Minix Score Manager] No saved scores.")
		return

	var data: String = FileAccess.get_file_as_string(path)
	var json := JSON.new()
	var dict = json.data if json.parse(data) == OK else null

	_save_blocked = !(dict is Dictionary)
	if _save_blocked:
		printerr("[Minix Score Manager] Invalid saved scores. Keeping the original file.")
		if dict == null && DisplayServer.get_name() != "headless":
			OS.alert("Failed to load saved score_values " + name, "Can't load save file!")
		return

	if !(dict.get("settings") is Dictionary):
		dict.settings = score_values.settings.duplicate(false)
	else:
		for key in score_values.settings.keys():
			if key in dict.settings: continue
			dict.settings[key] = score_values.settings[key]
	var music = dict.settings.minix_music
	dict.settings.minix_music = int(music) if Data.is_save_integer(music) else -1
	for key in dict:
		if !key.begins_with("minix_") && key != "_default":
			continue
		var row = dict[key]
		if !(row is Dictionary):
			printerr("[Minix Score Manager] Invalid saved score: ", key)
			dict[key] = default_score_values._default.duplicate()
			continue
		row.last = int(row.last) if Data.is_save_integer(row.get("last")) else 0
		row.best = int(row.best) if Data.is_save_integer(row.get("best")) else row.last
	score_values = dict
	score_loaded.emit()
	print("[Minix Score Manager] Loaded scores from file.")


func save_score(score: int, key: String) -> void:
	if !key in score_values:
		score_values[key] = default_score_values._default.duplicate(true)

	if score > score_values[key].best:
		score_values[key].best = score
	score_values[key].last = score

	if _write_scores():
		score_saved.emit()


func save_settings() -> void:
	_write_scores()


func _write_scores() -> bool:
	if _save_blocked:
		return false
	var data = JSON.stringify(score_values)
	var file: FileAccess = FileAccess.open(score_path, FileAccess.WRITE)
	if !file:
		printerr("[Minix Score Manager] Failed to open saved scores for writing.")
		return false
	file.store_string(data)
	file.close()
	return true


func _on_score_loaded() -> void:
	await get_tree().physics_frame
	var map_count: int = len(node_2d.map_paths)
	var _achievement_get: int = 0

	for i in map_count:
		var minix_name: String = "minix_" + node_2d.map_names[i]
		if score_values.has(minix_name) && score_values[minix_name].get("best") >= 100000:
			_achievement_get += 1
	print("Enough points gained for achievement: %d / %d" % [_achievement_get, map_count])

	if _achievement_get == map_count:
		if Thunder.autosplitter.can_split_on("achievement_mfce") && !SecretsManager.has_secret("100000 points in minix maps"):
			Thunder.autosplitter.split("MFCE Achievement")
		SecretsManager.set_secret("100000 points in minix maps", true, true)


func _on_score_added(scr: int) -> void:
	if leaderboard_client:
		leaderboard_client.track_score_added(scr)


func _on_godlike_added(godlikes: int) -> void:
	if leaderboard_client:
		leaderboard_client.track_godlikes(godlikes)


## Only this scene's session talks to its UI. The native node can outlive both.
class LeaderboardSession extends Node:
	signal online_checked(online: bool)
	signal records_loaded(ok: bool, code: int, payload: Dictionary)
	signal submit_finished(ok: bool, code: int, body: String)

	static var _timestamp_pattern := RegEx.create_from_string(
		r"^([0-9]{4})-(0[1-9]|1[0-2])-([0-9]{2})T([01][0-9]|2[0-3]):[0-5][0-9]:[0-5][0-9](\.[0-9]+)?Z?$"
	)

	var _client
	var _pending := false
	var _round_started := false
	var version: int:
		set(value): _client.version = value
		get: return _client.version
	var game: String:
		set(value): _client.game = value
		get: return _client.game

	func _enter_tree() -> void:
		_client = ClassDB.instantiate(&"LeaderboardClient")
		_client.name = &"LeaderboardClient"
		_client.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_client)
		_client.online_checked.connect(online_checked.emit)
		_client.records_loaded.connect(_on_records_loaded)
		_client.submit_finished.connect(_on_submit_finished)

	func _exit_tree() -> void:
		_client.online_checked.disconnect(online_checked.emit)
		_client.records_loaded.disconnect(_on_records_loaded)
		_client.submit_finished.disconnect(_on_submit_finished)
		if _pending:
			# The native timer uses scaled time and can start after hashing.
			# Only the native completion is a safe lifetime boundary.
			_client.submit_finished.connect(_client.queue_free.unbind(3), CONNECT_ONE_SHOT)
		else:
			_client.queue_free()
		_client = null
		_pending = false
		_round_started = false

	func reset_integrity() -> void:
		_client.reset_integrity()
		_round_started = true

	func track_score_added(amount: int) -> void:
		_client.track_score_added(amount)

	func track_godlikes(count: int) -> void:
		_client.track_godlikes(count)

	func track_time(seconds: int) -> void:
		_client.track_time(seconds)

	func check_online() -> void:
		_park_client()
		_client.check_online()

	func fetch_records(page: int, limit: int, map_name: String) -> void:
		_park_client()
		_client.fetch_records(page, limit, map_name)

	# Reparent before the first request. Leaving the tree mid-request would
	# cancel HTTP, and by _exit_tree the parent can no longer remove children.
	func _park_client() -> void:
		if _client.get_parent() == self:
			_client.reparent(get_tree().root)

	func is_submit_pending() -> bool:
		return _pending

	func submit_record(score: int, godlikes: int, seconds: int, map_name: String, username: String) -> bool:
		if _pending || !_round_started || !is_inside_tree():
			return false
		_park_client()
		_pending = true
		_client.submit_record(score, godlikes, seconds, map_name, username)
		return true

	func _on_submit_finished(ok, code, body) -> void:
		if !_pending:
			return
		_pending = false
		if ok is bool && _is_count(code) && body is String:
			submit_finished.emit(ok, int(code), body)
		else:
			submit_finished.emit(false, 0, "")

	func _on_records_loaded(ok, code, payload) -> void:
		if _is_count(code) && code != 200:
			records_loaded.emit(false, int(code), {})
			return
		if !_is_count(code) || !ok is bool || !ok || !payload is Dictionary:
			records_loaded.emit(false, 0, {})
			return
		var pages = payload.get("totalPages", 0)
		var rows = payload.get("records", [])
		if !_is_count(pages) || pages > 2_147_483_647 || !rows is Array || rows.size() > 100:
			records_loaded.emit(false, 0, {})
			return
		var records: Array[Dictionary] = []
		for row in rows:
			# Reject a malformed page as a unit so ranks never shift.
			if !_valid_row(row):
				records_loaded.emit(false, 0, {})
				return
			var record: Dictionary = row.duplicate()
			for key in ["score", "godlikes", "time"]:
				record[key] = int(row[key])
			records.append(record)
		records_loaded.emit(true, 200, {"totalPages": int(pages), "records": records})

	static func _is_count(value) -> bool:
		return Data.is_save_integer(value) && value >= 0

	static func _valid_row(row) -> bool:
		if !row is Dictionary || !row.get("user") is Dictionary:
			return false
		if !row.user.get("username") is String || !row.get("map") is String:
			return false
		for key in ["score", "godlikes", "time"]:
			if !_is_count(row.get(key)):
				return false
		return _valid_timestamp(row.get("createdAt"))

	static func _valid_timestamp(value) -> bool:
		if !value is String:
			return false
		var date := _timestamp_pattern.search(value)
		if !date:
			return false
		var year := date.get_string(1).to_int()
		var month := date.get_string(2).to_int()
		var day := date.get_string(3).to_int()
		var leap := year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
		var days := [31, 29 if leap else 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
		return day > 0 && day <= days[month - 1]
