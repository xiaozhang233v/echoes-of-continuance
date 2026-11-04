# 阶段 3 执行单：谜题表达（2026-11-04）

> **给 Codex：** 这是 `CODEX_TASK_slice-review-2026-11-03.md` 第 4 节（阶段 3）的执行单。两者冲突时以本文件为准。工作约定仍按原任务书第 0 节：不提交、不推送、不切分支、不改 `CLAUDE.md`、`project.yaml`、`.gitignore`、`exports/`、`production/session-logs/`、根目录 `project.godot`。阶段 2 已提交为 8690d45。
>
> **范围上限：** 做能满足验收的最简版本。唯一新增的类是下面第 1 节的 `PowerLine`，不加其他系统、配置文件或抽象。设计都已定好，不要反问；确实走不通时停下，写明原因。

## 0. 硬约束

- **不新增图片或音频素材。** 复用 `kit_v1`；线路和销钉用 `Line2D`、`ColorRect` 这类程序绘制。
- **工程里目前没有任何音频系统和音效文件，本阶段不加。** 原任务书要求的"声音"一律用看得见的反馈代替（火花、闪光、轻微震屏），并在报告里列出缺了哪些声音。
- 逻辑状态、贴图、灯、线路、碰撞、提示全部从同一份状态刷新（沿用阶段 1 的做法）。随状态切换显隐的图用 `b.state_piece()`，不要直接改层分组节点的 `visible`。
- 新增的玩家可见文字进 `game/data/text.csv`，代码用 `tr()`，并重新导入 `text.en.translation`。
- 不动 v0.28 开场（`opening/pressure_bridge.gd`、`pressure_checks.gd`）。不改 Elias 动作、敌人数值。R4 塌陷和房间美术留到阶段 4。
- 机关和线路不新增碰撞，`reachability_checks` 不得变差。

## 1. 共用部件

**`game/slice/props/power_line.gd`**：`class_name PowerLine extends Line2D`
- `set_lit(on: bool)`：暗色 / 亮色（亮色用青色 `#3fe0f5`，符合"可操作设施"语言）；
- `run_pulse(seconds: float) -> void`：一个小亮点沿折线走一遍，走完发 `pulse_finished`；
- 宽度 3、关闭抗锯齿。

**`game/slice/slice_builder.gd`** 加 `power_line(points, layer_group, z) -> PowerLine`。

**`game/slice/rooms/slice_room.gd`** 加 `hint_camera(at: Vector2, seconds: float)`：
- 让 `world.camera.target` 暂时指向 `at` 处的临时 `Node2D`，同时 `player.move_speed_scale = 0`；
- 到时恢复原 target 和原 `move_speed_scale`；
- `world.reduced_motion` 或 `world.testing` 时直接跳过镜头移动。

## 2. R5（3-A）

改 `game/slice/rooms/r5_staff.gd`。

**演示时机：**
- `entered()` 调 `staff.restart()`；
- 在 R5 内第一次切到记忆层时再 `restart()` 一次（连 `world.layer_changed`，用一个 bool 确保只触发一次）；
- 现有的 `prop_terminal_wall_b`（`PANEL_X - 380`）加一个记忆层交互（`layers = 2`），提示"再看一遍"，调 `staff.restart()`；重播时 `_memory_action(&"reset")`。

**正确操作：**
- 按 E 当帧改贴图，并在该断路器位置闪一下（`world.fx.sparks` 小量）；
- 面板加一条现实层 `PowerLine`：A → C → 主拉杆 → 服务门。A、C 闭合后对应段点亮；
- 拉主拉杆：拉杆贴图立刻变下，`powering = true` 期间不接受输入。亮点走完全线（约 1.0 s）后才 `_power_on()`。
- `_power_on()` 时 `hint_camera(门位置, 1.2)`。
- `is_powered` 在 `_power_on()` 才变真。`_refresh_panel()` 的拉杆贴图用 `is_powered or powering`。

