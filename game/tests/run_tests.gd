extends SceneTree
## Headless test runner for Phase 1–4 unit tests and scene smoke checks.

const TestSailingMath := preload("res://tests/test_sailing_math.gd")
const TestGameClock := preload("res://tests/test_game_clock.gd")
const TestRoutePlanner := preload("res://tests/test_route_planner.gd")
const TestWorldProjection := preload("res://tests/test_world_projection.gd")
const TestEconomy := preload("res://tests/test_economy.gd")
const TestProvisionsAndSave := preload("res://tests/test_provisions_and_save.gd")
const TestPhase3Systems := preload("res://tests/test_phase3_systems.gd")
const TestPhase4Systems := preload("res://tests/test_phase4_systems.gd")
const TestPhase5E2E := preload("res://tests/test_phase5_e2e.gd")

const SMOKE_SCENES := [
	"res://scenes/world/ocean_world.tscn",
	"res://scenes/ships/ship_actor.tscn",
	"res://scenes/ui/hud_minimal.tscn",
	"res://scenes/ui/market_panel.tscn",
	"res://scenes/ui/port_hub_panel.tscn",
	"res://scenes/ui/encounter_panel.tscn",
	"res://scenes/main/age_screen.tscn",
	"res://scenes/main/main_menu.tscn",
	"res://scenes/main/about_world.tscn",
	"res://scenes/main/boot.tscn",
]


func _init() -> void:
	var all_failures: Array[String] = []

	for pair in [
		["test_sailing_math", TestSailingMath.run()],
		["test_game_clock", TestGameClock.run()],
		["test_route_planner", TestRoutePlanner.run()],
		["test_world_projection", TestWorldProjection.run()],
		["test_economy", TestEconomy.run()],
		["test_provisions_and_save", TestProvisionsAndSave.run()],
		["test_phase3_systems", TestPhase3Systems.run()],
		["test_phase4_systems", TestPhase4Systems.run()],
		["test_phase5_e2e", TestPhase5E2E.run()],
	]:
		var name: String = pair[0]
		var failures: Array[String] = pair[1]
		print("%s: %s" % [name, "PASS" if failures.is_empty() else "FAIL"])
		for f in failures:
			printerr("  [FAIL] ", f)
		all_failures.append_array(failures)

	var smoke_failures: Array[String] = []
	for scene_path in SMOKE_SCENES:
		var packed := load(scene_path) as PackedScene
		if packed == null:
			smoke_failures.append("smoke load failed: %s" % scene_path)
		else:
			var inst := packed.instantiate()
			if inst == null:
				smoke_failures.append("smoke instantiate failed: %s" % scene_path)
			else:
				if scene_path != "res://scenes/main/boot.tscn":
					root.add_child(inst)
					root.remove_child(inst)
				inst.free()
	print("scene_smoke_checks (%d scenes): %s" % [SMOKE_SCENES.size(), "PASS" if smoke_failures.is_empty() else "FAIL"])
	all_failures.append_array(smoke_failures)

	if all_failures.is_empty():
		print("ALL PHASE 1–5 TESTS & SMOKE CHECKS PASSED")
		quit(0)
	else:
		printerr("%d CHECK(S) FAILED" % all_failures.size())
		quit(1)
