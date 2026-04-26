extends SceneTree

func _init() -> void:
	print("=== Godot rotation.x 方向验证 ===")
	
	# 使用 Basis 直接计算，不需要场景树
	# 初始状态：-Z 方向是"前方"
	var basis_zero := Basis.from_euler(Vector3(0, 0, 0))
	var forward_zero: Vector3 = -basis_zero.z
	print("初始前方向量: %s" % str(forward_zero))
	
	# rotation.x = +0.5 (正值)
	var basis_pos := Basis.from_euler(Vector3(0.5, 0, 0))
	var forward_pos: Vector3 = -basis_pos.z
	print("rotation.x = +0.5 后前方向量: %s (y=%.4f)" % [str(forward_pos), forward_pos.y])
	
	if forward_pos.y < -0.001:
		print("  → rotation.x 正值 = 低头（前方向量 y 为负 = 看向下方）")
	elif forward_pos.y > 0.001:
		print("  → rotation.x 正值 = 抬头（前方向量 y 为正 = 看向上方）")
	
	# rotation.x = -0.5 (负值)
	var basis_neg := Basis.from_euler(Vector3(-0.5, 0, 0))
	var forward_neg: Vector3 = -basis_neg.z
	print("rotation.x = -0.5 后前方向量: %s (y=%.4f)" % [str(forward_neg), forward_neg.y])
	
	if forward_neg.y > 0.001:
		print("  → rotation.x 负值 = 抬头（前方向量 y 为正 = 看向上方）")
	elif forward_neg.y < -0.001:
		print("  → rotation.x 负值 = 低头（前方向量 y 为负 = 看向下方）")
	
	print("")
	if forward_pos.y < -0.001 and forward_neg.y > 0.001:
		print("结论: rotation.x 正值=低头, 负值=抬头")
	elif forward_pos.y > 0.001 and forward_neg.y < -0.001:
		print("结论: rotation.x 正值=抬头, 负值=低头")
	
	print("=== ROTATION_TEST_DONE ===")
	quit(0)