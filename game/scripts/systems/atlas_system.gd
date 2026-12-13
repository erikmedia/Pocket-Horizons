class_name AtlasSystem
extends RefCounted
## Manages Grand Atlas stickers, Fame rewards, and Port Star Ratings (1-5 stars).

const STAR_THRESHOLDS := [0, 1000, 3500, 8000, 16000, 30000]
const PORT_STICKER_FAME := 15
const DISCOVERY_STICKER_FAME := 35
const PORT_STAR_FAME := 20
const MAX_PORT_STARS := 5


static func award_port_sticker(state, port_id: String) -> bool:
	if state == null or port_id.is_empty():
		return false
	return _award_sticker(state, "port_" + port_id, PORT_STICKER_FAME)


static func award_discovery_sticker(state, discovery_id: String) -> bool:
	if state == null or discovery_id.is_empty():
		return false
	return _award_sticker(state, "discovery_" + discovery_id, DISCOVERY_STICKER_FAME)


static func get_port_star_cost(current_stars: int) -> int:
	if current_stars >= MAX_PORT_STARS:
		return 0
	return 500 * (maxi(0, current_stars) + 1)


static func upgrade_port_star(state, port_id: String) -> bool:
	if state == null or port_id.is_empty():
		return false
	var port_stars: Variant = _get_prop(state, "port_stars", null)
	if not (port_stars is Dictionary):
		return false
	var current := int((port_stars as Dictionary).get(port_id, 0))
	if current >= MAX_PORT_STARS:
		return false
	var cost := get_port_star_cost(current)
	var gold := int(_get_prop(state, "gold", 0))
	if gold < cost:
		return false
	_set_prop(state, "gold", gold - cost)
	(port_stars as Dictionary)[port_id] = current + 1
	_set_prop(state, "fame", int(_get_prop(state, "fame", 0)) + PORT_STAR_FAME)
	return true


static func get_completion_percent(state, total_stickers: int) -> float:
	if state == null or total_stickers <= 0:
		return 0.0
	var stickers: Variant = _get_prop(state, "atlas_stickers", null)
	if not (stickers is Array):
		return 0.0
	return clampf((float((stickers as Array).size()) / float(total_stickers)) * 100.0, 0.0, 100.0)


static func _award_sticker(state, sticker_id: String, fame_reward: int) -> bool:
	var stickers: Variant = _get_prop(state, "atlas_stickers", null)
	if not (stickers is Array):
		return false
	if (stickers as Array).has(sticker_id):
		return false
	(stickers as Array).append(sticker_id)
	_set_prop(state, "fame", int(_get_prop(state, "fame", 0)) + fame_reward)
	return true


static func _get_prop(state, key: String, fallback: Variant) -> Variant:
	if state is Dictionary:
		return (state as Dictionary).get(key, fallback)
	var val: Variant = state.get(key)
	return fallback if val == null else val


static func _set_prop(state, key: String, value: Variant) -> void:
	if state is Dictionary:
		(state as Dictionary)[key] = value
	else:
		state.set(key, value)
