extends Node

const CELL_SIZE = 320
const MAX_COLS = 13
const LVL1_COL_LIMIT: int = 8  # level 1 is shortened to ~8 columns wide
const MAX_ROWS = 8
const MAIN_ROW = 3
const BOSS_COL_MIN = 5
const BOSS_COL_MAX = 6
const GRID_ROW_MIN: int = 1
const GRID_ROW_MAX: int = MAX_ROWS - 3  # = 5
const UNIQUE_SPACING_CELLS: int = 2
const WALL_COL: int = 6
const WALL_THICKNESS: int = 2
const UPGRADE_TARGET_RATIO: float = 0.18
const PATH_PRIMARY_WEIGHT: int = 8
const PATH_SECONDARY_WEIGHT: int = 1
const PATH_NOISE_CHANCE: float = 0.08

const ENEMY_PATHS_LVL1 := ["res://objects/enemies/lowknight.tscn", "res://objects/enemies/medknight.tscn", "res://objects/enemies/highknight.tscn", "res://objects/enemies/ballista.tscn", "res://objects/enemies/catapult.tscn"]
# Egypt-themed roaming set. snake/ra/scribe/tomb/scarab_swarm_spawner intentionally excluded (boss/special/stationary) — add here to opt in.
const ENEMY_PATHS_LVL2 := ["res://objects/enemies/jackal.tscn", "res://objects/enemies/scarab.tscn", "res://objects/enemies/statue.tscn"]
# Futuristic roaming set (added in "level 3 enemies" commit). Knights replaced by these.
const ENEMY_PATHS_LVL3 := ["res://objects/enemies/cyborg.tscn", "res://objects/enemies/hybrid.tscn", "res://objects/enemies/hover_drone.tscn", "res://objects/enemies/stationary_drone.tscn", "res://objects/enemies/truck.tscn", "res://objects/enemies/missile_truck.tscn"]
const BASIC_ROOM_ENEMY_CHANCE := 0.30
const ENEMY_JITTER_1X1 := 85.0
const ENEMY_JITTER_MULTI := 60.0

const HEALTH_VIAL_SCENE = preload("res://objects/health_vial.tscn")
const MIN_VIALS_PER_LEVEL: int = 1
const MAX_VIALS_PER_LEVEL: int = 3

# Upgrade (shop) item dropped into the center of the room right before the boss.
# One variant per level (matches what the standalone shop scenes used: pool item + cost).
const UPGRADE_ITEM_PATHS := {
	1: "res://objects/upgrade_item.tscn",
	2: "res://objects/upgrade_item2.tscn",
	3: "res://objects/upgrade_item3.tscn",
}

const ROOM_PATHS_LVL1 = {
	"start": "res://lvl1_scenes/lvl_1_start_room.tscn",
	"boss": "res://lvl1_scenes/lvl_1_pt_1_boss_room.tscn",
	"a": "res://lvl1_scenes/lvl_1_pt_1_room_a.tscn",
	"b": "res://lvl1_scenes/lvl_1_pt_1_room_b.tscn",
	"c": "res://lvl1_scenes/lvl_1_pt_1_room_c.tscn",
	"d": "res://lvl1_scenes/lvl_1_pt_1_room_d.tscn",
	"e": "res://lvl1_scenes/lvl_1_pt_1_room_e.tscn",
	"f": "res://lvl1_scenes/lvl_1_pt_1_room_f.tscn",
	"g": "res://lvl1_scenes/lvl_1_pt_1_room_g.tscn",
	"h": "res://lvl1_scenes/lvl_1_pt_1_room_h.tscn",
	"i": "res://lvl1_scenes/lvl_1_pt_1_room_i.tscn",
	"j": "res://lvl1_scenes/lvl_1_pt_1_room_j.tscn",
	"k": "res://lvl1_scenes/lvl_1_pt_1_room_k.tscn",
	"l": "res://lvl1_scenes/lvl_1_pt_1_room_l.tscn",
	"m": "res://lvl1_scenes/lvl_1_pt_1_room_m.tscn",
	"n": "res://lvl1_scenes/lvl_1_pt_1_room_n.tscn",
	"empty": "res://lvl1_scenes/lvl_1_pt_1_room_empty.tscn",
	"mountain_wall": "res://lvl1_scenes/lvl_1_mountain_wall.tscn",
}

