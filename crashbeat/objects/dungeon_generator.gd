extends Node

const CELL_SIZE = 320
const MAX_COLS = 26
const MAX_ROWS = 17
const MAIN_ROW = 7
const BOSS_COL_MIN = 19
const BOSS_COL_MAX = 22
const GRID_ROW_MIN: int = 2
const GRID_ROW_MAX: int = MAX_ROWS - 3  # = 12
const UNIQUE_SPACING_CELLS: int = 5
const WALL_COL: int = 13
const WALL_THICKNESS: int = 2
const UPGRADE_TARGET_RATIO: float = 0.18
const PATH_PRIMARY_WEIGHT: int = 8
const PATH_SECONDARY_WEIGHT: int = 1
const PATH_NOISE_CHANCE: float = 0.08

const ROOM_SCENES_LVL1 = {
	"start": preload("res://lvl1_scenes/lvl_1_start_room.tscn"),
	"boss": preload("res://lvl1_scenes/lvl_1_pt_1_boss_room.tscn"),
	"a": preload("res://lvl1_scenes/lvl_1_pt_1_room_a.tscn"),
	"b": preload("res://lvl1_scenes/lvl_1_pt_1_room_b.tscn"),
	"c": preload("res://lvl1_scenes/lvl_1_pt_1_room_c.tscn"),
	"d": preload("res://lvl1_scenes/lvl_1_pt_1_room_d.tscn"),
	"e": preload("res://lvl1_scenes/lvl_1_pt_1_room_e.tscn"),
	"f": preload("res://lvl1_scenes/lvl_1_pt_1_room_f.tscn"),
	"g": preload("res://lvl1_scenes/lvl_1_pt_1_room_g.tscn"),
	"h": preload("res://lvl1_scenes/lvl_1_pt_1_room_h.tscn"),
	"i": preload("res://lvl1_scenes/lvl_1_pt_1_room_i.tscn"),
	"j": preload("res://lvl1_scenes/lvl_1_pt_1_room_j.tscn"),
	"k": preload("res://lvl1_scenes/lvl_1_pt_1_room_k.tscn"),
	"l": preload("res://lvl1_scenes/lvl_1_pt_1_room_l.tscn"),
	"m": preload("res://lvl1_scenes/lvl_1_pt_1_room_m.tscn"),
	"n": preload("res://lvl1_scenes/lvl_1_pt_1_room_n.tscn"),
	"tent_camp": preload("res://lvl1_scenes/lvl_1_unique_tent_camp.tscn"),
	"mountain_cave": preload("res://lvl1_scenes/lvl_1_unique_mountain_cave.tscn"),
	"ice_cliff": preload("res://lvl1_scenes/lvl_1_unique_ice_cliff.tscn"),
	"ruined_town": preload("res://lvl1_scenes/lvl_1_unique_ruined_town.tscn"),
	"ruined_castle": preload("res://lvl1_scenes/lvl_1_unique_ruined_castle.tscn"),
	"empty": preload("res://lvl1_scenes/lvl_1_pt_1_room_empty.tscn"),
	"mountain_wall": preload("res://lvl1_scenes/lvl_1_mountain_wall.tscn"),
}

const ROOM_SCENES_LVL2 = {
	"start": preload("res://lvl2_scenes/lvl_2_start_room.tscn"),
	"boss":  preload("res://lvl2_scenes/lvl_2_pt_1_boss_room.tscn"),
	"a": preload("res://lvl2_scenes/lvl_2_pt_1_room_a.tscn"),
	"b": preload("res://lvl2_scenes/lvl_2_pt_1_room_b.tscn"),
	"c": preload("res://lvl2_scenes/lvl_2_pt_1_room_c.tscn"),
	"d": preload("res://lvl2_scenes/lvl_2_pt_1_room_d.tscn"),
	"e": preload("res://lvl2_scenes/lvl_2_pt_1_room_e.tscn"),
	"f": preload("res://lvl2_scenes/lvl_2_pt_1_room_f.tscn"),
	"g": preload("res://lvl2_scenes/lvl_2_pt_1_room_g.tscn"),
	"h": preload("res://lvl2_scenes/lvl_2_pt_1_room_h.tscn"),
	"i": preload("res://lvl2_scenes/lvl_2_pt_1_room_i.tscn"),
	"j": preload("res://lvl2_scenes/lvl_2_pt_1_room_j.tscn"),
	"k": preload("res://lvl2_scenes/lvl_2_pt_1_room_k.tscn"),
	"l": preload("res://lvl2_scenes/lvl_2_pt_1_room_l.tscn"),
	"m": preload("res://lvl2_scenes/lvl_2_pt_1_room_m.tscn"),
	"n": preload("res://lvl2_scenes/lvl_2_pt_1_room_n.tscn"),
	"oasis":         preload("res://lvl2_scenes/lvl_2_unique_oasis.tscn"),
	"great_pyramid": preload("res://lvl2_scenes/lvl_2_unique_great_pyramid.tscn"),
	"desert_town":   preload("res://lvl2_scenes/lvl_2_unique_desert_town.tscn"),
	"ruined_statue": preload("res://lvl2_scenes/lvl_2_unique_ruined_statue.tscn"),
	"scorpion_den":  preload("res://lvl2_scenes/lvl_2_unique_scorpion_den.tscn"),
	"empty": preload("res://lvl2_scenes/lvl_2_pt_1_room_empty.tscn"),
}

