class_name LevelBuilder
extends RefCounted
## Engine glue (task6, Phase 1): draws a LevelLayout description into a GridMap.
## Maps cell roles to mesh-library item ids (gridmap_basic.tres).

const ITEM_FLOOR := 1   # floorA01
const ITEM_WALL := 1     # blockA01
const ITEM_CEILING := 1 # floorB (ceiling+floor slab)
const ITEM_PILLAR := 1   # blockA01
const ITEM_STAIR := 6    # rampB (45-degree ramp)
const ITEM_ROCK := 37     # blockA01_rock
const ITEM_ROCK_ALT := 38 # blockA01_cobble
## GridMap orientation: rampB rises toward +X (low-left, high-right = /) — flight1 (bottom).
const STAIR_ORIENTATION := 22
## GridMap orientation: rampB rises toward -X (high-left, low-right = \) — flight2 (top).
const STAIR_ORIENTATION_REV := 16
## GridMap orientation: 90°-rotated ramp variant (pick visually in the editor).
const STAIR_ORIENTATION_ROT := 16

static func build(grid: GridMap, layout: Dictionary) -> void:
	grid.clear()
	var cells: Dictionary = layout["cells"]
	for c in cells["floor"]:
		grid.set_cell_item(c, ITEM_FLOOR)
	for c in cells["wall"]:
		grid.set_cell_item(c, ITEM_WALL)
	for c in cells["rock"]:
		grid.set_cell_item(c, ITEM_ROCK_ALT)
	for c in cells["earth"]:
		grid.set_cell_item(c, ITEM_ROCK)
	for c in cells["ceiling"]:
		grid.set_cell_item(c, ITEM_CEILING)
	for c in cells["pillar"]:
		grid.set_cell_item(c, ITEM_PILLAR)
	for c in cells["stair"]:
		grid.set_cell_item(c, ITEM_STAIR, STAIR_ORIENTATION)
	for c in cells["stair_rev"]:
		grid.set_cell_item(c, ITEM_STAIR, STAIR_ORIENTATION_REV)
	for c in cells["stair_rotate"]:
		grid.set_cell_item(c, ITEM_STAIR, STAIR_ORIENTATION_ROT)