const ROOM_PATHS_LVL2 = {
	"start": "res://lvl2_scenes/lvl_2_start_room.tscn",
	"boss":  "res://lvl2_scenes/lvl_2_pt_1_boss_room.tscn",
	"a": "res://lvl2_scenes/lvl_2_pt_1_room_a.tscn",
	"b": "res://lvl2_scenes/lvl_2_pt_1_room_b.tscn",
	"c": "res://lvl2_scenes/lvl_2_pt_1_room_c.tscn",
	"d": "res://lvl2_scenes/lvl_2_pt_1_room_d.tscn",
	"e": "res://lvl2_scenes/lvl_2_pt_1_room_e.tscn",
	"f": "res://lvl2_scenes/lvl_2_pt_1_room_f.tscn",
	"g": "res://lvl2_scenes/lvl_2_pt_1_room_g.tscn",
	"h": "res://lvl2_scenes/lvl_2_pt_1_room_h.tscn",
	"i": "res://lvl2_scenes/lvl_2_pt_1_room_i.tscn",
	"j": "res://lvl2_scenes/lvl_2_pt_1_room_j.tscn",
	"k": "res://lvl2_scenes/lvl_2_pt_1_room_k.tscn",
	"l": "res://lvl2_scenes/lvl_2_pt_1_room_l.tscn",
	"m": "res://lvl2_scenes/lvl_2_pt_1_room_m.tscn",
	"n": "res://lvl2_scenes/lvl_2_pt_1_room_n.tscn",
	"oasis":         "res://lvl2_scenes/lvl_2_unique_oasis.tscn",
	"great_pyramid": "res://lvl2_scenes/lvl_2_unique_great_pyramid.tscn",
	"desert_town":   "res://lvl2_scenes/lvl_2_unique_desert_town.tscn",
	"ruined_statue": "res://lvl2_scenes/lvl_2_unique_ruined_statue.tscn",
	"scorpion_den":  "res://lvl2_scenes/lvl_2_unique_scorpion_den.tscn",
	"empty": "res://lvl2_scenes/lvl_2_pt_1_room_empty.tscn",
}

const ROOM_PATHS_LVL3 = {
	"start": "res://lvl3_scenes/lvl_3_start_room.tscn",
	"boss": "res://lvl3_scenes/lvl_3_pt_1_boss_room.tscn",
	"a": "res://lvl3_scenes/lvl_3_pt_1_room_a.tscn",
	"b": "res://lvl3_scenes/lvl_3_pt_1_room_b.tscn",
	"c": "res://lvl3_scenes/lvl_3_pt_1_room_c.tscn",
	"d": "res://lvl3_scenes/lvl_3_pt_1_room_d.tscn",
	"e": "res://lvl3_scenes/lvl_3_pt_1_room_e.tscn",
	"f": "res://lvl3_scenes/lvl_3_pt_1_room_f.tscn",
	"g": "res://lvl3_scenes/lvl_3_pt_1_room_g.tscn",
	"h": "res://lvl3_scenes/lvl_3_pt_1_room_h.tscn",
	"i": "res://lvl3_scenes/lvl_3_pt_1_room_i.tscn",
	"j": "res://lvl3_scenes/lvl_3_pt_1_room_j.tscn",
	"k": "res://lvl3_scenes/lvl_3_pt_1_room_k.tscn",
	"l": "res://lvl3_scenes/lvl_3_pt_1_room_l.tscn",
	"m": "res://lvl3_scenes/lvl_3_pt_1_room_m.tscn",
	"n": "res://lvl3_scenes/lvl_3_pt_1_room_n.tscn",
	"empty": "res://lvl3_scenes/lvl_3_pt_1_room_empty.tscn",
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
# Effective right-edge column limit; set per-level in generate() (lvl 1 is shortened).
var col_limit: int = MAX_COLS
# Effective bottom-edge row limit; set per-level in generate() (lvl 1 is one row taller).
var row_max_limit: int = GRID_ROW_MAX

# Cache of room_path -> loaded PackedScene. Rooms are loaded lazily the first time
# they're placed, so only the current level's rooms (and only the types actually used
# in this layout) ever load -- the other two levels are never touched.
var _scene_cache: Dictionary = {}

func set_level(n: int) -> void:
	level = n


func _get_room_paths() -> Dictionary:
	if level == 2:
		return ROOM_PATHS_LVL2
	elif level == 3:
		return ROOM_PATHS_LVL3
	return ROOM_PATHS_LVL1


func _get_enemy_paths() -> Array:
	if level == 2:
		return ENEMY_PATHS_LVL2
	elif level == 3:
		return ENEMY_PATHS_LVL3
	return ENEMY_PATHS_LVL1


# Lazily load (and cache) the PackedScene for a room id in the current level.
func _get_room_scene(room_id: String) -> PackedScene:
	var path: String = _get_room_paths()[room_id]
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path)
	return _scene_cache[path]


