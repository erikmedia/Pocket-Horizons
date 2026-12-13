extends RefCounted
## Unit tests for GameState, ProvisionsSystem, and SaveManager.

const GameStateScript := preload("res://scripts/core/game_state.gd")
const ProvisionsScript := preload("res://scripts/sailing/provisions_system.gd")
const SaveManagerScript := preload("res://scripts/core/save_manager.gd")
const EPS := 0.001


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. Pooled cargo capacity & add/remove
	var state = GameStateScript.new()
	var cap: int = state.get_total_cargo_capacity()
	if cap != 60:
		failures.append("starter ship_hansa_cog capacity expected 60, got %d" % cap)
	var added: int = state.add_cargo("wheat", 75)
	if added != 60 or state.get_free_cargo() != 0:
		failures.append("add_cargo clamp failed: added=%d free=%d" % [added, state.get_free_cargo()])

	# 2. ProvisionsSystem: oar +25% rations & Happy buff (>20% -> 1.05x)
	var sail_daily: float = ProvisionsScript.daily_consumption(8, false)
	var oar_daily: float = ProvisionsScript.daily_consumption(8, true)
	if absf(sail_daily - 8.0) > EPS or absf(oar_daily - 10.0) > EPS:
		failures.append("daily consumption mismatch: sail=%.2f oar=%.2f" % [sail_daily, oar_daily])

	if absf(ProvisionsScript.get_speed_multiplier(10.0, 40.0) - 1.05) > EPS:
		failures.append("expected Happy buff 1.05 at 25% supply")
	if absf(ProvisionsScript.get_speed_multiplier(5.0, 40.0) - 1.00) > EPS:
		failures.append("expected 1.00 speed at 12.5% supply")

	# 3. Cozy Mode Harbor Guild bailout
	state.gold = 0
	state.remove_cargo("wheat", 60)
	if not state.check_cozy_bailout() or state.gold != 100 or state.fleet[0]["ship_id"] != "ship_balsa":
		failures.append("cozy bailout failed: gold=%d fleet=%s" % [state.gold, str(state.fleet)])

	# 4. SaveManager round-trip
	state.gold = 777
	state.discover_port("seville")
	var test_save_path := "user://test_phase2_save.json"
	if not SaveManagerScript.save_game(state, test_save_path):
		failures.append("save_game failed")
	var loaded = GameStateScript.new()
	if not SaveManagerScript.load_game(loaded, test_save_path):
		failures.append("load_game failed")
	if loaded.gold != 777 or not loaded.discovered_ports.has("seville"):
		failures.append("loaded state mismatch: gold=%d ports=%s" % [loaded.gold, str(loaded.discovered_ports)])

	var dir := DirAccess.open("user://")
	if dir != null and dir.file_exists("test_phase2_save.json"):
		dir.remove("test_phase2_save.json")

	return failures
