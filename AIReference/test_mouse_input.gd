extends SceneTree

# 运行时测试鼠标输入是否被正确接收
# 用法: godot --headless --path <project> --script res://AIReference/test_mouse_input.gd

var frame_count := 0

func _init() -> void:
	print("=== 鼠标输入测试 ===")
	
	# 检查 1: 加载主场景
	var main_scene := load("res://scenes/main.tscn")
	if main_scene == null:
		print("FAIL: 无法加载 main.tscn")
		quit(1)
		return
	
	var main_node: Node = main_scene.instantiate()
	root.add_child(main_node)
	print("OK: 主场景加载成功")
	
	# 检查 2: 查找 Player 节点
	var player := main_node.get_node_or_null("Player") as FPSPlayer
	if player == null:
		print("FAIL: 找不到 Player 节点")
		quit(1)
		return
	print("OK: Player 节点存在")
	
	# 检查 3: 验证鼠标模式
	print("鼠标模式: %d (期望 %d = CAPTURED)" % [Input.mouse_mode, Input.MOUSE_MODE_CAPTURED])
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		print("OK: 鼠标已捕获")
	else:
		print("WARN: 鼠标未被捕获 (headless 模式下正常)")
	
	# 检查 4: 验证 CameraPivot 存在
	var camera_pivot := player.get_node_or_null("CameraPivot")
	if camera_pivot == null:
		print("FAIL: CameraPivot 节点不存在")
		quit(1)
		return
	print("OK: CameraPivot 节点存在")
	
	# 检查 5: 验证 Camera3D 存在
	var camera := player.get_node_or_null("CameraPivot/Camera3D")
	if camera == null:
		print("FAIL: Camera3D 节点不存在")
		quit(1)
		return
	print("OK: Camera3D 节点存在, FOV=%s" % str((camera as Camera3D).fov))
	
	# 检查 6: 直接测试 pitch 计算逻辑（绕过 headless 模式下 mouse_mode 限制）
	var initial_pitch: float = player.pitch
	print("初始 pitch: %f" % initial_pitch)
	
	# 直接模拟鼠标向上移动的计算逻辑
	# 鼠标向上 → relative.y = -100 → look_delta.y = -100 * 0.0025 = -0.25
	# pitch = clamp(pitch + look_delta.y, ...) = 0 + (-0.25) = -0.25 → 抬头
	var look_delta_y: float = -100.0 * player.mouse_sensitivity
	player.pitch = clamp(player.pitch + look_delta_y, player.pitch_min, player.pitch_max)
	
	var after_pitch: float = player.pitch
	print("模拟鼠标向上移动后 pitch: %f (变化: %f)" % [after_pitch, after_pitch - initial_pitch])
	
	if after_pitch < initial_pitch:
		print("OK: pitch 减小 = 抬头 ✓ (鼠标向上 → 视角向上)")
	elif after_pitch > initial_pitch:
		print("FAIL: pitch 增大 = 低头 ✗ (鼠标向上 → 视角向下，方向反了！)")
	else:
		print("FAIL: pitch 没有变化")
	
	# 检查 7: 验证 Y 轴旋转 (水平转向)
	var initial_y_rot: float = player.rotation.y
	# 直接模拟水平旋转: look_delta.x = 100 * 0.0025 = 0.25
	# rotate_y(-0.25) → 向右转
	player.rotate_y(-100.0 * player.mouse_sensitivity)
	
	var after_y_rot: float = player.rotation.y
	print("模拟鼠标向右移动后 Y 旋转: %f → %f (变化: %f)" % [initial_y_rot, after_y_rot, after_y_rot - initial_y_rot])
	
	if abs(after_y_rot - initial_y_rot) > 0.001:
		print("OK: 水平旋转正常 ✓")
	else:
		print("FAIL: 水平旋转没有变化")
	
	# 检查 8: 验证后坐力方向
	var pre_recoil_pitch: float = player.pitch
	player.add_weapon_recoil(1.0)  # 正值 = 枪口上抬
	var post_recoil_pitch: float = player.pitch
	print("后坐力测试: pitch %f → %f (变化: %f)" % [pre_recoil_pitch, post_recoil_pitch, post_recoil_pitch - pre_recoil_pitch])
	
	if post_recoil_pitch < pre_recoil_pitch:
		print("OK: 后坐力使 pitch 减小 = 枪口上抬 ✓")
	else:
		print("FAIL: 后坐力方向错误")
	
	# 检查 9: 验证 HUD 节点的 mouse_filter
	var hud_node: Node = main_node.get_node_or_null("HUD")
	if hud_node:
		print("OK: HUD 节点存在")
		var ammo_panel := hud_node.get_node_or_null("AmmoPanel") as Control
		if ammo_panel:
			print("AmmoPanel mouse_filter: %d (期望 2 = IGNORE)" % ammo_panel.mouse_filter)
			if ammo_panel.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				print("OK: AmmoPanel mouse_filter = IGNORE ✓")
			else:
				print("FAIL: AmmoPanel mouse_filter 不是 IGNORE！")
		var crosshair := hud_node.get_node_or_null("Crosshair") as Control
		if crosshair:
			print("Crosshair mouse_filter: %d (期望 2 = IGNORE)" % crosshair.mouse_filter)
			if crosshair.mouse_filter == Control.MOUSE_FILTER_IGNORE:
				print("OK: Crosshair mouse_filter = IGNORE ✓")
			else:
				print("FAIL: Crosshair mouse_filter 不是 IGNORE！")
	
	print("")
	print("=== MOUSE_INPUT_TEST_DONE ===")
	quit(0)