# Maps sorted connector string -> list of room IDs with exactly those connectors
const CONNECTOR_COMBOS = {
	"EW":   ["b"],
	"NS":   ["c"],
	"EN":   ["d"],
	"SW":   ["e"],
	"ESW":  ["f"],
	"ENW":  ["g"],
	"ENS":  ["h"],
	"NSW":  ["i"],
	"NW":   ["j"],
	"ES":   ["k"],
	"ENSW": ["a"],
}

# Maps room_id -> connector directions it has
const ROOM_CONNECTORS = {
	"start":        ["E"],
	"boss":         ["W"],
	"a":            ["N", "S", "E", "W"],
	"b":            ["E", "W"],
	"c":            ["N", "S"],
	"d":            ["N", "E"],
	"e":            ["S", "W"],
	"f":            ["S", "E", "W"],
	"g":            ["N", "E", "W"],
	"h":            ["N", "S", "E"],
	"i":            ["N", "S", "W"],
	"j":            ["N", "W"],
	"k":            ["S", "E"],
	"l":            ["N", "S", "E", "W"],
	"m":            ["N", "S", "E", "W"],
	"n":            ["N", "S", "E", "W"],
	"tent_camp":    ["N", "S", "E", "W"],
	"mountain_cave":["N", "S", "E", "W"],
	"ice_cliff":    ["W", "S", "E"],
	"ruined_town":  ["W", "N", "E"],
	"ruined_castle":["N", "E"],
	"mountain_wall":[],
	"oasis":         ["N", "E"],
	"great_pyramid": ["N", "S", "W", "E"],
	"desert_town":   ["S", "E", "W"],
	"ruined_statue": ["S", "E"],
	"scorpion_den":  ["N", "W", "E"],
	"empty":        [],
}

const DIR_VECTORS = {
	"N": Vector2i(0, -1),
	"S": Vector2i(0,  1),
	"E": Vector2i(1,  0),
	"W": Vector2i(-1, 0),
}

const OPPOSITE = {
	"N": "S",
	"S": "N",
	"E": "W",
	"W": "E",
}

@onready var rooms_container: Node2D = $"../DungeonRooms"
@onready var nav_region: NavigationRegion2D = $"../DungeonTileMap/NavigationRegion2D"

# grid: Vector2i -> {"room_id": String, "instance": Node2D, "root_cell": Vector2i}
var grid: Dictionary = {}
# cell -> Array of direction strings ("N","S","E","W") that must be reachable from this cell
var required_connectors: Dictionary = {}

var level: int = 1

func set_level(n: int) -> void:
	level = n


func _get_room_scenes() -> Dictionary:
	return ROOM_SCENES_LVL2 if level == 2 else ROOM_SCENES_LVL1


func _unique_ids_for_level() -> Array:
	if level == 2:
		return ["oasis", "great_pyramid", "desert_town", "ruined_statue", "scorpion_den", "boss"]
	return ["tent_camp", "mountain_cave", "ice_cliff", "ruined_town", "ruined_castle", "boss"]


func _is_wall_col(x: int) -> bool:
	return x >= WALL_COL and x < WALL_COL + WALL_THICKNESS


func _cell_to_world(col: int, row: int) -> Vector2:
	return Vector2(col * CELL_SIZE, row * CELL_SIZE)


func _room_fits(col: int, row: int, w: int, h: int) -> bool:
	if col < 0 or row < GRID_ROW_MIN or col + w > MAX_COLS or row + h > GRID_ROW_MAX + 1:
		return false
	for c in range(col, col + w):
		for r in range(row, row + h):
			if grid.has(Vector2i(c, r)):
				return false
	return true


func _place_room(room_id: String, col: int, row: int) -> Node2D:
	var scene = _get_room_scenes()[room_id]
	var inst = scene.instantiate()
	rooms_container.add_child(inst)
	var sz: Vector2i = inst.room_size_cells
	# Room local origin is at its visual center.
	# Top-left cell corner = (col * CELL_SIZE, row * CELL_SIZE).
	# Center offset from top-left corner = ((sz.x - 1) * CELL_SIZE / 2, (sz.y - 1) * CELL_SIZE / 2)
	# For 1x1: center = (col*320, row*320), which matches existing connector positions (±160).
	inst.global_position = _cell_to_world(col, row) + Vector2(
		(sz.x - 1) * CELL_SIZE / 2.0,
		(sz.y - 1) * CELL_SIZE / 2.0
	)
	var root = Vector2i(col, row)
	for c in range(col, col + sz.x):
		for r in range(row, row + sz.y):
			grid[Vector2i(c, r)] = {"room_id": room_id, "instance": inst, "root_cell": root}
	return inst


func _dirs_key(dirs: Array) -> String:
	var sorted = dirs.duplicate()
	sorted.sort()
	return "".join(PackedStringArray(sorted))


func _pick_room_for_connectors(dirs: Array) -> String:
	# Try exact match first
	var key = _dirs_key(dirs)
	if CONNECTOR_COMBOS.has(key):
		var opts = CONNECTOR_COMBOS[key]
		return opts[randi() % opts.size()]
	# Try to find a room combo that contains all required connectors
	for combo_key in CONNECTOR_COMBOS:
		var all_found = true
		for d in dirs:
			if not d in combo_key:
				all_found = false
				break
		if all_found:
			var opts = CONNECTOR_COMBOS[combo_key]
			return opts[randi() % opts.size()]
	# Fallback: all-connector room
	return "a"


