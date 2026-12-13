class_name RoutePlanner
extends RefCounted
## Plans tap-to-sail routes on the water plane (y = 0) with port snapping,
## 8-directional A* over the baked ocean nav grid, and line-of-sight smoothing.

const DEFAULT_SNAP_RADIUS := 2.5
const NAV_GRID_PATH := "res://data/ocean_nav_grid.json"
const SQRT2 := 1.41421356237

static var _grid_loaded := false
static var _grid_valid := false
static var _x_min := -45.0
static var _z_min := -135.0
static var _cell_size := 1.5
static var _cols := 0
static var _rows := 0
static var _grid: PackedByteArray = PackedByteArray()


static func plan_route(
	start_pos: Vector3,
	target_pos: Vector3,
	ports: Array[Dictionary] = [],
	snap_radius: float = DEFAULT_SNAP_RADIUS
) -> PackedVector3Array:
	var start := Vector3(start_pos.x, 0.0, start_pos.z)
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

	_ensure_grid_loaded()
	if not _grid_valid:
		return PackedVector3Array([snapped_pos])

	var start_cell := _world_to_cell(start.x, start.z)
	if not _is_navigable(start_cell.x, start_cell.y):
		start_cell = _find_nearest_water_cell(start_cell)
		if start_cell.x < 0:
			return PackedVector3Array()

	var dest_cell := _world_to_cell(snapped_pos.x, snapped_pos.z)
	var final_pos := snapped_pos
	if not _is_navigable(dest_cell.x, dest_cell.y):
		dest_cell = _find_nearest_water_cell(dest_cell)
		if dest_cell.x < 0:
			return PackedVector3Array()
		final_pos = _cell_to_world(dest_cell.x, dest_cell.y)

	if start_cell == dest_cell:
		return PackedVector3Array([final_pos])

	# Fast path: direct line of sight across open water
	if _has_line_of_sight(start, final_pos):
		return PackedVector3Array([final_pos])

	var cell_path := _astar(start_cell, dest_cell)
	if cell_path.is_empty():
		return PackedVector3Array()

	# Convert cell path to world positions (preserving exact start & final_pos)
	var raw_pts: Array[Vector3] = [start]
	for i: int in range(1, cell_path.size() - 1):
		var c := cell_path[i]
		raw_pts.append(_cell_to_world(c.x, c.y))
	raw_pts.append(final_pos)

	return _smooth_path(raw_pts)


static func is_water_world(pos: Vector3) -> bool:
	_ensure_grid_loaded()
	if not _grid_valid:
		return true
	var cell := _world_to_cell(pos.x, pos.z)
	return _is_navigable(cell.x, cell.y)


