extends Area3D
## Laser bolt: flies straight and damages the first thing it hits.
## It also adds a soft glowing shell around itself, in the colour of its mesh.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

const GLOW_RADIUS := 0.25
const GLOW_LENGTH := 3.8
const GLOW_ALPHA := 0.4

static var _glow_meshes: Dictionary = {}  # core colour -> shared glow mesh

@export var speed: float = 150.0
@export var damage: int = 10
@export var lifetime: float = 2.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)
	_add_glow()


func _physics_process(delta: float) -> void:
	global_position += -global_transform.basis.z * speed * delta


static func _get_glow_mesh(color: Color) -> CapsuleMesh:
	if _glow_meshes.has(color):
		return _glow_meshes[color]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(color, GLOW_ALPHA)
	var mesh := CapsuleMesh.new()
	mesh.radius = GLOW_RADIUS
	mesh.height = GLOW_LENGTH
	mesh.radial_segments = 8
	mesh.rings = 2
	mesh.material = material
	_glow_meshes[color] = mesh
	return mesh


func _add_glow() -> void:
	var core := $MeshInstance3D as MeshInstance3D
	var core_material := (core.mesh as PrimitiveMesh).material as StandardMaterial3D
	var color := core_material.albedo_color if core_material != null else Color.WHITE
	var glow := MeshInstance3D.new()
	glow.mesh = _get_glow_mesh(color)
	glow.rotation_degrees.x = 90.0  # capsules lie along Y, lasers fly along Z
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(glow)


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
