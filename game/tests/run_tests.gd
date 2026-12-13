extends SceneTree
## Headless test runner for Phase 1 unit tests and scene smoke checks.

const TestSailingMath := preload("res://tests/test_sailing_math.gd")
const TestGameClock := preload("res://tests/test_game_clock.gd")
const TestRoutePlanner := preload("res://tests/test_route_planner.gd")
const TestWorldProjection := preload("res://tests/test_world_projection.gd")

const SMOKE_SCENES := [
	"res://scenes/world/ocean_world.tscn",
	"res://scenes/ships/ship_actor.tscn",
	"res://scenes/ui/hud_minimal.tscn",
	"res://scenes/main/boot.tscn",
]


func _init() -> void:
	var all_failures: Array[String] = []

	var sailing_failures := TestSailingMath.run()
	print("test_sailing_math: %s" % ("PASS" if sailing_failures.is_empty() else "FAIL"))
	for f in sailing_failures:
		printerr("  [FAIL] ", f)
	all_failures.append_array(sailing_failures)

	var clock_failures := TestGameClock.run()
	print("test_game_clock: %s" % ("PASS" if clock_failures.is_empty() else "FAIL"))
	for f in clock_failures:
		printerr("  [FAIL] ", f)
	all_failures.append_array(clock_failures)

	var route_failures := TestRoutePlanner.run()
	print("test_route_planner: %s" % ("PASS" if route_failures.is_empty() else "FAIL"))
	for f in route_failures:
		printerr("  [FAIL] ", f)
	all_failures.append_array(route_failures)

	var proj_failures := TestWorldProjection.run()
	print("test_world_projection: %s" % ("PASS" if proj_failures.is_empty() else "FAIL"))
	for f in proj_failures:
		printerr("  [FAIL] ", f)
	all_failures.append_array(proj_failures)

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
		print("ALL PHASE 1 TESTS & SMOKE CHECKS PASSED")
		quit(0)
	else:
		printerr("%d CHECK(S) FAILED" % all_failures.size())
		quit(1)
