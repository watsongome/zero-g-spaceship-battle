class_name AttackState
extends EnemyState
## Attack: stay near the player, face it and shoot lasers.
## Uses the GDQuest Steering AI Framework (MIT licence): Pursue and Flee.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@export var min_distance: float = 18.0  # back off when closer than this
@export var fire_cone: float = 0.98  # dot product: 1.0 is dead ahead, 0.95 is about 18 degrees

var _acceleration := GSAITargetAcceleration.new()
var _player_agent := GSAISteeringAgent.new()
var _pursue: GSAIPursue
var _flee: GSAIFlee
var _combat: GSAIPriority


func setup() -> void:
	_pursue = GSAIPursue.new(enemy.agent, _player_agent)
	_flee = GSAIFlee.new(enemy.agent, _player_agent)
	_flee.is_enabled = false
	_combat = GSAIPriority.new(enemy.agent)
	_combat.add(_flee)
	_combat.add(_pursue)


func physics_update(delta: float) -> void:
	var player := enemy.get_player()
	if player == null:
		transition_requested.emit(&"Wander")
		return
	var to_player := player.global_position - enemy.global_position
	var distance := to_player.length()
	if distance > enemy.attack_range * 1.6:
		transition_requested.emit(&"Chase")
		return

	_player_agent.position = player.global_position
	_player_agent.linear_velocity = player.velocity
	_flee.is_enabled = distance < min_distance
	_combat.calculate_steering(_acceleration)
	enemy.steer(_acceleration, delta, -1.0, false)
	enemy.face_direction(to_player, delta)

	var forward := -enemy.global_transform.basis.z
	if forward.dot(to_player.normalized()) > fire_cone:
		enemy.try_fire_at(player, player.velocity)