func _add_required(cell: Vector2i, dir: String) -> void:
	if not required_connectors.has(cell):
		required_connectors[cell] = []
	if not dir in required_connectors[cell]:
		required_connectors[cell].append(dir)


func _try_place_unique(room_id: String, col_min: int, col_max: int, row_min: int, row_max: int) -> bool:
	var scene = _get_room_scenes()[room_id]
	var tmp = scene.instantiate()
	var sz: Vector2i = tmp.room_size_cells
	tmp.free()

	var spacing_ids = _unique_ids_for_level()

	# Build candidates that satisfy 2-cell minimum gap from other unique rooms
	# and have a 1-cell clear buffer on all sides (prevents adjacency to other rooms)
	var spaced = []
	var any_fit = []
	for c in range(col_min, col_max + 1):
		for r in range(row_min, row_max + 1):
			if not _room_fits(c, r, sz.x, sz.y):
				continue
			# Check 1-cell buffer around the room is free of any other rooms
			var buffer_clear = true
			for pc in range(c - 1, c + sz.x + 1):
				for pr in range(r - 1, r + sz.y + 1):
					if pc >= c and pc < c + sz.x and pr >= r and pr < r + sz.y:
						continue
					if pc < 0 or pr < GRID_ROW_MIN or pc >= MAX_COLS or pr > GRID_ROW_MAX:
						continue
					if grid.has(Vector2i(pc, pr)):
						buffer_clear = false
						break
				if not buffer_clear:
					break
			if not buffer_clear:
				continue
			any_fit.append(Vector2i(c, r))
			var too_close = false
			for cc in range(c - UNIQUE_SPACING_CELLS, c + sz.x + UNIQUE_SPACING_CELLS):
				for rr in range(r - UNIQUE_SPACING_CELLS, r + sz.y + UNIQUE_SPACING_CELLS):
					var check = Vector2i(cc, rr)
					if grid.has(check) and grid[check]["room_id"] in spacing_ids:
						too_close = true
						break
				if too_close:
					break
			if not too_close:
				spaced.append(Vector2i(c, r))

	var candidates = spaced if not spaced.is_empty() else any_fit
	if candidates.is_empty():
		push_warning("Could not place unique room: " + room_id)
		return false

	candidates.shuffle()
	_place_room(room_id, candidates[0].x, candidates[0].y)
	return true


func _weighted_dirs(dc: int, dr: int) -> Array:
	var pool = []
	var abs_dc: int = abs(dc)
	var abs_dr: int = abs(dr)
	var horizontal_dominant: bool = abs_dc >= abs_dr
	var h_dir: String = "E" if dc > 0 else "W"
	var v_dir: String = "S" if dr > 0 else "N"
	if horizontal_dominant and dc != 0:
		for i in PATH_PRIMARY_WEIGHT:
			pool.append(h_dir)
		if dr != 0:
			for i in PATH_SECONDARY_WEIGHT:
				pool.append(v_dir)
	elif not horizontal_dominant and dr != 0:
		for i in PATH_PRIMARY_WEIGHT:
			pool.append(v_dir)
		if dc != 0:
			for i in PATH_SECONDARY_WEIGHT:
				pool.append(h_dir)
	# Probabilistic escape-hatch: only sometimes inject a perpendicular hop when already on-axis
	if dr == 0 and randf() < PATH_NOISE_CHANCE:
		pool.append(["N", "S"][randi() % 2])
	if dc == 0 and randf() < PATH_NOISE_CHANCE:
		pool.append(["E", "W"][randi() % 2])
	pool.shuffle()
	return pool


func _anchor_cell(room_id: String, dir: String) -> Vector2i:
	var root: Vector2i = Vector2i(-1, -1)
	var sz: Vector2i = Vector2i(0, 0)
	var found: bool = false
	for cell in grid:
		if grid[cell]["room_id"] == room_id:
			root = grid[cell]["root_cell"]
			sz = grid[cell]["instance"].room_size_cells
			found = true
			break
	if not found:
		return Vector2i(-1, -1)
	var result: Vector2i
	match dir:
		"W":
			result = Vector2i(root.x - 1, root.y + sz.y / 2)
		"E":
			result = Vector2i(root.x + sz.x, root.y + sz.y / 2)
		"N":
			result = Vector2i(root.x + sz.x / 2, root.y - 1)
		"S":
			result = Vector2i(root.x + sz.x / 2, root.y + sz.y)
		_:
			return Vector2i(-1, -1)
	if result.x < 0 or result.x >= MAX_COLS or result.y < GRID_ROW_MIN or result.y > GRID_ROW_MAX:
		return Vector2i(-1, -1)
	return result


