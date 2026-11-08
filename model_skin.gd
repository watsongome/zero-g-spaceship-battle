class_name ModelSkin
extends RefCounted
## Helper: repaints a 3D model by swapping the albedo texture on a copy of each material.
## Copies are used so the shared imported material (and other ships) stay untouched.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.


static func apply(model: Node3D, skin: Texture2D) -> void:
	if skin == null:
		return  # no skin chosen: keep the model's own texture
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as BaseMaterial3D
			if material == null:
				continue
			var copy := material.duplicate() as BaseMaterial3D
			copy.albedo_texture = skin
			mesh_instance.set_surface_override_material(surface, copy)
