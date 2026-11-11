class_name Enemy
extends CharacterBody3D
## Enemy ship: health, death, movement and weapons. Decisions come from a state machine.
## Steering uses the GDQuest Godot Steering AI Framework (MIT licence):
## https://github.com/GDQuest/godot-steering-ai-framework
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

signal died(enemy: Enemy)

const EXPLOSION_SCENE := preload("res://explosion.tscn")
const TRAIL_COLOR := Color(1.0, 0.25, 0.4, 0.5)
const FIRE_SOUND := preload("res://assets/audio/sfx/laserRetro_001.ogg")
static var _all_agents: Array = []  # every living enemy's agent, for Separation

@export var max_health: int = 100
@export var max_speed: float = 45.0
@export var max_acceleration: float = 60.0
@export var wander_speed_factor: float = 0.5  # fraction of top speed used while wandering
@export var turn_speed: float = 3.0  # how fast the nose swings to the travel direction
@export var leash_radius: float = 80.0  # how far from the start point it may wander
@export var chase_range: float = 100.0  # start chasing when the player is this close
@export var attack_range: float = 50.0  # start attacking when the player is this close
@export var lose_range: float = 160.0  # give up the chase beyond this distance
@export var evade_health_fraction: float = 0.3  # run away at or below this health
@export var separation_radius: float = 30.0  # enemies closer than this push apart
@export var separation_strength: float = 8000.0  # bigger = stronger push
@export var laser_scene: PackedScene
@export var fire_interval: float = 0.8
@export var projectile_speed: float = 90.0  # must match the enemy laser's speed
@export var aim_error: float = 3.0  # random miss distance in metres
@export var trail_offset: Vector3 = Vector3(0, 0, 4)  # behind the ship (+Z is the back)
@export var skin: Texture2D
@export var fire_pitch: float = 1.0  # laser sound pitch; lower sounds heavier

var health: int = 0
var agent := GSAISteeringAgent.new()
var home := GSAIAgentLocation.new()
var _fire_cooldown: float = 0.0
var _fire_sound: AudioStreamPlayer3D
var _separation: GSAISeparation
var _separation_accel := GSAITargetAcceleration.new()
var _flash_material: StandardMaterial3D
var _flash_tween: Tween
var _model_meshes: Array[Node] = []

@onready var _state_machine: EnemyStateMachine = $StateMachine
@onready var _muzzle: Marker3D = $Muzzle


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	health = max_health
	add_to_group("enemy")
	agent.linear_speed_max = max_speed
	agent.linear_acceleration_max = max_acceleration
	home.position = global_position
	agent.bounding_radius = 6.0  # matches the collision sphere
	_all_agents.append(agent)
	var proximity := GSAIRadiusProximity.new(agent, _all_agents, separation_radius)
	_separation = GSAISeparation.new(agent, proximity)
	_separation.decay_coefficient = separation_strength
	_state_machine.setup(self)
	_add_trail()
	_add_fire_sound()
	ModelSkin.apply($ModelPivot, skin)
	_setup_hit_flash()


func _physics_process(delta: float) -> void:
	_fire_cooldown = maxf(_fire_cooldown - delta, 0.0)
	agent.position = global_position
	agent.linear_velocity = velocity
	_state_machine.physics_update(delta)


func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	if health <= 0:
		died.emit(self)
		_explode()
		queue_free()
	else:
		_flash_hit()


func get_player() -> Ship:
	return get_tree().get_first_node_in_group("player") as Ship


func get_navigation() -> FlightNavigation3D:
	return get_tree().get_first_node_in_group("flight_navigation") as FlightNavigation3D
	
	
func _exit_tree() -> void:
	_all_agents.erase(agent)  # a dead or removed enemy must stop pushing others


## Adds a push away from nearby enemies, so groups spread out instead of stacking.
func add_separation(acceleration: GSAITargetAcceleration) -> void:
	_separation.calculate_steering(_separation_accel)
	acceleration.linear += _separation_accel.linear	
	
	
## True when health is low enough that the enemy should run instead of fight.
func is_hurt() -> bool:
	return health <= max_health * evade_health_fraction


## Applies a steering acceleration: speeds up, moves and (optionally) turns the nose.
func steer(
	acceleration: GSAITargetAcceleration,
	delta: float,
	speed_limit: float = -1.0,
	face_travel: bool = true
) -> void:
	var limit := max_speed if speed_limit < 0.0 else speed_limit
	velocity = GSAIUtils.clampedv3(velocity + acceleration.linear * delta, limit)
	move_and_slide()
	if face_travel:
		face_direction(velocity, delta)


## Swings the nose (-Z) smoothly towards a direction.
func face_direction(direction: Vector3, delta: float) -> void:
	if direction.length_squared() < 1.0:
		return
	var forward := direction.normalized()
	# Avoid a degenerate "up" when flying straight up or down.
	var up := Vector3.UP if absf(forward.y) < 0.99 else Vector3.BACK
	var target_basis := Basis.looking_at(forward, up)
	var weight := minf(turn_speed * delta, 1.0)
	global_transform.basis = global_transform.basis.slerp(target_basis, weight).orthonormalized()


## Fires one laser at where the target will be, if the weapon is ready.
func try_fire_at(target: Node3D, target_velocity: Vector3) -> void:
	if _fire_cooldown > 0.0 or laser_scene == null:
		return
	_fire_cooldown = fire_interval

	var distance := _muzzle.global_position.distance_to(target.global_position)
	var aim_point := target.global_position + target_velocity * (distance / projectile_speed)
	aim_point += Vector3(
		randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)
	) * aim_error

	var laser := laser_scene.instantiate() as Node3D
	get_tree().current_scene.add_child(laser)
	laser.global_position = _muzzle.global_position
	laser.look_at(aim_point)
	_fire_sound.pitch_scale = fire_pitch * randf_range(0.9, 1.1)
	_fire_sound.play()


func _explode() -> void:
	var explosion := EXPLOSION_SCENE.instantiate() as Node3D
	explosion.position = global_position
	# Deferred: this runs inside a physics callback (a laser hit), where adding
	# nodes directly to the tree is not always allowed.
	get_tree().current_scene.add_child.call_deferred(explosion)


func _add_trail() -> void:
	var exhaust := EngineExhaust.new()
	exhaust.position = trail_offset
	exhaust.color = TRAIL_COLOR
	exhaust.size = 0.9
	exhaust.particle_amount = 24  # fewer particles: there can be ten enemies
	add_child(exhaust)
	
	
func _setup_hit_flash() -> void:
	_model_meshes = $ModelPivot.find_children("*", "MeshInstance3D", true, false)
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.albedo_color = Color(1.0, 1.0, 1.0, 0.0)


## Flashes the whole ship white for a moment, then removes the overlay again.
func _flash_hit() -> void:
	if _flash_tween != null:
		_flash_tween.kill()
	for mesh in _model_meshes:
		(mesh as MeshInstance3D).material_overlay = _flash_material
	_flash_material.albedo_color.a = 0.7
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_material, "albedo_color:a", 0.0, 0.12)
	_flash_tween.tween_callback(_clear_flash)


func _clear_flash() -> void:
	for mesh in _model_meshes:
		(mesh as MeshInstance3D).material_overlay = null


func _add_fire_sound() -> void:
	_fire_sound = AudioStreamPlayer3D.new()
	_fire_sound.stream = FIRE_SOUND
	_fire_sound.unit_size = 20.0
	_fire_sound.max_distance = 250.0
	_fire_sound.volume_db = -6.0
	_muzzle.add_child(_fire_sound)
