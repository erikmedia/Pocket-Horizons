extends RefCounted
## Unit tests for RoutePlanner waypoint, port-snap, A* coastal routing, and connectivity.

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

	# 3. Multi-waypoint coastal routing around Iberia (lisbon -> seville) & Med (barcelona -> venice)
	var lisbon := Vector3(-18.28, 0.0, -77.44)
	var seville := Vector3(-11.96, 0.0, -74.78)
	var iberia_route := RoutePlanner.plan_route(lisbon, seville)
	if iberia_route.size() < 2:
		failures.append("expected multi-waypoint coastal route lisbon->seville, got %s" % str(iberia_route))
	elif iberia_route[iberia_route.size() - 1].distance_to(seville) > EPS:
		failures.append("iberia route final waypoint mismatch: %s" % str(iberia_route))
	else:
		_check_water_route("lisbon->seville", lisbon, iberia_route, failures)

	var barcelona := Vector3(4.34, 0.0, -82.78)
	var venice := Vector3(24.64, 0.0, -90.88)
	var med_route := RoutePlanner.plan_route(barcelona, venice)
	if med_route.size() < 2:
		failures.append("expected multi-waypoint route barcelona->venice, got %s" % str(med_route))
	elif med_route[med_route.size() - 1].distance_to(venice) > EPS:
		failures.append("med route final waypoint mismatch: %s" % str(med_route))
	else:
		_check_water_route("barcelona->venice", barcelona, med_route, failures)

	# 4. Global connectivity chain: lisbon -> seville -> venice -> aden -> malacca -> nagasaki
	var chain: Array[Dictionary] = [
		{"name": "lisbon", "pos": lisbon},
		{"name": "seville", "pos": seville},
		{"name": "venice", "pos": venice},
		{"name": "aden", "pos": Vector3(90.04, 0.0, -25.58)},
		{"name": "malacca", "pos": Vector3(204.50, 0.0, -4.38)},
		{"name": "nagasaki", "pos": Vector3(259.76, 0.0, -65.50)},
	]
	for i: int in range(chain.size() - 1):
		var a: Dictionary = chain[i]
		var b: Dictionary = chain[i + 1]
		var leg_label := "%s->%s" % [a["name"], b["name"]]
		var route := RoutePlanner.plan_route(a["pos"], b["pos"])
		if route.is_empty():
			failures.append("empty route for %s" % leg_label)
			continue
		if route[route.size() - 1].distance_to(b["pos"]) > EPS:
			failures.append("%s did not reach destination: %s" % [leg_label, str(route[route.size() - 1])])
		_check_water_route(leg_label, a["pos"], route, failures)

	# 5. Inland tap snaps to navigable water without crossing land
	var inland_route := RoutePlanner.plan_route(Vector3(-19.5, 0.0, -77.5), Vector3(-8.0, 0.0, -82.0), ports)
	if inland_route.is_empty():
		failures.append("inland tap route returned empty")
	else:
		for wp in inland_route:
			if not RoutePlanner.is_water_world(wp):
				failures.append("inland tap waypoint landed on non-water: %s" % str(wp))

	return failures


static func _check_water_route(label: String, start_pos: Vector3, route: PackedVector3Array, failures: Array[String]) -> void:
	var prev := Vector3(start_pos.x, 0.0, start_pos.z)
	for wp: Vector3 in route:
		if not RoutePlanner.is_water_world(wp):
			failures.append("%s waypoint on land: %s" % [label, str(wp)])
			return
		var dist := prev.distance_to(wp)
		var steps := maxi(1, int(ceil(dist / 0.75)))
		for s: int in range(1, steps):
			var pt := prev.lerp(wp, float(s) / float(steps))
			if not RoutePlanner.is_water_world(pt):
				failures.append("%s segment crossed land at %s (from %s to %s)" % [label, str(pt), str(prev), str(wp)])
				return
		prev = wp
