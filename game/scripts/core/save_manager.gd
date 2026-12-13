class_name SaveManager
extends RefCounted

const _GameState := preload("res://scripts/core/game_state.gd")

const DEFAULT_SAVE_PATH := "user://save_slot_0.json"
const SAVE_SALT := "pocket_horizons_v3_sig"
const MAX_PLAUSIBLE_GOLD := 10000000


static func _canonical_json(val: Variant) -> String:
	if val is Dictionary:
		var d: Dictionary = val
		var keys := d.keys()
		keys.sort()
		var parts: PackedStringArray = []
		for k in keys:
			if String(k) == "_sig":
				continue
			parts.append("%s:%s" % [JSON.stringify(String(k)), _canonical_json(d[k])])
		return "{" + ",".join(parts) + "}"
	if val is Array:
		var arr: Array = val
		var parts: PackedStringArray = []
		for item in arr:
			parts.append(_canonical_json(item))
		return "[" + ",".join(parts) + "]"
	if val is int or val is float:
		return String.num(float(val), 4)
	return JSON.stringify(val)


static func compute_signature(payload: Dictionary) -> String:
	var json_str := _canonical_json(payload)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update((json_str + SAVE_SALT).to_utf8_buffer())
	return ctx.finish().hex_encode()


static func is_plausible_raw(data: Dictionary) -> bool:
	var raw_gold := int(data.get("gold", 0))
	if raw_gold < 0 or raw_gold > MAX_PLAUSIBLE_GOLD:
		return false
	if float(data.get("distance_sailed", 0.0)) < 0.0:
		return false
	if int(data.get("contracts_completed", 0)) < 0:
		return false
	if int(data.get("best_single_profit", 0)) < 0:
		return false
	if int(data.get("guild_rep", 0)) < 0 or int(data.get("fame", 0)) < 0:
		return false
	if float(data.get("provisions", 0.0)) < 0.0:
		return false
	var raw_fleet: Variant = data.get("fleet", [])
	if raw_fleet is Array and (raw_fleet as Array).size() > 4:
		return false
	return true


static func save_game(state: _GameState, path: String = DEFAULT_SAVE_PATH) -> bool:
	if state == null:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: failed to open %s for write (err=%d)" % [path, FileAccess.get_open_error()])
		return false
	var payload := state.serialize()
	payload["_sig"] = compute_signature(payload)
	file.store_string(JSON.stringify(payload, "\t"))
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

	var data: Dictionary = parsed
	var sig_valid := true
	var saved_sig := String(data.get("_sig", ""))
	if saved_sig.is_empty():
		if int(data.get("save_version", 1)) >= 3:
			sig_valid = false
	elif saved_sig != compute_signature(data):
		sig_valid = false

	var plausible := is_plausible_raw(data)
	state.deserialize(data)
	if not sig_valid or not plausible:
		state.save_flagged_local_only = true
	return true
