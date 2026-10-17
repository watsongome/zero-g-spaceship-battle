extends Node3D
## Test level: wires the HUD to the player ship.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@onready var _ship: Ship = $Ship
@onready var _hud: Hud = $Hud


func _ready() -> void:
	_hud.bind_ship(_ship)
