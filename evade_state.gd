class_name EvadeState
extends EnemyState
## Evade: a badly hurt enemy runs from the player until it is far enough away.
## Uses the GDQuest Steering AI Framework (MIT licence): Evade, which flees from
## where the player is going to be, not just from where the player is now.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@export var safe_distance: float = 170.0  # return to Wander beyond this distance

var _acceleration := GSAITargetAcceleration.new()
var _player_agent := GSAISteeringAgent.new()
var _evade: GSAIEvade


func setup() -> void:
	_evade = GSAIEvade.new(enemy.agent, _player_agent)


func physics_update(delta: float) -> void:
	var player := enemy.get_player()
	if player == null:
		transition_requested.emit(&"Wander")
		return
	var distance := enemy.global_position.distance_to(player.global_position)
	if distance > safe_distance:
		transition_requested.emit(&"Wander")
		return

	_player_agent.position = player.global_position
	_player_agent.linear_velocity = player.velocity
	_evade.calculate_steering(_acceleration)
	enemy.steer(_acceleration, delta)
