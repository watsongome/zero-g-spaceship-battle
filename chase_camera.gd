extends Node3D
## Chase camera rig: trails behind the ship and lags slightly when it turns.

@export var follow_distance: float = 10.0
@export var follow_height: float = 3.0
@export var position_smoothing: float = 8.0
@export var rotation_smoothing: float = 5.0

@onready var _ship: Node3D = get_parent()


func _ready() -> void:
	# Detach from the ship's transform so we can follow it with a delay.
	top_level = true
	global_transform = _ship.global_transform


func _physics_process(delta: float) -> void:
	var ship_basis := _ship.global_transform.basis

	# +Z is behind the ship, +Y is above it.
	var target_position := (
		_ship.global_position
		+ ship_basis.z * follow_distance
		+ ship_basis.y * follow_height
	)
	global_position = global_position.lerp(target_position, position_smoothing * delta)

	var current := global_transform.basis.orthonormalized()
	var target := ship_basis.orthonormalized()
	var weight := minf(rotation_smoothing * delta, 1.0)
	global_transform.basis = current.slerp(target, weight).orthonormalized()
