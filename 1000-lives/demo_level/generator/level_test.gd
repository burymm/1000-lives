@tool
extends Node3D
## Headless-friendly test runner for generated layout (task6, Phase 1).
## Builds a LevelLayout into a GridMap and reports stats.
## Run headless: godot --headless --script res://demo_level/generator/level_test.gd res://demo_level/level_test.tscn

@export var seed_value: int = 20260814:
	set(v):
		seed_value = v
		if is_inside_tree():
			_generate()

var _generated := false


func _ready() -> void:
	_generate()
	print("level_test: done")


func regenerate(new_seed: int) -> void:
	seed_value = new_seed


func _generate() -> void:
	var grid_node := get_node_or_null("LevelGrid")
	var player_node := get_node_or_null("Player")
	print("level_test: _generate called, grid=%s player=%s" % [grid_node, player_node])
	if not grid_node or not player_node:
		return
	var grid: GridMap = grid_node as GridMap
	var player: CharacterBody3D = player_node as CharacterBody3D
	if not grid or not player:
		return
	var layout: Dictionary = LevelLayout.generate(seed_value)
	LevelBuilder.build(grid, layout)
	_place_trees(layout)
	_place_boulders(layout)
	_place_torches(layout)
	var lib := grid.mesh_library
	grid.mesh_library = null
	grid.mesh_library = lib
	var cells: Dictionary = layout["cells"]
	var n_floor: int = cells["floor"].size()
	var n_wall: int = cells["wall"].size()
	var n_ceiling: int = cells["ceiling"].size()
	var n_pillar: int = cells["pillar"].size()
	var n_stair: int = cells["stair"].size()
	var n_stair_rev: int = cells["stair_rev"].size()
	var n_stair_rot: int = cells["stair_rotate"].size()
	var n_rock: int = cells["rock"].size()
	var n_earth: int = cells["earth"].size()
	print("level_test: seed=%d cells floor=%d wall=%d ceiling=%d pillar=%d stair=%d+%d+rot%d rock=%d earth=%d total=%d" % [
		seed_value, n_floor, n_wall, n_ceiling, n_pillar, n_stair, n_stair_rev, n_stair_rot, n_rock, n_earth,
		n_floor + n_wall + n_ceiling + n_pillar + n_stair + n_stair_rev + n_stair_rot + n_rock + n_earth,
	])
	print("level_test: floors=%d rooms=%d exit=%s player_start=%s" % [
		layout["num_floors"],
		layout["rooms"].size(),
		layout["exit"],
		layout["player_start"],
	])
	var start: Vector3i = layout["player_start"]
	player.global_position = Vector3(start.x + 0.5, start.y + 1.0, start.z + 0.5)
	_generated = true


func _place_trees(layout: Dictionary) -> void:
	var trees_parent := get_node_or_null("Trees")
	if trees_parent == null:
		trees_parent = Node3D.new()
		trees_parent.name = "Trees"
		add_child(trees_parent)
	else:
		for child in trees_parent.get_children():
			child.queue_free()
	var templates := _load_tree_templates()
	if templates.is_empty():
		push_warning("no cached tree templates; run bake_tree_cache.gd")
		return
	var t_rng := RandomNumberGenerator.new()
	t_rng.seed = layout["seed"] * 131 + 5
	var ground_y: int = layout["ground_y"]
	print("level_test: trees=%d ground_y=%d templates=%d" % [layout["trees"].size(), ground_y, templates.size()])
	for pos in layout["trees"]:
		var tpl: PackedScene = templates[t_rng.randi_range(0, templates.size() - 1)]
		var tree: Node3D = tpl.instantiate()
		var rot := t_rng.randf_range(0.0, TAU)
		var s := t_rng.randf_range(0.7, 1.6)
		tree.rotation = Vector3(0, rot, 0)
		tree.scale = Vector3(s, s, s)
		tree.position = Vector3(pos.x + 0.5, ground_y, pos.z + 0.5)
		trees_parent.add_child(tree)


var _tree_templates: Array[PackedScene] = []


func _load_tree_templates() -> Array[PackedScene]:
	if _tree_templates.size() > 0:
		return _tree_templates
	for i in 12:
		var tpl: PackedScene = load("res://demo_level/assets/trees/cache/Tree_%02d.tscn" % i)
		if tpl != null:
			_tree_templates.append(tpl)
	return _tree_templates


