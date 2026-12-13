class_name PortCatalog
extends RefCounted

const DEFAULT_PORTS_CSV := "res://data/ports.csv"
const _WorldProjection := preload("res://scripts/world/world_projection.gd")


static func load_ports(csv_path: String = DEFAULT_PORTS_CSV) -> Array[Dictionary]:
	var ports: Array[Dictionary] = []
	var file := FileAccess.open(csv_path, FileAccess.READ)
	if file == null:
		push_error("PortCatalog: failed to open %s (err=%d)" % [csv_path, FileAccess.get_open_error()])
		return ports

	if file.eof_reached():
		return ports

	var headers := file.get_csv_line()
	var col_idx := {}
	for i in headers.size():
		col_idx[headers[i].strip_edges()] = i

	while not file.eof_reached():
		var row := file.get_csv_line()
		if row.is_empty() or (row.size() == 1 and row[0].strip_edges().is_empty()):
			continue
		if row.size() < headers.size():
			continue

		var lat := row[col_idx["lat"]].to_float()
		var lon := row[col_idx["lon"]].to_float()
		var port_id := row[col_idx["id"]].strip_edges()
		if port_id.is_empty():
			continue

		ports.append({
			"id": port_id,
			"name": row[col_idx["name"]].strip_edges(),
			"region": row[col_idx["region"]].strip_edges(),
			"sub_region": row[col_idx["sub_region"]].strip_edges(),
			"harbor_style": row[col_idx["harbor_style"]].strip_edges(),
			"port_type": row[col_idx["port_type"]].strip_edges(),
			"is_home_port": row[col_idx["is_home_port"]].strip_edges() == "true",
			"specialty_good_id": row[col_idx["specialty_good_id"]].strip_edges(),
			"wave": row[col_idx["wave"]].strip_edges(),
			"lat": lat,
			"lon": lon,
			"position": _WorldProjection.lon_lat_to_godot(lon, lat),
		})

	return ports