static func _ensure_grid_loaded() -> void:
	if _grid_loaded:
		return
	_grid_loaded = true
	if not FileAccess.file_exists(NAV_GRID_PATH):
		return
	var f := FileAccess.open(NAV_GRID_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	_x_min = float(d.get("x_min", -45.0))
	_z_min = float(d.get("z_min", -135.0))
	_cell_size = float(d.get("cell_size", 1.5))
	_cols = int(d.get("cols", 0))
	_rows = int(d.get("rows", 0))
	var rows_arr: Variant = d.get("grid", [])
	if _cols <= 0 or _rows <= 0 or not (rows_arr is Array) or (rows_arr as Array).size() != _rows:
		return

	_grid.resize(_cols * _rows)
	var rows_list: Array = rows_arr
	for r: int in range(_rows):
		var row_str := str(rows_list[r])
		var bytes := row_str.to_ascii_buffer()
		var offset := r * _cols
		var limit := mini(bytes.size(), _cols)
		for c: int in range(limit):
			_grid[offset + c] = 1 if bytes[c] == 49 else 0
	_grid_valid = true


static func _world_to_cell(wx: float, wz: float) -> Vector2i:
	return Vector2i(
		clampi(int(floor((wx - _x_min) / _cell_size)), 0, _cols - 1),
		clampi(int(floor((wz - _z_min) / _cell_size)), 0, _rows - 1)
	)


static func _cell_to_world(cx: int, cy: int) -> Vector3:
	return Vector3(
		_x_min + (float(cx) + 0.5) * _cell_size,
		0.0,
		_z_min + (float(cy) + 0.5) * _cell_size
	)


static func _is_navigable(cx: int, cy: int) -> bool:
	if cx < 0 or cx >= _cols or cy < 0 or cy >= _rows:
		return false
	return _grid[cy * _cols + cx] == 0


static func _find_nearest_water_cell(origin: Vector2i) -> Vector2i:
	if _is_navigable(origin.x, origin.y):
		return origin
	var total := _cols * _rows
	var visited := PackedByteArray()
	visited.resize(total)
	visited.fill(0)
	var queue: Array[Vector2i] = [origin]
	visited[origin.y * _cols + origin.x] = 1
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
			if nx < 0 or nx >= _cols or ny < 0 or ny >= _rows:
				continue
			var nidx := ny * _cols + nx
			if visited[nidx] == 1:
				continue
			if _grid[nidx] == 0:
				return Vector2i(nx, ny)
			visited[nidx] = 1
			queue.append(Vector2i(nx, ny))
	return Vector2i(-1, -1)


static func _astar(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var total := _cols * _rows
	var g_score := PackedFloat32Array()
	g_score.resize(total)
	g_score.fill(INF)

	var f_score := PackedFloat32Array()
	f_score.resize(total)
	f_score.fill(INF)

	var came_from := PackedInt32Array()
	came_from.resize(total)
	came_from.fill(-1)

	var closed := PackedByteArray()
	closed.resize(total)
	closed.fill(0)

	var start_idx := start.y * _cols + start.x
	var goal_idx := goal.y * _cols + goal.x
	g_score[start_idx] = 0.0
	f_score[start_idx] = _octile(start.x, start.y, goal.x, goal.y)

	var heap: Array[int] = [start_idx]

	const DX: Array[int] = [1, -1, 0, 0, 1, 1, -1, -1]
	const DY: Array[int] = [0, 0, 1, -1, 1, -1, 1, -1]
	const COST: Array[float] = [1.0, 1.0, 1.0, 1.0, SQRT2, SQRT2, SQRT2, SQRT2]

	while not heap.is_empty():
		var cur_idx := _heap_pop(heap, f_score)
		if cur_idx == goal_idx:
			return _reconstruct_path(came_from, goal_idx)
		if closed[cur_idx] == 1:
			continue
		closed[cur_idx] = 1

		var cx := cur_idx % _cols
		var cy := int(cur_idx / _cols)
		var cur_g := g_score[cur_idx]

		for i: int in range(8):
			var nx := cx + DX[i]
			var ny := cy + DY[i]
			if nx < 0 or nx >= _cols or ny < 0 or ny >= _rows:
				continue
			var nidx := ny * _cols + nx
			if closed[nidx] == 1 or _grid[nidx] == 1:
				continue
			if i >= 4:
				# Corner-cutting guard: both adjacent cardinal cells must be water
				if _grid[cy * _cols + nx] == 1 or _grid[ny * _cols + cx] == 1:
					continue
			var tentative_g := cur_g + COST[i]
			if tentative_g < g_score[nidx]:
				came_from[nidx] = cur_idx
				g_score[nidx] = tentative_g
				f_score[nidx] = tentative_g + _octile(nx, ny, goal.x, goal.y)
				_heap_push(heap, nidx, f_score)

	return []


static func _octile(x0: int, y0: int, x1: int, y1: int) -> float:
	var dx := absi(x1 - x0)
	var dy := absi(y1 - y0)
	return float(dx + dy) + (SQRT2 - 2.0) * float(mini(dx, dy))


static func _heap_push(heap: Array[int], idx: int, f_score: PackedFloat32Array) -> void:
	heap.append(idx)
	var pos := heap.size() - 1
	var f_val := f_score[idx]
	while pos > 0:
		var parent := (pos - 1) >> 1
		var p_idx := heap[parent]
		if f_val >= f_score[p_idx]:
			break
		heap[pos] = p_idx
		pos = parent
	heap[pos] = idx


static func _heap_pop(heap: Array[int], f_score: PackedFloat32Array) -> int:
	var top := heap[0]
	var last := heap.pop_back() as int
	if not heap.is_empty():
		heap[0] = last
		var pos := 0
		var size := heap.size()
		var f_val := f_score[last]
		while true:
			var left := (pos << 1) + 1
			if left >= size:
				break
			var smallest := left
			var right := left + 1
			if right < size and f_score[heap[right]] < f_score[heap[left]]:
				smallest = right
			if f_val <= f_score[heap[smallest]]:
				break
			heap[pos] = heap[smallest]
			pos = smallest
		heap[pos] = last
	return top


static func _reconstruct_path(came_from: PackedInt32Array, goal_idx: int) -> Array[Vector2i]:
	var rev: Array[Vector2i] = []
	var cur := goal_idx
	while cur != -1:
		rev.append(Vector2i(cur % _cols, int(cur / _cols)))
		cur = came_from[cur]
	rev.reverse()
	return rev


static func _smooth_path(pts: Array[Vector3]) -> PackedVector3Array:
	if pts.size() <= 2:
		return PackedVector3Array([pts[pts.size() - 1]])
	var result := PackedVector3Array()
	var anchor := 0
	var n := pts.size()
	while anchor < n - 1:
		var furthest := anchor + 1
		for probe: int in range(n - 1, anchor + 1, -1):
			if _has_line_of_sight(pts[anchor], pts[probe]):
				furthest = probe
				break
		result.append(pts[furthest])
		anchor = furthest
	return result


static func _has_line_of_sight(a: Vector3, b: Vector3) -> bool:
	var gx0 := clampf((a.x - _x_min) / _cell_size, 0.0, float(_cols) - 0.001)
	var gz0 := clampf((a.z - _z_min) / _cell_size, 0.0, float(_rows) - 0.001)
	var gx1 := clampf((b.x - _x_min) / _cell_size, 0.0, float(_cols) - 0.001)
	var gz1 := clampf((b.z - _z_min) / _cell_size, 0.0, float(_rows) - 0.001)

	var cx := int(floor(gx0))
	var cz := int(floor(gz0))
	var end_x := int(floor(gx1))
	var end_z := int(floor(gz1))

	if not _is_navigable(cx, cz) or not _is_navigable(end_x, end_z):
		return false

	var dx := gx1 - gx0
	var dz := gz1 - gz0
	var step_x := 1 if dx > 0.0 else (-1 if dx < 0.0 else 0)
	var step_z := 1 if dz > 0.0 else (-1 if dz < 0.0 else 0)

	var t_delta_x := absf(1.0 / dx) if step_x != 0 else INF
	var t_delta_z := absf(1.0 / dz) if step_z != 0 else INF

	var t_max_x := INF
	if step_x > 0:
		t_max_x = (float(cx + 1) - gx0) * t_delta_x
	elif step_x < 0:
		t_max_x = (gx0 - float(cx)) * t_delta_x

	var t_max_z := INF
	if step_z > 0:
		t_max_z = (float(cz + 1) - gz0) * t_delta_z
	elif step_z < 0:
		t_max_z = (gz0 - float(cz)) * t_delta_z

	var max_steps := _cols + _rows
	for _step: int in range(max_steps):
		if cx == end_x and cz == end_z:
			return true
		if absf(t_max_x - t_max_z) < 1e-5:
			# Diagonal corner crossing: require both cardinal neighbors to be water
			if not _is_navigable(cx + step_x, cz) or not _is_navigable(cx, cz + step_z):
				return false
			cx += step_x
			cz += step_z
			t_max_x += t_delta_x
			t_max_z += t_delta_z
		elif t_max_x < t_max_z:
			cx += step_x
			t_max_x += t_delta_x
		else:
			cz += step_z
			t_max_z += t_delta_z
		if not _is_navigable(cx, cz):
			return false
	return false
