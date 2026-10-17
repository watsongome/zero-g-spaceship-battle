extends Area3D
## Laser bolt: flies straight and damages the first thing it hits.

@export var speed: float = 150.0
@export var damage: int = 10
@export var lifetime: float = 2.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	global_position += -global_transform.basis.z * speed * delta


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
	queue_free()
