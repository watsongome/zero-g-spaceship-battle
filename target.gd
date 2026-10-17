extends StaticBody3D
## Test target: loses health when hit and disappears at zero.

@export var health: int = 30


func take_damage(amount: int) -> void:
	health -= amount
	if health <= 0:
		queue_free()
