extends StaticBody3D
class_name DamageTarget

@export var max_health := 100.0
var health := max_health

func take_damage(amount: float) -> void:
	health -= amount
	if health <= 0.0:
		queue_free()
