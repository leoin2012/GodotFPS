extends SceneTree

# 自动化运行时测试：模拟鼠标输入并验证视角旋转
# 用法: godot --path <project> --script res://AIReference/test_runtime_mouse.gd

var player: FPSPlayer
var frame := 0
var test_phase := 0
var initial_pitch := 0.0
var initial_yaw := 0.0

func _init() -> void:
	print("[TEST] 启动运行时鼠标输入测试...")

func _process(delta: float) -> bool:
	frame += 1
	
	# 第 1 帧：加载场景
	if frame == 1:
		var scene: PackedScene = load("res://scenes/main.tscn")
		var main_node: Node = scene.instantiate()
		root.add_child(main_node)
		player = main_node.get_node("Player") as FPSPlayer
		print("[TEST] 场景加载完成, mouse_mode=%d" % Input.mouse_mode)
		return false
	
	# 第 10 帧：记录初始状态并发送模拟鼠标事件
	if frame == 10:
		initial_pitch = player.pitch
		initial_yaw = player.rotation.y
		print("[TEST] 初始状态: pitch=%f, yaw=%f, mouse_mode=%d" % [initial_pitch, initial_yaw, Input.mouse_mode])
		
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		print("[TEST] 设置 mouse_mode 后: %d" % Input.mouse_mode)
		
		# 模拟鼠标向上移动 (relative.y = -150)
		var event := InputEventMouseMotion.new()
		event.relative = Vector2(200, -150)
		Input.parse_input_event(event)
		print("[TEST] 已发送 InputEventMouseMotion: relative=(200, -150)")
		return false
	
	# 第 15 帧：检查结果
	if frame == 15:
		var new_pitch: float = player.pitch
		var new_yaw: float = player.rotation.y
		var pitch_delta: float = new_pitch - initial_pitch
		var yaw_delta: float = new_yaw - initial_yaw
		
		print("[TEST] === 结果 ===")
		print("[TEST] pitch: %f → %f (变化: %f)" % [initial_pitch, new_pitch, pitch_delta])
		print("[TEST] yaw: %f → %f (变化: %f)" % [initial_yaw, new_yaw, yaw_delta])
		print("[TEST] mouse_mode: %d" % Input.mouse_mode)
		
		var all_ok := true
		
		# Godot: rotation.x 正值=抬头, 负值=低头
		# 鼠标向上 → relative.y=-150 → pitch 应该增大（抬头）
		if abs(pitch_delta) > 0.001:
			if pitch_delta > 0:
				print("[TEST] ✅ pitch 增大 = 抬头（正确，Godot 正值=抬头）")
			else:
				print("[TEST] ❌ pitch 减小 = 低头（方向反了）")
				all_ok = false
		else:
			print("[TEST] ❌ pitch 没有变化！鼠标事件未被处理")
			all_ok = false
		
		# 鼠标向右 → relative.x=200 → yaw 应该减小（向右转）
		if abs(yaw_delta) > 0.001:
			print("[TEST] ✅ yaw 有变化 = 水平旋转正常")
		else:
			print("[TEST] ❌ yaw 没有变化！水平旋转未生效")
			all_ok = false
		
		# 测试后坐力方向
		var pre_recoil: float = player.pitch
		player.add_weapon_recoil(1.0)
		var post_recoil: float = player.pitch
		var recoil_delta: float = post_recoil - pre_recoil
		print("[TEST] 后坐力: pitch %f → %f (变化: %f)" % [pre_recoil, post_recoil, recoil_delta])
		if recoil_delta > 0:
			print("[TEST] ✅ 后坐力使 pitch 增大 = 枪口上抬（正确）")
		else:
			print("[TEST] ❌ 后坐力方向错误")
			all_ok = false
		
		if all_ok:
			print("[TEST] === ALL PASSED ===")
		else:
			print("[TEST] === SOME TESTS FAILED ===")
		
		quit(0 if all_ok else 1)
		return false
	
	return false
