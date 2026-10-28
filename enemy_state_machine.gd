class_name EnemyStateMachine
extends Node
## Finite State Machine: runs the current state and switches on request.
## Pattern from the GDQuest FSM tutorial:
## https://www.gdquest.com/tutorial/godot/design-patterns/finite-state-machine/
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@export var initial_state: EnemyState

var current_state: EnemyState


func setup(owner_enemy: Enemy) -> void:
	for child in get_children():
		var state := child as EnemyState
		if state == null:
			continue
		state.enemy = owner_enemy
		state.setup()
		state.transition_requested.connect(_on_transition_requested)

	current_state = initial_state if initial_state != null else get_child(0) as EnemyState
	current_state.enter()


func physics_update(delta: float) -> void:
	current_state.physics_update(delta)


func _on_transition_requested(state_name: StringName) -> void:
	var next_state := get_node_or_null(NodePath(String(state_name))) as EnemyState
	if next_state == null or next_state == current_state:
		return
	# TEMPORARY debug output.
	print("%s: %s -> %s" % [current_state.enemy.name, current_state.name, state_name])
	current_state.exit()
	current_state = next_state
	current_state.enter()
