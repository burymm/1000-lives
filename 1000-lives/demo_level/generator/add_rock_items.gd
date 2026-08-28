extends SceneTree
## Run: godot --headless --path res://project --script res://demo_level/generator/add_rock_items.gd
## Adds rock/cobble full-cube items (ids 37/38) to gridmap_basic.tres by copying
## the blockA01 geometry and swapping its material to TinyRock01 / TinyCobble01.

const LIB_PATH := "res://demo_level/gridmap/gridmap_basic.tres"
const ROCK_ITEM_A := 37
const ROCK_ITEM_B := 38
const ROCK_NAME_A := "blockA01_rock"
const ROCK_NAME_B := "blockA01_cobble"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var lib: MeshLibrary = load(LIB_PATH)
	if lib == null:
		push_error("mesh library not loaded")
		quit(1)
		return
	var src_mesh: ArrayMesh = lib.get_item_mesh(1)
	if src_mesh == null:
		push_error("item 1 mesh missing")
		quit(1)
		return
	var shapes := lib.get_item_shapes(1)
	var rock_mat = load("res://demo_level/gridmap/gridmap_materials/TinyRock01.tres")
	var cobble_mat = load("res://demo_level/gridmap/gridmap_materials/TinyCobble01.tres")
	var rock_prev = load("res://demo_level/gridmap/gridmap_materials/TinyRock01_albedo.png")
	var cobble_prev = load("res://demo_level/gridmap/gridmap_materials/TinyCobble01_albedo.png")
	_add_rock_item(lib, ROCK_ITEM_A, ROCK_NAME_A, src_mesh, shapes, rock_mat, rock_prev)
	_add_rock_item(lib, ROCK_ITEM_B, ROCK_NAME_B, src_mesh, shapes, cobble_mat, cobble_prev)
	var err := ResourceSaver.save(lib, LIB_PATH)
	print("add_rock_items: saved err=%s item37=%s item38=%s" % [
		err, lib.get_item_name(ROCK_ITEM_A), lib.get_item_name(ROCK_ITEM_B),
	])
	quit(0 if err == OK else 1)


func _add_rock_item(lib: MeshLibrary, id: int, name: String,
		src_mesh: ArrayMesh, shapes: Array, mat: Material, preview: Texture2D) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(src_mesh.surface_get_primitive_type(0), src_mesh.surface_get_arrays(0))
	mesh.surface_set_material(0, mat)
	mesh.shadow_mesh = src_mesh.shadow_mesh
	lib.create_item(id)
	lib.set_item_name(id, name)
	lib.set_item_mesh(id, mesh)
	lib.set_item_mesh_transform(id, Transform3D.IDENTITY)
	lib.set_item_mesh_cast_shadow(id, 1)
	lib.set_item_shapes(id, shapes)
	lib.set_item_preview(id, preview)