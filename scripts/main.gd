extends Node3D

@onready var player: FPSPlayer = $Player
@onready var hud: CanvasLayer = $HUD

func _ready() -> void:
	hud.bind_player(player)
