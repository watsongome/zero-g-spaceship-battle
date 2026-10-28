class_name Enemy
extends CharacterBody3D
## Enemy ship: health, damage, death and steering-based movement.
## Steering uses the GDQuest Godot Steering AI Framework (MIT licence):
## https://github.com/GDQuest/godot-steering-ai-framework

signal died(enemy: Enemy)

@export var max_health: int = 30
@export var max_speed: float = 25.0
@export var max_acceleration: float = 30.0
@export var turn_speed: float = 3.0  # how fast the nose swings to the travel direction
@export var leash_radius: float = 80.0  # how far from the start point it may wander

var health: int = 0

var _agent := GSAISteeringAgent.new()
var _acceleration := GSAITargetAcceleration.new()
var _home := GSAIAgentLocation.new()
var _wander: WanderBehavior
var _seek_home: GSAISeek
var _roam: GSAIPriority


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	health = max_health
	add_to_group("enemy")
	_setup_steering()


func _physics_process(delta: float) -> void:
	_update_agent()

	# Head home only when too far away; otherwise Priority falls through to wander.
	_seek_home.is_enabled = global_position.distance_to(_home.position) > leash_radius
	_roam.calculate_steering(_acceleration)

	velocity = GSAIUtils.clampedv3(velocity + _acceleration.linear * delta, max_speed)
	move_and_slide()
	_face_velocity(delta)


func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health -= amount
	if health <= 0:
		died.emit(self)
		queue_free()


func _setup_steering() -> void:
	_agent.linear_speed_max = max_speed
	_agent.linear_acceleration_max = max_acceleration
	_home.position = global_position

	_wander = WanderBehavior.new(_agent)
	_seek_home = GSAISeek.new(_agent, _home)
	_seek_home.is_enabled = false
	_roam = GSAIPriority.new(_agent)
	_roam.add(_seek_home)
	_roam.add(_wander)


func _update_agent() -> void:
	_agent.position = global_position
	_agent.linear_velocity = velocity


func _face_velocity(delta: float) -> void:
	if velocity.length_squared() < 1.0:
		return
	var direction := velocity.normalized()
	# Avoid a degenerate "up" when flying straight up or down.
	var up := Vector3.UP if absf(direction.y) < 0.99 else Vector3.BACK
	var target_basis := Basis.looking_at(direction, up)
	var weight := minf(turn_speed * delta, 1.0)
	global_transform.basis = global_transform.basis.slerp(target_basis, weight).orthonormalized()
