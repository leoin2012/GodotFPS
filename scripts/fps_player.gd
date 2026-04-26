extends CharacterBody3D
class_name FPSPlayer

signal ammo_changed(current_ammo: int, magazine_size: int)
signal health_changed(life_percent: float)
signal weapon_fired(current_ammo: int, magazine_size: int)

@export var mouse_sensitivity := 0.0025
@export var move_speed := 6.0
@export var jump_velocity := 5.0
@export var gravity := 18.0
@export var max_health := 100.0
@export var max_aim_distance := 1000.0
@export var pitch_min := deg_to_rad(-70.0)
@export var pitch_max := deg_to_rad(80.0)
@export_group("FPS 表现")
@export var base_fov := 84.0
@export var move_fov_bonus := 2.5
@export var fov_lerp_speed := 8.0
@export var weapon_sway_amount := 0.72
@export var weapon_sway_return_speed := 12.0
@export var weapon_bob_amount := 0.035
@export var weapon_bob_speed := 8.5
@export var recoil_recovery_speed := 10.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var camera: Camera3D = $CameraPivot/Camera3D
@onready var weapon_mount: Node3D = $CameraPivot/Camera3D/WeaponMount

var current_health := max_health
var weapons: Array[Weapon] = []
var current_weapon: Weapon
var pitch := 0.0
var visual_recoil := 0.0
var look_sway := Vector2.ZERO
var bob_time := 0.0
var move_amount := 0.0
var weapon_mount_base_position := Vector3.ZERO
var weapon_mount_base_rotation := Vector3.ZERO
var _wants_mouse_free := false

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	current_health = max_health
	camera.fov = base_fov
	weapon_mount_base_position = weapon_mount.position
	weapon_mount_base_rotation = weapon_mount.rotation
	health_changed.emit(1.0)
	for child in weapon_mount.get_children():
		if child is Weapon:
			add_weapon(child)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mouse_motion: InputEventMouseMotion = event
		var look_delta: Vector2 = mouse_motion.relative * mouse_sensitivity
		rotate_y(-look_delta.x)
		# Godot: rotation.x 正值=抬头, 负值=低头
		# 鼠标向上 → relative.y < 0 → look_delta.y < 0 → pitch - 负值 = pitch 增大 = 抬头 ✓
		pitch = clamp(pitch - look_delta.y, pitch_min, pitch_max)
		look_sway += Vector2(-look_delta.x, -look_delta.y) * weapon_sway_amount
		look_sway = look_sway.limit_length(0.18)

	if event.is_action_pressed("fire"):
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			_wants_mouse_free = false
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		start_firing()
	elif event.is_action_released("fire"):
		stop_firing()
	elif event.is_action_pressed("switch_weapon"):
		switch_weapon()
	elif event.is_action_pressed("ui_cancel"):
		_wants_mouse_free = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	# 确保窗口获得焦点时鼠标被捕获（除非用户主动按 ESC 释放）
	if not _wants_mouse_free and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_camera_feedback(delta)
	_update_weapon_viewmodel(delta)

func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (global_transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	move_amount = clamp(input_vector.length(), 0.0, 1.0)

	if direction != Vector3.ZERO:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed)
		velocity.z = move_toward(velocity.z, 0.0, move_speed)

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	move_and_slide()

func add_weapon(weapon: Weapon) -> void:
	if weapons.has(weapon):
		return
	weapons.append(weapon)
	weapon.owner_player = self
	weapon.visible = false
	if current_weapon == null:
		current_weapon = weapon
		activate_weapon(current_weapon)

func add_weapon_scene(weapon_scene: PackedScene) -> void:
	var weapon := weapon_scene.instantiate()
	weapon_mount.add_child(weapon)
	if weapon is Weapon:
		add_weapon(weapon)

func switch_weapon() -> void:
	if weapons.size() <= 1 or current_weapon == null:
		return
	var index := weapons.find(current_weapon)
	current_weapon.deactivate_weapon()
	index = (index + 1) % weapons.size()
	current_weapon = weapons[index]
	activate_weapon(current_weapon)

func activate_weapon(weapon: Weapon) -> void:
	weapon.activate_weapon()
	ammo_changed.emit(weapon.current_ammo, weapon.magazine_size)

func start_firing() -> void:
	if current_weapon:
		current_weapon.start_firing()

func stop_firing() -> void:
	if current_weapon:
		current_weapon.stop_firing()

func get_weapon_target_location() -> Vector3:
	var space_state := get_world_3d().direct_space_state
	var origin := camera.global_position
	var end := origin + -camera.global_transform.basis.z * max_aim_distance
	var query := PhysicsRayQueryParameters3D.create(origin, end)
	query.exclude = [self]
	var hit := space_state.intersect_ray(query)
	return hit.position if hit else end

func add_weapon_recoil(recoil_degrees: float) -> void:
	# Godot: rotation.x 正值=抬头, 负值=低头
	# recoil_degrees 正值 = 枪口上抬 → pitch 增大
	pitch = clamp(pitch + deg_to_rad(recoil_degrees), pitch_min, pitch_max)
	visual_recoil += deg_to_rad(recoil_degrees) * 0.45
	visual_recoil = clamp(visual_recoil, deg_to_rad(-3.0), deg_to_rad(5.0))

func notify_weapon_fired(current_ammo: int, magazine_size: int) -> void:
	weapon_fired.emit(current_ammo, magazine_size)

func update_weapon_hud(current_ammo: int, magazine_size: int) -> void:
	ammo_changed.emit(current_ammo, magazine_size)

func take_damage(amount: float) -> void:
	if current_health <= 0.0:
		return
	current_health = max(current_health - amount, 0.0)
	health_changed.emit(current_health / max_health)
	if current_health <= 0.0:
		die()

func die() -> void:
	stop_firing()
	set_physics_process(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _update_camera_feedback(delta: float) -> void:
	var target_fov := base_fov + move_amount * move_fov_bonus
	camera.fov = lerpf(camera.fov, target_fov, 1.0 - exp(-fov_lerp_speed * delta))
	visual_recoil = move_toward(visual_recoil, 0.0, recoil_recovery_speed * delta)
	camera_pivot.rotation.x = pitch + visual_recoil

func _update_weapon_viewmodel(delta: float) -> void:
	look_sway = look_sway.move_toward(Vector2.ZERO, weapon_sway_return_speed * delta)
	if is_on_floor() and move_amount > 0.05:
		bob_time += delta * weapon_bob_speed * lerpf(0.65, 1.0, move_amount)
	else:
		bob_time = lerpf(bob_time, 0.0, 1.0 - exp(-6.0 * delta))

	var bob := Vector3(
		sin(bob_time) * weapon_bob_amount * 0.55,
		abs(sin(bob_time * 2.0)) * weapon_bob_amount,
		0.0
	) * move_amount
	var sway_position := Vector3(look_sway.x * 0.12, look_sway.y * 0.09, 0.0)
	var target_position := weapon_mount_base_position + bob + sway_position
	var target_rotation := weapon_mount_base_rotation + Vector3(
		look_sway.y * 0.55,
		look_sway.x * 0.65,
		look_sway.x * 0.45
	)
	weapon_mount.position = weapon_mount.position.lerp(target_position, 1.0 - exp(-12.0 * delta))
	weapon_mount.rotation = weapon_mount.rotation.lerp(target_rotation, 1.0 - exp(-12.0 * delta))
