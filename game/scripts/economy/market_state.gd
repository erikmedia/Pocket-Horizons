class_name MarketState
extends RefCounted

const Pricing := preload("res://scripts/economy/market_pricing.gd")

const DEFAULT_INDEX := 1.0
const CRAVINGS_PER_PORT := 3
const CRAVING_REROLL_DAYS := 5
const CRAVING_BONUS_MIN := 0.25
const CRAVING_BONUS_MAX := 0.50

var market_indices: Dictionary = {}
var cravings: Dictionary = {}
var _days_since_craving_roll: int = 0


func get_index(port_id: String, good_id: String) -> float:
	if not market_indices.has(port_id):
		return DEFAULT_INDEX
	var port_map: Dictionary = market_indices[port_id]
	return float(port_map.get(good_id, DEFAULT_INDEX))


func record_sale(port_id: String, good_id: String, crates: int) -> void:
	if crates <= 0:
		return
	var current := get_index(port_id, good_id)
	var updated := Pricing.apply_sell_saturation(current, crates)
	_set_index(port_id, good_id, updated)


func record_purchase(port_id: String, good_id: String, crates: int) -> void:
	if crates <= 0:
		return
	var current := get_index(port_id, good_id)
	var updated := Pricing.apply_buy_scarcity(current, crates)
	_set_index(port_id, good_id, updated)


func advance_days(days: int, all_good_ids: Array[String], rng: RandomNumberGenerator = null) -> void:
	if days <= 0:
		return

	var empty_ports: Array[String] = []
	for port_id in market_indices.keys():
		var port_map: Dictionary = market_indices[port_id]
		var recovered_goods: Array[String] = []
		for good_id in port_map.keys():
			var idx := float(port_map[good_id])
			if is_equal_approx(idx, DEFAULT_INDEX):
				recovered_goods.append(good_id)
				continue
			var next_idx := Pricing.recover_index(idx, float(days))
			if absf(next_idx - DEFAULT_INDEX) < 0.0001:
				recovered_goods.append(good_id)
			else:
				port_map[good_id] = next_idx
		for good_id in recovered_goods:
			port_map.erase(good_id)
		if port_map.is_empty():
			empty_ports.append(port_id)

	for port_id in empty_ports:
		market_indices.erase(port_id)

	_days_since_craving_roll += days
	if _days_since_craving_roll >= CRAVING_REROLL_DAYS:
		_days_since_craving_roll %= CRAVING_REROLL_DAYS
		if not all_good_ids.is_empty():
			var active_rng := _resolve_rng(rng)
			for port_id in cravings.keys():
				roll_cravings_for_port(String(port_id), all_good_ids, active_rng)


func roll_cravings_for_port(port_id: String, all_good_ids: Array[String], rng: RandomNumberGenerator = null) -> void:
	var list: Array[Dictionary] = []
	if all_good_ids.is_empty():
		cravings[port_id] = list
		return

	var active_rng := _resolve_rng(rng)
	var pool: Array[String] = all_good_ids.duplicate()
	var count := mini(CRAVINGS_PER_PORT, pool.size())

	for _i in range(count):
		var pick_idx := active_rng.randi_range(0, pool.size() - 1)
		var good_id := pool[pick_idx]
		pool.remove_at(pick_idx)
		var bonus := snappedf(active_rng.randf_range(CRAVING_BONUS_MIN, CRAVING_BONUS_MAX), 0.01)
		list.append({
			"good_id": good_id,
			"bonus": bonus,
		})

	cravings[port_id] = list


func get_cravings(port_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not cravings.has(port_id):
		return result
	var raw_list: Array = cravings[port_id]
	for entry in raw_list:
		if entry is Dictionary:
			result.append(entry.duplicate())
	return result


func get_craving_bonus(port_id: String, good_id: String) -> float:
	if not cravings.has(port_id):
		return 0.0
	var raw_list: Array = cravings[port_id]
	for entry in raw_list:
		if entry is Dictionary and String(entry.get("good_id", "")) == good_id:
			return float(entry.get("bonus", 0.0))
	return 0.0


func serialize() -> Dictionary:
	return {
		"market_indices": market_indices.duplicate(true),
		"cravings": cravings.duplicate(true),
		"days_since_craving_roll": _days_since_craving_roll,
	}


func deserialize(data: Dictionary) -> void:
	market_indices.clear()
	cravings.clear()
	_days_since_craving_roll = int(data.get("days_since_craving_roll", 0))

	var raw_indices: Variant = data.get("market_indices", {})
	if raw_indices is Dictionary:
		for port_id in raw_indices.keys():
			var raw_port_map: Variant = raw_indices[port_id]
			if raw_port_map is Dictionary:
				var clean_map: Dictionary = {}
				for good_id in raw_port_map.keys():
					clean_map[String(good_id)] = float(raw_port_map[good_id])
				market_indices[String(port_id)] = clean_map

	var raw_cravings: Variant = data.get("cravings", {})
	if raw_cravings is Dictionary:
		for port_id in raw_cravings.keys():
			var raw_list: Variant = raw_cravings[port_id]
			if raw_list is Array:
				var typed_list: Array[Dictionary] = []
				for entry in raw_list:
					if entry is Dictionary:
						typed_list.append({
							"good_id": String(entry.get("good_id", "")),
							"bonus": float(entry.get("bonus", 0.0)),
						})
				cravings[String(port_id)] = typed_list


func _set_index(port_id: String, good_id: String, value: float) -> void:
	if not market_indices.has(port_id):
		market_indices[port_id] = {}
	var port_map: Dictionary = market_indices[port_id]
	port_map[good_id] = value


func _resolve_rng(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	if rng != null:
		return rng
	var local_rng := RandomNumberGenerator.new()
	local_rng.randomize()
	return local_rng
