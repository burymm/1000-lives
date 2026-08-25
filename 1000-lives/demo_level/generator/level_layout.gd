class_name LevelLayout
extends RefCounted
## Pure-logic layout generator (task6, Phase 1, MVP-location).
## Produces plain data: cell role -> Array[Vector3i], room metadata, markers.
## No engine/SceneTree calls: reproducible by seed, testable headless.
##
## Cross-shaped prison: random 2-4 floors, random 2-4 rooms per floor,
## full-width corridor, 2 exits (left/right, one random), 4 stair corners
## (one random, U-shaped pod'yezd).
## Cell roles: "floor", "wall", "ceiling", "pillar", "stair", "stair_rev".
## Units are 1x1x1 cells; one story = CELL_HEIGHT cells tall.

const CELL_HEIGHT := 5

const PRISON_X0 := 0
const PRISON_X1 := 23
const PRISON_Z0 := 0
const PRISON_Z1 := 24
const CORRIDOR_Z0 := 10
const CORRIDOR_Z1 := 14

const STAIR_WIDTH := 4
const STAIR_FLIGHT_LEN := 2
const LANDING_WIDTH := 4


static func generate(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var num_floors := rng.randi_range(2, 6)
	var surface_y := (num_floors - 1) * CELL_HEIGHT
	var layout := {
		"seed": seed_value,
		"cells": {"floor": [], "wall": [], "ceiling": [], "pillar": [], "stair": [], "stair_rev": []},
		"rooms": [],
		"exit": Vector3i(),
		"player_start": Vector3i(),
		"num_floors": num_floors,
	}
	var cells: Dictionary = layout["cells"]
	_build_prison(layout, cells, rng, num_floors)
	# One exit randomly chosen: left (EXIT1) or right (EXIT2)
	var exit_side := rng.randi_range(0, 1)
	if exit_side == 0:
		layout["exit"] = Vector3i(PRISON_X0, surface_y, (CORRIDOR_Z0 + CORRIDOR_Z1) / 2)
	else:
		layout["exit"] = Vector3i(PRISON_X1, surface_y, (CORRIDOR_Z0 + CORRIDOR_Z1) / 2)
	return layout


static func _build_prison(layout: Dictionary, cells: Dictionary,
		rng: RandomNumberGenerator, num_floors: int) -> void:
	for level in num_floors:
		var yb := level * CELL_HEIGHT
		var num_rooms := rng.randi_range(2, 4)
		var room_width := (PRISON_X1 - PRISON_X0 + 1) / num_rooms
		# Floor + ceiling slabs
		_fill_rect(cells["floor"], PRISON_X0, PRISON_Z0, PRISON_X1, PRISON_Z1, yb)
		_fill_rect(cells["ceiling"], PRISON_X0, PRISON_Z0, PRISON_X1, PRISON_Z1, yb + CELL_HEIGHT)
		# Outer walls
		_wall_line_x(cells["wall"], PRISON_X0, PRISON_Z0, PRISON_Z1, yb)
		_wall_line_x(cells["wall"], PRISON_X1, PRISON_Z0, PRISON_Z1, yb)
		_wall_line_z(cells["wall"], PRISON_X0, PRISON_X1, PRISON_Z0, yb)
		_wall_line_z(cells["wall"], PRISON_X0, PRISON_X1, PRISON_Z1, yb)
		# Collect entrance x positions for 2-cell doorway openings
		var door_x: Array = []
		for i in num_rooms:
			var ex := PRISON_X0 + i * room_width + room_width / 2
			door_x.append(ex - 1)
			door_x.append(ex)
		# Corridor walls with doorway openings
		_wall_line_z(cells["wall"], PRISON_X0, PRISON_X1, CORRIDOR_Z0 - 1, yb, door_x)
		_wall_line_z(cells["wall"], PRISON_X0, PRISON_X1, CORRIDOR_Z1 + 1, yb, door_x)
		# Room divider walls
		for i in range(1, num_rooms):
			var wx := PRISON_X0 + i * room_width
			_wall_line_x(cells["wall"], wx, PRISON_Z0, CORRIDOR_Z0 - 1, yb)
			_wall_line_x(cells["wall"], wx, CORRIDOR_Z1 + 1, PRISON_Z1, yb)
		# Room metadata
		for i in num_rooms:
			var rx0 := PRISON_X0 + i * room_width
			layout["rooms"].append({
				"type": "prison_cell", "level": level,
				"rect": Rect2i(rx0, PRISON_Z0, room_width, CORRIDOR_Z0 - PRISON_Z0),
				"entrance": Vector3i(rx0 + room_width / 2, yb, CORRIDOR_Z0 - 1),
			})
			layout["rooms"].append({
				"type": "prison_cell", "level": level,
				"rect": Rect2i(rx0, CORRIDOR_Z1 + 1, room_width, PRISON_Z1 - CORRIDOR_Z1),
				"entrance": Vector3i(rx0 + room_width / 2, yb, CORRIDOR_Z1 + 1),
			})
	# One random stair corner, U-shaped through all floors
	var stair_pos := rng.randi_range(1, 4)
	_build_stair(cells, num_floors, stair_pos)
	# Player starts in a random ground-floor room
	var ground_rooms: Array = []
	for room in layout["rooms"]:
		if room["level"] == 0:
			ground_rooms.append(room)
	if ground_rooms.size() > 0:
		var r: Dictionary = ground_rooms[rng.randi_range(0, ground_rooms.size() - 1)]
		layout["player_start"] = Vector3i(r["entrance"].x, r["entrance"].y, r["entrance"].z)


# ── Stair (U-shaped pod'yezd) ────────────────────────────────────────────────

static func _build_stair(cells: Dictionary, num_floors: int, stair_pos: int) -> void:
	var x0: int
	var z0: int
	var f1_rev: bool   # true = flight 1 rises toward -X
	var f2_rev: bool   # true = flight 2 rises toward -X
	match stair_pos:
		1: # top-left
			x0 = PRISON_X0 - 1
			z0 = CORRIDOR_Z0
			f1_rev = true
			f2_rev = false
		2: # bottom-left
			x0 = PRISON_X0 - 1
			z0 = CORRIDOR_Z1 - STAIR_WIDTH
			f1_rev = true
			f2_rev = false
		3: # bottom-right
			x0 = PRISON_X1 - STAIR_FLIGHT_LEN
			z0 = CORRIDOR_Z1 - STAIR_WIDTH
			f1_rev = false
			f2_rev = true
		4: # top-right
			x0 = PRISON_X1 - STAIR_FLIGHT_LEN
			z0 = CORRIDOR_Z0
			f1_rev = false
			f2_rev = true
	for level in range(num_floors):
		var yb := level * CELL_HEIGHT
		_build_stair_flight(cells, x0, z0, yb, f1_rev, f2_rev)
		_remove_stair_slabs(cells, x0, z0, yb, f1_rev, f2_rev)
	_build_external_stair_walls(cells, num_floors, stair_pos, x0, z0, f1_rev, f2_rev)


static func _build_external_stair_walls(cells: Dictionary, num_floors: int,
		stair_pos: int, x0: int, z0: int, f1_rev: bool, f2_rev: bool) -> void:
	if stair_pos > 2:
		return
	var z_left := z0
	var z_right := z0 + STAIR_WIDTH - 1
	var flight_x0 := x0
	var landing_x := x0 if f1_rev else (x0 + STAIR_FLIGHT_LEN - 1)
	var landing_min_x := (landing_x - LANDING_WIDTH) if f1_rev else landing_x
	var landing_max_x := landing_x if f1_rev else (landing_x + LANDING_WIDTH)
	var min_x := mini(flight_x0, landing_min_x)
	var max_x := maxi(flight_x0 + STAIR_FLIGHT_LEN - 1, landing_max_x)
	var window_z := z_left + STAIR_WIDTH / 2
	var wall_h := (num_floors + 1) * CELL_HEIGHT
	# Ground floor for the full stairwell footprint
	_fill_rect(cells["floor"], min_x, z_left, max_x, z_right, 0)
	# Ground roof for the full stairwell footprint
	_fill_rect(cells["floor"], min_x, z_left, max_x, z_right, wall_h - 1)
	# Side wall with 1×1 window per floor
	var side_x: int
	if f1_rev:
		side_x = min_x - 1
	else:
		side_x = max_x + 1
	_wall_line_x(cells["wall"], side_x, z_left, z_right, 0, [], wall_h)
	for level in range(num_floors):
		#var window_y := level * CELL_HEIGHT + CELL_HEIGHT / 2
		var window_y := (level + 1) * CELL_HEIGHT
		_remove_cell(cells["wall"], Vector3i(side_x, window_y, window_z))
	# Back and front walls
	_wall_line_z(cells["wall"], min_x, max_x, z_left - 1, 0, [], wall_h)
	_wall_line_z(cells["wall"], min_x, max_x, z_right + 1, 0, [], wall_h)


static func _build_stair_flight(cells: Dictionary, x0: int, z0: int, y0: int,
		f1_rev: bool, f2_rev: bool) -> void:
	var z_left := z0
	var z_right := z0 + STAIR_WIDTH - 1
	var z_mid := z0 + STAIR_WIDTH / 2
	# Flight 1 (z_left .. z_mid-1)
	for i in STAIR_FLIGHT_LEN:
		var x := (x0 + STAIR_FLIGHT_LEN - 1 - i) if f1_rev else (x0 + i)
		var y := y0 + 1 + i
		for z in range(z_left, z_mid):
			cells["stair"].append(Vector3i(x, y, z))
	# Landing — same level as next floor's slab (y0 + CELL_HEIGHT).
	# Extends OUTWARD from prison: left when f1_rev (left-side stairs), right otherwise.
	var landing_x := x0 + 3 if f1_rev else (x0 + STAIR_FLIGHT_LEN - 1)
	var landing_y := y0 + CELL_HEIGHT / 2
	var landing_min_x := (landing_x - LANDING_WIDTH) if f1_rev else landing_x
	var landing_max_x := landing_x if f1_rev else (landing_x + LANDING_WIDTH)
	# пол между лестницами
	_fill_rect(cells["floor"], landing_min_x - 4, z_left, landing_max_x - 4, z_right, landing_y)
	# Flight 2 (z_mid .. z_right) — starts from landing edge, goes outward
	var flight2_x0 := landing_max_x if f2_rev else landing_min_x
	for i in STAIR_FLIGHT_LEN + 1:
		var x := (flight2_x0 - i) if f2_rev else (flight2_x0 + i)
		var y := landing_y + 1 + i
		for z in range(z_mid, z_right + 1):
			cells["stair_rev"].append(Vector3i(x, y, z))


static func _remove_stair_slabs(cells: Dictionary, x0: int, z0: int,
		y0: int, f1_rev: bool, f2_rev: bool) -> void:
	var z_left := z0
	var z_right := z0 + STAIR_WIDTH - 1
	var z_mid := z0 + STAIR_WIDTH / 2
	var flight_x0 := x0
	var landing_x := x0 if f1_rev else (x0 + STAIR_FLIGHT_LEN - 1)
	var landing_min_x := (landing_x - LANDING_WIDTH) if f1_rev else landing_x
	var landing_max_x := landing_x if f1_rev else (landing_x + LANDING_WIDTH)
	var min_x := mini(flight_x0, landing_min_x)
	var max_x := maxi(flight_x0 + STAIR_FLIGHT_LEN - 1, landing_max_x)
	# Headroom: remove ceiling AND floor at y0+CELL_HEIGHT over entire stair area
	_remove_slabs(cells, min_x, max_x - min_x + 1, z_left, z_right,
			y0 + CELL_HEIGHT, true, true)
	# Headroom: remove next floor ceiling over landing + flight2
	_remove_slabs(cells, min_x, max_x - min_x + 1, z_mid, z_right,
			y0 + 2 * CELL_HEIGHT, true, true)
	# Remove walls in stair volume
	_remove_walls(cells, min_x, max_x - min_x + 1, z_left, z_right,
			y0 + 1, y0 + 2 * CELL_HEIGHT)


# ── Helpers ───────────────────────────────────────────────────────────────────

static func _remove_slabs(cells: Dictionary, x0: int, len: int, z0: int,
		z1: int, y: int, remove_floor: bool = true,
		remove_ceiling: bool = true) -> void:
	for x in range(x0, x0 + len):
		for z in range(z0, z1 + 1):
			if remove_floor:
				_remove_cell(cells["floor"], Vector3i(x, y, z))
			if remove_ceiling:
				_remove_cell(cells["ceiling"], Vector3i(x, y, z))


static func _remove_walls(cells: Dictionary, x0: int, len: int, z0: int,
		z1: int, y0: int, y1: int) -> void:
	for x in range(x0, x0 + len):
		for z in range(z0, z1 + 1):
			for y in range(y0, y1 + 1):
				_remove_cell(cells["wall"], Vector3i(x, y, z))


static func _remove_cell(arr: Array, cell: Vector3i) -> void:
	arr.erase(cell)


static func _fill_rect(arr: Array, x0: int, z0: int, x1: int, z1: int,
		y: int) -> void:
	for x in range(x0, x1 + 1):
		for z in range(z0, z1 + 1):
			arr.append(Vector3i(x, y, z))


static func _wall_line_x(arr: Array, x: int, z0: int, z1: int, yb: int,
		skip_z: Array = [], h: int = CELL_HEIGHT) -> void:
	for z in range(z0, z1 + 1):
		if z in skip_z:
			continue
		for y in range(yb, yb + h):
			arr.append(Vector3i(x, y, z))


static func _wall_line_z(arr: Array, x0: int, x1: int, z: int, yb: int,
		skip_x: Array = [], h: int = CELL_HEIGHT) -> void:
	for x in range(x0, x1 + 1):
		if x in skip_x:
			continue
		for y in range(yb, yb + h):
			arr.append(Vector3i(x, y, z))
