class_name GoodCatalog
extends RefCounted

const DEFAULT_GOODS_CSV := "res://data/goods.csv"
const DEFAULT_TABOOS_CSV := "res://data/taboos.csv"

static var _cached_taboos: Array[Dictionary] = []


static func load_goods(csv_path: String = DEFAULT_GOODS_CSV) -> Dictionary:
	var goods: Dictionary = {}
	var file := FileAccess.open(csv_path, FileAccess.READ)
	if file == null:
		push_error("GoodCatalog: failed to open %s (err=%d)" % [csv_path, FileAccess.get_open_error()])
		return goods

	if file.eof_reached():
		return goods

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

		var good_id := row[col_idx["id"]].strip_edges()
		if good_id.is_empty():
			continue

		goods[good_id] = {
			"id": good_id,
			"name": row[col_idx["name"]].strip_edges(),
			"origin_region": row[col_idx["origin_region"]].strip_edges(),
			"is_specialty": row[col_idx["is_specialty"]].strip_edges() == "true",
			"specialty_port": row[col_idx["specialty_port"]].strip_edges(),
			"base_price": row[col_idx["base_price"]].strip_edges().to_int(),
		}

	return goods


static func load_taboos(csv_path: String = DEFAULT_TABOOS_CSV) -> Array[Dictionary]:
	var taboos: Array[Dictionary] = []
	var file := FileAccess.open(csv_path, FileAccess.READ)
	if file == null:
		push_error("GoodCatalog: failed to open %s (err=%d)" % [csv_path, FileAccess.get_open_error()])
		return taboos

	if file.eof_reached():
		return taboos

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

		var region := row[col_idx["region"]].strip_edges()
		var good_id := row[col_idx["good_id"]].strip_edges()
		if region.is_empty() or good_id.is_empty():
			continue

		taboos.append({
			"region": region,
			"sub_region": row[col_idx["sub_region"]].strip_edges(),
			"good_id": good_id,
		})

	if csv_path == DEFAULT_TABOOS_CSV:
		_cached_taboos = taboos
	return taboos


static func is_forbidden(
	region: String,
	sub_region: String,
	good_id: String,
	taboos: Array[Dictionary] = []
) -> bool:
	if taboos.is_empty():
		if _cached_taboos.is_empty():
			_cached_taboos = load_taboos()
		taboos = _cached_taboos

	for entry: Dictionary in taboos:
		if entry["good_id"] != good_id:
			continue
		if entry["region"] != region:
			continue
		var taboo_sub: String = entry["sub_region"]
		if taboo_sub.is_empty() or taboo_sub == sub_region:
			return true

	return false