**按错：**
- 提示写明跳闸的是哪个：`Breaker B tripped — panel resetting`；
- 火花出现在**按错的那个断路器**上；
- 已闭合的断路器每 0.18 s 退回一个（`progress.pop_back()` 后 `_refresh_panel()`），期间 `resetting = true` 不接受输入；
- `on_respawn` 清掉 `powering`、`resetting`。

## 3. R7（3-B）

改 `game/slice/rooms/r7_hydraulics.gd`。保留两段只在记忆层可走的楼梯（D4）。

**布局**

| 常量 | 值 | 说明 |
|---|---|---|
| `POWER` | `15780.0`（替换 `PUMP`） | F1。删除 `VALVE_A`、`VALVE_B`、`a_open`、`b_open` 及其水管 |
| `TERMINAL` | `15600.0` | F1，`prop_terminal_wall_b`，记忆层交互"再看一遍" |
| `DISTRIBUTOR` | `16470.0` | F2 西 |
| `PIN` | `16585.0` | F2 西、桥头。旧 F3 的销钉删除 |

分流开关和销钉的交互半径都用 60，避免互抢。

**路线（不再来回）：** F1 现实层开电源 → 切记忆层走西楼梯 → F2 西切回现实层 → 分流拨到桥，桥升起 → 插销钉 → 分流拨到门，门开 → 过桥 → 打 Arc → 切记忆层走东楼梯 → F3 切回现实层 → 过门。

**状态**（只保留这三个）：`power_on := false`、`to_bridge := false`、`latched := false`。

```gdscript
func bridge_supported() -> bool: return latched or (power_on and to_bridge)
func gate_supplied() -> bool: return power_on and not to_bridge and latched
```

**规则**
- 分流开关初始在"门"位，但门线路被联锁，没有销钉时不供电。
- `to_bridge` 为真且 `latched` 为假时，拨回门被拒绝：提示"先固定桥"，状态不变，桥不动，在分流开关处冒小火花。
- 销钉只能在桥到上止点时插入，插入后不可拔出。未到上止点时提示桥未升起。
- 断电：已锁的桥不动；门失去动力关上（现有防夹逻辑保留）；恢复供电后门继续打开。
- 未锁时断电，桥降回 F1。**新增防夹：** 桥下行的下一位置与 Elias `hurt_rect()` 相交、且当前在现实层时，桥停住等他离开。
- 死亡重生不清空任何步骤。`on_respawn` 只刷新显示，删掉"泵停止"。

**反馈**
| 机关 | 反馈 |
|---|---|
| 电源 | 用 `prop_lever_up_b` / `prop_lever_down_b`，旁边 `prop_junction_off_b` / `on_b` 作常亮指示灯；总线 `PowerLine` 从电源走到分流开关，先走亮点再常亮 |
| 分流开关 | 拉杆朝上 = 桥，朝下 = 门（复用 `prop_lever_*_a`），上下各放 `b.sign` 文字标记。两条支线：去 `tower_winch_a` 的桥线、去出口门的门线。只有真正供电的那条亮 |
| 销钉 | 桥头放 `tower_pin_a`，销杆用 `ColorRect`，插入时用 0.2 s 补间滑进桥架，然后 `bridge_art` 下沉 5 px 再回到 2 px（只动贴图，不动碰撞体），轻微震屏，现实层小火花 |

线路用 `PowerLine`，现实层一套，记忆层一套相同折线。走线要顺墙面、不穿过 Elias 站立区；用截图确认。

**镜头：** 门第一次打开时 `hint_camera(GATE 中心, 1.4)`。桥在 F2 西能看到，不需要提示。

**Arc（D5）：** 仍在 `F2_EAST.x + 220`，初始休眠（参考 `r6_service.gd` 的做法）。F2 东看得到但不打。`gate_supplied()` 为真且 Elias 走上 F2 东时才 `wake()`，同时 `enter_encounter(&"c4")`。把 `r7_entry` 触发器里的 `enter_encounter` 删掉。重生后如果 c4 未清除，Arc 回到休眠。

