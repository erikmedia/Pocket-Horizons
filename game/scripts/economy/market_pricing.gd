class_name MarketPricing
extends RefCounted

const SELL_SATURATION_FACTOR := 0.97
const SELL_FLOOR_RATIO := 0.40
const BUY_SCARCITY_RATE := 0.02
const BUY_CEILING_RATIO := 2.50
const DAILY_RECOVERY_RATE := 0.01

const HOME_MULTIPLIER := 0.80
const ADJACENT_MULTIPLIER := 1.45
const FAR_MULTIPLIER := 2.40

const REGION_ORDER := {
	"europe": 0,
	"africa": 1,
	"ottoman_arabia_persia": 1,
	"india_sea": 2,
	"east_asia": 3,
}


static func get_regional_multiplier(origin_region_norm: String, port_region: String) -> float:
	var origin := origin_region_norm.strip_edges().to_lower()
	var port := port_region.strip_edges().to_lower()

	if origin == port:
		return HOME_MULTIPLIER

	if not REGION_ORDER.has(origin) or not REGION_ORDER.has(port):
		return ADJACENT_MULTIPLIER

	var distance: int = absi(int(REGION_ORDER[origin]) - int(REGION_ORDER[port]))
	if distance == 0:
		return HOME_MULTIPLIER
	if distance >= 3:
		return FAR_MULTIPLIER
	return ADJACENT_MULTIPLIER


static func compute_price(
	base_price: float,
	regional_mult: float,
	market_index: float,
	is_forbidden: bool = false,
	craving_bonus: float = 0.0
) -> int:
	if is_forbidden:
		return 0
	var raw_price := base_price * regional_mult * market_index * (1.0 + craving_bonus)
	return roundi(maxf(1.0, raw_price))


static func apply_sell_saturation(current_index: float, crates_sold: int) -> float:
	if crates_sold <= 0:
		return maxf(current_index, SELL_FLOOR_RATIO)
	var saturated := current_index * pow(SELL_SATURATION_FACTOR, float(crates_sold) / 10.0)
	return maxf(saturated, SELL_FLOOR_RATIO)


static func apply_buy_scarcity(current_index: float, crates_bought: int) -> float:
	if crates_bought <= 0:
		return minf(current_index, BUY_CEILING_RATIO)
	var inflated := current_index * (1.0 + BUY_SCARCITY_RATE * (float(crates_bought) / 10.0))
	return minf(inflated, BUY_CEILING_RATIO)


static func recover_index(current_index: float, days_elapsed: float) -> float:
	if days_elapsed <= 0.0 or is_equal_approx(current_index, 1.0):
		return current_index
	var weight := clampf(DAILY_RECOVERY_RATE * days_elapsed, 0.0, 1.0)
	return lerpf(current_index, 1.0, weight)
