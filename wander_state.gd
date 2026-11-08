class_name WanderState
extends EnemyState
## Wander: roam around the start point until the player comes close.
## Uses the GDQuest Steering AI Framework (MIT licence).
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

var _acceleration := GSAITargetAcceleration.new()
var _wander: WanderBehavior
var _seek_home: GSAISeek
var _roam: GSAIPriority


func setup() -> void:
	_wander = WanderBehavior.new(enemy.agent)
	_seek_home = GSAISeek.new(enemy.agent, enemy.home)
	_seek_home.is_enabled = false
	_roam = GSAIPriority.new(enemy.agent)
	_roam.add(_seek_home)
	_roam.add(_wander)


func physics_update(delta: float) -> void:
	# Head home only when too far away; otherwise Priority falls through to wander.
	var home_distance := enemy.global_position.distance_to(enemy.home.position)
	_seek_home.is_enabled = home_distance > enemy.leash_radius
	_roam.calculate_steering(_acceleration)
	enemy.add_separation(_acceleration)
	enemy.steer(_acceleration, delta, enemy.max_speed * enemy.wander_speed_factor)

	var player := enemy.get_player()
	if player != null:
		var distance := enemy.global_position.distance_to(player.global_position)
		if distance <= enemy.chase_range:
			transition_requested.emit(&"Chase")
