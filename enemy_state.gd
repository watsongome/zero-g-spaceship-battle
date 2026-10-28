class_name EnemyState
extends Node
## Base class for enemy AI states (Finite State Machine, State pattern).
## Pattern from the GDQuest FSM tutorial:
## https://www.gdquest.com/tutorial/godot/design-patterns/finite-state-machine/
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

signal transition_requested(state_name: StringName)

var enemy: Enemy


func setup() -> void:
	pass


func enter() -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass
