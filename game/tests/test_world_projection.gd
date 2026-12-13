extends RefCounted
## Unit tests for WorldProjection and PortCatalog (landmass_projection.json + 29 launch ports).

const WorldProjectionScript := preload("res://scripts/world/world_projection.gd")
const PortCatalogScript := preload("res://scripts/world/port_catalog.gd")
const EPS := 0.001


static func run() -> Array[String]:
	var failures: Array[String] = []

	# 1. Lisbon projection: lon=-9.14, lat=38.72 -> x=-18.28, y=0.0, z=-77.44
	var lisbon_pos: Vector3 = WorldProjectionScript.lon_lat_to_godot(-9.14, 38.72)
	if lisbon_pos.distance_to(Vector3(-18.28, 0.0, -77.44)) > EPS:
		failures.append("lisbon projection mismatch: %s" % str(lisbon_pos))

	# 2. Inverse projection round-trip
	var back: Vector2 = WorldProjectionScript.godot_to_lon_lat(lisbon_pos)
	if back.distance_to(Vector2(-9.14, 38.72)) > EPS:
		failures.append("inverse projection mismatch: %s" % str(back))

	# 3. PortCatalog loads 25 trade ports + 4 waystations = 29 entries
	var ports: Array[Dictionary] = PortCatalogScript.load_ports()
	if ports.size() != 29:
		failures.append("expected 29 launch ports, got %d" % ports.size())

	var trade_count := 0
	var waystation_count := 0
	var found_lisbon := false
	var found_st_helena := false
	var found_nagasaki := false
	for p in ports:
		if p["port_type"] == "trade":
			trade_count += 1
		elif p["port_type"] == "waystation":
			waystation_count += 1
		if p["id"] == "lisbon" and p["is_home_port"] == true:
			found_lisbon = true
		elif p["id"] == "st_helena" and p["position"].distance_to(Vector3(-11.40, 0.0, 31.94)) <= EPS:
			found_st_helena = true
		elif p["id"] == "nagasaki" and p["position"].distance_to(Vector3(259.76, 0.0, -65.50)) <= EPS:
			found_nagasaki = true

	if trade_count != 25 or waystation_count != 4 or not (found_lisbon and found_st_helena and found_nagasaki):
		failures.append("port breakdown mismatch: trade=%d waystation=%d lisbon=%s st_helena=%s nagasaki=%s" % [
			trade_count, waystation_count, str(found_lisbon), str(found_st_helena), str(found_nagasaki)
		])

	return failures
