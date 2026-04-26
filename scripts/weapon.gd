extends Node3D
class_name Weapon

signal fired(current_ammo: int, magazine_size: int)

@export var projectile_scene: PackedScene
@export var magazine_size := 10
@export var refire_rate := 0.18
@export var full_auto := true
@export var firing_recoil := 1.0
@export var aim_variance_degrees := 0.0
@export var muzzle_offset := 0.35
@export var muzzle_path: NodePath
@export_group("FPS 表现")
@export var fire_kickback := 0.09
@export var fire_lift := 0.035
@export var fire_roll_degrees := 2.0
@export var viewmodel_return_speed := 18.0
@export var muzzle_flash_time := 0.045

var owner_player: FPSPlayer
var current_ammo := 0
var is_firing := false
var last_shot_time := -999.0
var base_position := Vector3.ZERO
var base_rotation := Vector3.ZERO
var recoil_offset := Vector3.ZERO
var recoil_rotation := Vector3.ZERO
var flash_time_left := 0.0

@onready var refire_timer := Timer.new()
@onready var muzzle: Node3D = get_node_or_null(muzzle_path) as Node3D
@onready var muzzle_flash: Node3D = get_node_or_null("MuzzleFlash") as Node3D

func _ready() -> void:
	current_ammo = magazine_size
	base_position = position
	base_rotation = rotation
	refire_timer.one_shot = true
	add_child(refire_timer)
	refire_timer.timeout.connect(_on_refire_timer_timeout)
	if muzzle == null:
		muzzle = self
	if muzzle_flash:
		muzzle_flash.visible = false

func _process(delta: float) -> void:
	recoil_offset = recoil_offset.move_toward(Vector3.ZERO, viewmodel_return_speed * delta)
	recoil_rotation = recoil_rotation.move_toward(Vector3.ZERO, viewmodel_return_speed * delta)
	position = base_position + recoil_offset
	rotation = base_rotation + recoil_rotation
	if muzzle_flash and flash_time_left > 0.0:
		flash_time_left -= delta
		muzzle_flash.visible = flash_time_left > 0.0

func activate_weapon() -> void:
	visible = true
	if owner_player:
		owner_player.update_weapon_hud(current_ammo, magazine_size)

func deactivate_weapon() -> void:
	stop_firing()
	visible = false

func start_firing() -> void:
	is_firing = true
	var now := Time.get_ticks_msec() / 1000.0
	var elapsed := now - last_shot_time
	if elapsed >= refire_rate:
		fire()
	elif full_auto:
		refire_timer.start(refire_rate - elapsed)

func stop_firing() -> void:
	is_firing = false
	refire_timer.stop()

func fire() -> void:
	if not is_firing or projectile_scene == null or owner_player == null:
		return
	if current_ammo <= 0:
		current_ammo = magazine_size
		owner_player.update_weapon_hud(current_ammo, magazine_size)
		return
	fire_projectile(owner_player.get_weapon_target_location())
	last_shot_time = Time.get_ticks_msec() / 1000.0
	if full_auto:
		refire_timer.start(refire_rate)
	else:
		refire_timer.start(refire_rate)

func fire_projectile(target_location: Vector3) -> void:
	var projectile := projectile_scene.instantiate() as Projectile
	get_tree().current_scene.add_child(projectile)
	var spawn_origin := muzzle.global_position
	var direction := (target_location - spawn_origin).normalized()
	if aim_variance_degrees > 0.0:
		direction = _apply_aim_variance(direction, deg_to_rad(aim_variance_degrees))
	projectile.global_position = spawn_origin + direction * muzzle_offset
	if direction.length_squared() > 0.0001:
		var up := Vector3.RIGHT if abs(direction.dot(Vector3.UP)) > 0.99 else Vector3.UP
		projectile.global_transform = Transform3D(Basis.looking_at(direction, up), projectile.global_position)
	projectile.shooter = owner_player
	owner_player.add_weapon_recoil(firing_recoil)
	_play_fire_feedback()
	current_ammo -= 1
	if current_ammo <= 0:
		current_ammo = magazine_size
	owner_player.update_weapon_hud(current_ammo, magazine_size)
	owner_player.notify_weapon_fired(current_ammo, magazine_size)
	fired.emit(current_ammo, magazine_size)

func _apply_aim_variance(direction: Vector3, radians: float) -> Vector3:
	var random_axis := Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	return direction.rotated(random_axis, randf_range(0.0, radians)).normalized()

func _play_fire_feedback() -> void:
	recoil_offset += Vector3(0.0, fire_lift, fire_kickback)
	recoil_rotation += Vector3(deg_to_rad(-fire_roll_degrees * 0.7), 0.0, deg_to_rad(randf_range(-fire_roll_degrees, fire_roll_degrees)))
	recoil_offset = recoil_offset.limit_length(0.18)
	recoil_rotation = recoil_rotation.limit_length(deg_to_rad(8.0))
	if muzzle_flash:
		muzzle_flash.visible = true
		flash_time_left = muzzle_flash_time

func _on_refire_timer_timeout() -> void:
	if full_auto and is_firing:
		fire()