func _drunken_walk(from_cell: Vector2i, to_cell: Vector2i, from_inward: String = "", to_inward: String = "") -> bool:
	# Phase 1: Record path cells and their connections, then place rooms
	var path = [from_cell]
	var connections: Dictionary = {}

	# Seed connections from already-placed rooms
	for cell in grid:
		var rid = grid[cell]["room_id"]
		connections[cell] = ROOM_CONNECTORS[rid].duplicate()

	var current = from_cell
	var visited_path = {from_cell: true}
	var steps = 0

	while current != to_cell and steps < 2000:
		steps += 1
		var dc = to_cell.x - current.x
		var dr = to_cell.y - current.y
		var dirs = _weighted_dirs(dc, dr)
		var moved = false

		for dir in dirs:
			var delta = DIR_VECTORS[dir]
			var next_cell = current + delta

			if next_cell.x < 0 or next_cell.x >= MAX_COLS or next_cell.y < GRID_ROW_MIN or next_cell.y > GRID_ROW_MAX:
				continue
			if visited_path.has(next_cell) and next_cell != to_cell:
				continue
			if grid.has(next_cell) and next_cell != to_cell:
				continue

			var opp = OPPOSITE[dir]

			# Record bidirectional connection
			if not connections.has(current):
				connections[current] = []
			if not dir in connections[current]:
				connections[current].append(dir)

			if not connections.has(next_cell):
				connections[next_cell] = []
			if not opp in connections[next_cell]:
				connections[next_cell].append(opp)

			# Track globally for post-walk room upgrades (T-junctions etc.)
			_add_required(current, dir)
			_add_required(next_cell, opp)

			path.append(next_cell)
			visited_path[next_cell] = true
			current = next_cell
			moved = true
			break

		if not moved:
			return false

	if current != to_cell:
		return false

	# Phase 2: Place rooms for path cells that don't already have one
	for cell in path:
		if not grid.has(cell):
			var dirs_for_cell = connections.get(cell, ["N", "S", "E", "W"])
			var room_id = _pick_room_for_connectors(dirs_for_cell)
			_place_room(room_id, cell.x, cell.y)

	# Phase 3: Record connector facing the unique room on each anchor endpoint
	# so _upgrade_room_connectors will pick/upgrade rooms with the correct outward door.
	# Fixes the case where the walker's last step is perpendicular to the unique room
	# (e.g. approaching ruined_town's W anchor from the North leaves a N/S-only "c" room
	# in front of it that has no E connector to actually reach the room).
	if from_inward != "":
		_add_required(from_cell, from_inward)
	if to_inward != "":
		_add_required(to_cell, to_inward)

	return true


func _drunken_branch(start_cell: Vector2i, max_steps: int) -> void:
	var current = start_cell
	var connections: Dictionary = {}
	var branch_cells = []

	for cell in grid:
		connections[cell] = ROOM_CONNECTORS[grid[cell]["room_id"]].duplicate()

	var visited = {start_cell: true}

	for _s in range(max_steps):
		var dirs = ["N", "S", "E", "W"]
		dirs.shuffle()
		var moved = false

		for dir in dirs:
			var next_cell = current + DIR_VECTORS[dir]
			if next_cell.x < 0 or next_cell.x >= MAX_COLS or next_cell.y < GRID_ROW_MIN or next_cell.y > GRID_ROW_MAX:
				continue
			if grid.has(next_cell):
				continue
			if visited.has(next_cell):
				continue

			var opp = OPPOSITE[dir]

			if not connections.has(current):
				connections[current] = []
			connections[current].append(dir)
			if not connections.has(next_cell):
				connections[next_cell] = []
			connections[next_cell].append(opp)

			# Track globally for post-walk room upgrades (T-junctions etc.)
			_add_required(current, dir)
			_add_required(next_cell, opp)

			branch_cells.append(next_cell)
			visited[next_cell] = true
			current = next_cell
			moved = true
			break

		if not moved:
			break

	for cell in branch_cells:
		var dirs_for_cell = connections.get(cell, ["N", "S", "E", "W"])
		var room_id = _pick_room_for_connectors(dirs_for_cell)
		_place_room(room_id, cell.x, cell.y)


