class_name ContractsSystem
extends RefCounted

const MAX_ACTIVE_CONTRACTS := 3
const DEFAULT_CONTRACTS_CSV := "res://data/contracts.csv"

const CAPTAIN_RANKS: Array[Dictionary] = [
	{"rank": 1, "title": "Deckhand", "threshold": 0},
	{"rank": 2, "title": "Mate", "threshold": 50},
	{"rank": 3, "title": "Boatswain", "threshold": 150},
	{"rank": 4, "title": "Skipper", "threshold": 350},
	{"rank": 5, "title": "Captain", "threshold": 700},
	{"rank": 6, "title": "Commodore", "threshold": 1200},
	{"rank": 7, "title": "Navigator", "threshold": 2000},
	{"rank": 8, "title": "Grand Admiral", "threshold": 3200},
]


static func load_contract_templates(csv_path: String = DEFAULT_CONTRACTS_CSV) -> Array[Dictionary]:
	var templates: Array[Dictionary] = []
	var file := FileAccess.open(csv_path, FileAccess.READ)
	if file == null:
		push_error("ContractsSystem: failed to open %s (err=%d)" % [csv_path, FileAccess.get_open_error()])
		return templates

	if file.eof_reached():
		return templates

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

		var contract_id := row[col_idx["id"]].strip_edges()
		if contract_id.is_empty():
			continue

		templates.append({
			"id": contract_id,
			"title": row[col_idx["title"]].strip_edges(),
			"good_id": row[col_idx["good_id"]].strip_edges(),
			"qty": maxi(1, row[col_idx["qty"]].strip_edges().to_int()),
			"origin_region": row[col_idx["origin_region"]].strip_edges(),
			"dest_port_id": row[col_idx["dest_port_id"]].strip_edges(),
			"reward_gold": maxi(0, row[col_idx["reward_gold"]].strip_edges().to_int()),
			"reward_rep": maxi(0, row[col_idx["reward_rep"]].strip_edges().to_int()),
			"express_days": maxi(0, row[col_idx["express_days"]].strip_edges().to_int()),
			"express_bonus_gold": maxi(0, row[col_idx["express_bonus_gold"]].strip_edges().to_int()),
			"min_rank": clampi(row[col_idx["min_rank"]].strip_edges().to_int(), 1, CAPTAIN_RANKS.size()),
		})

	return templates


static func get_rank_for_rep(rep: int) -> Dictionary:
	var current: Dictionary = CAPTAIN_RANKS[0]
	var next_threshold: int = int(CAPTAIN_RANKS[1]["threshold"]) if CAPTAIN_RANKS.size() > 1 else -1

	for i in CAPTAIN_RANKS.size():
		var entry: Dictionary = CAPTAIN_RANKS[i]
		if rep >= int(entry["threshold"]):
			current = entry
			if i + 1 < CAPTAIN_RANKS.size():
				next_threshold = int(CAPTAIN_RANKS[i + 1]["threshold"])
			else:
				next_threshold = -1
		else:
			break

	return {
		"rank": int(current["rank"]),
		"title": String(current["title"]),
		"next_threshold": next_threshold,
	}


static func generate_port_board(
	port_id: String,
	captain_rank: int,
	templates: Array[Dictionary],
	rng: RandomNumberGenerator = null
) -> Array[Dictionary]:
	var pool: Array[Dictionary] = []
	for tpl in templates:
		if String(tpl.get("dest_port_id", "")) == port_id:
			continue
		if int(tpl.get("min_rank", 1)) > captain_rank:
			continue
		pool.append(tpl)

	if pool.is_empty():
		return []

	var local_rng := rng
	if local_rng == null:
		local_rng = RandomNumberGenerator.new()
		local_rng.randomize()

	for i in range(pool.size() - 1, 0, -1):
		var j := local_rng.randi_range(0, i)
		var tmp: Dictionary = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp

	var target_count := local_rng.randi_range(3, 5)
	var count := mini(target_count, pool.size())
	var board: Array[Dictionary] = []
	for i in count:
		board.append(pool[i].duplicate())

	return board


static func accept_contract(
	active_contracts: Array[Dictionary],
	contract: Dictionary,
	current_day: int
) -> bool:
	if active_contracts.size() >= MAX_ACTIVE_CONTRACTS:
		return false

	var contract_id := String(contract.get("id", ""))
	if contract_id.is_empty():
		return false

	for existing in active_contracts:
		if String(existing.get("id", "")) == contract_id:
			return false

	var accepted := contract.duplicate()
	accepted["accepted_day"] = current_day
	active_contracts.append(accepted)
	return true


static func try_complete_contracts(state, port_id: String, current_day: int) -> Array[Dictionary]:
	var completed: Array[Dictionary] = []
	if state == null:
		return completed

	var raw_active: Variant = state.get("active_contracts")
	if not (raw_active is Array):
		return completed
	var active_contracts: Array = raw_active

	var raw_cargo: Variant = state.get("cargo")
	if not (raw_cargo is Dictionary):
		return completed
	var cargo: Dictionary = raw_cargo

	for i in range(active_contracts.size() - 1, -1, -1):
		var raw_entry: Variant = active_contracts[i]
		if not (raw_entry is Dictionary):
			continue
		var contract: Dictionary = raw_entry
		if String(contract.get("dest_port_id", "")) != port_id:
			continue

		var good_id := String(contract.get("good_id", ""))
		var qty := int(contract.get("qty", 0))
		if good_id.is_empty() or qty <= 0:
			continue
		if int(cargo.get(good_id, 0)) < qty:
			continue

		if state.has_method("remove_cargo"):
			state.remove_cargo(good_id, qty)
		else:
			var remaining := int(cargo.get(good_id, 0)) - qty
			if remaining <= 0:
				cargo.erase(good_id)
			else:
				cargo[good_id] = remaining

		var reward_gold := int(contract.get("reward_gold", 0))
		var express_days := int(contract.get("express_days", 0))
		var accepted_day := int(contract.get("accepted_day", current_day))
		var is_express := express_days > 0 and (current_day - accepted_day) <= express_days
		var total_gold := reward_gold + (int(contract.get("express_bonus_gold", 0)) if is_express else 0)
		var reward_rep := int(contract.get("reward_rep", 0))

		if state.get("gold") != null:
			state.set("gold", int(state.get("gold")) + total_gold)
		if state.get("guild_rep") != null:
			state.set("guild_rep", int(state.get("guild_rep")) + reward_rep)
		elif state.get("reputation") != null:
			state.set("reputation", int(state.get("reputation")) + reward_rep)
		if state.get("fame") != null:
			state.set("fame", int(state.get("fame")) + reward_rep)

		var result := contract.duplicate()
		result["gold_awarded"] = total_gold
		result["rep_awarded"] = reward_rep
		result["express_achieved"] = is_express
		completed.append(result)
		active_contracts.remove_at(i)

	return completed
