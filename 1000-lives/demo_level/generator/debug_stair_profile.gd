extends SceneTree
## TEMP debug tool: ray-cast surface profiles along both stair rows to verify
## ramp continuity, landing extents and fall gaps for every stair corner type.
## Run: godot --headless --path res://project --script res://demo_level/generator/debug_stair_profile.gd

const STEP := 0.5


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	await physics_frame
	await physics_frame

	# Find one seed per stair corner side (L/R by stair cell x-range).
	var found := {}
	for seed_v in range(1, 300):
		var layout: Dictionary = LevelLayout.generate(seed_v)
		var cells: Dictionary = layout["cells"]
		if cells["stair"].is_empty() and cells["stair_rev"].is_empty():
			continue
		var min_x := 99999
		var max_x := -99999
		for c in cells["stair"]:
			min_x = mini(min_x, c.x)
			max_x = maxi(max_x, c.x)
		for c in cells["stair_rev"]:
			min_x = mini(min_x, c.x)
			max_x = maxi(max_x, c.x)
		var side := "L" if max_x <= 1 else "R"
		if not found.has(side):
			found[side] = {"seed": seed_v, "layout": layout}
		if found.size() == 2:
			break

	var grid := GridMap.new()
	grid.name = "ProfileGrid"
	root.add_child(grid)
	grid.mesh_library = load("res://demo_level/gridmap/gridmap_basic.tres")

	for side in found.keys():
		var seed_v: int = found[side]["seed"]
		var layout: Dictionary = found[side]["layout"]
		print("\n===== SIDE %s (seed=%d, floors=%d) =====" % [side, seed_v, layout["num_floors"]])
		LevelBuilder.build(grid, layout)
		await physics_frame
		await physics_frame
		_dump_cells(layout)
		_profile(grid, layout, side)

	quit(0)


func _dump_cells(layout: Dictionary) -> void:
	var cells: Dictionary = layout["cells"]
	var all: Array = []
	all.append_array(cells["stair"])
	all.append_array(cells["stair_rev"])
	if all.is_empty():
		print("no stair cells")
		return
	var min_x := 99999
	var max_x := -99999
	var min_z := 99999
	var max_z := -99999
	for c in all:
		min_x = mini(min_x, c.x)
		max_x = maxi(max_x, c.x)
		min_z = mini(min_z, c.z)
		max_z = maxi(max_z, c.z)
	print("stair bbox: x %d..%d  z %d..%d" % [min_x, max_x, min_z, max_z])
	var by_role := {
		"stair": cells["stair"], "stair_rev": cells["stair_rev"],
		"floor": [], "ceiling": [], "wall": [],
	}
	for role in ["floor", "ceiling", "wall"]:
		for c in cells[role]:
			if c.x >= min_x - 1 and c.x <= max_x + 1 \
					and c.z >= min_z - 1 and c.z <= max_z + 1:
				by_role[role].append(c)
	for role in by_role.keys():
		var arr: Array = by_role[role].duplicate()
		arr.sort_custom(func(a, b): return a.y * 10000 + a.z * 100 + a.x < b.y * 10000 + b.z * 100 + b.x)
		var strs: Array = []
		for c in arr:
			strs.append(str(c))
		print("%s (%d): %s" % [role, arr.size(), ", ".join(strs)])


func _profile(grid: GridMap, layout: Dictionary, side: String) -> void:
	var cells: Dictionary = layout["cells"]
	var all: Array = []
	all.append_array(cells["stair"])
	all.append_array(cells["stair_rev"])
	var min_x := 99999
	var max_x := -99999
	var min_z := 99999
	var max_z := -99999
	for c in all:
		min_x = mini(min_x, c.x)
		max_x = maxi(max_x, c.x)
		min_z = mini(min_z, c.z)
		max_z = maxi(max_z, c.z)
	var z_mid := (min_z + max_z + 1) / 2
	var num_floors: int = layout["num_floors"]
	var space := root.get_world_3d().direct_space_state
	for row_name in ["row_flight1", "row_flight2"]:
		var zc: float = (min_z + 0.5) if row_name == "row_flight1" else (z_mid + 0.5)
		print("-- %s (z=%.1f) --" % [row_name, zc])
		for level in num_floors:
			var yb: int = level * LevelLayout.CELL_HEIGHT
			var line := PackedStringArray()
			var x := float(min_x - 2)
			while x <= max_x + 2.0:
				var h := _cast_down(space, Vector3(x, yb + 12.0, zc))
				line.append("%.1f:%s" % [x, ("%.2f" % h) if h >= 0.0 else "----"])
				x += STEP
			print("yb=%d | %s" % [yb, " ".join(line)])


func _cast_down(space: PhysicsDirectSpaceState3D, from: Vector3) -> float:
	var params := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -30, 0))
	var hit := space.intersect_ray(params)
	if hit.is_empty():
		return -1.0
	return hit["position"].y