func _place_boulders(layout: Dictionary) -> void:
	var boulders_parent := get_node_or_null("Boulders")
	if boulders_parent == null:
		boulders_parent = Node3D.new()
		boulders_parent.name = "Boulders"
		add_child(boulders_parent)
	else:
		for child in boulders_parent.get_children():
			child.queue_free()
	var rock_scene: PackedScene = load("res://player/item_system/items/rocks.glb")
	if rock_scene == null:
		push_warning("rocks.glb not found")
		return
	var b_rng := RandomNumberGenerator.new()
	b_rng.seed = layout["seed"] * 17 + 3
	var ground_y: int = layout["ground_y"]
	print("level_test: boulders=%d quarry=%s" % [layout["boulders"].size(), str(layout["quarry"])])
	for pos in layout["boulders"]:
		var inst := rock_scene.instantiate()
		var target: MeshInstance3D = _find_rock_mesh(inst, b_rng.randi_range(1, 5))
		if target == null:
			inst.free()
			continue
		target.reparent(boulders_parent, false)
		inst.queue_free()
		target.rotation = Vector3(b_rng.randf_range(0, TAU), b_rng.randf_range(0, TAU), b_rng.randf_range(0, TAU))
		var s := b_rng.randf_range(0.8, 1.8)
		target.scale = Vector3(s, s, s)
		target.position = Vector3(pos.x + 0.5, ground_y, pos.z + 0.5)


func _find_rock_mesh(inst: Node3D, variant: int) -> MeshInstance3D:
	var root := inst.get_node_or_null("RootNode")
	if root == null:
		return null
	for child in root.get_children():
		if child.name == "Rock_%d" % variant and child is MeshInstance3D:
			return child as MeshInstance3D
	return null


## Torches on the south corridor wall (z = CORRIDOR_Z0-1) per floor,
## plus one beside each stair landing (layout["landings"]).
## Edit TORCH_X_PER_FLOOR / TORCH_HEIGHT_OFFSET below to tune positions.
const TORCH_X_PER_FLOOR: Array[int] = [2, 14, 22]  # start, 3 middles, end (desired X)
const TORCH_HEIGHT_OFFSET := 3         # torch Y above the floor slab
const TORCH_X_OFFSET := 1.0              # push torch into the corridor off the wall


func _place_torches(layout: Dictionary) -> void:
	var torches_parent := get_node_or_null("Torches")
	if torches_parent == null:
		torches_parent = Node3D.new()
		torches_parent.name = "Torches"
		add_child(torches_parent)
	else:
		for child in torches_parent.get_children():
			child.queue_free()
	var torch_scene: PackedScene = load("res://demo_level/torch.tscn")
	if torch_scene == null:
		push_warning("torch.tscn not found")
		return
	var walls: Array = layout["cells"]["wall"]
	var count := 0
	# Corridor wall torches, per floor.
	for level in range(layout["num_floors"]):
		var yb := level * LevelLayout.CELL_HEIGHT
		for want_x in TORCH_X_PER_FLOOR:
			var x: int = _nearest_corridor_wall_x(walls, yb, want_x)
			if x < 0:
				continue
			var face_z: float = LevelLayout.CORRIDOR_Z0 + 0.1  # south wall inner face
			var pos := Vector3(x, yb + TORCH_HEIGHT_OFFSET, face_z)
			_spawn_torch(torch_scene, torches_parent, pos, false)
			count += 1


## Nearest X on the south corridor wall where a wall cell actually exists
## (doorway openings are NOT in cells["wall"], so this never returns a door X).
func _nearest_corridor_wall_x(walls: Array, yb: int, want: int) -> int:
	for offset in range(LevelLayout.PRISON_X1 - LevelLayout.PRISON_X0 + 1):
		for sign: int in [2, 0]:
			var x: int = want + offset * sign / 2
			if x < LevelLayout.PRISON_X0 or x > LevelLayout.PRISON_X1:
				continue
			if walls.has(Vector3i(x - 1, yb, LevelLayout.CORRIDOR_Z0 - 1)) and walls.has(Vector3i(x, yb, LevelLayout.CORRIDOR_Z0 - 1)):
				return x
	return -1


func _spawn_torch(scene: PackedScene, parent: Node3D, pos: Vector3, flip: bool) -> void:
	var torch: Node3D = scene.instantiate()
	torch.position = pos
	if flip:
		torch.rotation_degrees = Vector3(0, 180, 0)
	parent.add_child(torch)
