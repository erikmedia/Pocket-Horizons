class_name GameState
extends RefCounted

const _ShipCatalog := preload("res://scripts/sailing/ship_catalog.gd")
const _MarketState := preload("res://scripts/economy/market_state.gd")
const _SailingMath := preload("res://scripts/sailing/sailing_math.gd")

const MAX_FLEET_SIZE := 4
const CURRENT_SAVE_VERSION := 3
const VALID_HOME_PORTS := ["lisbon", "seville", "venice"]
const UPGRADE_SLOTS := ["hull", "rig", "hold", "armament"]

var save_version: int = CURRENT_SAVE_VERSION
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

# Phase 3 fields
var home_port_id: String = "lisbon"
var guild_rep: int = 0
var fame: int = 0
var active_contracts: Array[Dictionary] = []
var home_buildings: Dictionary = {"warehouse": 1, "drydock": 1, "monuments": 0}
var warehouse_cargo: Dictionary = {}
var port_stars: Dictionary = {}
var atlas_stickers: Array[String] = []
var discovered_secrets: Array[String] = []
var fog_chunks: Dictionary = {}

# Phase 4 fields
var encounters_enabled: bool = true
var distance_sailed: float = 0.0
var contracts_completed: int = 0
var best_single_profit: int = 0
var tutorial_completed: bool = false
var save_flagged_local_only: bool = false
var ads_watched_today: int = 0
var ads_last_day: int = 1


static func _default_upgrades() -> Dictionary:
	return {"hull": 1, "rig": 1, "hold": 1, "armament": 1}


static func _sanitize_upgrades(raw: Variant) -> Dictionary:
	var result := _default_upgrades()
	if raw is Dictionary:
		for slot in UPGRADE_SLOTS:
			result[slot] = clampi(int(raw.get(slot, 1)), 1, 5)
	return result


func _init() -> void:
	fleet = [{"ship_id": "ship_hansa_cog", "crew": 8, "upgrades": _default_upgrades()}]
	market_state = _MarketState.new()


func get_total_cargo_capacity() -> int:
	var total := 0
	for entry in fleet:
		var ship_id := String(entry.get("ship_id", ""))
		var ship := _ShipCatalog.get_ship(ship_id)
		var base_cap := int(ship.get("cargo_capacity", 0))
		var upgrades: Variant = entry.get("upgrades", {})
		var hold_lv := 1
		if upgrades is Dictionary:
			hold_lv = clampi(int(upgrades.get("hold", 1)), 1, 5)
		var bonus_mult := 1.0 + 0.15 * float(hold_lv - 1)
		total += roundi(float(base_cap) * bonus_mult)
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
		fleet = [{"ship_id": "ship_balsa", "crew": 4, "upgrades": _default_upgrades()}]
		provisions = max_provisions
		return true
	return false


func serialize() -> Dictionary:
	var serialized_fleet: Array[Dictionary] = []
	for entry in fleet:
		serialized_fleet.append({
			"ship_id": String(entry.get("ship_id", "")),
			"crew": int(entry.get("crew", 0)),
			"upgrades": _sanitize_upgrades(entry.get("upgrades", {})),
		})

	var serialized_contracts: Array[Dictionary] = []
	for contract in active_contracts:
		serialized_contracts.append(contract.duplicate(true))

	return {
		"save_version": CURRENT_SAVE_VERSION,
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
		"home_port_id": home_port_id,
		"guild_rep": guild_rep,
		"fame": fame,
		"active_contracts": serialized_contracts,
		"home_buildings": home_buildings.duplicate(),
		"warehouse_cargo": warehouse_cargo.duplicate(),
		"port_stars": port_stars.duplicate(),
		"atlas_stickers": atlas_stickers.duplicate(),
		"discovered_secrets": discovered_secrets.duplicate(),
		"fog_chunks": fog_chunks.duplicate(),
		"encounters_enabled": encounters_enabled,
		"distance_sailed": distance_sailed,
		"contracts_completed": contracts_completed,
		"best_single_profit": best_single_profit,
		"tutorial_completed": tutorial_completed,
		"save_flagged_local_only": save_flagged_local_only,
		"ads_watched_today": ads_watched_today,
		"ads_last_day": ads_last_day,
	}


