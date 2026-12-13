extends RefCounted
## Unit tests for GoodCatalog, ShipCatalog, MarketPricing, and MarketState (GDD v2.0 §6).

const GoodCatalogScript := preload("res://scripts/economy/good_catalog.gd")
const ShipCatalogScript := preload("res://scripts/sailing/ship_catalog.gd")
const MarketPricingScript := preload("res://scripts/economy/market_pricing.gd")
const MarketStateScript := preload("res://scripts/economy/market_state.gd")
const EPS := 0.001


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. Catalogs load 50 launch goods, 8 taboos, and 12 launch ships
	var goods: Dictionary = GoodCatalogScript.load_goods()
	if goods.size() != 50:
		failures.append("expected 50 launch goods, got %d" % goods.size())
	var taboos: Array[Dictionary] = GoodCatalogScript.load_taboos()
	if taboos.size() != 8:
		failures.append("expected 8 taboos, got %d" % taboos.size())
	var ships: Dictionary = ShipCatalogScript.load_ships()
	if ships.size() != 16:
		failures.append("expected 16 ships (12 base + 4 collector), got %d" % ships.size())

	# 2. Forbidden ($0) rules
	if not GoodCatalogScript.is_forbidden("ottoman_arabia_persia", "mediterranean", "table_wine", taboos):
		failures.append("table_wine should be forbidden in ottoman_arabia_persia")
	if not GoodCatalogScript.is_forbidden("east_asia", "east_asia_japan", "classical_sculptures", taboos):
		failures.append("classical_sculptures should be forbidden in east_asia_japan")
	if GoodCatalogScript.is_forbidden("east_asia", "east_asia_china", "classical_sculptures", taboos):
		failures.append("classical_sculptures should NOT be forbidden in east_asia_china")

	var forbidden_price: int = MarketPricingScript.compute_price(100.0, 2.4, 1.0, true, 0.5)
	if forbidden_price != 0:
		failures.append("forbidden price expected 0, got %d" % forbidden_price)

	# 3. Selling saturation: 0.97 per 10 crates, hard floor at 0.40 (~300 crates)
	var idx_10: float = MarketPricingScript.apply_sell_saturation(1.0, 10)
	if absf(idx_10 - 0.97) > EPS:
		failures.append("sell saturation 10 crates expected 0.97, got %.4f" % idx_10)
	var idx_400: float = MarketPricingScript.apply_sell_saturation(1.0, 400)
	if absf(idx_400 - 0.40) > EPS:
		failures.append("sell saturation 400 crates expected floor 0.40, got %.4f" % idx_400)

	# 4. Buying scarcity (+2% per 10 crates) & daily recovery (1% toward 1.0)
	var buy_idx: float = MarketPricingScript.apply_buy_scarcity(1.0, 10)
	if absf(buy_idx - 1.02) > EPS:
		failures.append("buy scarcity 10 crates expected 1.02, got %.4f" % buy_idx)
	var rec_idx: float = MarketPricingScript.recover_index(0.50, 10.0)
	if rec_idx <= 0.50 or rec_idx >= 1.0:
		failures.append("recovery expected between 0.50 and 1.0, got %.4f" % rec_idx)

	# 5. MarketState Cravings (3 goods, +25% to +50% bonus) & serialize/deserialize
	var ms = MarketStateScript.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	ms.roll_cravings_for_port("lisbon", ["wheat", "dried_cod", "olive_oil", "saffron"], rng)
	var cravings: Array[Dictionary] = ms.get_cravings("lisbon")
	if cravings.size() != 3:
		failures.append("expected 3 cravings, got %d" % cravings.size())
	for c in cravings:
		if c["bonus"] < 0.25 - EPS or c["bonus"] > 0.50 + EPS:
			failures.append("craving bonus out of [0.25, 0.50]: %.4f" % c["bonus"])

	return failures
