class_name EndScreen
extends CanvasLayer
## Overlay shown when a level ends: a title, one line of info and two buttons.
## The tree is paused while it is visible; this node keeps running (Process Mode: Always).
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

signal replay_pressed
signal menu_pressed

const INPUT_ACTIONS: Array[String] = [
	"steer_left", "steer_right", "steer_up", "steer_down", "fire"
]

@onready var _title_label: Label = $Center/Box/TitleLabel
@onready var _info_label: Label = $Center/Box/InfoLabel
@onready var _replay_button: Button = $Center/Box/ReplayButton
@onready var _menu_button: Button = $Center/Box/MainMenuButton


func _ready() -> void:
	visible = false
	_replay_button.pressed.connect(_on_replay_button_pressed)
	_menu_button.pressed.connect(_on_menu_button_pressed)


func show_result(title: String, info: String, replay_text: String, menu_text: String) -> void:
	_title_label.text = title
	_info_label.text = info
	_replay_button.text = replay_text
	_menu_button.text = menu_text
	# Paused nodes cannot release held controls, so release them here
	# or the ship would keep steering after a restart.
	for action in INPUT_ACTIONS:
		Input.action_release(action)
	visible = true
	get_tree().paused = true


func _on_replay_button_pressed() -> void:
	replay_pressed.emit()


func _on_menu_button_pressed() -> void:
	menu_pressed.emit()
