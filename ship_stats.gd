class_name ShipStats
extends Resource
## Data for one player ship: shown on the selection screen, applied to the Ship at level start.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

@export var display_name: String = ""
@export var model_scene: PackedScene
@export var engine_sound: AudioStream
@export var model_rotation_y: float = 180.0  # degrees; the models import facing +Z
@export var model_scale: float = 1.0
@export var skin: Texture2D  # optional repaint of the model
@export var max_speed: float = 40.0
@export var acceleration: float = 20.0
@export var max_health: int = 100