func _validate_and_patch_connectivity() -> void:
	# BFS flood-fill from the start room to find all reachable cells.
	# A step from cell A to neighbor B in direction D is valid when:
	#   - A's ROOM_CONNECTORS includes D
	#   - B's ROOM_CONNECTORS includes OPPOSITE[D]
	var start = Vector2i(0, MAIN_ROW)
	if not grid.has(start):
		return

	var reachable: Dictionary = {}
	var queue: Array = [start]
	reachable[start] = true

	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		var rid: String = grid[cell]["room_id"]
		var connectors: Array = ROOM_CONNECTORS[rid]
		for dir in connectors:
			var neighbor: Vector2i = cell + DIR_VECTORS[dir]
			if reachable.has(neighbor):
				continue
			if not grid.has(neighbor):
				continue
			var n_rid: String = grid[neighbor]["room_id"]
			var opp: String = OPPOSITE[dir]
			if opp in ROOM_CONNECTORS[n_rid]:
				reachable[neighbor] = true
				queue.append(neighbor)

	# Collect unreachable non-empty root cells
	var processed: Dictionary = {}
	var unreachable_roots: Array = []
	for cell in grid:
		var data = grid[cell]
		if data["room_id"] == "empty":
			continue
		var root: Vector2i = data["root_cell"]
		if processed.has(root):
			continue
		processed[root] = true
		if not reachable.has(cell):
			unreachable_roots.append(root)

	if unreachable_roots.is_empty():
		return

	# Build list of reachable root cells for distance comparisons
	var reachable_roots: Array = []
	var seen_reach: Dictionary = {}
	for cell in reachable:
		if not grid.has(cell):
			continue
		var root: Vector2i = grid[cell]["root_cell"]
		if seen_reach.has(root):
			continue
		seen_reach[root] = true
		reachable_roots.append(root)

	# For each unreachable room, draw an L-shaped corridor to the nearest reachable room
	for ur in unreachable_roots:
		# Find nearest reachable cell by Manhattan distance
		var best_reach: Vector2i = Vector2i(-1, -1)
		var best_dist: int = 999999
		for rc in reachable_roots:
			var dist = abs(rc.x - ur.x) + abs(rc.y - ur.y)
			if dist < best_dist:
				best_dist = dist
				best_reach = rc

		if best_reach == Vector2i(-1, -1):
			continue

		# Draw L-shaped corridor: horizontal first, then vertical, with connector-correct rooms
		var col_start = min(ur.x, best_reach.x)
		var col_end   = max(ur.x, best_reach.x)
		var row_fixed = ur.y
		var corner = Vector2i(best_reach.x, ur.y)
		# Direction back along the H-segment to reach ur from corner
		var h_back_dir = ""
		if best_reach.x > ur.x:
			h_back_dir = "W"
		elif best_reach.x < ur.x:
			h_back_dir = "E"
		# Direction forward along the V-segment from corner toward best_reach
		var v_fwd_dir = ""
		if best_reach.y > ur.y:
			v_fwd_dir = "S"
		elif best_reach.y < ur.y:
			v_fwd_dir = "N"

		for c in range(col_start, col_end + 1):
			var corridor_cell = Vector2i(c, row_fixed)
			if grid.has(corridor_cell):
				continue
			if corridor_cell.y < GRID_ROW_MIN or corridor_cell.y > GRID_ROW_MAX:
				continue
			var dirs: Array = []
			if corridor_cell == corner:
				if h_back_dir != "":
					dirs.append(h_back_dir)
				if v_fwd_dir != "":
					dirs.append(v_fwd_dir)
			else:
				dirs = ["E", "W"]
			if dirs.is_empty():
				dirs = ["E", "W"]
			var room_id = _pick_room_for_connectors(dirs)
			_place_room(room_id, corridor_cell.x, corridor_cell.y)
			reachable[corridor_cell] = true

		var row_start = min(ur.y, best_reach.y)
		var row_end   = max(ur.y, best_reach.y)
		var col_fixed = best_reach.x
		for r in range(row_start, row_end + 1):
			var corridor_cell = Vector2i(col_fixed, r)
			if grid.has(corridor_cell):
				continue
			if corridor_cell.y < GRID_ROW_MIN or corridor_cell.y > GRID_ROW_MAX:
				continue
			var room_id = _pick_room_for_connectors(["N", "S"])
			_place_room(room_id, corridor_cell.x, corridor_cell.y)
			reachable[corridor_cell] = true


func _ensure_unique_connections() -> void:
	var unique_ids = _unique_ids_for_level()
	var processed_roots: Dictionary = {}

	for cell in grid:
		var data = grid[cell]
		if not data["room_id"] in unique_ids:
			continue
		var root: Vector2i = data["root_cell"]
		if processed_roots.has(root):
			continue
		processed_roots[root] = true

		var sz: Vector2i = data["instance"].room_size_cells

		# Canonical facing cell for each side of the unique room
		var place_cell: Dictionary = {
			"N": Vector2i(root.x + sz.x / 2, root.y - 1),
			"S": Vector2i(root.x + sz.x / 2, root.y + sz.y),
			"E": Vector2i(root.x + sz.x,     root.y + sz.y / 2),
			"W": Vector2i(root.x - 1,        root.y + sz.y / 2),
		}

		var room_id: String = data["room_id"]
		var room_dirs: Array = ROOM_CONNECTORS[room_id]
		var side_dirs = ["N", "S", "E", "W"]

		# For each side the unique room has a connector for, ensure the canonical
		# facing cell has a room that connects back toward the unique.
		for sd in side_dirs:
			if not sd in room_dirs:
				continue

			var pc: Vector2i = place_cell[sd]
			if pc.x < 0 or pc.x >= MAX_COLS or pc.y < GRID_ROW_MIN or pc.y > GRID_ROW_MAX:
				continue

			var needed_dir: String = OPPOSITE[sd]

			if grid.has(pc):
				var existing_id: String = grid[pc]["room_id"]
				if existing_id == "empty":
					continue
				var existing_connectors: Array = ROOM_CONNECTORS.get(existing_id, [])
				if needed_dir in existing_connectors:
					continue
				# Only upgrade root cells of single-cell rooms; multi-cell room non-root
				# cells already report all 4 connectors so the check above will pass.
				if grid[pc]["root_cell"] != pc:
					continue
				var merged: Array = [needed_dir]
				for d in existing_connectors:
					if not d in merged:
						merged.append(d)
				for d in required_connectors.get(pc, []):
					if not d in merged:
						merged.append(d)
				grid[pc]["instance"].queue_free()
				grid.erase(pc)
				_place_room(_pick_room_for_connectors(merged), pc.x, pc.y)
				_add_required(pc, needed_dir)
			else:
				var merged_new: Array = [needed_dir]
				for d in required_connectors.get(pc, []):
					if not d in merged_new:
						merged_new.append(d)
				_place_room(_pick_room_for_connectors(merged_new), pc.x, pc.y)
				_add_required(pc, needed_dir)



