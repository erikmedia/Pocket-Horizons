extends RefCounted
## End-to-end Phase 5 integration test: full core loop from New Game -> Trade -> Contract -> Shipyard -> Encounter -> Save/Reload.

const GameStateScript := preload("res://scripts/core/game_state.gd")
const SaveManagerScript := preload("res://scripts/core/save_manager.gd")
const GoodCatalogScript := preload("res://scripts/economy/good_catalog.gd")
const MarketPricingScript := preload("res://scripts/economy/market_pricing.gd")
const ContractsScript := preload("res://scripts/systems/contracts_system.gd")
const ShipyardScript := preload("res://scripts/systems/shipyard_system.gd")
const EncounterScript := preload("res://scripts/systems/encounter_system.gd")
const AtlasScript := preload("res://scripts/systems/atlas_system.gd")
const ProvisionsScript := preload("res://scripts/sailing/provisions_system.gd")


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. New Game state at Lisbon
	var state = GameStateScript.new()
	state.gold = 1000
	var goods := GoodCatalogScript.load_goods()
	var taboos := GoodCatalogScript.load_taboos()

	# 2. Buy wheat in Lisbon & top up provisions
	var wheat_base := float(goods["wheat"]["base_price"])
	var buy_price := MarketPricingScript.compute_price(wheat_base, 0.80, 1.0, false, 0.0)
	var bought := state.add_cargo("wheat", 10)
	state.gold -= bought * buy_price
	state.market_state.record_purchase("lisbon", "wheat", bought)
	if bought != 10:
		failures.append("E2E: failed to buy 10 wheat")

	# 3. Accept contract & sail to Seville (consume 1 day provisions)
	var c := {
		"id": "e2e_c1",
		"good_id": "wheat",
		"qty": 5,
		"dest_port_id": "seville",
		"reward_gold": 150,
		"reward_rep": 40,
		"express_days": 4,
		"express_bonus_gold": 50,
	}
	ContractsScript.accept_contract(state.active_contracts, c, state.day)
	state.day += 1
	state.provisions = ProvisionsScript.consume_for_days(state.provisions, state.get_total_crew(), state.has_oar_ship(), 1.0)
	state.distance_sailed += 10.0

	# 4. Dock at Seville: complete contract, sell remaining wheat, award Atlas sticker
	var completed := ContractsScript.try_complete_contracts(state, "seville", state.day)
	if completed.size() != 1:
		failures.append("E2E: contract did not complete at seville")
	state.contracts_completed += completed.size()

	var is_forb := GoodCatalogScript.is_forbidden("europe", "atlantic", "wheat", taboos)
	var sell_price := MarketPricingScript.compute_price(wheat_base, 1.45, 1.0, is_forb, 0.0)
	var sold := state.remove_cargo("wheat", 5)
	state.gold += sold * sell_price
	AtlasScript.award_port_sticker(state, "seville")

	# 5. Shipyard upgrade & Encounter Auto-Resolve
	var upg := ShipyardScript.upgrade_ship_slot(state, 0, "hold")
	if not bool(upg.get("ok", false)):
		failures.append("E2E: shipyard hold upgrade failed")
	var enemy := EncounterScript.generate_enemy(state.fleet)
	var form := EncounterScript.pick_best_formation(state.fleet, enemy)
	var enc_rng := RandomNumberGenerator.new()
	enc_rng.seed = 7
	var res := EncounterScript.resolve_encounter(state, enemy, form, enc_rng)
	if not res.has("won"):
		failures.append("E2E: encounter resolve missing 'won'")

	# 6. Save & Reload integrity check
	var e2e_path := "user://test_phase5_e2e.json"
	if not SaveManagerScript.save_game(state, e2e_path):
		failures.append("E2E: save_game failed")
	var reloaded = GameStateScript.new()
	if not SaveManagerScript.load_game(reloaded, e2e_path):
		failures.append("E2E: load_game failed")
	if reloaded.save_flagged_local_only or reloaded.contracts_completed != 1 or reloaded.gold != state.gold:
		failures.append("E2E: reloaded state mismatch gold=%d contracts=%d flagged=%s" % [
			reloaded.gold, reloaded.contracts_completed, str(reloaded.save_flagged_local_only)
		])

	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("test_phase5_e2e.json"):
		dir.remove("test_phase5_e2e.json")

	return failures
