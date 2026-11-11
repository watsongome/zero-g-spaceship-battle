extends Control
## Virtual joystick: drag the nub inside the pad to steer.
## Presses the steer_* input actions, so ship.gd needs no changes.

var _touch_index: int = -1
var _radius: float = 0.0

@onready var _pad: TextureRect = $Pad
@onready var _nub: TextureRect = $Nub


func _ready() -> void:
	_radius = _pad.size.x * 0.5
	_reset_nub.call_deferred()  # wait for the bottom-left anchors to settle


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and _is_near_pad(event.position):
			_touch_index = event.index
			_update_stick(event.position)
		elif not event.pressed and event.index == _touch_index:
			_release()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_stick(event.position)


func _pad_centre() -> Vector2:
	return _pad.global_position + _pad.size * 0.5


func _is_near_pad(point: Vector2) -> bool:
	# A little forgiving, so a thumb that lands near the edge still counts.
	return point.distance_to(_pad_centre()) <= _radius * 1.5


func _update_stick(point: Vector2) -> void:
	var offset := (point - _pad_centre()).limit_length(_radius)
	_nub.global_position = _pad_centre() + offset - _nub.size * 0.5
	_apply_actions(offset / _radius)


func _release() -> void:
	_touch_index = -1
	_reset_nub()
	_apply_actions(Vector2.ZERO)


func _reset_nub() -> void:
	_nub.global_position = _pad_centre() - _nub.size * 0.5


func _apply_actions(stick: Vector2) -> void:
	# Screen y grows downwards, so stick up is negative y.
	_set_action("steer_right", maxf(stick.x, 0.0))
	_set_action("steer_left", maxf(-stick.x, 0.0))
	_set_action("steer_down", maxf(stick.y, 0.0))
	_set_action("steer_up", maxf(-stick.y, 0.0))


func _set_action(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


## for when the finger was lifted while the game was paused.
func reset() -> void:
	_release()
