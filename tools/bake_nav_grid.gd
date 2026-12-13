extends SceneTree
## Headless baker that rasterizes landmass_launch.glb onto a 2D water-nav grid
## and writes game/data/ocean_nav_grid.json.
## Run from repo root: godot --headless --path game -s ../tools/bake_nav_grid.gd

const X_MIN := -45.0
const Z_MIN := -135.0
const CELL_SIZE := 1.5
const COLS := 228
const ROWS := 118
const LAND_Y_THRESHOLD := 0.08
const OUTPUT_PATH := "res://data/ocean_nav_grid.json"


func _init() -> void:
	var packed: PackedScene = load("res://assets/models/world/landmass_launch.glb")
	if packed == null:
		push_error("Failed to load landmass_launch.glb")
		quit(1)
		return

	var root := packed.instantiate()
	var grid := PackedByteArray()
	grid.resize(COLS * ROWS)
	grid.fill(0)

	var tri_count := 0
	var land_tri_count := 0
	var meshes: Array[Dictionary] = []
	_collect_meshes(root, Transform3D.IDENTITY, meshes)
	print("Collected %d MeshInstance3D nodes" % meshes.size())

	for entry: Dictionary in meshes:
		var mesh: Mesh = entry["mesh"]
		var xform: Transform3D = entry["xform"]
		var faces: PackedVector3Array = mesh.get_faces()
		var i := 0
		while i + 2 < faces.size():
			tri_count += 1
			var v0 := xform * faces[i]
			var v1 := xform * faces[i + 1]
			var v2 := xform * faces[i + 2]
			i += 3

			var max_y := maxf(v0.y, maxf(v1.y, v2.y))
			if max_y <= LAND_Y_THRESHOLD:
				continue
			land_tri_count += 1

			var min_x := minf(v0.x, minf(v1.x, v2.x))
			var max_x := maxf(v0.x, maxf(v1.x, v2.x))
			var min_z := minf(v0.z, minf(v1.z, v2.z))
			var max_z := maxf(v0.z, maxf(v1.z, v2.z))

			var c0 := clampi(int(floor((min_x - X_MIN) / CELL_SIZE)), 0, COLS - 1)
			var c1 := clampi(int(floor((max_x - X_MIN) / CELL_SIZE)), 0, COLS - 1)
			var r0 := clampi(int(floor((min_z - Z_MIN) / CELL_SIZE)), 0, ROWS - 1)
			var r1 := clampi(int(floor((max_z - Z_MIN) / CELL_SIZE)), 0, ROWS - 1)

			if max_x < X_MIN or min_x > X_MIN + COLS * CELL_SIZE:
				continue
			if max_z < Z_MIN or min_z > Z_MIN + ROWS * CELL_SIZE:
				continue

			var a := Vector2(v0.x, v0.z)
			var b := Vector2(v1.x, v1.z)
			var c := Vector2(v2.x, v2.z)

			for r: int in range(r0, r1 + 1):
				var cz0 := Z_MIN + r * CELL_SIZE
				var cz1 := cz0 + CELL_SIZE
				var row_offset := r * COLS
				for col: int in range(c0, c1 + 1):
					if grid[row_offset + col] == 1:
						continue
					var cx0 := X_MIN + col * CELL_SIZE
					var cx1 := cx0 + CELL_SIZE
					if _tri_overlaps_rect(a, b, c, cx0, cz0, cx1, cz1):
						grid[row_offset + col] = 1

	root.free()
	print("Processed %d triangles (%d above y=%.2f)" % [tri_count, land_tri_count, LAND_Y_THRESHOLD])

	var blocked := 0
	for v: int in grid:
		blocked += v
	print("Initial grid: %d/%d blocked (%.1f%% land)" % [blocked, grid.size(), 100.0 * blocked / grid.size()])

	# Load ports + special waypoints
	var ports := _load_ports()
	ports.append({"id": "smuggler_cove", "pos": Vector3(84.0, 0.0, -28.0)})
	ports.append({"id": "lisbon_spawn", "pos": Vector3(-19.5, 0.0, -77.5)})

	for p: Dictionary in ports:
		var pos: Vector3 = p["pos"]
		var cell := _world_to_cell(pos.x, pos.z)
		var idx := cell.y * COLS + cell.x
		if grid[idx] == 1:
			print("Port/point '%s' at (%.2f, %.2f) cell (%d, %d) was LAND -> clearing to navigable" % [p["id"], pos.x, pos.z, cell.x, cell.y])
			grid[idx] = 0

	# Check connectivity from lisbon_spawn to all ports; carve 4-connected harbor channel if needed
	var lisbon_cell := _world_to_cell(-19.5, -77.5)
	var reachable := _bfs_reachable(grid, lisbon_cell)
	for p: Dictionary in ports:
		var pos: Vector3 = p["pos"]
		var cell := _world_to_cell(pos.x, pos.z)
		var idx := cell.y * COLS + cell.x
		if not reachable[idx]:
			var carved := _carve_harbor_channel(grid, reachable, cell)
			print("Carved %d-cell harbor channel for '%s' from (%d,%d) to open water" % [carved, p["id"], cell.x, cell.y])

	reachable = _bfs_reachable(grid, lisbon_cell)
	var unreachable: Array[String] = []
	for p: Dictionary in ports:
		var pos: Vector3 = p["pos"]
		var cell := _world_to_cell(pos.x, pos.z)
		var idx := cell.y * COLS + cell.x
		if not reachable[idx]:
			unreachable.append("%s (%.2f, %.2f) cell (%d,%d)" % [p["id"], pos.x, pos.z, cell.x, cell.y])

	if unreachable.is_empty():
		print("All %d ports/points are reachable from lisbon_spawn!" % ports.size())
	else:
		print("UNREACHABLE from lisbon_spawn (%d): %s" % [unreachable.size(), ", ".join(unreachable)])
		quit(1)
		return

	# Save JSON
	var rows_json: Array[String] = []
	rows_json.resize(ROWS)
	for r: int in range(ROWS):
		var chars := PackedByteArray()
		chars.resize(COLS)
		var row_offset := r * COLS
		for col: int in range(COLS):
			chars[col] = 49 if grid[row_offset + col] == 1 else 48
		rows_json[r] = chars.get_string_from_ascii()

	var data := {
		"x_min": X_MIN,
		"z_min": Z_MIN,
		"cell_size": CELL_SIZE,
		"cols": COLS,
		"rows": ROWS,
		"grid": rows_json,
	}
	var f := FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Failed to open %s for writing" % OUTPUT_PATH)
		quit(1)
		return
	f.store_string(JSON.stringify(data))
	f.close()
	print("Saved nav grid to %s" % OUTPUT_PATH)
	quit(0)


