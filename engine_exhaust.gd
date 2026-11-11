class_name EngineExhaust
extends Node3D
## Engine exhaust: a flickering glow at the nozzle plus a plume of soft particles.
## The particles stay in the world while the ship flies on, so they trail behind it,
## shrinking and cooling from white to blue (or red) as they fade.

@export var color: Color = Color(0.45, 0.85, 1.0)  # main flame colour
@export var size: float = 0.8  # scales the glow and the particles
@export var particle_amount: int = 40

## 0 to 1, set by the owner from its speed: a slow ship gets a smaller flame.
var intensity: float = 1.0

static var _soft_texture: GradientTexture2D

var _glow: MeshInstance3D
var _plume: CPUParticles3D
var _time: float = randf() * 10.0  # so engines do not flicker in step


func _ready() -> void:
	_make_glow()
	_make_plume()


func _process(delta: float) -> void:
	_time += delta
	var flicker := 0.92 + 0.10 * sin(_time * 38.0) + 0.05 * sin(_time * 91.0)
	_glow.scale = Vector3.ONE * flicker * lerpf(0.45, 1.0, intensity)
	_plume.emitting = intensity > 0.05


## Switches the engine off and removes the flame at once, for when the ship is destroyed.
func stop() -> void:
	visible = false
	_plume.emitting = false
	set_process(false)  # so _process does not switch the particles back on


func _make_glow() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.0 * size
	var material := _make_material(BaseMaterial3D.BILLBOARD_ENABLED)
	material.albedo_color = Color(color.lerp(Color.WHITE, 0.55), 0.95)
	_glow = MeshInstance3D.new()
	_glow.mesh = quad
	_glow.material_override = material
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)


func _make_plume() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.5 * size
	quad.material = _make_material(BaseMaterial3D.BILLBOARD_PARTICLES)

	var ramp := Gradient.new()  # hot white core, then the flame colour, then dark and gone
	ramp.set_color(0, color.lerp(Color.WHITE, 0.75))
	ramp.set_color(1, Color(color.darkened(0.7), 0.0))
	ramp.add_point(0.2, Color(color, 0.85))
	ramp.add_point(0.65, Color(color.darkened(0.4), 0.35))

	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.15))

	_plume = CPUParticles3D.new()
	_plume.amount = particle_amount
	_plume.lifetime = 0.2
	_plume.local_coords = false  # particles stay where they were born: that is the trail
	_plume.mesh = quad
	_plume.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_plume.emission_sphere_radius = 0.25 * size
	_plume.direction = Vector3(0.0, 0.0, 1.0)
	_plume.spread = 8.0
	_plume.gravity = Vector3.ZERO
	_plume.initial_velocity_min = 2.0
	_plume.initial_velocity_max = 5.0
	_plume.scale_amount_curve = shrink
	_plume.color_ramp = ramp
	add_child(_plume)


func _make_material(billboard: int) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD  # light adds up, like a flame
	material.billboard_mode = billboard as BaseMaterial3D.BillboardMode
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = _get_soft_texture()
	return material


## A soft round blob (bright in the middle, transparent at the edge), shared by all engines.
static func _get_soft_texture() -> GradientTexture2D:
	if _soft_texture == null:
		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
		gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
		gradient.add_point(0.4, Color(1.0, 1.0, 1.0, 0.5))
		_soft_texture = GradientTexture2D.new()
		_soft_texture.gradient = gradient
		_soft_texture.fill = GradientTexture2D.FILL_RADIAL
		_soft_texture.fill_from = Vector2(0.5, 0.5)
		_soft_texture.fill_to = Vector2(1.0, 0.5)
		_soft_texture.width = 64
		_soft_texture.height = 64
	return _soft_texture
