extends Area3D
class_name WeaponPickup

@export var weapon_scene: PackedScene
@export var respawn_time := 4.0
@onready var visuals: Node3D = $Visuals
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if weapon_scene == null or not body.has_method("add_weapon_scene"):
		return
	body.add_weapon_scene(weapon_scene)
	set_pickup_enabled(false)
	await get_tree().create_timer(respawn_time).timeout
	set_pickup_enabled(true)

func set_pickup_enabled(enabled: bool) -> void:
	monitoring = enabled
	collision_shape.disabled = not enabled
	visuals.visible = enabled
