class_name ChaseState
extends EnemyState
## Chase: follow a navigation path to the player, or seek directly if no path.
## Uses the GDQuest Steering AI Framework (MIT licence) and Flight Navigation 3D.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@export var path_refresh_time: float = 0.5
@export var path_offset: float = 12.0  # how far ahead along the path to aim

var _acceleration := GSAITargetAcceleration.new()
var _player_location := GSAIAgentLocation.new()
var _follow: GSAIFollowPath
var _seek: GSAISeek
var _chase: GSAIPriority
var _refresh_timer: float = 0.0


func setup() -> void:
	_follow = GSAIFollowPath.new(enemy.agent, null, path_offset)
	_follow.is_arrive_enabled = false
	_follow.is_enabled = false  # needs a path first
	_seek = GSAISeek.new(enemy.agent, _player_location)
	_chase = GSAIPriority.new(enemy.agent)
	_chase.add(_follow)
	_chase.add(_seek)


func enter() -> void:
	# Random start offset, so enemies don't all call find_path in the same frame.
	_refresh_timer = randf_range(0.0, path_refresh_time)


func physics_update(delta: float) -> void:
	var player := enemy.get_player()
	if player == null:
		transition_requested.emit(&"Wander")
		return
	var distance := enemy.global_position.distance_to(player.global_position)
	if enemy.is_hurt():
		transition_requested.emit(&"Evade")
		return
	if distance > enemy.lose_range:
		transition_requested.emit(&"Wander")
		return
	if distance <= enemy.attack_range:
		transition_requested.emit(&"Attack")
		return

	_player_location.position = player.global_position
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = path_refresh_time
		_refresh_path(player.global_position)

	_chase.calculate_steering(_acceleration)
	enemy.add_separation(_acceleration)
	enemy.steer(_acceleration, delta)


func _refresh_path(goal: Vector3) -> void:
	var nav := enemy.get_navigation()
	var route := PackedVector3Array()
	if nav != null:
		route = nav.find_path(enemy.global_position, goal)
	if route.size() < 2:
		_follow.is_enabled = false  # fall back to seeking the player directly
		return
	# Swap the first and last node centres for the real start and goal.
	route[0] = enemy.global_position
	route[route.size() - 1] = goal
	_follow.path = GSAIPath.new(Array(route), true)
	_follow.is_enabled = true
