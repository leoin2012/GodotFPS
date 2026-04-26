extends Area3D
class_name Projectile

@export var speed := 30.0
@export var hit_damage := 25.0
@export var physics_force := 8.0
@export var explode_on_hit := false
@export var explosion_radius := 3.0
@export var damage_owner := false
@export var deferred_destruction_time := 0.0

var shooter: Node
var hit := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)

func _physics_process(delta: float) -> void:
	global_position += -global_transform.basis.z * speed * delta

func _on_body_entered(body: Node3D) -> void:
	process_hit(body, global_position, -global_transform.basis.z)

func _on_area_entered(area: Area3D) -> void:
	process_hit(area, global_position, -global_transform.basis.z)

func process_hit(target: Node, hit_location: Vector3, hit_direction: Vector3) -> void:
	if hit:
		return
	if target == shooter and not damage_owner:
		return
	hit = true
	monitoring = false
	if explode_on_hit:
		explosion_check(global_position)
	else:
		apply_hit(target, hit_location, hit_direction)
	if deferred_destruction_time > 0.0:
		await get_tree().create_timer(deferred_destruction_time).timeout
	queue_free()

func explosion_check(center: Vector3) -> void:
	var shape := SphereShape3D.new()
	shape.radius = explosion_radius
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis.IDENTITY, center)
	params.exclude = [self]
	var results := get_world_3d().direct_space_state.intersect_shape(params)
	var damaged: Array[Node] = []
	for result in results:
		var collider := result.collider as Node
		if collider == null or damaged.has(collider):
			continue
		damaged.append(collider)
		var collider_3d := collider as Node3D
		var direction: Vector3 = (collider_3d.global_position - center).normalized() if collider_3d != null else Vector3.UP
		apply_hit(collider, center, direction)

func apply_hit(target: Node, hit_location: Vector3, hit_direction: Vector3) -> void:
	if target == shooter and not damage_owner:
		return
	if target.has_method("take_damage"):
		target.take_damage(hit_damage)
	if target is RigidBody3D:
		target.apply_impulse(hit_direction.normalized() * physics_force, hit_location - target.global_position)