func _collect_meshes(node: Node, _parent_xform: Transform3D, out: Array[Dictionary]) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			out.append({"mesh": mi.mesh, "xform": Transform3D.IDENTITY})
	for child: Node in node.get_children():
		_collect_meshes(child, Transform3D.IDENTITY, out)


func _world_to_cell(wx: float, wz: float) -> Vector2i:
	return Vector2i(
		clampi(int(floor((wx - X_MIN) / CELL_SIZE)), 0, COLS - 1),
		clampi(int(floor((wz - Z_MIN) / CELL_SIZE)), 0, ROWS - 1)
	)


func _bfs_reachable(grid: PackedByteArray, start: Vector2i) -> PackedByteArray:
	var visited := PackedByteArray()
	visited.resize(COLS * ROWS)
	visited.fill(0)
	var start_idx := start.y * COLS + start.x
	if grid[start_idx] == 1:
		return visited
	var queue: Array[Vector2i] = [start]
	visited[start_idx] = 1
	var head := 0
	const DIRS: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
	]
	while head < queue.size():
		var cur := queue[head]
		head += 1
		for d: Vector2i in DIRS:
			var nx := cur.x + d.x
			var ny := cur.y + d.y
			if nx < 0 or nx >= COLS or ny < 0 or ny >= ROWS:
				continue
			var nidx := ny * COLS + nx
			if visited[nidx] == 1 or grid[nidx] == 1:
				continue
			# Corner-cutting guard for diagonals
			if d.x != 0 and d.y != 0:
				if grid[cur.y * COLS + nx] == 1 or grid[ny * COLS + cur.x] == 1:
					continue
			visited[nidx] = 1
			queue.append(Vector2i(nx, ny))
	return visited


