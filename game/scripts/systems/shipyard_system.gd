class_name ShipyardSystem
extends RefCounted

const _ShipCatalog := preload("res://scripts/sailing/ship_catalog.gd")
const _GameState := preload("res://scripts/core/game_state.gd")

const MAX_UPGRADE_LEVEL := 5
const UPGRADE_SLOTS := ["hull", "rig", "hold", "armament"]


static func buy_ship(state: _GameState, ship_id: String, captain_rank: int = 1) -> Dictionary:
	if state == null:
		return {"ok": false, "reason": "invalid_state"}
	var ship := _ShipCatalog.get_ship(ship_id)
	if ship.is_empty():
		return {"ok": false, "reason": "unknown_ship"}
	if state.fleet.size() >= _GameState.MAX_FLEET_SIZE:
		return {"ok": false, "reason": "fleet_full"}

	var tier := int(ship.get("tier", 1))
	@warning_ignore("integer_division")
	var max_unlocked_tier := 1 + (maxi(1, captain_rank) - 1) / 2
	if tier > max_unlocked_tier:
		return {"ok": false, "reason": "rank_locked"}

	var cost := int(ship.get("cost", 0))
	if state.gold < cost:
		return {"ok": false, "reason": "insufficient_gold"}

	state.gold -= cost
	state.fleet.append({
		"ship_id": ship_id,
		"crew": int(ship.get("max_crew", 1)),
		"upgrades": {"hull": 1, "rig": 1, "hold": 1, "armament": 1},
	})
	return {
		"ok": true,
		"ship_id": ship_id,
		"cost": cost,
		"fleet_index": state.fleet.size() - 1,
	}


static func sell_ship(state: _GameState, fleet_index: int) -> Dictionary:
	if state == null:
		return {"ok": false, "reason": "invalid_state"}
	if fleet_index < 0 or fleet_index >= state.fleet.size():
		return {"ok": false, "reason": "invalid_index"}
	if state.fleet.size() <= 1:
		return {"ok": false, "reason": "last_ship"}

	var entry: Dictionary = state.fleet[fleet_index]
	var ship := _ShipCatalog.get_ship(String(entry.get("ship_id", "")))
	@warning_ignore("integer_division")
	var refund := int(ship.get("cost", 0)) / 2

	state.fleet.remove_at(fleet_index)
	state.gold += refund

	var trimmed := 0
	var excess := state.get_used_cargo() - state.get_total_cargo_capacity()
	if excess > 0:
		var good_ids := state.cargo.keys()
		good_ids.sort()
		for good_id in good_ids:
			if excess <= 0:
				break
			var owned := int(state.cargo.get(good_id, 0))
			var drop := mini(excess, owned)
			if drop > 0:
				state.remove_cargo(String(good_id), drop)
				excess -= drop
				trimmed += drop

	return {"ok": true, "refund": refund, "trimmed_cargo": trimmed}


static func get_upgrade_cost(slot: String, current_level: int, ship_tier: int) -> int:
	if not UPGRADE_SLOTS.has(slot) or current_level < 1 or current_level >= MAX_UPGRADE_LEVEL:
		return 0
	return 120 * maxi(1, ship_tier) * current_level


static func upgrade_ship_slot(state: _GameState, fleet_index: int, slot: String) -> Dictionary:
	if state == null:
		return {"ok": false, "reason": "invalid_state"}
	if fleet_index < 0 or fleet_index >= state.fleet.size():
		return {"ok": false, "reason": "invalid_index"}
	if not UPGRADE_SLOTS.has(slot):
		return {"ok": false, "reason": "invalid_slot"}

	var entry: Dictionary = state.fleet[fleet_index]
	var raw_upgrades: Variant = entry.get("upgrades", {})
	var upgrades: Dictionary = (
		raw_upgrades
		if raw_upgrades is Dictionary
		else {"hull": 1, "rig": 1, "hold": 1, "armament": 1}
	)
	var current_lv := clampi(int(upgrades.get(slot, 1)), 1, MAX_UPGRADE_LEVEL)
	if current_lv >= MAX_UPGRADE_LEVEL:
		return {"ok": false, "reason": "max_level"}

	var ship := _ShipCatalog.get_ship(String(entry.get("ship_id", "")))
	var ship_tier := int(ship.get("tier", 1))
	var cost := get_upgrade_cost(slot, current_lv, ship_tier)
	if state.gold < cost:
		return {"ok": false, "reason": "insufficient_gold"}

	state.gold -= cost
	var new_lv := current_lv + 1
	upgrades[slot] = new_lv
	entry["upgrades"] = upgrades
	return {"ok": true, "slot": slot, "new_level": new_lv, "cost": cost}


static func get_rig_speed_multiplier(fleet_entry: Dictionary) -> float:
	var upgrades: Variant = fleet_entry.get("upgrades", {})
	var rig_lv := 1
	if upgrades is Dictionary:
		rig_lv = clampi(int(upgrades.get("rig", 1)), 1, MAX_UPGRADE_LEVEL)
	return 1.0 + 0.06 * float(rig_lv - 1)
