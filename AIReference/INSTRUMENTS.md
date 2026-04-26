# GodotFPS 项目自测规则 (INSTRUMENTS)

## 工具路径

| 工具 | 路径 |
|------|------|
| Godot 编辑器 (GUI) | `K:\project\Godot\Godot_v4.6.2\Godot_v4.6.2-stable_win64.exe` |
| Godot 控制台 (headless) | `K:\project\Godot\Godot_v4.6.2\Godot_v4.6.2-stable_win64_console.exe` |
| Godot 引擎源码 | `K:\project\Godot\GodotEngine` |
| Blender | `C:\Program Files\Blender Foundation\Blender 4.5\blender.exe` |
| 项目根目录 | `K:\project\GodotFPS` |
| UE5 参考模板 | `K:\project\FPSTemplate_UE5` |

> 以上路径也记录在 `AIReference/tool_paths.env` 中，shell 脚本通过 `source` 引用。

---

## 自测流程（每次代码调整后必须执行）

### 第 1 步：GDScript Lint 检查

使用编辑器内置 linter 对所有游戏脚本进行静态分析，确认无语法/类型错误。

**需要检查的脚本列表：**

```
scripts/fps_player.gd
scripts/weapon.gd
scripts/hud.gd
scripts/projectile.gd
scripts/damage_target.gd
scripts/pickup.gd
scripts/main.gd
```

**通过标准：** 所有脚本 lint 结果为空（无错误、无警告）。

### 第 2 步：Godot 项目导入检查

```bash
"/k/project/Godot/Godot_v4.6.2/Godot_v4.6.2-stable_win64_console.exe" \
  --headless --path "/k/project/GodotFPS" --editor --quit 2>&1
```

**通过标准：** 输出中无 `ERROR`、`SCRIPT ERROR`、`push_error` 等错误信息。

### 第 3 步：核心场景加载自测

```bash
"/k/project/Godot/Godot_v4.6.2/Godot_v4.6.2-stable_win64_console.exe" \
  --headless --path "/k/project/GodotFPS" \
  --script "res://AIReference/check_scene_load.gd" 2>&1
```

**通过标准：** 输出包含 `SCENE_LOAD_OK`，退出码为 0。

**当前检查的场景：**

```
res://scenes/main.tscn
res://scenes/player.tscn
res://scenes/rifle.tscn
res://scenes/hud.tscn
```

> 新增场景时需同步更新 `AIReference/check_scene_load.gd` 中的 `SCENES` 数组。

### 第 4 步（可选）：快捷脚本

```bash
/k/project/GodotFPS/AIReference/check_godot_project.sh
```

该脚本封装了第 2 步的命令，从 `tool_paths.env` 读取路径。

---

## 常见问题与修复模式

### 1. Godot 4.6 类型推断失败

**症状：** `Cannot infer the type of "xxx" variable`

**原因：** Godot 4.6 对 `:=` 推断更严格，三元表达式、`as` 转换等场景下无法推断类型。

**修复模式：**

```gdscript
# ❌ 错误：Godot 4.6 无法推断三元表达式的类型
var direction := expr_a if condition else expr_b

# ✅ 正确：显式标注类型
var direction: Vector3 = expr_a if condition else expr_b
```

```gdscript
# ❌ 错误：InputEvent 基类无法推断子类属性
var look_delta := event.relative * sensitivity

# ✅ 正确：显式转换类型
var mouse_motion: InputEventMouseMotion = event
var look_delta: Vector2 = mouse_motion.relative * sensitivity
```

### 2. @onready 节点路径与场景树不匹配

**症状：** `Invalid assignment of property or key 'xxx' on a base object of type 'null instance'`

**原因：** `.gd` 脚本中的 `@onready var xxx = $Path/To/Node` 路径与 `.tscn` 场景文件中的实际节点树不一致。

**排查方法：**
1. 打开对应的 `.tscn` 文件，确认节点树层级
2. 对比脚本中的 `$` 路径是否完全匹配
3. 注意中间容器节点（如 `VBoxContainer`、`HBoxContainer`）

**示例：**

```gdscript
# ❌ 错误：跳过了中间的 VBoxContainer
@onready var ammo_label: Label = $AmmoPanel/AmmoLabel

# ✅ 正确：完整路径
@onready var ammo_label: Label = $AmmoPanel/VBoxContainer/AmmoLabel
```

### 3. Basis.looking_at 崩溃

**症状：** 运行时崩溃，direction 为零向量或与 UP 平行

**修复模式：**

```gdscript
# ✅ 安全的 looking_at 调用
if direction.length_squared() > 0.0001:
    var up := Vector3.RIGHT if abs(direction.dot(Vector3.UP)) > 0.99 else Vector3.UP
    node.global_transform = Transform3D(Basis.looking_at(direction, up), node.global_position)
```

### 4. HUD Control 节点拦截鼠标事件导致视角无法旋转

**症状：** 鼠标被捕获（光标不可见）但移动鼠标无法旋转视角。

**原因：** 
1. HUD 场景中的 `PanelContainer`、`VBoxContainer`、`Label` 等 Control 节点的 `mouse_filter` 默认为 `MOUSE_FILTER_STOP`（值 0），会拦截鼠标事件。
2. **更根本的原因**：使用 `_unhandled_input` 处理鼠标移动时，`InputEventMouseMotion` 会被 Viewport 的 GUI 系统消费，即使所有 Control 节点都设置了 `mouse_filter = IGNORE`，事件仍可能不传递到 `_unhandled_input`。

