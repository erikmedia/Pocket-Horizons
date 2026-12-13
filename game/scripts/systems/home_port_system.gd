class_name HomePortSystem
extends RefCounted

const _GameState := preload("res://scripts/core/game_state.gd")

const HOME_PORTS := ["lisbon", "seville", "venice"]
const MAX_BUILDING_LEVEL := 3
const WAREHOUSE_CAPACITIES := [0, 100, 250, 500]
const UPGRADE_COSTS := [400, 1200, 3000]
const BUILDINGS := ["warehouse", "drydock", "monuments"]


static func get_warehouse_capacity(level: int) -> int:
	return WAREHOUSE_CAPACITIES[clampi(level, 0, MAX_BUILDING_LEVEL)]


static func get_tow_discount(drydock_level: int) -> float:
	return 0.15 * float(clampi(drydock_level, 0, MAX_BUILDING_LEVEL))


static func has_free_home_repairs(drydock_level: int) -> bool:
	return drydock_level >= 1


static func get_upgrade_cost(building: String, current_level: int) -> int:
	if not BUILDINGS.has(building) or current_level < 0 or current_level >= MAX_BUILDING_LEVEL:
		return 0
	return UPGRADE_COSTS[current_level]


static func upgrade_building(state: _GameState, building: String) -> Dictionary:
	if state == null:
		return {"ok": false, "reason": "invalid_state"}
	if not BUILDINGS.has(building):
		return {"ok": false, "reason": "invalid_building"}

	var current_lv := clampi(int(state.home_buildings.get(building, 0)), 0, MAX_BUILDING_LEVEL)
	if current_lv >= MAX_BUILDING_LEVEL:
		return {"ok": false, "reason": "max_level"}

	var cost := get_upgrade_cost(building, current_lv)
	if state.gold < cost:
		return {"ok": false, "reason": "insufficient_gold"}

	state.gold -= cost
	var new_lv := current_lv + 1
	state.home_buildings[building] = new_lv

	var fame_gained := 0
	if building == "monuments":
		fame_gained = 25 * new_lv
		state.fame += fame_gained

	return {
		"ok": true,
		"building": building,
		"new_level": new_lv,
		"cost": cost,
		"fame_gained": fame_gained,
	}


static func get_warehouse_used(state: _GameState) -> int:
	if state == null:
		return 0
	var used := 0
	for qty in state.warehouse_cargo.values():
		used += int(qty)
	return used


static func deposit_to_warehouse(state: _GameState, good_id: String, qty: int) -> int:
	if state == null or good_id.is_empty() or qty <= 0:
		return 0
	var cap := get_warehouse_capacity(int(state.home_buildings.get("warehouse", 0)))
	var free_wh := maxi(0, cap - get_warehouse_used(state))
	var owned_ship := int(state.cargo.get(good_id, 0))
	var to_move := mini(qty, mini(owned_ship, free_wh))
	if to_move <= 0:
		return 0

	var removed := state.remove_cargo(good_id, to_move)
	if removed > 0:
		state.warehouse_cargo[good_id] = int(state.warehouse_cargo.get(good_id, 0)) + removed
	return removed


static func withdraw_from_warehouse(state: _GameState, good_id: String, qty: int) -> int:
	if state == null or good_id.is_empty() or qty <= 0 or not state.warehouse_cargo.has(good_id):
		return 0
	var owned_wh := int(state.warehouse_cargo.get(good_id, 0))
	var to_move := mini(qty, mini(owned_wh, state.get_free_cargo()))
	if to_move <= 0:
		return 0

	var added := state.add_cargo(good_id, to_move)
	if added > 0:
		var remaining := owned_wh - added
		if remaining <= 0:
			state.warehouse_cargo.erase(good_id)
		else:
			state.warehouse_cargo[good_id] = remaining
	return added
