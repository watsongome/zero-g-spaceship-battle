extends Node3D
## One-shot explosion: fireball and sparks (CPUParticles3D), a short light flash
## and a sound. It removes itself when the effect is over.
## AI assistance: written with Claude (Anthropic) for COM415, reviewed by me.

const LIFETIME := 1.5

@onready var _flash: OmniLight3D = $Flash
@onready var _sound: AudioStreamPlayer3D = $Sound


func _ready() -> void:
	_sound.pitch_scale = randf_range(0.9, 1.1)
	_sound.play()
	var tween := create_tween()
	tween.tween_property(_flash, "light_energy", 0.0, 0.35)
	tween.tween_interval(LIFETIME)
	tween.tween_callback(queue_free)
