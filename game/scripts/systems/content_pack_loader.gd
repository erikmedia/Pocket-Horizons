class_name ContentPackLoader
extends RefCounted

const DEFAULT_REGISTRY_PATH := "res://content/_registry.json"
const CONTENT_ROOT := "res://content"
const _PortCatalog := preload("res://scripts/world/port_catalog.gd")
const _GoodCatalog := preload("res://scripts/economy/good_catalog.gd")


static func load_registry(path: String = DEFAULT_REGISTRY_PATH) -> Array[String]:
	var enabled_packs: Array[String] = []
	if not FileAccess.file_exists(path):
		return enabled_packs

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return enabled_packs

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed == null:
		return enabled_packs

	var raw_list: Array = []
	if parsed is Array:
		raw_list = parsed
	elif parsed is Dictionary:
		var packs_val: Variant = parsed.get("packs", [])
		if packs_val is Array:
			raw_list = packs_val
	else:
		return enabled_packs

	for entry in raw_list:
		var pack_id := ""
		var entry_enabled := true
		if entry is String:
			pack_id = entry.strip_edges()
		elif entry is Dictionary:
			pack_id = String(entry.get("id", "")).strip_edges()
			entry_enabled = bool(entry.get("enabled", true))

		if pack_id.is_empty() or not entry_enabled or enabled_packs.has(pack_id):
			continue

		var pack_json_path := "%s/%s/pack.json" % [CONTENT_ROOT, pack_id]
		if not FileAccess.file_exists(pack_json_path):
			continue

		var pack_file := FileAccess.open(pack_json_path, FileAccess.READ)
		if pack_file == null:
			continue

		var pack_meta: Variant = JSON.parse_string(pack_file.get_as_text())
		if not (pack_meta is Dictionary):
			continue
		if not bool(pack_meta.get("enabled", true)):
			continue

		enabled_packs.append(pack_id)

	return enabled_packs


static func load_all_ports(base_ports_csv: String = _PortCatalog.DEFAULT_PORTS_CSV) -> Array[Dictionary]:
	var ports: Array[Dictionary] = []
	var index_by_id: Dictionary = {}

	if FileAccess.file_exists(base_ports_csv):
		for port in _PortCatalog.load_ports(base_ports_csv):
			var pid := String(port.get("id", ""))
			if pid.is_empty():
				continue
			index_by_id[pid] = ports.size()
			ports.append(port)

	for pack_id in load_registry():
		var pack_ports_csv := "%s/%s/data/ports.csv" % [CONTENT_ROOT, pack_id]
		if not FileAccess.file_exists(pack_ports_csv):
			continue
		for port in _PortCatalog.load_ports(pack_ports_csv):
			var pid := String(port.get("id", ""))
			if pid.is_empty():
				continue
			if index_by_id.has(pid):
				ports[int(index_by_id[pid])] = port
			else:
				index_by_id[pid] = ports.size()
				ports.append(port)

	return ports


static func load_all_goods(base_goods_csv: String = _GoodCatalog.DEFAULT_GOODS_CSV) -> Dictionary:
	var goods: Dictionary = {}

	if FileAccess.file_exists(base_goods_csv):
		goods.merge(_GoodCatalog.load_goods(base_goods_csv), true)

	for pack_id in load_registry():
		var pack_goods_csv := "%s/%s/data/goods.csv" % [CONTENT_ROOT, pack_id]
		if not FileAccess.file_exists(pack_goods_csv):
			continue
		goods.merge(_GoodCatalog.load_goods(pack_goods_csv), true)

	return goods
