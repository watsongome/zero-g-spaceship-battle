extends Node3D
## Distant backdrop: follows the player's position (never its rotation), so the
## planets stay at a fixed distance no matter how far the ship flies.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

func _ready() -> void:
	top_level = true  # ignore the parent's transform
	# Planets are scenery: they do not need to cast shadows.
	for mesh in find_children("*", "MeshInstance3D", true, false):
		(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(_delta: float) -> void:
	var ship := get_tree().get_first_node_in_group("player") as Node3D
	if ship != null:
		global_position = ship.global_position
