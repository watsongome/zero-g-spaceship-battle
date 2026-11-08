@tool
class_name ObstacleScatter
extends Node3D
## Editor tool: scatters obstacle scenes in clusters and loners, then saves them
## into the level scene as ordinary static nodes (the navigation bake needs that).
## Press "Scatter" in the Inspector. The same seed always gives the same layout.
## Keep this node at rotation 0 and scale 1.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

const MAX_ATTEMPTS := 12  # tries per obstacle before giving up on it

@export var obstacle_scenes: Array[PackedScene] = []
@export var random_seed: int = 12345
@export var half_extents := Vector3(200.0, 100.0, 200.0)  # area around this node
@export var cluster_count: int = 8
@export var per_cluster := Vector2i(5, 9)  # min and max obstacles in a cluster
@export var cluster_spread: float = 60.0  # how loosely a cluster is packed
@export var loner_count: int = 10  # single obstacles dropped anywhere
@export var min_spacing: float = 40.0  # smallest gap between obstacle centres
@export var scale_range := Vector2(0.8, 1.6)
## World positions that must stay free (player start, goal, enemy groups).
@export var keep_clear_points := PackedVector3Array([Vector3.ZERO, Vector3(0, 0, -200)])
@export var keep_clear_radius: float = 70.0
@export_tool_button("Scatter") var _scatter_button := scatter
@export_tool_button("Clear") var _clear_button := clear
@export var hole_half_extents := Vector3.ZERO  # skip this inner box (for an outer ring)


func scatter() -> void:
	var root := get_tree().edited_scene_root
	if root == null or obstacle_scenes.is_empty():
		push_warning("Scatter: open a level scene and fill obstacle_scenes first.")
		return
	clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var placed: Array[Vector3] = []

	for i in cluster_count:
		var centre := _random_point(rng)
		var members := rng.randi_range(per_cluster.x, per_cluster.y)
		for j in members:
			for attempt in MAX_ATTEMPTS:
				var offset := Vector3(
					rng.randfn(0.0, cluster_spread),
					rng.randfn(0.0, cluster_spread * 0.6),
					rng.randfn(0.0, cluster_spread)
				)
				if _try_place(rng, root, placed, centre + offset):
					break

	for i in loner_count:
		for attempt in MAX_ATTEMPTS:
			if _try_place(rng, root, placed, _random_point(rng)):
				break

	print("Scatter: placed %d obstacles." % placed.size())


func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()


func _random_point(rng: RandomNumberGenerator) -> Vector3:
	return Vector3(
		rng.randf_range(-half_extents.x, half_extents.x),
		rng.randf_range(-half_extents.y, half_extents.y),
		rng.randf_range(-half_extents.z, half_extents.z)
	)


func _try_place(
	rng: RandomNumberGenerator,
	root: Node,
	placed: Array[Vector3],
	local_position: Vector3
) -> bool:
	# Roll the dice first so the layout stays the same even when a spot is rejected.
	var scene := obstacle_scenes[rng.randi() % obstacle_scenes.size()]
	var rotation_angles := Vector3(
		rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU)
	)
	var uniform_scale := rng.randf_range(scale_range.x, scale_range.y)

	if not _is_inside(local_position) or not _is_free(local_position, placed):
		return false
	var obstacle := scene.instantiate() as Node3D
	add_child(obstacle, true)
	obstacle.owner = root  # saves it into the level scene
	obstacle.position = local_position
	obstacle.rotation = rotation_angles
	obstacle.scale = Vector3.ONE * uniform_scale  # uniform only, so shapes stay correct
	placed.append(local_position)
	return true


func _is_inside(local_position: Vector3) -> bool:
	return (
		absf(local_position.x) <= half_extents.x
		and absf(local_position.y) <= half_extents.y
		and absf(local_position.z) <= half_extents.z
	)


func _is_in_hole(local_position: Vector3) -> bool:
	return (
		absf(local_position.x) < hole_half_extents.x
		and absf(local_position.y) < hole_half_extents.y
		and absf(local_position.z) < hole_half_extents.z
	)


func _is_free(local_position: Vector3, placed: Array[Vector3]) -> bool:
	var world_position := to_global(local_position)
	for point in keep_clear_points:
		if world_position.distance_to(point) < keep_clear_radius:
			return false
	for other in placed:
		if local_position.distance_to(other) < min_spacing:
			return false
	return true