func _fill_wall_col() -> void:
	for c in range(WALL_COL, WALL_COL + WALL_THICKNESS):
		for r in range(GRID_ROW_MIN, GRID_ROW_MAX + 1):
			if not grid.has(Vector2i(c, r)):
				_place_room("mountain_wall", c, r)


func _upgrade_basic_rooms() -> void:
	var basic_path_ids = ["a","b","c","d","e","f","g","h","i","j","k"]
	var variants = [
		{"id": "l", "sz": Vector2i(1, 2), "anchors": [Vector2i(0,0), Vector2i(0,-1)]},
		{"id": "m", "sz": Vector2i(2, 1), "anchors": [Vector2i(0,0), Vector2i(-1,0)]},
		{"id": "n", "sz": Vector2i(2, 2), "anchors": [Vector2i(0,0), Vector2i(-1,0), Vector2i(0,-1), Vector2i(-1,-1)]},
	]

	var candidates = []
	for cell in grid:
		var data = grid[cell]
		if not data["room_id"] in basic_path_ids:
			continue
		if data["root_cell"] != cell:
			continue
		if _is_wall_col(cell.x):
			continue
		if cell.y < GRID_ROW_MIN or cell.y > GRID_ROW_MAX:
			continue
		candidates.append(cell)

	candidates.shuffle()
	var success_target = int(candidates.size() * UPGRADE_TARGET_RATIO)
	if candidates.size() > 0 and success_target < 1:
		success_target = 1
	var successes = 0

	for cell in candidates:
		if successes >= success_target:
			break
		if not grid.has(cell):
			continue
		var d = grid[cell]
		if not d["room_id"] in basic_path_ids:
			continue
		if d["root_cell"] != cell:
			continue

		var variant_order = []
		for i in 4:
			variant_order.append(variants[0])  # l (1x2)
		for i in 4:
			variant_order.append(variants[1])  # m (2x1)
		variant_order.append(variants[2])  # n (2x2)
		variant_order.shuffle()
		var applied = false

		for v in variant_order:
			if applied:
				break
			var anchor_offsets = v["anchors"].duplicate()
			anchor_offsets.shuffle()
			for off in anchor_offsets:
				var anchor = Vector2i(cell.x + off.x, cell.y + off.y)
				var sz: Vector2i = v["sz"]
				var footprint = []
				var ok = true
				for dx in range(sz.x):
					for dy in range(sz.y):
						var fc = Vector2i(anchor.x + dx, anchor.y + dy)
						if fc.x < 0 or fc.x >= MAX_COLS:
							ok = false
							break
						if fc.y < GRID_ROW_MIN or fc.y > GRID_ROW_MAX:
							ok = false
							break
						if _is_wall_col(fc.x):
							ok = false
							break
						if not grid.has(fc):
							ok = false
							break
						var fd = grid[fc]
						if not fd["room_id"] in basic_path_ids:
							ok = false
							break
						if fd["root_cell"] != fc:
							ok = false
							break
						footprint.append(fc)
					if not ok:
						break
				if not ok:
					continue

				for fc in footprint:
					grid[fc]["instance"].queue_free()
					grid.erase(fc)
				_place_room(v["id"], anchor.x, anchor.y)
				successes += 1
				applied = true
				break


func _upgrade_room_connectors() -> void:
	# Scan all cells with recorded connector requirements; replace any basic 1x1
	# path room whose connectors don't cover all required directions with a
	# higher-connector variant (e.g. "b" -> "k", "f"; "c" -> "h", "i").
	# Skips start/boss/unique rooms and multi-cell rooms (l/m/n).
	var basic_ids = ["a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k"]
	for cell in required_connectors:
		if not grid.has(cell):
			continue
		var data = grid[cell]
		var room_id: String = data["room_id"]
		if not room_id in basic_ids:
			continue
		if data["root_cell"] != cell:
			continue
		var current_dirs: Array = ROOM_CONNECTORS[room_id]
		var required_dirs: Array = required_connectors[cell]
		var missing = false
		for d in required_dirs:
			if not d in current_dirs:
				missing = true
				break
		if not missing:
			continue
		var full_dirs = required_dirs.duplicate()
		for d in current_dirs:
			if not d in full_dirs:
				full_dirs.append(d)
		var new_room_id = _pick_room_for_connectors(full_dirs)
		if new_room_id == room_id:
			continue
		var inst = data["instance"]
		if inst:
			inst.queue_free()
		grid.erase(cell)
		_place_room(new_room_id, cell.x, cell.y)


