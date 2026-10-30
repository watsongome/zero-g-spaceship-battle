class_name Hud
extends CanvasLayer
## HUD: health bar, kill counter, level timer and a status message.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@onready var _health_bar: ProgressBar = $HealthBar
@onready var _kill_label: Label = $KillLabel
@onready var _time_label: Label = $TimeLabel
@onready var _message_label: Label = $MessageLabel


func bind_ship(ship: Ship) -> void:
	ship.health_changed.connect(_on_ship_health_changed)
	_on_ship_health_changed(ship.health, ship.max_health)


func set_kills(current: int, required: int) -> void:
	_kill_label.text = "Kills %d / %d" % [current, required]


static func format_time(seconds: float) -> String:
	return "%02d:%04.1f" % [floori(seconds / 60.0), fmod(seconds, 60.0)]


func set_time(seconds: float) -> void:
	_time_label.text = format_time(seconds)

func show_message(text: String) -> void:
	_message_label.text = text


func _on_ship_health_changed(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
