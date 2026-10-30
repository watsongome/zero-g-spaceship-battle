extends Node
## Autoload singleton: remembers the chosen ship and level between scenes
## and handles scene changes (menu <-> level).
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

const MAIN_MENU_SCENE := "res://main_menu.tscn"
const SHIP_PATHS: Array[String] = [
	"res://data/ships/bob.tres",
	"res://data/ships/dispatcher.tres",
	"res://data/ships/imperial.tres",
]
const LEVELS := [
	{"name": "Asteroid Field", "scene": "res://level_space.tscn"},
	{"name": "Canyon Run", "scene": "res://level_planet.tscn"},
]

var ships: Array[ShipStats] = []
var selected_ship: ShipStats
var selected_level: int = 0


func _ready() -> void:
	for path in SHIP_PATHS:
		ships.append(load(path) as ShipStats)
	selected_ship = ships[0]


func start_level() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(LEVELS[selected_level]["scene"])


func restart_level() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)
