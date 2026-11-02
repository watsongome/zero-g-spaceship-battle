extends Node
## Autoload: plays background music with cross-fades, plays one-shot sound
## effects, and gives every button in the game a click sound.
## Music: Florian Stracker, "8-Bit Video Game Music" (provided course asset).
## Sound effects: Kenney Sci-Fi Sounds (provided course asset).
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

const MENU_MUSIC := "res://assets/audio/music_menu.ogg"
const LEVEL_MUSIC := "res://assets/audio/music_level.ogg"
const CLICK_SFX := "res://assets/audio/sfx/forceField_002.ogg"
const WIN_SFX := "res://assets/audio/sfx/computerNoise_001.ogg"
const LOSE_SFX := "res://assets/audio/sfx/computerNoise_000.ogg"

const MUSIC_VOLUME_DB := -15.0
const DUCK_DB := -30.0
const SILENT_DB := -60.0
const FADE_TIME := 0.8
const DUCK_TIME := 0.4

var _music_player: AudioStreamPlayer
var _current_music: String = ""
var _fade_tween: Tween


func _ready() -> void:
	# Keep playing (and fading) while the game is paused behind the end screen.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = SILENT_DB
	add_child(_music_player)
	# Buttons added from now on get a click sound...
	get_tree().node_added.connect(_on_node_added)
	# ...and so do the ones that already exist (the first scene is added before
	# autoloads are ready, so it would be missed otherwise).
	_hook_existing_buttons(get_tree().root)


## Cross-fades to this track. If it is already playing, just restores its volume.
func play_music(path: String) -> void:
	if path == _current_music:
		if _music_player.playing and _music_player.volume_db < MUSIC_VOLUME_DB - 0.5:
			_fade_music_to(MUSIC_VOLUME_DB, FADE_TIME)
		return
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: missing music file " + path)
		return
	_current_music = path
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = create_tween()
	if _music_player.playing:
		_fade_tween.tween_property(_music_player, "volume_db", SILENT_DB, FADE_TIME)
	_fade_tween.tween_callback(_start_stream.bind(path))
	_fade_tween.tween_property(_music_player, "volume_db", MUSIC_VOLUME_DB, FADE_TIME)


## Fades the music down to a quiet level, for example under the end-screen sound.
func duck_music() -> void:
	_fade_music_to(DUCK_DB, DUCK_TIME)


## Plays a sound effect once, then removes its player.
func play_sfx(path: String, volume_db: float = 0.0) -> void:
	if not ResourceLoader.exists(path):
		push_warning("AudioManager: missing sound file " + path)
		return
	var player := AudioStreamPlayer.new()
	player.stream = load(path) as AudioStream
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()


func play_click() -> void:
	play_sfx(CLICK_SFX, -6.0)


func _fade_music_to(target_db: float, duration: float) -> void:
	if _fade_tween != null:
		_fade_tween.kill()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_music_player, "volume_db", target_db, duration)


func _start_stream(path: String) -> void:
	var stream := load(path) as AudioStream
	if stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	_music_player.stream = stream
	_music_player.play()


func _hook_existing_buttons(node: Node) -> void:
	for child in node.get_children():
		_on_node_added(child)
		_hook_existing_buttons(child)


func _on_node_added(node: Node) -> void:
	if node is BaseButton and not (node as BaseButton).pressed.is_connected(play_click):
		(node as BaseButton).pressed.connect(play_click)
