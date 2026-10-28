class_name WanderBehavior
extends GSAISteeringBehavior
## 3D wander: steers towards a point that drifts randomly on a sphere ahead.
## Concept: Craig Reynolds, "Steering Behaviors For Autonomous Characters" (1999).
## Built on GDQuest's GSAISteeringBehavior (MIT licence).
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

var circle_distance: float = 25.0  # how far ahead the wander sphere sits
var circle_radius: float = 12.0  # size of the sphere the target drifts on
var jitter: float = 0.05  # how much the target drifts per physics frame
var vertical_scale: float = 0.3  # 1.0 = free 3D wander, lower = flatter

var _offset: Vector3 = Vector3.FORWARD * 12.0
var _heading: Vector3 = Vector3.FORWARD


func _calculate_steering(acceleration: GSAITargetAcceleration) -> void:
	if agent.linear_velocity.length_squared() > 1.0:
		_heading = agent.linear_velocity.normalized()

	var nudge := Vector3(
		randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)
	)
	_offset = (_offset + nudge * jitter * circle_radius).normalized() * circle_radius

	var flat_offset := Vector3(_offset.x, _offset.y * vertical_scale, _offset.z)
	var target := agent.position + _heading * circle_distance + flat_offset
	acceleration.linear = (target - agent.position).normalized() * agent.linear_acceleration_max
	acceleration.angular = 0.0
