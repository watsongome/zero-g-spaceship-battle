class_name RibbonTrail
extends MeshInstance3D
## Smooth engine trail: a tapering, fading ribbon drawn behind a point on its parent.
## It records where that point has been and draws a camera-facing strip through the
## recent positions, so the trail stays smooth whatever the frame rate.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

const MIN_STEP_SQUARED := 0.04  # new point only after moving 0.2 units

@export var offset: Vector3 = Vector3.ZERO  # engine position in the parent's local space
@export var width: float = 0.8
@export var lifetime: float = 0.45  # seconds a point of the trail lives
@export var color: Color = Color(0.4, 0.8, 1.0, 0.8)

var _points: Array[Vector3] = []  # newest first
var _ages: Array[float] = []
var _ribbon := ImmediateMesh.new()
var _source: Node3D


func _ready() -> void:
	_source = get_parent() as Node3D
	top_level = true  # draw in world space, so the trail does not move with the ship
	global_transform = Transform3D.IDENTITY
	mesh = _ribbon
	material_override = _make_material()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_update_points(delta)
	_rebuild_mesh()


func _update_points(delta: float) -> void:
	for i in _ages.size():
		_ages[i] += delta
	while not _ages.is_empty() and _ages[-1] > lifetime:
		_ages.pop_back()
		_points.pop_back()
	var head := _source.to_global(offset)
	if _points.is_empty() or head.distance_squared_to(_points[0]) > MIN_STEP_SQUARED:
		_points.push_front(head)
		_ages.push_front(0.0)
	else:
		_points[0] = head
		_ages[0] = 0.0


func _rebuild_mesh() -> void:
	_ribbon.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	if _points.size() < 2 or camera == null:
		return
	var last := _points.size() - 1
	_ribbon.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _points.size():
		# Direction of travel at this point (newer neighbour minus older neighbour).
		var direction := _points[maxi(i - 1, 0)] - _points[mini(i + 1, last)]
		if direction.length_squared() < 0.0001:
			direction = Vector3.FORWARD
		var to_camera := camera.global_position - _points[i]
		var side := direction.normalized().cross(to_camera).normalized()
		var fade := 1.0 - _ages[i] / lifetime
		var half_width := width * 0.5 * fade
		var tint := Color(color, color.a * fade * fade)
		_ribbon.surface_set_color(tint)
		_ribbon.surface_add_vertex(_points[i] + side * half_width)
		_ribbon.surface_set_color(tint)
		_ribbon.surface_add_vertex(_points[i] - side * half_width)
	_ribbon.surface_end()


func _make_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