func deserialize(data: Dictionary) -> void:
	var loaded_version := int(data.get("save_version", 1))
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
						"upgrades": _sanitize_upgrades(entry.get("upgrades", {})),
					})
		if loaded_fleet.is_empty():
			loaded_fleet.append({"ship_id": "ship_hansa_cog", "crew": 8, "upgrades": _default_upgrades()})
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

	# Phase 3 fields (also provides clean defaults when migrating save_version == 1)
	var raw_home := String(data.get("home_port_id", "lisbon"))
	home_port_id = raw_home if VALID_HOME_PORTS.has(raw_home) else "lisbon"
	guild_rep = maxi(0, int(data.get("guild_rep", 0)))
	fame = maxi(0, int(data.get("fame", 0)))

	active_contracts.clear()
	var raw_contracts: Variant = data.get("active_contracts", [])
	if raw_contracts is Array:
		for item in raw_contracts:
			if item is Dictionary:
				active_contracts.append(item.duplicate(true))

	home_buildings = {"warehouse": 1, "drydock": 1, "monuments": 0}
	var raw_buildings: Variant = data.get("home_buildings", {})
	if raw_buildings is Dictionary:
		home_buildings["warehouse"] = clampi(int(raw_buildings.get("warehouse", 1)), 0, 3)
		home_buildings["drydock"] = clampi(int(raw_buildings.get("drydock", 1)), 0, 3)
		home_buildings["monuments"] = clampi(int(raw_buildings.get("monuments", 0)), 0, 3)

	warehouse_cargo.clear()
	var raw_wh: Variant = data.get("warehouse_cargo", {})
	if raw_wh is Dictionary:
		for good_id in raw_wh.keys():
			var qty := int(raw_wh[good_id])
			if qty > 0:
				warehouse_cargo[String(good_id)] = qty

	port_stars.clear()
	var raw_stars: Variant = data.get("port_stars", {})
	if raw_stars is Dictionary:
		for port_id in raw_stars.keys():
			var clean_id := String(port_id)
			if not clean_id.is_empty():
				port_stars[clean_id] = clampi(int(raw_stars[port_id]), 0, 5)

	atlas_stickers.clear()
	var raw_stickers: Variant = data.get("atlas_stickers", [])
	if raw_stickers is Array:
		for sticker in raw_stickers:
			var s := String(sticker)
			if not s.is_empty() and not atlas_stickers.has(s):
				atlas_stickers.append(s)

	discovered_secrets.clear()
	var raw_secrets: Variant = data.get("discovered_secrets", [])
	if raw_secrets is Array:
		for secret in raw_secrets:
			var s := String(secret)
			if not s.is_empty() and not discovered_secrets.has(s):
				discovered_secrets.append(s)

	fog_chunks.clear()
	var raw_fog: Variant = data.get("fog_chunks", {})
	if raw_fog is Dictionary:
		for chunk_key in raw_fog.keys():
			if bool(raw_fog[chunk_key]):
				fog_chunks[String(chunk_key)] = true

	# Phase 4 fields (clean defaults when migrating save_version 1 or 2 -> 3)
	encounters_enabled = bool(data.get("encounters_enabled", true))
	distance_sailed = maxf(0.0, float(data.get("distance_sailed", 0.0)))
	contracts_completed = maxi(0, int(data.get("contracts_completed", 0)))
	best_single_profit = maxi(0, int(data.get("best_single_profit", 0)))
	tutorial_completed = bool(data.get("tutorial_completed", false))
	save_flagged_local_only = bool(data.get("save_flagged_local_only", false))
	ads_watched_today = maxi(0, int(data.get("ads_watched_today", 0)))
	ads_last_day = maxi(1, int(data.get("ads_last_day", day)))

	save_version = CURRENT_SAVE_VERSION if loaded_version <= CURRENT_SAVE_VERSION else loaded_version
