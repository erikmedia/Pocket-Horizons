class_name SaveManager
extends RefCounted

const _GameState := preload("res://scripts/core/game_state.gd")

const DEFAULT_SAVE_PATH := "user://save_slot_0.json"


static func save_game(state: _GameState, path: String = DEFAULT_SAVE_PATH) -> bool:
	if state == null:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: failed to open %s for write (err=%d)" % [path, FileAccess.get_open_error()])
		return false
	file.store_string(JSON.stringify(state.serialize(), "\t"))
	file.close()
	return true


static func load_game(state: _GameState, path: String = DEFAULT_SAVE_PATH) -> bool:
	if state == null or not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return false
	state.deserialize(parsed)
	return true