func generate() -> void:
	Signals.Dungeon_Gen_Progress.emit(0, 7)
	await get_tree().create_timer(0.12).timeout

	# Clear previous run
	for child in rooms_container.get_children():
		child.queue_free()
	grid.clear()
	required_connectors.clear()
	Signals.Dungeon_Gen_Progress.emit(1, 7)
	await get_tree().create_timer(0.12).timeout

	# Phase 1: Place start room
	var start_inst = _place_room("start", 0, MAIN_ROW)
	Signals.Dungeon_Gen_Progress.emit(2, 7)
	await get_tree().create_timer(0.12).timeout

	# Phase 2: Place boss first so unique-room spacing checks see it, then unique rooms + obstacles
	if level == 1:
		var boss_col = randi_range(BOSS_COL_MIN, BOSS_COL_MAX)
		while not _room_fits(boss_col, MAIN_ROW, 2, 2) and boss_col < MAX_COLS - 2:
			boss_col += 1
		_place_room("boss", boss_col, MAIN_ROW)
		var ice_cliff_row = GRID_ROW_MIN - randi_range(1, 2)
		var ruined_town_row = GRID_ROW_MAX - 2
		_place_room("ice_cliff",     12, ice_cliff_row)
		_place_room("mountain_cave", 12, 6)
		_place_room("ruined_town",   11, ruined_town_row)
		_place_room("ruined_castle", 1, 10)
		_place_room("b", 11, ice_cliff_row + 2)
		_place_room("b", 15, ice_cliff_row + 2)
		_place_room("b", 11, 7)
		_place_room("b", 15, 7)
		_place_room("b", 10, ruined_town_row + 1)
		_place_room("b", 16, ruined_town_row + 1)
		_fill_wall_col()
		var tent_placed: bool = _try_place_unique("tent_camp",      1,  5, GRID_ROW_MIN, 5)
		Signals.Dungeon_Gen_Progress.emit(3, 7)
		await get_tree().create_timer(0.12).timeout

		# Phase 3: New topology — 4 spurs from start, 1 side branch, 3 converging to boss.
		# Mandatory walks (must succeed or we regenerate):
		#   - start -> mountain_cave (only wall crossing)
		#   - mountain_cave -> boss
		# Optional walks ignore failure.

		var start_cell = Vector2i(0, MAIN_ROW)
		var mc_w = _anchor_cell("mountain_cave", "W")
		var mc_e = _anchor_cell("mountain_cave", "E")
		var boss_w = _anchor_cell("boss", "W")

		var walked_to_mc = _drunken_walk(start_cell, mc_w, "", "E")
		var walked_to_boss = _drunken_walk(mc_e, boss_w, "W", "E")
		if not walked_to_mc or not walked_to_boss:
			await generate()
			return

		var ic_w = _anchor_cell("ice_cliff", "W")
		if ic_w != Vector2i(-1, -1):
			_drunken_walk(start_cell, ic_w, "", "E")

		var rt_w = _anchor_cell("ruined_town", "W")
		if rt_w != Vector2i(-1, -1):
			_drunken_walk(start_cell, rt_w, "", "E")

		if tent_placed:
			var tent_target_dir = "W"
			var tent_target = _anchor_cell("tent_camp", "W")
			if tent_target == Vector2i(-1, -1) or tent_target == start_cell:
				tent_target = _anchor_cell("tent_camp", "S")
				tent_target_dir = "S"
			if tent_target != Vector2i(-1, -1):
				_drunken_walk(start_cell, tent_target, "", OPPOSITE[tent_target_dir])
			var tent_e = _anchor_cell("tent_camp", "E")
			if tent_e != Vector2i(-1, -1) and ic_w != Vector2i(-1, -1):
				_drunken_walk(tent_e, ic_w, "W", "E")

		var rc_n = _anchor_cell("ruined_castle", "N")
		if rc_n != Vector2i(-1, -1):
			_drunken_walk(start_cell, rc_n, "", "S")
		var rc_e = _anchor_cell("ruined_castle", "E")
		if rc_e != Vector2i(-1, -1):
			_drunken_walk(rc_e, boss_w, "W", "E")

		var ic_e = _anchor_cell("ice_cliff", "E")
		var rt_e = _anchor_cell("ruined_town", "E")
		var walked_ic_boss: bool = ic_e == Vector2i(-1, -1) or _drunken_walk(ic_e, boss_w, "W", "E")
		var walked_rt_boss: bool = rt_e == Vector2i(-1, -1) or _drunken_walk(rt_e, boss_w, "W", "E")
		if not walked_ic_boss or not walked_rt_boss:
			await generate()
			return
		Signals.Dungeon_Gen_Progress.emit(4, 7)
		await get_tree().create_timer(0.12).timeout
	else:
		# Lvl 2 placement
		var boss_col_lvl2 = MAX_COLS - 2  # col 24
		var boss_row_lvl2 = MAIN_ROW
		while not _room_fits(boss_col_lvl2, boss_row_lvl2, 2, 2) and boss_col_lvl2 > 0:
			boss_col_lvl2 -= 1
		if _room_fits(boss_col_lvl2, boss_row_lvl2, 2, 2):
			_place_room("boss", boss_col_lvl2, boss_row_lvl2)
		# Great Pyramid 4x4 farthest right (before boss)
		if _room_fits(18, 4, 4, 4):
			_place_room("great_pyramid", 18, 4)
		# Desert Town 3x2 top middle
		if _room_fits(11, GRID_ROW_MIN, 3, 2):
			_place_room("desert_town", 11, GRID_ROW_MIN)
		# Ruined Statue 2x2 top left
		if _room_fits(0, GRID_ROW_MIN, 2, 2):
			_place_room("ruined_statue", 0, GRID_ROW_MIN)
		# Oasis 3x3 bottom left
		if _room_fits(0, GRID_ROW_MAX - 2, 3, 3):
			_place_room("oasis", 0, GRID_ROW_MAX - 2)
		# Scorpion Den 3x2 bottom right
		if _room_fits(18, GRID_ROW_MAX - 1, 3, 2):
			_place_room("scorpion_den", 18, GRID_ROW_MAX - 1)
		Signals.Dungeon_Gen_Progress.emit(3, 7)
		await get_tree().create_timer(0.12).timeout

		var start_cell = Vector2i(0, MAIN_ROW)
		var statue_s = _anchor_cell("ruined_statue", "S")
		var statue_e = _anchor_cell("ruined_statue", "E")
		var town_w = _anchor_cell("desert_town", "W")
		var town_e = _anchor_cell("desert_town", "E")
		var town_s = _anchor_cell("desert_town", "S")
		var oasis_n = _anchor_cell("oasis", "N")
		var oasis_e = _anchor_cell("oasis", "E")
		var scorp_w = _anchor_cell("scorpion_den", "W")
		var scorp_n = _anchor_cell("scorpion_den", "N")
		var scorp_e = _anchor_cell("scorpion_den", "E")
		var pyr_w = _anchor_cell("great_pyramid", "W")
		var pyr_s = _anchor_cell("great_pyramid", "S")
		var pyr_e = _anchor_cell("great_pyramid", "E")
		var boss_w_l2 = _anchor_cell("boss", "W")

		# Critical walks (must succeed) — restart on failure
		var w_pyr_boss = boss_w_l2 == Vector2i(-1, -1) or pyr_e == Vector2i(-1, -1) or _drunken_walk(pyr_e, boss_w_l2, "W", "E")
		var w_town_pyr = town_e == Vector2i(-1, -1) or pyr_w == Vector2i(-1, -1) or _drunken_walk(town_e, pyr_w, "W", "E")

		# Best-effort walks (don't fail on these)
		if statue_s != Vector2i(-1, -1):
			_drunken_walk(start_cell, statue_s, "", "N")
		if town_w != Vector2i(-1, -1):
			_drunken_walk(start_cell, town_w, "", "E")
		if oasis_n != Vector2i(-1, -1):
			_drunken_walk(start_cell, oasis_n, "", "S")
		if statue_e != Vector2i(-1, -1) and town_w != Vector2i(-1, -1):
			_drunken_walk(statue_e, town_w, "W", "E")
		if oasis_e != Vector2i(-1, -1) and scorp_w != Vector2i(-1, -1):
			_drunken_walk(oasis_e, scorp_w, "W", "E")
		if town_s != Vector2i(-1, -1) and scorp_n != Vector2i(-1, -1):
			_drunken_walk(town_s, scorp_n, "N", "S")
		if scorp_e != Vector2i(-1, -1) and pyr_s != Vector2i(-1, -1):
			_drunken_walk(scorp_e, pyr_s, "S", "N")

		if not w_pyr_boss or not w_town_pyr:
			await generate()
			return
		Signals.Dungeon_Gen_Progress.emit(4, 7)
		await get_tree().create_timer(0.12).timeout

	# Phase 4: Add branching paths
	var path_cells: Array = []
	for cell in grid:
		var d = grid[cell]
		if d["room_id"] != "start" and d["root_cell"] == cell:
			path_cells.append(cell)

	var branch_count = randi_range(8, 14)
	for i in branch_count:
		if path_cells.is_empty():
			break
		var branch_start = path_cells[randi() % path_cells.size()]
		_drunken_branch(branch_start, randi_range(5, 12))
	Signals.Dungeon_Gen_Progress.emit(5, 7)
	await get_tree().create_timer(0.12).timeout

	# Phase 4.4: Upgrade rooms whose connector requirements grew during walks/branches
	# (places f/g/h/i at T-junctions where branches emanate from existing path cells)
	_upgrade_room_connectors()

	# Phase 4.5: Upgrade some 1x1 path cells into multi-cell rooms (l/m/n)
	_upgrade_basic_rooms()
	# Phase 5a: Patch any unreachable rooms with L-shaped corridors
	_validate_and_patch_connectivity()

	# Phase 5b: Ensure unique rooms have connectors on all their sides
	_ensure_unique_connections()

	# Phase 5c: Safety net — re-upgrade any newly-required connectors and patch reachability
	_upgrade_room_connectors()
	_validate_and_patch_connectivity()
	Signals.Dungeon_Gen_Progress.emit(6, 7)
	await get_tree().create_timer(0.12).timeout

	# Fill bounding box: every empty cell in the min/max rect gets a solid wall
	var fill_min_col = MAX_COLS
	var fill_max_col = 0
	var fill_min_row = MAX_ROWS
	var fill_max_row = 0
	for cell in grid:
		fill_min_col = min(fill_min_col, cell.x)
		fill_max_col = max(fill_max_col, cell.x)
		fill_min_row = min(fill_min_row, cell.y)
		fill_max_row = max(fill_max_row, cell.y)
	for c in range(fill_min_col, fill_max_col + 1):
		for r in range(fill_min_row, fill_max_row + 1):
			if not grid.has(Vector2i(c, r)):
				_place_room("empty", c, r)

	# Phase 6: Move player to start
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		players[0].velocity = Vector2.ZERO
		players[0].global_position = start_inst.global_position
	Signals.Dungeon_Gen_Progress.emit(7, 7)
	await get_tree().create_timer(0.12).timeout
