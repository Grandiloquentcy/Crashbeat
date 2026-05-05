extends Node

const ROOM_SCENES = {
	"start": preload("res://lvl1_scenes/lvl_1_start_room.tscn"),
	"a": preload("res://lvl1_scenes/lvl_1_pt_1_room_a.tscn"),
	"b": preload("res://lvl1_scenes/lvl_1_pt_1_room_b.tscn"),
	"c": preload("res://lvl1_scenes/lvl_1_pt_1_room_c.tscn"),
	"d": preload("res://lvl1_scenes/lvl_1_pt_1_room_d.tscn"),
	"e": preload("res://lvl1_scenes/lvl_1_pt_1_room_e.tscn"),
	"f": preload("res://lvl1_scenes/lvl_1_pt_1_room_f.tscn"),
	"g": preload("res://lvl1_scenes/lvl_1_pt_1_room_g.tscn"),
	"h": preload("res://lvl1_scenes/lvl_1_pt_1_room_h.tscn"),
	"i": preload("res://lvl1_scenes/lvl_1_pt_1_room_i.tscn"),
	"boss": preload("res://lvl1_scenes/lvl_1_pt_1_boss_room.tscn"),
}

# Main path must have all 4 connectors (NSEW) to feed branches in both directions
const MIDDLE_POOL = ["a"]
# Chain rooms need both N and S to keep the column growing
const CHAIN_POOL = ["a", "c", "h", "i"]
# Outermost row dead-ends: top needs S, bottom needs N
const TOP_END_POOL = ["a", "c", "e", "f", "h", "i"]
const BOTTOM_END_POOL = ["a", "c", "d", "g", "h", "i"]

const MAIN_ROW = 3
const GRID_ROWS = 7

@onready var rooms_container: Node2D = $"../DungeonRooms"
@onready var nav_region: NavigationRegion2D = $"../DungeonTileMap/NavigationRegion2D"

var grid: Dictionary = {}

func generate():
	# Step A: Clear previous run
	for child in rooms_container.get_children():
		child.queue_free()
	grid.clear()

	# Step B: Pick 5 middle room IDs from MIDDLE_POOL
	var middle_ids = []
	for i in range(5):
		middle_ids.append(MIDDLE_POOL[randi() % MIDDLE_POOL.size()])

	# Step C: Place main path rooms using E-W connector chaining

	var start_inst = ROOM_SCENES["start"].instantiate()
	rooms_container.add_child(start_inst)
	start_inst.global_position = Vector2.ZERO
	grid[Vector2i(0, MAIN_ROW)] = {"room_id": "start", "instance": start_inst}

	for col in range(1, 6):
		var room_id = middle_ids[col - 1]
		var inst = ROOM_SCENES[room_id].instantiate()
		rooms_container.add_child(inst)
		var prev = grid[Vector2i(col - 1, MAIN_ROW)].instance
		inst.global_position = prev.global_position + prev.get_connector_pos("East") - inst.get_connector_pos("West")
		grid[Vector2i(col, MAIN_ROW)] = {"room_id": room_id, "instance": inst}

	var boss_inst = ROOM_SCENES["boss"].instantiate()
	rooms_container.add_child(boss_inst)
	var last_mid = grid[Vector2i(5, MAIN_ROW)].instance
	boss_inst.global_position = last_mid.global_position + last_mid.get_connector_pos("East") - boss_inst.get_connector_pos("West")
	grid[Vector2i(6, MAIN_ROW)] = {"room_id": "boss", "instance": boss_inst}

	# Step D: Fill remaining rows by chaining N/S from each main-path column
	for col in range(1, 6):
		var main_room = grid[Vector2i(col, MAIN_ROW)].instance
		if main_room.has_connector("North"):
			_place_chain_upward(col, MAIN_ROW - 1, main_room)
		if main_room.has_connector("South"):
			_place_chain_downward(col, MAIN_ROW + 1, main_room)

	# Reposition player before baking
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		players[0].global_position = grid[Vector2i(0, MAIN_ROW)].instance.global_position

	# Navmesh baking disabled — rooms use pre-baked navigation polygons.
	#await get_tree().process_frame
	#if is_instance_valid(nav_region):
	#	nav_region.bake_navigation_polygon(true)


func _place_chain_upward(col: int, row: int, source: Node2D) -> void:
	if row < 0:
		return
	var pool = TOP_END_POOL if row == 0 else CHAIN_POOL
	var room_id = pool[randi() % pool.size()]
	var inst = ROOM_SCENES[room_id].instantiate()
	rooms_container.add_child(inst)
	inst.global_position = source.global_position + source.get_connector_pos("North") - inst.get_connector_pos("South")
	grid[Vector2i(col, row)] = {"room_id": room_id, "instance": inst}
	if row > 0 and inst.has_connector("North"):
		_place_chain_upward(col, row - 1, inst)


func _place_chain_downward(col: int, row: int, source: Node2D) -> void:
	if row >= GRID_ROWS:
		return
	var pool = BOTTOM_END_POOL if row == GRID_ROWS - 1 else CHAIN_POOL
	var room_id = pool[randi() % pool.size()]
	var inst = ROOM_SCENES[room_id].instantiate()
	rooms_container.add_child(inst)
	inst.global_position = source.global_position + source.get_connector_pos("South") - inst.get_connector_pos("North")
	grid[Vector2i(col, row)] = {"room_id": room_id, "instance": inst}
	if row < GRID_ROWS - 1 and inst.has_connector("South"):
		_place_chain_downward(col, row + 1, inst)
