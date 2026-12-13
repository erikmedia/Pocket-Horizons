class_name FogOfWar
extends RefCounted
## Sparse coordinate chunk Fog-of-War tracker (GDD §2).

const CHUNK_SIZE := 16.0


static func pos_to_chunk_key(pos: Vector3) -> String:
	var cx := int(floor(pos.x / CHUNK_SIZE))
	var cz := int(floor(pos.z / CHUNK_SIZE))
	return "%d,%d" % [cx, cz]


static func reveal_around(chunks: Dictionary, pos: Vector3, radius_chunks: int = 1) -> Array[String]:
	var newly_revealed: Array[String] = []
	if radius_chunks < 0:
		return newly_revealed
	var cx := int(floor(pos.x / CHUNK_SIZE))
	var cz := int(floor(pos.z / CHUNK_SIZE))
	for dx in range(-radius_chunks, radius_chunks + 1):
		for dz in range(-radius_chunks, radius_chunks + 1):
			var key := "%d,%d" % [cx + dx, cz + dz]
			if not chunks.has(key):
				chunks[key] = true
				newly_revealed.append(key)
	return newly_revealed


static func is_revealed(chunks: Dictionary, pos: Vector3) -> bool:
	return bool(chunks.get(pos_to_chunk_key(pos), false))