# Lazily load (and cache) a knight enemy PackedScene by path.
func _get_enemy_scene(path: String) -> PackedScene:
	if not _scene_cache.has(path):
		_scene_cache[path] = load(path)
	return _scene_cache[path]


# Spawn enemies from the current level's pool inside a room instance, frozen until the player enters.
# Returns the array of spawned enemy nodes.
func _spawn_room_enemies(inst, sz, root_cell) -> Array:
	var spawned: Array = []
	var pool: Array = _get_enemy_paths()
	var cell_count: int = sz.x * sz.y
	var count: int = 0
	if cell_count == 1:
		if randf() >= BASIC_ROOM_ENEMY_CHANCE:
			return []
		count = randi_range(1, 2)
	elif cell_count == 2:
		count = randi_range(3, 4)
	elif cell_count == 4:
		count = randi_range(4, 6)
	else:
		return []

	for i in count:
		var path: String = pool[randi() % pool.size()]
		var enemy = _get_enemy_scene(path).instantiate()
		inst.add_child(enemy)
		enemy.add_to_group("enemies")
		if cell_count == 1:
			enemy.global_position = inst.global_position + Vector2(
				randf_range(-ENEMY_JITTER_1X1, ENEMY_JITTER_1X1),
				randf_range(-ENEMY_JITTER_1X1, ENEMY_JITTER_1X1)
			)
		else:
			var ci = i % cell_count
			var cx = ci % sz.x
			var cy = ci / sz.x
			var local_offset = Vector2(
				(cx - (sz.x - 1) / 2.0) * CELL_SIZE,
				(cy - (sz.y - 1) / 2.0) * CELL_SIZE
			)
			enemy.global_position = inst.global_position + local_offset + Vector2(
				randf_range(-ENEMY_JITTER_MULTI, ENEMY_JITTER_MULTI),
				randf_range(-ENEMY_JITTER_MULTI, ENEMY_JITTER_MULTI)
			)
		# Freeze AFTER add_child so the enemy's _ready has already run.
		enemy.set_physics_process(false)
		spawned.append(enemy)
	return spawned


func _unique_ids_for_level() -> Array:
	return ["boss"]


func _is_wall_col(x: int) -> bool:
	return x >= WALL_COL and x < WALL_COL + WALL_THICKNESS


func _cell_to_world(col: int, row: int) -> Vector2:
	return Vector2(col * CELL_SIZE, row * CELL_SIZE)


func _room_fits(col: int, row: int, w: int, h: int) -> bool:
	if col < 0 or row < GRID_ROW_MIN or col + w > MAX_COLS or row + h > row_max_limit + 1:
		return false
	for c in range(col, col + w):
		for r in range(row, row + h):
			if grid.has(Vector2i(c, r)):
				return false
	return true


func _place_room(room_id: String, col: int, row: int) -> Node2D:
	var scene = _get_room_scene(room_id)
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
	var scene = _get_room_scene(room_id)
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
	if result.x < 0 or result.x >= MAX_COLS or result.y < GRID_ROW_MIN or result.y > row_max_limit:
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

			if next_cell.x < 0 or next_cell.x >= col_limit or next_cell.y < GRID_ROW_MIN or next_cell.y > row_max_limit:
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
			if next_cell.x < 0 or next_cell.x >= col_limit or next_cell.y < GRID_ROW_MIN or next_cell.y > row_max_limit:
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
			if corridor_cell.y < GRID_ROW_MIN or corridor_cell.y > row_max_limit:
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
			if corridor_cell.y < GRID_ROW_MIN or corridor_cell.y > row_max_limit:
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
		if cell.y < GRID_ROW_MIN or cell.y > row_max_limit:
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
						if fc.y < GRID_ROW_MIN or fc.y > row_max_limit:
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

