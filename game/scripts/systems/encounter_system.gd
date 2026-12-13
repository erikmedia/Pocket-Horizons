class_name EncounterSystem
extends RefCounted

const _GameState := preload("res://scripts/core/game_state.gd")
const _ShipCatalog := preload("res://scripts/sailing/ship_catalog.gd")

enum Formation { BROADSIDE, RAM, EVADE }

const OPEN_OCEAN_CHANCE := 0.25
const NEAR_HOME_CHANCE := 0.08
const MIN_WIN_PROB := 0.15
const MAX_WIN_PROB := 0.95


static func roll_encounter(
	encounters_enabled: bool,
	near_home: bool,
	rng: RandomNumberGenerator = null
) -> bool:
	if not encounters_enabled:
		return false
	var chance := NEAR_HOME_CHANCE if near_home else OPEN_OCEAN_CHANCE
	var roll := rng.randf() if rng != null else randf()
	return roll < chance


static func generate_enemy(fleet: Array[Dictionary]) -> Dictionary:
	var fleet_count := maxi(1, fleet.size())
	var enemy_name := "Pirate Sloop"
	match fleet_count:
		1:
			enemy_name = "Pirate Sloop"
		2:
			enemy_name = "Corsair Brigantine"
		3:
			enemy_name = "Raider Frigate"
		_:
			enemy_name = "Pirate Galleon"

	return {
		"name": enemy_name,
		"hull_hp": 40 + fleet_count * 25,
		"cannons": 4 + fleet_count * 3,
		"reward_gold": 55 + fleet_count * 35,
		"reward_fame": 15 + fleet_count * 10,
	}


static func compute_win_probability(
	fleet: Array[Dictionary],
	enemy: Dictionary,
	formation: int
) -> float:
	if fleet.is_empty():
		return MIN_WIN_PROB

	var hull_score := 0.0
	var armament_score := 0.0
	var rig_score := 0.0

	for entry in fleet:
		var ship_id := String(entry.get("ship_id", ""))
		var ship := _ShipCatalog.get_ship(ship_id)
		var tier := float(maxi(1, int(ship.get("tier", 1))))
		var upgrades: Variant = entry.get("upgrades", {})
		var hull_lv := 1
		var armament_lv := 1
		var rig_lv := 1
		if upgrades is Dictionary:
			hull_lv = clampi(int(upgrades.get("hull", 1)), 1, 5)
			armament_lv = clampi(int(upgrades.get("armament", 1)), 1, 5)
			rig_lv = clampi(int(upgrades.get("rig", 1)), 1, 5)
		hull_score += float(hull_lv) + tier * 0.5
		armament_score += float(armament_lv) + tier * 0.5
		rig_score += float(rig_lv) + tier * 0.5

	var player_power := 0.0
	match formation:
		Formation.BROADSIDE:
			player_power = armament_score * 1.45 + hull_score * 0.75 + rig_score * 0.40
		Formation.RAM:
			player_power = hull_score * 1.45 + armament_score * 0.60 + rig_score * 0.55
		Formation.EVADE:
			player_power = rig_score * 1.45 + hull_score * 0.55 + armament_score * 0.45
		_:
			player_power = armament_score * 1.45 + hull_score * 0.75 + rig_score * 0.40

	var enemy_hull := maxf(20.0, float(enemy.get("hull_hp", 65)))
	var enemy_cannons := maxf(2.0, float(enemy.get("cannons", 7)))
	var enemy_power := enemy_hull / 30.0 + enemy_cannons / 4.0

	var prob := 0.50 + (player_power - enemy_power) * 0.08
	return clampf(prob, MIN_WIN_PROB, MAX_WIN_PROB)


static func pick_best_formation(fleet: Array[Dictionary], enemy: Dictionary) -> int:
	var best_formation: int = Formation.BROADSIDE
	var best_prob := -1.0
	for formation in [Formation.BROADSIDE, Formation.RAM, Formation.EVADE]:
		var prob := compute_win_probability(fleet, enemy, formation)
		if prob > best_prob:
			best_prob = prob
			best_formation = formation
	return best_formation


static func resolve_encounter(
	state: _GameState,
	enemy: Dictionary,
	formation: int,
	rng: RandomNumberGenerator = null
) -> Dictionary:
	var fleet: Array[Dictionary] = state.fleet if state != null else []
	var prob := compute_win_probability(fleet, enemy, formation)
	var roll := rng.randf() if rng != null else randf()
	var won := roll < prob

	var gold_delta := 0
	var fame_delta := 0

	if won:
		gold_delta = maxi(0, int(enemy.get("reward_gold", 60)))
		fame_delta = maxi(0, int(enemy.get("reward_fame", 20)))
		if state != null:
			state.gold += gold_delta
			state.fame += fame_delta
	else:
		if state != null:
			var raw_fee := maxi(10, roundi(float(state.gold) * 0.15))
			var fee := mini(state.gold, raw_fee)
			state.gold -= fee
			gold_delta = -fee

			var good_ids := state.cargo.keys()
			good_ids.sort()
			for good_id in good_ids:
				var owned := int(state.cargo.get(good_id, 0))
				var drop := mini(owned, roundi(float(owned) * 0.20))
				if drop > 0:
					state.remove_cargo(String(good_id), drop)

	return {
		"won": won,
		"formation": formation,
		"prob": prob,
		"gold_delta": gold_delta,
		"fame_delta": fame_delta,
	}
