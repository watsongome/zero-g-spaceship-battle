class_name Ship
extends CharacterBody3D
## Player spaceship: constant forward thrust, steering, banking and lasers.

signal health_changed(current: int, maximum: int)
signal died

@export var max_speed: float = 40.0
@export var acceleration: float = 20.0
@export var turn_rate: float = 1.8  # radians per second at full stick
@export var bank_angle: float = 0.6  # radians of visual roll at full stick
@export var bank_smoothing: float = 6.0
@export var max_pitch: float = 1.2  # radians (about 70 degrees); stops the ship flipping over
@export var laser_scene: PackedScene
@export var fire_interval: float = 0.10
@export var crash_damage: int = 15
@export var invulnerable_time: float = 0.75
@export var max_health: int = 100
@export var free_flight: bool = false  # true: turn around the ship's own axes (space levels)

var health: int = 0

var _current_speed: float = 0.0
var _fire_cooldown: float = 0.0
var _invulnerable_timer: float = 0.0
var _was_touching: bool = false
var _yaw: float = 0.0
var _pitch: float = 0.0

@onready var _model_pivot: Node3D = $ModelPivot
@onready var _muzzle: Marker3D = $Muzzle
@onready var _laser_sound: AudioStreamPlayer = $LaserSound
@onready var _crash_sound: AudioStreamPlayer = $CrashSound
@onready var _muzzle_flash: CPUParticles3D = $Muzzle/MuzzleFlash


func _ready() -> void:
	# Space has no floor, so turn off the "grounded" assumptions.
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	health = max_health
	add_to_group("player")
	_yaw = rotation.y
	_pitch = rotation.x


func _physics_process(delta: float) -> void:
	var steer := _read_steering()

	if free_flight:
		# Turn around the ship's own axes, so it can loop and roll freely in space.
		rotate_object_local(Vector3.UP, -steer.x * turn_rate * delta)
		rotate_object_local(Vector3.RIGHT, -steer.y * turn_rate * delta)
	else:
		# Yaw turns around the world's up axis, so the horizon always stays level.
		_yaw = wrapf(_yaw - steer.x * turn_rate * delta, -PI, PI)
		_pitch = clampf(_pitch - steer.y * turn_rate * delta, -max_pitch, max_pitch)
		rotation = Vector3(_pitch, _yaw, 0.0)
	transform.basis = transform.basis.orthonormalized()

	# Ease towards top speed, then move along the nose (-Z is forward).
	_current_speed = move_toward(_current_speed, max_speed, acceleration * delta)
	velocity = -global_transform.basis.z * _current_speed
	move_and_slide()

	_invulnerable_timer = maxf(_invulnerable_timer - delta, 0.0)
	_check_crash()

	# Tilt only the model, so the camera and collision stay level.
	var target_roll := -steer.x * bank_angle
	_model_pivot.rotation.z = lerp_angle(
		_model_pivot.rotation.z, target_roll, bank_smoothing * delta
	)

	_fire_cooldown -= delta
	if Input.is_action_pressed("fire") and _fire_cooldown <= 0.0:
		_fire()


## Applies a ShipStats resource: flight numbers, health and the visible model.
func apply_stats(stats: ShipStats) -> void:
	max_speed = stats.max_speed
	acceleration = stats.acceleration
	max_health = stats.max_health
	health = max_health
	for child in _model_pivot.get_children():
		child.queue_free()
	var model := stats.model_scene.instantiate() as Node3D
	model.rotation_degrees.y = stats.model_rotation_y
	model.scale = Vector3.ONE * stats.model_scale
	_model_pivot.add_child(model)
	

func take_damage(amount: int) -> void:
	if health <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		died.emit()


func _fire() -> void:
	_fire_cooldown = fire_interval
	var laser := laser_scene.instantiate() as Node3D
	get_tree().current_scene.add_child(laser)
	laser.global_transform = _muzzle.global_transform
	_laser_sound.pitch_scale = randf_range(0.9, 1.1)
	_laser_sound.play()
	_muzzle_flash.restart()


func _check_crash() -> void:
	var touching := get_slide_collision_count() > 0
	var is_new_impact := touching and not _was_touching
	_was_touching = touching
	if not is_new_impact or _invulnerable_timer > 0.0:
		return
	_invulnerable_timer = invulnerable_time
	_current_speed *= 0.3  # lose most of the speed on impact
	take_damage(crash_damage)
	_crash_sound.play()


func _read_steering() -> Vector2:
	# The touch joystick presses these same actions, so keyboard and touch both work.
	return Input.get_vector("steer_left", "steer_right", "steer_up", "steer_down")