var current_seed: int = 0 # store rng seed used for random room generation
var start_room_position: Vector2 = Vector2.ZERO # world position of the start room center; player always spawns here


# Always place the player at the start room of the current level. The start room
# is placed deterministically at (0, MAIN_ROW) for whatever level is active, and
# its center is guaranteed walkable floor, so this is a safe spawn on both a fresh
# run (generate) and a loaded save (generate_from_seed).
func _move_player_to_start() -> void:
	for p in get_tree().get_nodes_in_group("player"):
		p.velocity = Vector2.ZERO
		p.global_position = start_room_position


# enables us to restore the same room layout when we load in a save
func generate_from_seed(restore_seed: int) -> void:
	current_seed = restore_seed
	seed(current_seed)
	await generate_internal()

func _fill_bounding_box() -> Vector4i:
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
	return Vector4i(fill_min_col, fill_min_row, fill_max_col, fill_max_row)


func _add_perimeter_walls(bbox: Vector4i) -> void:
	# Place a 1-cell-thick ring of empty rooms immediately outside the bbox.
	var min_col: int = bbox.x
	var min_row: int = bbox.y
	var max_col: int = bbox.z
	var max_row: int = bbox.w
	# Top edge (includes corners)
	for c in range(min_col - 1, max_col + 2):
		var cell = Vector2i(c, min_row - 1)
		if not grid.has(cell):
			_place_room("empty", c, min_row - 1)
	# Bottom edge (includes corners)
	for c in range(min_col - 1, max_col + 2):
		var cell = Vector2i(c, max_row + 1)
		if not grid.has(cell):
			_place_room("empty", c, max_row + 1)
	# Left edge (corners already done)
	for r in range(min_row, max_row + 1):
		var cell = Vector2i(min_col - 1, r)
		if not grid.has(cell):
			_place_room("empty", min_col - 1, r)
	# Right edge (corners already done)
	for r in range(min_row, max_row + 1):
		var cell = Vector2i(max_col + 1, r)
		if not grid.has(cell):
			_place_room("empty", max_col + 1, r)


func generate() -> void:
	current_seed = randi() # generate random seed
	seed(current_seed) # all randi calls from now on will be deterministic, based on generated seed
	await generate_internal()
	
func generate_internal() -> void:
	Signals.Dungeon_Gen_Progress.emit(0, 7)
	await get_tree().process_frame

	# Phases 1-3: Build the start->boss skeleton (start room, boss room, and the two
	# mandatory non-intersecting paths between them). If either walk fails, retry the
	# whole skeleton in-place -- no recursion and no re-seeding, so a given seed still
	# reproduces the same final layout. Capped so a pathological seed can't hang the loader.
	const MAX_SKELETON_ATTEMPTS := 25
	var start_cell = Vector2i(0, MAIN_ROW)
	var boss_w: Vector2i = Vector2i.ZERO
	var skeleton_ok := false
	for attempt in MAX_SKELETON_ATTEMPTS:
		# Clear any previous attempt
		for child in rooms_container.get_children():
			child.queue_free()
		grid.clear()
		required_connectors.clear()

		# Phase 1: Place start room
		var start_inst = _place_room("start", 0, MAIN_ROW)
		start_room_position = start_inst.global_position
		# Move the player into the start room immediately so they aren't left sitting
		# on the main-scene map while the rest of the dungeon generates.
		_move_player_to_start()

		# Phase 2: Place boss
		col_limit = LVL1_COL_LIMIT
		row_max_limit = GRID_ROW_MAX + 1
		var boss_col = randi_range(BOSS_COL_MIN, BOSS_COL_MAX)
		while not _room_fits(boss_col, MAIN_ROW, 2, 2) and boss_col < col_limit - 2:
			boss_col += 1
		_place_room("boss", boss_col, MAIN_ROW)
		boss_w = _anchor_cell("boss", "W")

		# Phase 3: Two non-intersecting paths from start to boss. The second walk avoids
		# the first's cells, so the two paths share only the start/boss endpoints.
		var walked_p1 = _drunken_walk(start_cell, boss_w, "", "E")
		var walked_p2 = _drunken_walk(start_cell, boss_w, "", "E")
		if walked_p1 and walked_p2:
			skeleton_ok = true
			break

	if not skeleton_ok:
		push_warning("Dungeon generation: skeleton failed after %d attempts; proceeding with last attempt" % MAX_SKELETON_ATTEMPTS)

	Signals.Dungeon_Gen_Progress.emit(4, 7)
	await get_tree().process_frame

	# Phase 4: Add branching paths
	var path_cells: Array = []
	for cell in grid:
		var d = grid[cell]
		if d["room_id"] != "start" and d["root_cell"] == cell:
			path_cells.append(cell)

	var branch_count = randi_range(2, 4)
	for i in branch_count:
		if path_cells.is_empty():
			break
		var branch_start = path_cells[randi() % path_cells.size()]
		var branch_len = randi_range(2, 5)
		_drunken_branch(branch_start, branch_len)
	Signals.Dungeon_Gen_Progress.emit(5, 7)
	await get_tree().process_frame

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
	await get_tree().process_frame

	var bbox: Vector4i = _fill_bounding_box()
	_add_perimeter_walls(bbox)

	# Phase 6: Move player to start (final placement after the full layout exists)
	_move_player_to_start()
	await _build_navmesh() # bake a navmesh from placed rooms so enemy pathfinding works
	_spawn_room_triggers() # spawn area2ds to detect player entrance
	_spawn_health_vials() # spawn health vials
	_place_pre_boss_upgrade_item(boss_w) # drop a shop/upgrade item in the room before the boss
	_place_extra_upgrade_item()
	Signals.Dungeon_Gen_Progress.emit(7, 7)
	await get_tree().process_frame

# Spawn a single upgrade (shop) item at the center of the room immediately before the
# boss. boss_w is the boss's west-anchor cell; the room occupying it is always on the
# critical path (both mandatory walks terminate there), so the player passes through it
# right before the boss fight. The item is parented to the room, whose local origin is
# its visual center, so local (0,0) drops it dead-center.
func _place_pre_boss_upgrade_item(boss_w: Vector2i) -> void:
	if not grid.has(boss_w):
		return
	var path: String = UPGRADE_ITEM_PATHS.get(level, UPGRADE_ITEM_PATHS[1])
	var item = load(path).instantiate()
	grid[boss_w]["instance"].add_child(item)
	item.position = Vector2.ZERO

# spawn another upgrade item in a random room (besides "special" ones)
func _place_extra_upgrade_item() -> void:
	var excluded = ["start", "boss", "empty", "mountain_wall"]
	var eligible_roots: Array = []

	for cell in grid:
		var data = grid[cell]
		if data["root_cell"] != cell:
			continue
		if data["room_id"] in excluded:
			continue
		eligible_roots.append(cell)

	eligible_roots.shuffle()
	if eligible_roots.is_empty():
		return

	var root_cell: Vector2i = eligible_roots[0]
	var path: String = UPGRADE_ITEM_PATHS.get(level, UPGRADE_ITEM_PATHS[1])
	var item = load(path).instantiate()
	grid[root_cell]["instance"].add_child(item)
	item.position = Vector2.ZERO

# Build a NavigationPolygon from the placed-room rectangles and assign it to nav_region.
# Each room rect is expanded outward by a margin so adjacent rooms overlap and the baker
# unions them into one connected mesh. World points are converted to region-local with
# nav_region.to_local() because DungeonTileMap (the region's parent) is offset and 2x scaled.
func _build_navmesh() -> void:
	if nav_region == null:
		return
	var nav_poly := NavigationPolygon.new()
	var source := NavigationMeshSourceGeometryData2D.new()
	var margin := 12.0  # expand each rect so adjacent rooms overlap and union into one mesh
	for cell in grid:
		var data = grid[cell]
		if data["root_cell"] != cell:
			continue
		if data["room_id"] == "empty" or data["room_id"] == "mountain_wall":
			continue
		var inst = data["instance"]
		var sz: Vector2i = inst.room_size_cells
		var center: Vector2 = inst.global_position
		var half := Vector2(sz.x * CELL_SIZE, sz.y * CELL_SIZE) * 0.5
		var wtl: Vector2 = center - half - Vector2(margin, margin)
		var wbr: Vector2 = center + half + Vector2(margin, margin)
		var p0 := nav_region.to_local(Vector2(wtl.x, wtl.y))
		var p1 := nav_region.to_local(Vector2(wbr.x, wtl.y))
		var p2 := nav_region.to_local(Vector2(wbr.x, wbr.y))
		var p3 := nav_region.to_local(Vector2(wtl.x, wbr.y))
		source.add_traversable_outline(PackedVector2Array([p0, p1, p2, p3]))
	nav_poly.agent_radius = 0.0
	nav_poly.cell_size = 1.0
	NavigationServer2D.bake_from_source_geometry_data(nav_poly, source)
	nav_region.navigation_polygon = nav_poly
	await get_tree().physics_frame


