extends Node3D
## Level script: applies the chosen ship, tracks the kill goal and the clock,
## and ends the level when the player wins or dies.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@export var kills_required: int = 3
@export var free_flight: bool = false

const DEATH_DELAY := 1.4  # seconds between the ship exploding and the Game Over screen

var _kills: int = 0
var _elapsed: float = 0.0
var _running: bool = true

@onready var _ship: Ship = $Ship
@onready var _hud: Hud = $Hud
@onready var _nav: FlightNavigation3D = $FlightNavigation3D
@onready var _goal: Area3D = $GoalZone
@onready var _end_screen: EndScreen = $EndScreen


func _ready() -> void:
	_nav.add_to_group("flight_navigation")
	_ship.free_flight = free_flight
	_ship.apply_stats(GameState.selected_ship)
	_hud.bind_ship(_ship)
	_ship.died.connect(_on_ship_died)
	for enemy in get_tree().get_nodes_in_group("enemy"):
		(enemy as Enemy).died.connect(_on_enemy_died)
	_goal.body_entered.connect(_on_goal_body_entered)
	_set_goal_active(false)
	_hud.set_kills(_kills, kills_required)
	_hud.show_message("Destroy %d enemies" % kills_required)
	_end_screen.replay_pressed.connect(GameState.restart_level)
	_end_screen.menu_pressed.connect(GameState.go_to_main_menu)
	AudioManager.play_music(AudioManager.LEVEL_MUSIC)


func _process(delta: float) -> void:
	if not _running:
		return
	_elapsed += delta
	_hud.set_time(_elapsed)


func _on_enemy_died(_enemy: Enemy) -> void:
	if not _running:
		return
	_kills += 1
	_hud.set_kills(_kills, kills_required)
	if _kills == kills_required:
		_set_goal_active(true)
		_hud.set_goal(_goal, _goal_radius())
		_hud.show_message("Fly into the green zone!")


func _on_goal_body_entered(body: Node3D) -> void:
	if body is Ship and _running:
		AudioManager.play_sfx(AudioManager.WIN_SFX)
		_finish("LEVEL COMPLETE", "Time  " + Hud.format_time(_elapsed), "Replay", "Main Menu")


func _on_ship_died() -> void:
	if not _running:
		return
	_running = false  # the clock stops now, and a late goal hit can no longer win
	var info := "Kills %d / %d" % [_kills, kills_required]
	await get_tree().create_timer(DEATH_DELAY).timeout
	AudioManager.play_sfx(AudioManager.LOSE_SFX)
	_finish("GAME OVER", info, "Continue", "Quit")


func _finish(title: String, info: String, replay_text: String, menu_text: String) -> void:
	AudioManager.duck_music()
	_hud.set_goal(null)
	_running = false
	_end_screen.show_result(title, info, replay_text, menu_text)


func _end_level(text: String) -> void:
	_running = false
	_hud.show_message(text)


func _set_goal_active(active: bool) -> void:
	_goal.visible = active
	# Deferred: enemy deaths are reported from inside a physics callback, where
	# changing an Area's monitoring state directly is not allowed.
	_goal.set_deferred("monitoring", active)
	
	
func _goal_radius() -> float:
	var shape := (_goal.get_node("CollisionShape3D") as CollisionShape3D).shape
	return (shape as SphereShape3D).radius