func _carve_harbor_channel(grid: PackedByteArray, reachable: PackedByteArray, start: Vector2i) -> int:
	# 4-connected BFS from start across land/water to find the nearest cell in `reachable`.
	var parent := PackedInt32Array()
	parent.resize(COLS * ROWS)
	parent.fill(-1)
	var start_idx := start.y * COLS + start.x
	parent[start_idx] = start_idx
	var queue: Array[Vector2i] = [start]
	var head := 0
	var target_idx := -1
	const CARDINALS: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	]
	while head < queue.size():
		var cur := queue[head]
		head += 1
		var cur_idx := cur.y * COLS + cur.x
		if reachable[cur_idx] == 1:
			target_idx = cur_idx
			break
		for d: Vector2i in CARDINALS:
			var nx := cur.x + d.x
			var ny := cur.y + d.y
			if nx < 0 or nx >= COLS or ny < 0 or ny >= ROWS:
				continue
			var nidx := ny * COLS + nx
			if parent[nidx] != -1:
				continue
			parent[nidx] = cur_idx
			queue.append(Vector2i(nx, ny))

	if target_idx == -1:
		return 0

	var carved := 0
	var trace := target_idx
	while trace != start_idx:
		if grid[trace] == 1:
			grid[trace] = 0
			carved += 1
		trace = parent[trace]
	if grid[start_idx] == 1:
		grid[start_idx] = 0
		carved += 1
	return carved


func _load_ports() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var f := FileAccess.open("res://data/ports.csv", FileAccess.READ)
	if f == null:
		return result
	var header := f.get_csv_line()
	var id_i := header.find("id")
	var lat_i := header.find("lat")
	var lon_i := header.find("lon")
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() <= maxf(id_i, maxf(lat_i, lon_i)):
			continue
		var pid := row[id_i].strip_edges()
		if pid.is_empty():
			continue
		var lat := row[lat_i].to_float()
		var lon := row[lon_i].to_float()
		result.append({
			"id": pid,
			"pos": Vector3(lon * 2.0, 0.0, -lat * 2.0),
		})
	return result


func _tri_overlaps_rect(a: Vector2, b: Vector2, c: Vector2, x0: float, y0: float, x1: float, y1: float) -> bool:
	# 1. Any triangle vertex inside rect
	if _pt_in_rect(a, x0, y0, x1, y1) or _pt_in_rect(b, x0, y0, x1, y1) or _pt_in_rect(c, x0, y0, x1, y1):
		return true
	# 2. Any rect corner inside triangle
	if _pt_in_tri(Vector2(x0, y0), a, b, c) or _pt_in_tri(Vector2(x1, y0), a, b, c):
		return true
	if _pt_in_tri(Vector2(x0, y1), a, b, c) or _pt_in_tri(Vector2(x1, y1), a, b, c):
		return true
	# 3. Any triangle edge intersects rect
	if _seg_intersects_rect(a, b, x0, y0, x1, y1):
		return true
	if _seg_intersects_rect(b, c, x0, y0, x1, y1):
		return true
	if _seg_intersects_rect(c, a, x0, y0, x1, y1):
		return true
	return false


func _pt_in_rect(p: Vector2, x0: float, y0: float, x1: float, y1: float) -> bool:
	return p.x >= x0 and p.x <= x1 and p.y >= y0 and p.y <= y1


func _pt_in_tri(p: Vector2, a: Vector2, b: Vector2, c: Vector2) -> bool:
	var d1 := (p.x - b.x) * (a.y - b.y) - (a.x - b.x) * (p.y - b.y)
	var d2 := (p.x - c.x) * (b.y - c.y) - (b.x - c.x) * (p.y - c.y)
	var d3 := (p.x - a.x) * (c.y - a.y) - (c.x - a.x) * (p.y - a.y)
	var has_neg := (d1 < 0.0) or (d2 < 0.0) or (d3 < 0.0)
	var has_pos := (d1 > 0.0) or (d2 > 0.0) or (d3 > 0.0)
	return not (has_neg and has_pos)


func _seg_intersects_rect(p0: Vector2, p1: Vector2, x0: float, y0: float, x1: float, y1: float) -> bool:
	var t0 := 0.0
	var t1 := 1.0
	var dx := p1.x - p0.x
	var dy := p1.y - p0.y
	var p := [-dx, dx, -dy, dy]
	var q := [p0.x - x0, x1 - p0.x, p0.y - y0, y1 - p0.y]
	for i: int in range(4):
		if absf(p[i]) < 1e-8:
			if q[i] < 0.0:
				return false
		else:
			var t: float = q[i] / p[i]
			if p[i] < 0.0:
				if t > t1:
					return false
				if t > t0:
					t0 = t
			else:
				if t < t0:
					return false
				if t < t1:
					t1 = t
	return t0 <= t1
