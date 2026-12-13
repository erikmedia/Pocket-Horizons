class_name ShipCatalog
extends RefCounted

const DEFAULT_SHIPS_CSV := "res://data/ships.csv"

static var _cached_ships: Dictionary = {}


static func load_ships(csv_path: String = DEFAULT_SHIPS_CSV) -> Dictionary:
	var ships: Dictionary = {}
	var file := FileAccess.open(csv_path, FileAccess.READ)
	if file == null:
		push_error("ShipCatalog: failed to open %s (err=%d)" % [csv_path, FileAccess.get_open_error()])
		return ships

	if file.eof_reached():
		return ships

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

		var ship_id := row[col_idx["id"]].strip_edges()
		if ship_id.is_empty():
			continue

		var propulsion_str := row[col_idx["propulsion"]].strip_edges().to_lower()
		var propulsion := (
			SailingMath.PropulsionType.OAR
			if propulsion_str == "oar"
			else SailingMath.PropulsionType.SAIL
		)

		ships[ship_id] = {
			"id": ship_id,
			"name": row[col_idx["name"]].strip_edges(),
			"tier": row[col_idx["tier"]].strip_edges().to_int(),
			"propulsion": propulsion,
			"base_knots": row[col_idx["base_knots"]].strip_edges().to_float(),
			"cargo_capacity": row[col_idx["cargo_capacity"]].strip_edges().to_int(),
			"max_crew": row[col_idx["max_crew"]].strip_edges().to_int(),
			"cost": row[col_idx["cost"]].strip_edges().to_int(),
		}

	if csv_path == DEFAULT_SHIPS_CSV:
		_cached_ships = ships
	return ships


static func get_ship(id: String) -> Dictionary:
	if _cached_ships.is_empty():
		_cached_ships = load_ships()
	return _cached_ships.get(id, {})
