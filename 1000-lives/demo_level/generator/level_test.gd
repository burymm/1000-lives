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
	print("level_test: seed=%d cells floor=%d wall=%d ceiling=%d pillar=%d stair=%d+%d total=%d" % [
		seed_value, n_floor, n_wall, n_ceiling, n_pillar, n_stair, n_stair_rev,
		n_floor + n_wall + n_ceiling + n_pillar + n_stair + n_stair_rev,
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
