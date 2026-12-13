extends RefCounted
## Unit tests for RoutePlanner waypoint & port-snap behavior.

const EPS := 0.01


static func run() -> Array[String]:
	var failures: Array[String] = []
	var ports: Array[Dictionary] = [
		{"id": "lisbon", "position": Vector3(-26.0, 0.0, 10.0)},
		{"id": "seville", "position": Vector3(-14.0, 0.0, 16.0)},
	]

	# 1. Open sea tap keeps target (y snapped to 0)
	var open_route := RoutePlanner.plan_route(Vector3.ZERO, Vector3(5.0, 3.0, -7.0), ports)
	if open_route.size() != 1 or open_route[0].distance_to(Vector3(5.0, 0.0, -7.0)) > EPS:
		failures.append("open sea route mismatch: %s" % str(open_route))

	# 2. Tap within snap_radius (2.5) snaps to port position
	var port_route := RoutePlanner.plan_route(Vector3.ZERO, Vector3(-25.0, 0.0, 11.0), ports)
	if port_route.size() != 1 or port_route[0].distance_to(Vector3(-26.0, 0.0, 10.0)) > EPS:
		failures.append("port snap route mismatch: %s" % str(port_route))

	return failures
