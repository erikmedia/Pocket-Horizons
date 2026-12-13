class_name GameState
extends RefCounted

const _ShipCatalog := preload("res://scripts/sailing/ship_catalog.gd")
const _MarketState := preload("res://scripts/economy/market_state.gd")
const _SailingMath := preload("res://scripts/sailing/sailing_math.gd")

const MAX_FLEET_SIZE := 4

var save_version: int = 1
var is_classic_mode: bool = false
var gold: int = 250
var fleet: Array[Dictionary] = []
var cargo: Dictionary = {}
var provisions: float = 40.0
var max_provisions: float = 40.0
var current_port_id: String = "lisbon"
var discovered_ports: Array[String] = ["lisbon"]
var day: int = 1
var day_progress: float = 0.0
var ship_pos_x: float = 0.0
var ship_pos_z: float = 0.0
var has_saved_ship_pos: bool = false
var market_state: _MarketState


func _init() -> void:
	fleet = [{"ship_id": "ship_hansa_cog", "crew": 8}]
	market_state = _MarketState.new()


func get_total_cargo_capacity() -> int:
	var total := 0
	for entry in fleet:
		var ship_id := String(entry.get("ship_id", ""))
		var ship := _ShipCatalog.get_ship(ship_id)
		total += int(ship.get("cargo_capacity", 0))
	return total


func get_used_cargo() -> int:
	var used := 0
	for qty in cargo.values():
		used += int(qty)
	return used


func get_free_cargo() -> int:
	return maxi(0, get_total_cargo_capacity() - get_used_cargo())


func add_cargo(good_id: String, qty: int) -> int:
	if good_id.is_empty() or qty <= 0:
		return 0
	var added := mini(qty, get_free_cargo())
	if added > 0:
		cargo[good_id] = int(cargo.get(good_id, 0)) + added
	return added


func remove_cargo(good_id: String, qty: int) -> int:
	if good_id.is_empty() or qty <= 0 or not cargo.has(good_id):
		return 0
	var owned := int(cargo.get(good_id, 0))
	var removed := mini(qty, owned)
	var remaining := owned - removed
	if remaining <= 0:
		cargo.erase(good_id)
	else:
		cargo[good_id] = remaining
	return removed


func get_total_crew() -> int:
	var total := 0
	for entry in fleet:
		total += maxi(0, int(entry.get("crew", 0)))
	return total


func has_oar_ship() -> bool:
	for entry in fleet:
		var ship_id := String(entry.get("ship_id", ""))
		var ship := _ShipCatalog.get_ship(ship_id)
		if not ship.is_empty() and int(ship.get("propulsion", -1)) == _SailingMath.PropulsionType.OAR:
			return true
	return false


func discover_port(port_id: String) -> bool:
	if port_id.is_empty() or discovered_ports.has(port_id):
		return false
	discovered_ports.append(port_id)
	return true


func check_cozy_bailout() -> bool:
	if not is_classic_mode and gold <= 0 and fleet.size() <= 1 and get_used_cargo() == 0:
		gold = 100
		fleet = [{"ship_id": "ship_balsa", "crew": 4}]
		provisions = max_provisions
		return true
	return false


func serialize() -> Dictionary:
	var serialized_fleet: Array[Dictionary] = []
	for entry in fleet:
		serialized_fleet.append({
			"ship_id": String(entry.get("ship_id", "")),
			"crew": int(entry.get("crew", 0)),
		})

	return {
		"save_version": save_version,
		"is_classic_mode": is_classic_mode,
		"gold": gold,
		"fleet": serialized_fleet,
		"cargo": cargo.duplicate(),
		"provisions": provisions,
		"max_provisions": max_provisions,
		"current_port_id": current_port_id,
		"discovered_ports": discovered_ports.duplicate(),
		"day": day,
		"day_progress": day_progress,
		"ship_pos_x": ship_pos_x,
		"ship_pos_z": ship_pos_z,
		"has_saved_ship_pos": has_saved_ship_pos,
		"market_state": market_state.serialize() if market_state != null else {},
	}


func deserialize(data: Dictionary) -> void:
	save_version = int(data.get("save_version", 1))
	is_classic_mode = bool(data.get("is_classic_mode", false))
	gold = int(data.get("gold", 250))

	var raw_fleet: Variant = data.get("fleet", [])
	if raw_fleet is Array:
		var loaded_fleet: Array[Dictionary] = []
		for entry in raw_fleet:
			if loaded_fleet.size() >= MAX_FLEET_SIZE:
				break
			if entry is Dictionary:
				var ship_id := String(entry.get("ship_id", ""))
				if not ship_id.is_empty() and not _ShipCatalog.get_ship(ship_id).is_empty():
					loaded_fleet.append({
						"ship_id": ship_id,
						"crew": maxi(0, int(entry.get("crew", 0))),
					})
		if loaded_fleet.is_empty():
			loaded_fleet.append({"ship_id": "ship_hansa_cog", "crew": 8})
		fleet = loaded_fleet

	day = maxi(1, int(data.get("day", 1)))
	day_progress = clampf(float(data.get("day_progress", 0.0)), 0.0, 0.9999)
	ship_pos_x = float(data.get("ship_pos_x", 0.0))
	ship_pos_z = float(data.get("ship_pos_z", 0.0))
	has_saved_ship_pos = bool(data.get("has_saved_ship_pos", false))

	cargo.clear()
	var raw_cargo: Variant = data.get("cargo", {})
	if raw_cargo is Dictionary:
		for good_id in raw_cargo.keys():
			var qty := int(raw_cargo[good_id])
			if qty > 0:
				cargo[String(good_id)] = qty

	max_provisions = maxf(1.0, float(data.get("max_provisions", 40.0)))
	provisions = clampf(float(data.get("provisions", max_provisions)), 0.0, max_provisions)
	current_port_id = String(data.get("current_port_id", "lisbon"))

	discovered_ports.clear()
	var raw_ports: Variant = data.get("discovered_ports", ["lisbon"])
	if raw_ports is Array:
		for port_id in raw_ports:
			var clean_id := String(port_id)
			if not clean_id.is_empty() and not discovered_ports.has(clean_id):
				discovered_ports.append(clean_id)
	if not current_port_id.is_empty() and not discovered_ports.has(current_port_id):
		discovered_ports.append(current_port_id)

	if market_state == null:
		market_state = _MarketState.new()
	var raw_market: Variant = data.get("market_state", {})
	if raw_market is Dictionary:
		market_state.deserialize(raw_market)
