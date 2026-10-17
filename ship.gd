extends CharacterBody3D
## Player spaceship: constant forward thrust, steering and visual banking.

@export var max_speed: float = 40.0
@export var acceleration: float = 20.0
@export var turn_rate: float = 1.8  # radians per second at full stick
@export var bank_angle: float = 0.6  # radians of visual roll at full stick
@export var bank_smoothing: float = 6.0

var _current_speed: float = 0.0

@onready var _model_pivot: Node3D = $ModelPivot


func _ready() -> void:
	# Space has no floor, so turn off the "grounded" assumptions.
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING


func _physics_process(delta: float) -> void:
	var steer := _read_steering()

	# Rotate around the ship's own axes, not the world's.
	rotate_object_local(Vector3.UP, -steer.x * turn_rate * delta)
	rotate_object_local(Vector3.RIGHT, -steer.y * turn_rate * delta)
	transform.basis = transform.basis.orthonormalized()

	# Ease towards top speed, then move along the nose (-Z is forward).
	_current_speed = move_toward(_current_speed, max_speed, acceleration * delta)
	velocity = -global_transform.basis.z * _current_speed
	move_and_slide()

	# Tilt only the model, so the camera and collision stay level.
	var target_roll := -steer.x * bank_angle
	_model_pivot.rotation.z = lerp_angle(
		_model_pivot.rotation.z, target_roll, bank_smoothing * delta
	)


func _read_steering() -> Vector2:
	# Keyboard for now; the touch joystick will replace this function.
	return Input.get_vector("steer_left", "steer_right", "steer_up", "steer_down")
