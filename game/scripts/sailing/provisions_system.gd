class_name ProvisionsSystem
extends RefCounted

const _GameState := preload("res://scripts/core/game_state.gd")

const OAR_RATION_MULTIPLIER := 1.25
const HAPPY_THRESHOLD := 0.20
const HAPPY_SPEED_BONUS := 1.05


static func daily_consumption(crew: int, has_oar: bool) -> float:
	return float(maxi(0, crew)) * (OAR_RATION_MULTIPLIER if has_oar else 1.0)


static func consume_for_days(provisions: float, crew: int, has_oar: bool, days: float) -> float:
	return maxf(0.0, provisions - daily_consumption(crew, has_oar) * maxf(0.0, days))


static func get_supply_ratio(provisions: float, max_provisions: float) -> float:
	if max_provisions <= 0.0:
		return 0.0
	return clampf(provisions / max_provisions, 0.0, 1.0)


static func get_speed_multiplier(provisions: float, max_provisions: float) -> float:
	if get_supply_ratio(provisions, max_provisions) > HAPPY_THRESHOLD:
		return HAPPY_SPEED_BONUS
	return 1.0


const _HomePortSystem := preload("res://scripts/systems/home_port_system.gd")


static func apply_out_of_supplies_setback(state: _GameState, nearest_port_id: String) -> Dictionary:
	state.current_port_id = nearest_port_id
	state.discover_port(nearest_port_id)

	var base_fee := maxi(15, int(state.gold * 0.15))
	var drydock_lv := int(state.home_buildings.get("drydock", 0))
	var discount := _HomePortSystem.get_tow_discount(drydock_lv)
	var fee := mini(state.gold, maxi(0, int(round(float(base_fee) * (1.0 - discount)))))
	state.gold = maxi(0, state.gold - fee)

	var used_cargo := state.get_used_cargo()
	var cargo_lost := 0
	if used_cargo > 0:
		var target_trim := maxi(1, int(ceil(float(used_cargo) * 0.25)))
		var good_ids := state.cargo.keys()
		good_ids.sort()
		for good_id in good_ids:
			if target_trim <= 0:
				break
			var removed := state.remove_cargo(String(good_id), target_trim)
			cargo_lost += removed
			target_trim -= removed

	state.provisions = state.max_provisions * 0.5

	return {
		"port_id": nearest_port_id,
		"fee_paid": fee,
		"cargo_lost": cargo_lost,
		"provisions_restored": state.provisions,
	}
