class_name PauseMenu
extends CanvasLayer
## Pause button, pause overlay (Resume / Restart / Main Menu) and the shortcuts:
## Esc on a computer, the Back button on Android. Everything is built in code.
## The background blur is a screenshot shrunk to a few pixels and stretched back up.
## This node keeps running while the tree is paused (Process Mode: Always).
## Android back button: Project Settings > Application > Config > Quit On Go Back must be off.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

signal paused

const INPUT_ACTIONS: Array[String] = [
	"steer_left", "steer_right", "steer_up", "steer_down", "fire"
]
const FONT_SIZE := 28
const MENU_BUTTON_SIZE := Vector2(280, 64)
const BLUR_SHRINK := 12.0  # bigger = blurrier

var _pause_button: Button
var _overlay: Control
var _blur: TextureRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 10
	_build_pause_button()
	_build_overlay()


func _process(_delta: float) -> void:
	# Hide the button whenever anything has paused the game (this menu or the end screen).
	_pause_button.visible = not get_tree().paused


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):  # Esc
		_toggle_pause()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:  # Android Back button
		_toggle_pause()


func _toggle_pause() -> void:
	if _overlay.visible:
		_resume()
	elif not get_tree().paused:  # ignore it while the end screen has the game paused
		_pause()


func _pause() -> void:
	# A paused node cannot release held controls, so release them first.
	for action in INPUT_ACTIONS:
		Input.action_release(action)
	_capture_blur()
	_overlay.visible = true
	get_tree().paused = true
	paused.emit()


func _resume() -> void:
	_overlay.visible = false
	_blur.texture = null
	get_tree().paused = false


## Copies the current frame, shrinks it hard and lets smooth filtering stretch it back.
func _capture_blur() -> void:
	var image := get_viewport().get_texture().get_image()
	var small_width := maxi(int(image.get_width() / BLUR_SHRINK), 1)
	var small_height := maxi(int(image.get_height() / BLUR_SHRINK), 1)
	image.resize(small_width, small_height, Image.INTERPOLATE_BILINEAR)
	_blur.texture = ImageTexture.create_from_image(image)


func _build_pause_button() -> void:
	_pause_button = Button.new()
	_pause_button.text = "II"
	_pause_button.focus_mode = Control.FOCUS_NONE
	_pause_button.add_theme_font_size_override("font_size", FONT_SIZE)
	_pause_button.anchor_left = 1.0  # top right corner, below the timer
	_pause_button.anchor_right = 1.0
	_pause_button.offset_left = -72.0
	_pause_button.offset_right = -8.0
	_pause_button.offset_top = 40.0
	_pause_button.offset_bottom = 104.0
	_pause_button.pressed.connect(_toggle_pause)
	add_child(_pause_button)


func _build_overlay() -> void:
	_overlay = Control.new()
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_blur = TextureRect.new()
	_blur.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_blur.stretch_mode = TextureRect.STRETCH_SCALE
	_blur.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_overlay.add_child(_blur)
	_blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.05, 0.45)  # darkens the blur a little
	_overlay.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", FONT_SIZE + 12)
	box.add_child(title)

	box.add_child(_make_button("Resume", _resume))
	box.add_child(_make_button("Restart", GameState.restart_level))
	box.add_child(_make_button("Main Menu", GameState.go_to_main_menu))

	_overlay.visible = false  # hide it only after its layout is done


func _make_button(label_text: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = MENU_BUTTON_SIZE
	button.add_theme_font_size_override("font_size", FONT_SIZE)
	button.pressed.connect(callback)
	return button
