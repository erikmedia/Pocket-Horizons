class_name IapService
extends RefCounted
## Collector Ship IAP & account-wide entitlement persistence (GDD §2, §12).

const ENTITLEMENTS_PATH := "user://account_entitlements.json"
const BUNDLE_SKU := "collector_bundle"

const COLLECTOR_SHIP_SKUS := {
	"ship_collector_pearl_dhow": 2.99,
	"ship_collector_royal_caravela": 3.99,
	"ship_collector_jade_junk": 4.99,
	"ship_collector_golden_carrack": 4.99,
}
const BUNDLE_PRICE := 9.99

const COLLECTOR_CARGO_BONUS := 0.15
const COLLECTOR_SPEED_BONUS := 0.10
const COLLECTOR_FOG_RADIUS_BONUS := 0.20

var _owned_ships: Dictionary = {}
var _entitlements_path: String = ENTITLEMENTS_PATH


func _init(entitlements_path: String = ENTITLEMENTS_PATH) -> void:
	_entitlements_path = entitlements_path
	load_entitlements()


func purchase_sku(sku: String) -> bool:
	if sku == BUNDLE_SKU:
		for ship_id in COLLECTOR_SHIP_SKUS.keys():
			_owned_ships[ship_id] = true
		save_entitlements()
		return true
	if COLLECTOR_SHIP_SKUS.has(sku):
		_owned_ships[sku] = true
		save_entitlements()
		return true
	return false


func is_owned(ship_id: String) -> bool:
	return bool(_owned_ships.get(ship_id, false))


func has_any_collector_ship(fleet: Array) -> bool:
	for entry in fleet:
		var ship_id := ""
		if entry is Dictionary:
			ship_id = String(entry.get("ship_id", ""))
		elif entry is String:
			ship_id = entry
		if COLLECTOR_SHIP_SKUS.has(ship_id):
			return true
	return false


func get_fog_reveal_multiplier(fleet: Array) -> float:
	return 1.0 + COLLECTOR_FOG_RADIUS_BONUS if has_any_collector_ship(fleet) else 1.0


func save_entitlements() -> bool:
	var file := FileAccess.open(_entitlements_path, FileAccess.WRITE)
	if file == null:
		return false
	var payload := {"owned_ships": _owned_ships.keys()}
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func load_entitlements() -> bool:
	_owned_ships.clear()
	if not FileAccess.file_exists(_entitlements_path):
		return false
	var file := FileAccess.open(_entitlements_path, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not (parsed is Dictionary):
		return false
	var raw_owned: Variant = parsed.get("owned_ships", [])
	if raw_owned is Array:
		for ship_id in raw_owned:
			var clean_id := String(ship_id)
			if COLLECTOR_SHIP_SKUS.has(clean_id):
				_owned_ships[clean_id] = true
	return true
