class_name Hud
extends CanvasLayer
## HUD: health bar, kill counter, level timer, status message, aim reticle,
## arrows at the screen edge for enemies you cannot see, and a marker for the goal.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

const ARROW_MARGIN := 48.0
const ARROW_COLOR := Color(1.0, 0.35, 0.25, 0.9)
const GOAL_COLOR := Color(0.3, 1.0, 0.45, 0.95)
const AIM_DISTANCE := 60.0
const AIM_LOCK_RANGE := 250.0
const AIM_LOCK_DOT := 0.985  # cosine of the cone in front of the nose, about 10 degrees
const RETICLE_COLOR := Color(0.9, 0.95, 1.0, 0.85)
const RETICLE_LOCK_COLOR := Color(1.0, 0.3, 0.25, 1.0)

var _ship: Ship = null
var _arrows: Dictionary = {}  # enemy node -> its Polygon2D arrow
var _goal: Node3D = null
var _goal_radius: float = 0.0
var _goal_arrow: Polygon2D
var _goal_marker: Polygon2D
var _goal_label: Label
var _reticle: Reticle
var _arrow_points := PackedVector2Array([Vector2(0, -14), Vector2(10, 10), Vector2(-10, 10)])
var _diamond_points := PackedVector2Array(
		[Vector2(0, -12), Vector2(12, 0), Vector2(0, 12), Vector2(-12, 0)]
)
var _health_label: Label

@onready var _health_bar: ProgressBar = $HealthBar
@onready var _kill_label: Label = $KillLabel
@onready var _time_label: Label = $TimeLabel
@onready var _message_label: Label = $MessageLabel


func _ready() -> void:
	_place_label(_kill_label, HORIZONTAL_ALIGNMENT_CENTER, 8.0)
	_place_label(_time_label, HORIZONTAL_ALIGNMENT_RIGHT, 8.0)
	_place_label(_message_label, HORIZONTAL_ALIGNMENT_CENTER, 56.0)
	_reticle = Reticle.new()
	add_child(_reticle)
	_build_goal_widgets()
	_build_health_label()
	var pause_menu := PauseMenu.new()
	add_child(pause_menu)
	pause_menu.paused.connect(_on_paused)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	_update_reticle(camera)
	_update_enemy_arrows(camera)
	_update_goal_marker(camera)


func bind_ship(ship: Ship) -> void:
	_ship = ship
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


## Shows the goal marker and arrow for this node (radius = how close counts as
## arrived), or hides them when the goal is null.
func set_goal(goal: Node3D, radius: float = 0.0) -> void:
	_goal = goal
	_goal_radius = radius


func _place_label(label: Label, alignment: HorizontalAlignment, top: float) -> void:
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.offset_left = 12.0
	label.offset_right = -12.0
	label.offset_top = top
	label.offset_bottom = top + 40.0
	label.horizontal_alignment = alignment


func _build_goal_widgets() -> void:
	_goal_arrow = _make_arrow(GOAL_COLOR)
	_goal_arrow.visible = false
	_goal_marker = Polygon2D.new()
	_goal_marker.polygon = _diamond_points
	_goal_marker.color = GOAL_COLOR
	_goal_marker.visible = false
	add_child(_goal_marker)
	_goal_label = Label.new()
	_goal_label.position = Vector2(16, -16)
	_goal_label.add_theme_font_size_override("font_size", 22)
	_goal_label.add_theme_color_override("font_color", GOAL_COLOR)
	_goal_marker.add_child(_goal_label)


func _update_reticle(camera: Camera3D) -> void:
	if _ship == null or not is_instance_valid(_ship):
		_reticle.visible = false
		return
	var forward := -_ship.global_transform.basis.z
	var aim_point := _ship.global_position + forward * AIM_DISTANCE
	_reticle.visible = not camera.is_position_behind(aim_point)
	_reticle.position = camera.unproject_position(aim_point)
	_reticle.set_color(RETICLE_LOCK_COLOR if _enemy_in_sights(forward) else RETICLE_COLOR)


func _enemy_in_sights(forward: Vector3) -> bool:
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		var to_enemy := enemy.global_position - _ship.global_position
		var distance := to_enemy.length()
		if distance > 0.001 and distance < AIM_LOCK_RANGE \
				and forward.dot(to_enemy / distance) > AIM_LOCK_DOT:
			return true
	return false