func _spawn_room_triggers() -> void: # spawn area2ds in each room after generation to detect when player enters them
	# I generated this function with Claude Sonnet 4.6
	for cell in grid:
		var data = grid[cell] # only process root cells so multi-cell rooms don't get multiple triggers
		if data["root_cell"] != cell:
			continue
		if data["room_id"] == "empty" or data["room_id"] == "mountain_wall":
			continue

		var inst = data["instance"]
		var sz: Vector2i = inst.room_size_cells

		var room_enemies: Array = []
		if data["room_id"] != "start" and data["room_id"] != "boss":
			room_enemies = _spawn_room_enemies(inst, sz, cell)

		# Door-walls baked into the room scene under a "DoorWalls" node. Hand them
		# to a lock that seals on entry and opens when the room is cleared (or, for
		# the boss room, when the boss fight ends).
		var lock: RoomLock = null
		var door_walls_node = inst.get_node_or_null("DoorWalls")
		if door_walls_node != null and door_walls_node.get_child_count() > 0:
			var door_walls: Array = door_walls_node.get_children()
			lock = RoomLock.new()
			inst.add_child(lock)
			if data["room_id"] == "boss":
				lock.setup_boss(door_walls)
			else:
				lock.setup(room_enemies, door_walls)

		var activated := [false]

		var area = Area2D.new()
		var shape = CollisionShape2D.new()
		var rect = RectangleShape2D.new()
		# Inset from the room edges so the lock fires once the player is past the
		# doorways, letting the doors close behind them rather than on top of them.
		var lock_margin := 80.0
		rect.size = Vector2(
			max(sz.x * CELL_SIZE - 2.0 * lock_margin, CELL_SIZE * 0.5),
			max(sz.y * CELL_SIZE - 2.0 * lock_margin, CELL_SIZE * 0.5)
		)
		shape.shape = rect
		area.add_child(shape)
		area.body_entered.connect(func(body):
			if not body.is_in_group("player"):
				return
			SaveManager.save(self)
			if activated[0]:
				return
			activated[0] = true
			if lock != null:
				lock.lock()
			for e in room_enemies:
				if is_instance_valid(e):
					e.set_physics_process(true)
		)
		inst.add_child(area)
		# Area2D position is relative to inst's global_position (which is the room center)
		# so offset back to center of the room footprint
		area.position = Vector2.ZERO

func _spawn_health_vials() -> void: # Note: I used Claude SOnnet 4.6 to help generate this function. I edited its code and commented as appropriate.
	# exclude "special" rooms like the start room, boss room, empty room
	var excluded = ["start", "boss", "empty", "mountain_wall"]
	var eligible_roots: Array = []
	var seen_roots: Dictionary = {}
	
	for cell in grid:
		var data = grid[cell]
		if data["root_cell"] != cell:
			continue
		if data["room_id"] in excluded:
			continue
		eligible_roots.append(cell)
		
	eligible_roots.shuffle()
	var count = mini(randi_range(MIN_VIALS_PER_LEVEL, MAX_VIALS_PER_LEVEL), eligible_roots.size())

	for i in count:
		var root_cell: Vector2i = eligible_roots[i]
		var inst = grid[root_cell]["instance"]
		var sz: Vector2i = inst.room_size_cells
		var vial = HEALTH_VIAL_SCENE.instantiate()
		inst.add_child(vial)
		# keep padding between walls and vial, but randomize specific position in room
		var half_x = (sz.x * 320.0) * 0.5 - 40.0
		var half_y = (sz.y * 320.0) * 0.5 - 40.0
		vial.position = Vector2(
			randf_range(-half_x, half_x),
			randf_range(-half_y, half_y)
		)
