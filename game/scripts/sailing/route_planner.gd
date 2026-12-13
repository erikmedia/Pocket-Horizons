class_name RoutePlanner
extends RefCounted
## Plans tap-to-sail routes on the water plane (y = 0) with port snapping.

const DEFAULT_SNAP_RADIUS := 2.5


static func plan_route(
	_start_pos: Vector3,
	target_pos: Vector3,
	ports: Array[Dictionary] = [],
	snap_radius: float = DEFAULT_SNAP_RADIUS
) -> PackedVector3Array:
	var dest := Vector3(target_pos.x, 0.0, target_pos.z)
	var best_dist := snap_radius
	var snapped_pos := dest

	for port: Dictionary in ports:
		var raw_pos: Variant = port.get("position", null)
		if raw_pos is Vector3:
			var port_pos := Vector3(raw_pos.x, 0.0, raw_pos.z)
			var dist := dest.distance_to(port_pos)
			if dist <= best_dist:
				best_dist = dist
				snapped_pos = port_pos

	return PackedVector3Array([snapped_pos])