func _update_enemy_arrows(camera: Camera3D) -> void:
	for enemy in _arrows.keys():
		if not is_instance_valid(enemy) or not enemy.is_inside_tree():
			(_arrows[enemy] as Polygon2D).queue_free()
			_arrows.erase(enemy)
	for enemy: Node3D in get_tree().get_nodes_in_group("enemy"):
		if not _arrows.has(enemy):
			_arrows[enemy] = _make_arrow(ARROW_COLOR)
		_place_arrow(_arrows[enemy], camera, enemy.global_position)


func _update_goal_marker(camera: Camera3D) -> void:
	_goal_arrow.visible = false
	_goal_marker.visible = false
	if _goal == null:
		return
	var goal_position := _goal.global_position
	if _is_on_screen(camera, goal_position):
		_goal_marker.visible = true
		_goal_marker.position = camera.unproject_position(goal_position)
		var origin := camera.global_position
		if _ship != null and is_instance_valid(_ship):
			origin = _ship.global_position
		var distance := origin.distance_to(goal_position) - _goal_radius
		_goal_label.text = "%d m" % maxi(roundi(distance), 0)
	else:
		_place_arrow(_goal_arrow, camera, goal_position)


func _make_arrow(color: Color) -> Polygon2D:
	var arrow := Polygon2D.new()
	arrow.polygon = _arrow_points
	arrow.color = color
	add_child(arrow)
	return arrow


func _is_on_screen(camera: Camera3D, world_position: Vector3) -> bool:
	if camera.is_position_behind(world_position):
		return false
	var view_size := get_viewport().get_visible_rect().size
	var safe_area := Rect2(Vector2.ZERO, view_size).grow(-ARROW_MARGIN)
	return safe_area.has_point(camera.unproject_position(world_position))


func _place_arrow(arrow: Polygon2D, camera: Camera3D, world_position: Vector3) -> void:
	var on_screen := _is_on_screen(camera, world_position)
	arrow.visible = not on_screen
	if on_screen:
		return
	var view_size := get_viewport().get_visible_rect().size
	# Direction to the target in the camera's own x/y plane (screen y points down).
	var local := camera.global_transform.affine_inverse() * world_position
	var direction := Vector2(local.x, -local.y)
	if direction.length() < 0.001:
		direction = Vector2.DOWN
	direction = direction.normalized()
	# Slide the arrow out from the centre until it touches the screen margin.
	var half := view_size / 2.0 - Vector2(ARROW_MARGIN, ARROW_MARGIN)
	var reach_x := half.x / maxf(absf(direction.x), 0.0001)
	var reach_y := half.y / maxf(absf(direction.y), 0.0001)
	arrow.position = view_size / 2.0 + direction * minf(reach_x, reach_y)
	arrow.rotation = direction.angle() + PI / 2.0  # the triangle points up at rotation 0


func _on_ship_health_changed(current: int, maximum: int) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current
	_health_label.text = "HEALTH  %d / %d" % [current, maximum]


func _build_health_label() -> void:
	_health_bar.show_percentage = false
	_health_bar.offset_left = 16.0  # keep it off the screen edge
	_health_bar.offset_top = 12.0
	_health_bar.offset_right = 236.0
	_health_bar.offset_bottom = 42.0
	_health_label = Label.new()
	_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_health_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_health_label.add_theme_font_size_override("font_size", 16)
	_health_bar.add_child(_health_label)
	_health_label.set_anchors_preset(Control.PRESET_FULL_RECT)


func _on_paused() -> void:
	# A paused joystick misses the finger-lift, so let go of the stick here.
	$TouchJoystick.call("reset")


## The aim reticle: a ring with four ticks, drawn in code so it needs no texture.
class Reticle extends Node2D:
	var color := Color(0.9, 0.95, 1.0, 0.85)


	func set_color(new_color: Color) -> void:
		if new_color != color:
			color = new_color
			queue_redraw()


	func _draw() -> void:
		draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 32, color, 2.0)
		draw_circle(Vector2.ZERO, 2.0, color)
		for i in 4:
			var direction := Vector2.from_angle(i * PI / 2.0)
			draw_line(direction * 22.0, direction * 32.0, color, 2.0)
