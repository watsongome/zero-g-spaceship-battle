extends Control
## Main menu: Play, ship select (with stats) and level select, as sub-panels.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

const SPEED_BAR_MAX := 60.0
const ACCELERATION_BAR_MAX := 40.0
const HEALTH_BAR_MAX := 150.0
const PREVIEW_SIZE := Vector2i(300, 170)
const FONT_SIZE := 20

var _ship_buttons: Array[Button] = []
var _level_buttons: Array[Button] = []

@onready var _main_panel: Control = $MainPanel
@onready var _ship_panel: Control = $ShipPanel
@onready var _level_panel: Control = $LevelPanel
@onready var _summary_label: Label = $MainPanel/Box/SummaryLabel
@onready var _ship_row: HBoxContainer = $ShipPanel/Box/ShipRow
@onready var _level_list: VBoxContainer = $LevelPanel/Box/LevelList


func _ready() -> void:
	$MainPanel/Box/PlayButton.pressed.connect(GameState.start_level)
	$MainPanel/Box/ShipButton.pressed.connect(_show_panel.bind(_ship_panel))
	$MainPanel/Box/LevelButton.pressed.connect(_show_panel.bind(_level_panel))
	$MainPanel/Box/QuitButton.pressed.connect(get_tree().quit)
	$ShipPanel/Box/BackButton.pressed.connect(_show_panel.bind(_main_panel))
	$LevelPanel/Box/BackButton.pressed.connect(_show_panel.bind(_main_panel))
	_build_ship_cards()
	_build_level_buttons()
	_refresh()
	_show_panel(_main_panel)
	AudioManager.play_music(AudioManager.MENU_MUSIC)


func _show_panel(panel: Control) -> void:
	for candidate in [_main_panel, _ship_panel, _level_panel]:
		candidate.visible = candidate == panel


func _build_ship_cards() -> void:
	for i in GameState.ships.size():
		var ship := GameState.ships[i]
		var card := VBoxContainer.new()
		card.custom_minimum_size = Vector2(300, 0)
		card.add_theme_constant_override("separation", 4)
		_ship_row.add_child(card)

		var name_label := Label.new()
		name_label.text = ship.display_name
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", FONT_SIZE + 6)
		card.add_child(name_label)
		card.add_child(_make_ship_preview(ship))

		_add_stat(card, "Max speed", ship.max_speed, SPEED_BAR_MAX)
		_add_stat(card, "Acceleration", ship.acceleration, ACCELERATION_BAR_MAX)
		_add_stat(card, "Health", ship.max_health, HEALTH_BAR_MAX)

		var select_button := Button.new()
		select_button.custom_minimum_size = Vector2(0, 56)
		select_button.add_theme_font_size_override("font_size", FONT_SIZE + 4)
		select_button.pressed.connect(_on_ship_selected.bind(i))
		card.add_child(select_button)
		_ship_buttons.append(select_button)


func _make_ship_preview(ship: ShipStats) -> SubViewportContainer:
	var container := SubViewportContainer.new()
	container.custom_minimum_size = Vector2(PREVIEW_SIZE)
	container.stretch = true
	var viewport := SubViewport.new()
	viewport.own_world_3d = true  # its own little 3D world, separate from the menu
	viewport.transparent_bg = true
	viewport.size = PREVIEW_SIZE
	container.add_child(viewport)

	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.75, 0.8, 0.95)
	environment.ambient_light_energy = 0.8
	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	viewport.add_child(world_environment)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-40.0, 30.0, 0.0)
	viewport.add_child(light)

	var camera := Camera3D.new()
	camera.fov = 50.0
	camera.position = Vector3(0.0, 4.5, 14.0)
	camera.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	viewport.add_child(camera)

	var pivot := Node3D.new()
	viewport.add_child(pivot)
	var model := ship.model_scene.instantiate() as Node3D
	model.scale = Vector3.ONE * ship.model_scale
	pivot.add_child(model)
	ModelSkin.apply(model, ship.skin)
	create_tween().set_loops().tween_property(pivot, "rotation:y", TAU, 8.0).from(0.0)
	return container


func _add_stat(parent: Control, stat_name: String, value: float, bar_max: float) -> void:
	var label := Label.new()
	label.text = "%s: %d" % [stat_name, roundi(value)]
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	parent.add_child(label)
	var bar := ProgressBar.new()
	bar.max_value = bar_max
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 14)
	parent.add_child(bar)


func _build_level_buttons() -> void:
	for i in GameState.LEVELS.size():
		var level_button := Button.new()
		level_button.custom_minimum_size = Vector2(0, 80)
		level_button.add_theme_font_size_override("font_size", FONT_SIZE + 8)
		level_button.pressed.connect(_on_level_selected.bind(i))
		_level_list.add_child(level_button)
		_level_buttons.append(level_button)


func _refresh() -> void:
	for i in _ship_buttons.size():
		var is_current := GameState.ships[i] == GameState.selected_ship
		_ship_buttons[i].text = "Selected" if is_current else "Select"
		_ship_buttons[i].disabled = is_current
	for i in _level_buttons.size():
		var level_name: String = GameState.LEVELS[i]["name"]
		if not ResourceLoader.exists(GameState.LEVELS[i]["scene"]):
			_level_buttons[i].text = level_name + "  (coming soon)"
			_level_buttons[i].disabled = true
		elif GameState.selected_level == i:
			_level_buttons[i].text = level_name + "  (selected)"
		else:
			_level_buttons[i].text = level_name
	var current_level: String = GameState.LEVELS[GameState.selected_level]["name"]
	_summary_label.text = "Ship: %s\nLevel: %s" % [
		GameState.selected_ship.display_name, current_level
	]


func _on_ship_selected(index: int) -> void:
	GameState.selected_ship = GameState.ships[index]
	_refresh()


func _on_level_selected(index: int) -> void:
	GameState.selected_level = index
	_refresh()
	_show_panel(_main_panel)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _main_panel.visible:
			get_tree().quit()
		else:
			_show_panel(_main_panel)
