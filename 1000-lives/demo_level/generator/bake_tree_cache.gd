@tool
extends SceneTree
## Bakes a small set of low-complexity Tree3D variants into .tscn files
## under demo_level/assets/trees/cache/. Run:
##   godot --headless --script res://demo_level/generator/bake_tree_cache.gd
## The cached scenes are then instanced by level_test._place_trees instead of
## generating 600 unique L-systems (the big runtime cost).

const CACHE_DIR := "res://demo_level/assets/trees/cache"
const VARIANT_COUNT := 12
const CROWN_MATS: Array[String] = [
	"res://demo_level/assets/trees/twig_mat.tres",
	"res://demo_level/assets/trees/mat_leaf.tres",
	"res://demo_level/assets/trees/mat.tres",
]

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(CACHE_DIR)
	var trunk_mat := load("res://demo_level/assets/trees/trunk_mat.tres")
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in VARIANT_COUNT:
		var tree: Node3D = ClassDB.instantiate("Tree3D")
		tree.name = "Tree_%02d" % i
		tree.set("seed", rng.randi())
		tree.set("trunk_height", rng.randi_range(5, 8))
		tree.set("trunk_branches_count", rng.randi_range(2, 3))
		tree.set("trunk_branch_length", rng.randf_range(0.4, 0.6))
		tree.set("trunk_length", rng.randf_range(2.0, 3.5))
		tree.set("trunk_max_radius", rng.randf_range(0.12, 0.22))
		tree.set("trunk_radius_falloff_rate", rng.randf_range(0.5, 0.9))
		tree.set("twig_scale", rng.randf_range(0.5, 0.9))
		tree.set("material_trunk", trunk_mat)
		tree.set("material_twig", load(CROWN_MATS[i % CROWN_MATS.size()]))
		root.add_child(tree)
		await process_frame
		var packed := PackedScene.new()
		packed.pack(tree)
		var path := "%s/%s.tscn" % [CACHE_DIR, tree.name]
		var err := ResourceSaver.save(packed, path)
		tree.queue_free()
		await process_frame
		print("bake_tree_cache: saved %s err=%d" % [path, err])
	quit()