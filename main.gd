extends Node3D
## Test level: wires the HUD to the player ship.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@onready var _ship: Ship = $Ship
@onready var _hud: Hud = $Hud
@onready var _nav: FlightNavigation3D = $FlightNavigation3D
@onready var _path_start: Marker3D = $PathStart
@onready var _path_end: Marker3D = $PathEnd


func _ready() -> void:
	_hud.bind_ship(_ship)
	_test_navigation()  # TEMPORARY: remove after the sanity test.


func _test_navigation() -> void:
	var path: PackedVector3Array = _nav.find_path(
		_path_start.global_position, _path_end.global_position
	)
	print("Nav path points: ", path.size())
	for point in path:
		print("  ", point)
