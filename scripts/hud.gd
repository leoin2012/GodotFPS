extends CanvasLayer

@onready var ammo_label: Label = $AmmoPanel/VBoxContainer/AmmoLabel
@onready var health_label: Label = $AmmoPanel/VBoxContainer/HealthLabel
@onready var crosshair: Label = $Crosshair
@onready var debug_label: Label = $DebugLabel

var crosshair_kick := 0.0
var _bound_player: FPSPlayer

func bind_player(player: FPSPlayer) -> void:
	_bound_player = player
	player.ammo_changed.connect(update_ammo)
	player.health_changed.connect(update_health)
	player.weapon_fired.connect(_on_weapon_fired)

func _process(delta: float) -> void:
	crosshair_kick = move_toward(crosshair_kick, 0.0, delta * 7.5)
	var scale_amount := 1.0 + crosshair_kick
	crosshair.scale = Vector2(scale_amount, scale_amount)
	crosshair.modulate = Color(1.0, 1.0 - crosshair_kick * 0.45, 1.0 - crosshair_kick * 0.8, 1.0)
	# 调试信息
	if debug_label and _bound_player:
		debug_label.text = "mouse_mode=%d (2=CAPTURED)\npitch=%.3f  yaw=%.3f\n移动鼠标看这里的数值是否变化" % [
			Input.mouse_mode,
			_bound_player.pitch,
			_bound_player.rotation.y
		]

func update_ammo(current_ammo: int, magazine_size: int) -> void:
	ammo_label.text = "%02d / %02d" % [current_ammo, magazine_size]
	if current_ammo <= 5:
		ammo_label.modulate = Color(1.0, 0.28, 0.18, 1.0)
	else:
		ammo_label.modulate = Color.WHITE

func update_health(life_percent: float) -> void:
	health_label.text = "生命  %d%%" % roundi(life_percent * 100.0)
	if life_percent < 0.35:
		health_label.modulate = Color(1.0, 0.22, 0.14, 1.0)
	else:
		health_label.modulate = Color(0.38, 1.0, 0.28, 1.0)

func _on_weapon_fired(_current_ammo: int, _magazine_size: int) -> void:
	crosshair_kick = min(crosshair_kick + 0.34, 0.8)
