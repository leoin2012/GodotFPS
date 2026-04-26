extends SceneTree

const SCENES := [
	"res://scenes/main.tscn",
	"res://scenes/player.tscn",
	"res://scenes/rifle.tscn",
	"res://scenes/hud.tscn",
]

func _initialize() -> void:
	for scene_path in SCENES:
		var packed := load(scene_path) as PackedScene
		if packed == null:
			push_error("无法加载场景：%s" % scene_path)
			quit(1)
		var instance := packed.instantiate()
		if instance == null:
			push_error("无法实例化场景：%s" % scene_path)
			quit(1)
		instance.free()
	print("SCENE_LOAD_OK")
	quit(0)