**修复模式：**

1. 在 `.tscn` 文件中为所有 HUD Control 节点添加 `mouse_filter = 2`（`MOUSE_FILTER_IGNORE`）：

```
[node name="AmmoPanel" type="PanelContainer" parent="."]
mouse_filter = 2
...
```

2. **关键修复**：将 FPS 控制器的输入处理从 `_unhandled_input` 改为 `_input`：

```gdscript
# ❗ 使用 _input 而不是 _unhandled_input
# _input 在 GUI 处理之前接收事件，确保鼠标移动不会被拦截
func _input(event: InputEvent) -> void:
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        # 处理视角旋转...
```

> **规则：** FPS 控制器必须使用 `_input` 处理鼠标移动，不能使用 `_unhandled_input`。HUD 中所有纯显示用途的 Control 节点都必须设置 `mouse_filter = 2`。

### 5. Godot rotation.x 方向约定与 FPS pitch 计算

**Godot 约定（已通过 Basis.from_euler 实测验证）：**
- `rotation.x` **正值** = 抬头（看向上方）
- `rotation.x` **负值** = 低头（看向下方）

> 验证方法：`Basis.from_euler(Vector3(+0.5, 0, 0))` 的 `-basis.z` 的 y 分量为正 = 看向上方

**鼠标输入：**
- 鼠标向上移动 → `event.relative.y` 为负
- 鼠标向下移动 → `event.relative.y` 为正

**正确的 pitch 计算：**

```gdscript
# ✅ 鼠标向上 → relative.y < 0 → look_delta.y < 0 → pitch - 负值 = pitch 增大 = 抬头
pitch = clamp(pitch - look_delta.y, pitch_min, pitch_max)
```

```gdscript
# ❌ 错误：方向反转，鼠标向上反而低头
pitch = clamp(pitch + look_delta.y, pitch_min, pitch_max)
```

**后坐力约定：** `firing_recoil` 正值 = 枪口上抬（pitch 增大）

```gdscript
# ✅ 正值 recoil_degrees = 枪口上抬
func add_weapon_recoil(recoil_degrees: float) -> void:
    pitch = clamp(pitch + deg_to_rad(recoil_degrees), pitch_min, pitch_max)
```

### 6. Godot 编辑器嵌入模式导致鼠标捕获失效

**症状：** `Input.mouse_mode == MOUSE_MODE_CAPTURED` 为 true，但 `_input()` 收不到 `InputEventMouseMotion` 事件。鼠标移动完全无效，但键盘和鼠标点击正常。

**根因：** Godot 4.6 编辑器默认将游戏窗口嵌入在编辑器中运行（`game_embed_mode = 0` = Auto）。嵌入模式下，鼠标捕获由编辑器管理，`InputEventMouseMotion` 不会正常传递给游戏。

**诊断方法：** 在 HUD 中添加调试标签显示 `mouse_mode`、`pitch`、`yaw` 值。如果 `mouse_mode=2` 但 `pitch` 和 `yaw` 不随鼠标移动变化，则确认是嵌入模式问题。

**修复方法：** 修改 Godot 编辑器设置：

文件位置：`%APPDATA%/Godot/editor_settings-4.6.tres`

```
# 将 game_embed_mode 从 0 (Auto) 改为 -1 (Disabled)
run/window_placement/game_embed_mode = -1
```

或在 Godot 编辑器中：**Editor → Editor Settings → Run → Window Placement → Game Embed Mode → Disabled**

> **规则：** FPS 游戏必须禁用嵌入模式，否则鼠标捕获和相对移动事件无法正常工作。

---

## 项目架构速查

### 核心脚本

| 脚本 | 职责 |
|------|------|
| `fps_player.gd` | 玩家控制器：移动、视角、武器管理、FPS 手感 |
| `weapon.gd` | 武器基类：开火、弹药、后坐力、枪口闪光 |
| `projectile.gd` | 子弹：飞行、碰撞检测、爆炸范围伤害 |
| `hud.gd` | HUD：弹药显示、生命值、准星反馈 |
| `damage_target.gd` | 可破坏目标：受伤、死亡 |
| `pickup.gd` | 拾取物 |
| `main.gd` | 主场景：绑定 Player 与 HUD |

### 开火调用链

```
玩家鼠标左键 → fps_player._input()
  → start_firing() → weapon.start_firing()
    → weapon.fire() → weapon.fire_projectile()
      → 实例化 Projectile 加入场景树
      → owner_player.add_weapon_recoil()     // 相机后坐力
      → owner_player.update_weapon_hud()      // 信号 → hud.update_ammo()
      → owner_player.notify_weapon_fired()    // 信号 → hud._on_weapon_fired()
```

### 信号连接关系

```
FPSPlayer.ammo_changed   → HUD.update_ammo()
FPSPlayer.health_changed → HUD.update_health()
FPSPlayer.weapon_fired   → HUD._on_weapon_fired()
```

> 信号在 `main.gd._ready()` 中通过 `hud.bind_player(player)` 建立连接。
