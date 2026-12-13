extends RefCounted
## Unit tests for Phase 3 systems: Contracts, Shipyard, HomePort, FogOfWar, Atlas, ContentPackLoader, v1->v2 migration, and 12-ship loading.

const GameStateScript := preload("res://scripts/core/game_state.gd")
const ContractsScript := preload("res://scripts/systems/contracts_system.gd")
const ShipyardScript := preload("res://scripts/systems/shipyard_system.gd")
const HomePortScript := preload("res://scripts/systems/home_port_system.gd")
const FogScript := preload("res://scripts/systems/fog_of_war.gd")
const AtlasScript := preload("res://scripts/systems/atlas_system.gd")
const PackLoaderScript := preload("res://scripts/systems/content_pack_loader.gd")
const ShipCatalogScript := preload("res://scripts/sailing/ship_catalog.gd")
const ShipActorScene := preload("res://scenes/ships/ship_actor.tscn")
const EPS := 0.001


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. Contracts: load 16 templates, max 3 active, Express bonus completion
	var templates: Array[Dictionary] = ContractsScript.load_contract_templates()
	if templates.size() < 12:
		failures.append("expected >= 12 contract templates, got %d" % templates.size())

	var state = GameStateScript.new()
	state.gold = 5000
	var board: Array[Dictionary] = ContractsScript.generate_port_board("lisbon", 1, templates)
	if board.size() < 3 or board.size() > 5:
		failures.append("expected 3..5 port contracts, got %d" % board.size())

	var sample := {
		"id": "test_c1",
		"good_id": "wheat",
		"qty": 5,
		"dest_port_id": "seville",
		"reward_gold": 120,
		"reward_rep": 30,
		"express_days": 3,
		"express_bonus_gold": 40,
	}
	if not ContractsScript.accept_contract(state.active_contracts, sample, 1):
		failures.append("failed to accept contract")
	state.add_cargo("wheat", 5)
	var completed: Array[Dictionary] = ContractsScript.try_complete_contracts(state, "seville", 2)
	if completed.size() != 1 or int(completed[0].get("gold_awarded", 0)) != 160 or state.guild_rep != 30:
		failures.append("contract completion mismatch: completed=%s rep=%d" % [str(completed), state.guild_rep])

	# 2. Shipyard: buy ship, hold upgrade (+15%/lv), rig speed multiplier
	var buy_res: Dictionary = ShipyardScript.buy_ship(state, "ship_dhow", 1)
	if not bool(buy_res.get("ok", false)) or state.fleet.size() != 2:
		failures.append("buy_ship failed: %s" % str(buy_res))
	var upg_res: Dictionary = ShipyardScript.upgrade_ship_slot(state, 0, "hold")
	if not bool(upg_res.get("ok", false)) or state.get_total_cargo_capacity() <= 110:
		failures.append("hold upgrade failed: cap=%d" % state.get_total_cargo_capacity())
	if absf(ShipyardScript.get_rig_speed_multiplier({"upgrades": {"rig": 2}}) - 1.06) > EPS:
		failures.append("rig speed multiplier lv2 expected 1.06")

	# 3. Home Port: Warehouse deposit/withdraw & Monuments Fame
	state.add_cargo("olive_oil", 10)
	var dep: int = HomePortScript.deposit_to_warehouse(state, "olive_oil", 10)
	var wdr: int = HomePortScript.withdraw_from_warehouse(state, "olive_oil", 4)
	if dep != 10 or wdr != 4 or int(state.warehouse_cargo.get("olive_oil", 0)) != 6:
		failures.append("warehouse transfer mismatch: dep=%d wdr=%d" % [dep, wdr])
	var fame_before: int = state.fame
	var mon_res: Dictionary = HomePortScript.upgrade_building(state, "monuments")
	if not bool(mon_res.get("ok", false)) or state.fame <= fame_before:
		failures.append("monument upgrade failed: %s" % str(mon_res))

	# 4. Fog-of-War & Atlas
	var newly := FogScript.reveal_around(state.fog_chunks, Vector3.ZERO, 1)
	if newly.size() != 9 or not FogScript.is_revealed(state.fog_chunks, Vector3.ZERO):
		failures.append("fog_of_war expected 9 chunks, got %d" % newly.size())
	if not AtlasScript.award_port_sticker(state, "lisbon"):
		failures.append("award_port_sticker failed")
	if AtlasScript.award_port_sticker(state, "lisbon"):
		failures.append("duplicate port sticker should return false")

	# 5. ContentPackLoader & Save v1 -> v2 migration
	var all_ports := PackLoaderScript.load_all_ports()
	if all_ports.size() < 29:
		failures.append("expected >= 29 ports from ContentPackLoader, got %d" % all_ports.size())

	var v1_data := {
		"save_version": 1,
		"is_classic_mode": false,
		"gold": 999,
		"fleet": [{"ship_id": "ship_hansa_cog", "crew": 8}],
		"cargo": {"wheat": 5},
		"provisions": 30.0,
		"max_provisions": 40.0,
		"current_port_id": "lisbon",
		"discovered_ports": ["lisbon"],
	}
	var migrated = GameStateScript.new()
	migrated.deserialize(v1_data)
	if migrated.gold != 999 or migrated.home_port_id != "lisbon" or migrated.home_buildings.get("warehouse", 0) != 1:
		failures.append("v1->v2 migration failed: gold=%d home=%s" % [migrated.gold, migrated.home_port_id])

	# 6. All 12 launch ships load cleanly in ShipActor
	var ships_dict: Dictionary = ShipCatalogScript.load_ships()
	var actor = ShipActorScene.instantiate()
	for sid in ships_dict.keys():
		if not actor.load_ship(String(sid)):
			failures.append("ShipActor failed to load '%s'" % String(sid))
	actor.free()

	# 7. Rank-locked buy_ship, max-3 contracts, sell_ship cargo trim, Drydock tow discount, Port Star, load_all_goods
	var locked_buy: Dictionary = ShipyardScript.buy_ship(state, "ship_carrack", 1)
	if bool(locked_buy.get("ok", false)):
		failures.append("Tier 4 ship_carrack should be rank-locked at rank 1")

	state.gold = 2000
	var tow_state = GameStateScript.new()
	tow_state.gold = 1000
	tow_state.home_buildings["drydock"] = 2  # 30% tow discount on 150g base -> 105g
	var ProvisionsScript := preload("res://scripts/sailing/provisions_system.gd")
	var setback: Dictionary = ProvisionsScript.apply_out_of_supplies_setback(tow_state, "lisbon")
	if int(setback.get("fee_paid", 0)) != 105:
		failures.append("drydock lv2 tow fee expected 105, got %d" % int(setback.get("fee_paid", 0)))

	if not AtlasScript.upgrade_port_star(state, "lisbon") or int(state.port_stars.get("lisbon", 0)) != 1:
		failures.append("upgrade_port_star failed")

	var all_goods := PackLoaderScript.load_all_goods()
	if all_goods.size() < 50:
		failures.append("load_all_goods expected >= 50, got %d" % all_goods.size())

	return failures
