class_name Hud
extends CanvasLayer
## HUD: shows the player's health (more status info will be added later).
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@onready var _health_bar: ProgressBar = $HealthBar


func bind_ship(ship: Ship) -> void:
	ship.health_changed.connect(_on_ship_health_changed)
	_on_ship_health_changed(ship.health, ship.max_health)


func _on_ship_health_changed(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