**检查点：** F2 西加一个 `r7_f2` 检查点，第一次到达时设置，这样打 Arc 死亡后不用重爬楼梯。

**记忆层演示：** 工程师循环约 20 s，起点 F1：

1. `POWER` F1，等 2 s，`lever`，动作 `&"power"`；
2. `WEST_STAIRS.x` F1 → `WEST_STAIRS.y` F2；
3. `DISTRIBUTOR` F2，等 2.5 s，`reach`，动作 `&"bridge"`；
4. `PIN - 30` F2，等 2 s，`reach`，动作 `&"pin"`；
5. `DISTRIBUTOR` F2，等 3 s，`reach`，动作 `&"gate"`；
6. `WEST_STAIRS.y` F2 → `WEST_STAIRS.x` F1，等 2 s，动作 `&"reset"`。

记忆层用一条无碰撞的演示桥面（复用 `bridge_deck_a.png`，在 `memory_only` 组）随动作升到 F2，线路同步点亮，销杆同步滑入。`reset` 时全部复原。现有记忆层闸门的碰撞不变。

演示时机同 R5：`entered()` 和第一次切到记忆层时 `engineer.restart()`，终端可重播。

**提示文字：** 全部重写，走 `tr()`，并更新文件头注释。

## 4. 同步修改

- `game/tests/vertical_slice_checks.gd`、`slice_route_playthrough.gd`、`moving_bridge_hitstop_checks.gd`、`capture_vertical_slice.gd`：旧规则改成新规则，不能删断言了事。R5 拉杆后要等 `is_powered`。
- `game/README.md` 的通关说明；`design/levels/vertical-slice-outer-core.md` 的 R7 章节和 P4 节。
- 不动 `pressure_checks.gd`。

## 5. 新测试

先写 `game/tests/puzzle_feedback_checks.gd`，在旧代码上保存红灯：

R7：
- 正常顺序全程；
- 未锁先开门被拒绝，状态不变、桥不动；
- 未通电和桥未到位时拒绝插销；
- 锁后断电：桥不动、门关；恢复供电门开；
- 重生后三个状态都保留，桥和门位置正确；
- 未锁断电时 Elias 站在桥下：桥不压人，离开后继续下降；
- Arc 在门开之前不醒，门开且走上 F2 东才醒；重生回到休眠；
- 工程师 `entered()` 从第一步开始，首次切记忆层再重置一次，第二次不重置；
- 提示文字随状态变化。

R5：
- `powering` 期间按键无效，亮点走完才 `is_powered`；
- 按错：提示含断路器字母，闭合状态逐个退回，`resetting` 期间按键无效；
- 重生清掉过程状态；
- 演示时机同上。

## 6. 证据

存到 `production/qa/evidence/slice-review-2026-11-03/stage-3/`，真实窗口渲染，每张都打开看：

- R5：初始、A 闭合、A+C、亮点走到半路、通电完成、按错跳闸、记忆层演示中；
- R7：初始、通电、分流到桥桥升起、拒绝提示、销钉插入、分流到门门开、镜头提示中、断电后、记忆层演示桥升起。

## 7. 检查与汇报

Codex 只跑这些，输出存 `.scratch/stage3-red.txt`、`.scratch/stage3-green.txt`（`user://` 写入失败是沙箱造成的，不算游戏问题；全量回归由 Claude 在沙箱外运行）：

```bash
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --headless --path game -s res://tests/puzzle_feedback_checks.gd
```
```bash
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/reachability_checks.gd
```
以及 `layer_state_checks`、`moving_bridge_hitstop_checks`、`slice_collision_checks`、`vertical_slice_checks`、`slice_route_playthrough`（约 2 分钟，要等它跑完）。

最后写 `production/qa/slice-review-2026-11-03-stage3.md`（中文）：改了什么、最终布局、测试结果、证据位置、缺的声音清单、没做完的部分。5 名首次玩家试玩留给主程安排。不要声称手感或可读性已确认。做完就停。
