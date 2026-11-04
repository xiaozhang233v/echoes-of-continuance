# 阶段 2 执行单：动作手感（2026-11-04）

> **给 Codex：** 这是 `CODEX_TASK_slice-review-2026-11-03.md` 第 3 节（阶段 2）的执行单。两者冲突时以本文件为准。工作约定仍按原任务书第 0 节：不提交、不推送、不切分支、不改 `CLAUDE.md`、`project.yaml`、`.gitignore`、`exports/`、`production/session-logs/`。阶段 1 已提交为 98c5274。
>
> **范围上限：** 做能满足下列验收的最简版本。不加新系统、新类、新配置文件，不抽象。所有决定都已写明，不要反问；确实走不通时停下，写明原因。

## 0. 本阶段的硬约束

- **不重导出美术，不改 `game/assets/characters/elias/manifest.json` 和任何精灵图。** 美术管线在本机跑不通（`build_all.py` 依赖缺失的 sprite-gen）。原任务书"时长走管线"的要求本阶段作废，所有时序改动都放在 `game/player/`，数值用 `@export`。
- **不修 Elias 的动作画面。** 起跑弓步、跳跃和二段跳腿部、三段攻击已由主程延后，本阶段不碰。
- 不动空中横向手感、coyote、输入缓冲、攻击前冲和连招窗口。
- 不做 R7 三机关（阶段 3）和 R4 塌陷美术（阶段 4）。
- 只有 `player_texel1.tscn` 的玩家启用新参数，v0.28 开场行为保持不变。

## 1. 改动清单（全部在 `game/player/`，第 6 项除外）

### 1. 起跑
`elias_visual.gd`：`rate` 只在 `run` 上跟随速度；`run_start` 固定 1.0。

### 2. 刹停
`player.gd` 新增 `@export var run_decel := 1900.0`（默认等于旧值），`player_texel1.tscn` 设为 `4500`。仅在地面、且无方向输入或输入与速度反向时用它；其余情况和空中仍用原来的 1900。

`elias_visual.gd` 新增 `@export var run_stop_from_tick := 8`，刹停时用 `play_at(&"run_stop", run_stop_from_tick)`，只播最后 6 tick。

目标：全速松键后 5–6 tick 内速度归零，滑行 10–16 px。超出时只调 `run_decel`。

### 3. 转身
`elias_visual.gd`：
- 去掉 `_turn_to` 对朝向的锁定，朝向每 tick 都等于 `p.facing`。删除 `_on_clip_finished` 里的翻转逻辑。
- 检测到反向时，朝向立刻翻转，并 `play_at(&"turn", turn_from_tick)`，`@export var turn_from_tick := 3`（只播后 5 tick）。
- 转身途中再反向，重新开始同样的流程。播完接 `run`。

`turn` 的画朝右，立刻翻转后是朝新方向蹬地，这正是想要的效果。

### 4. 轻落地
`elias_visual.gd` 的 `_grounded()`：移动中落地不再直接 `run`，改为 `play_at(&"jump_land", 4)` 显示落地蹲姿，保持 `@export var light_land_ticks := 3` 后接 `run`。不移动时保持完整 `jump_land`。

### 5. 重落地
`elias_visual.gd` 新增 `@export var heavy_land_run_from_tick := 7`。`heavy_land` 播放时，有移动输入且 `tick >= heavy_land_run_from_tick` 就接 `run`；不移动时照常播完。不要改 manifest 的 `cancel_from`。

### 6. 跳跃顶点减重（D1）
`player.gd`：
- 新增 `@export var apex_gravity_scale := 1.0`（1 表示关闭）和 `@export var apex_hang_speed := 100.0`。
- `player_texel1.tscn` 设 `apex_gravity_scale = 0.5`。
- 现有的 `velocity.y += gravity * delta` 改为：`absf(velocity.y) < apex_hang_speed` 时重力乘系数。下砸判断保持不变。
- 跳高不变：`apply` manifest 处把 `jump_speed` 改为 `sqrt(2*gravity*apex - apex_hang_speed²)`，`double_jump_speed` 同样处理，且只在 `apex_gravity_scale < 1` 时减这一项。这个公式对应系数 0.5。

调 `apex_hang_speed` 使满跳滞空比旧值多 4 tick（±1），峰值高度与旧值相差不超过 1 px。

### 7. 滑铲（D2）
`player.gd` 新增 `@export var dodge_distance_scale := 1.0`，`player_texel1.tscn` 设约 `0.77`，只乘 `dodge` 分支的 `root_speed(&"slide", …)`。目标约 105 px。调到 R1 电缆能一次滑过为止，滑铲时长和无敌帧不变。

### 8. 攻击方向
不新增逻辑。测试确认攻击始终朝 `facing`，且起手瞬间跟随最新输入；不成立时只改最小处。

### 9. 地图：把二段跳再次封住
核算结果：当前二段跳到达约 380 px，加 32 px 身宽和最多约 36 px 的 coyote，已能越过 R4 断层（384 px）和未升起的 R7 桥洞（400 px）。D1 之后到达约 423 px，会成为容易的捷径。关卡文档要求断层"比二段跳还远"，所以：

| 常量 | 旧值 | 新值 | 效果 |
|---|---|---|---|
| `r7_hydraulics.gd` `BRIDGE` | `(16700, 17100)` | `(16620, 17130)` | 桥洞 510 px |
| `r7_hydraulics.gd` `F2_WEST.y` | `16700` | `16620` | |
| `r7_hydraulics.gd` `F2_EAST.x` | `17100` | `17130` | |
| `r4_transfer.gd` `FAULT` | `(7400, 7784)` | `(7400, 7910)` | 断层 510 px |
| `r4_transfer.gd` `GATE_X` | `7980` | `8100` | 切回现实层的窗口仍约 190 px |

- 同步 `r4_transfer.gd` 的 `b.shaft(FAULT.x - 40, ground - 380, 440)`，长度改为 `FAULT.y - FAULT.x + 56`。
- 其他依赖这些坐标的硬编码按原意改成新值，包括测试（如 `background_seam_checks.gd` 里 R7 的矩形）和 `reachability_checks.gd`。
- 如果第 2 节的扫描仍有穿越，把两个间距各加到 550 px；还不够就停下汇报。
- 关卡文档 `design/levels/vertical-slice-outer-core.md` 的 P2 断层宽度同步更新。

## 2. 测试（先写，先在旧代码上看到失败）

**新增 `game/tests/motion_feel_checks.gd`**，用真实 `player_texel1`，全程不写魔法数以外的时序假设：
- 连续左右反打时逐 tick 检查：贴图朝向 = `p.facing` = 移动方向，攻击命中点方向一致；
- 全速松键：归零 tick 数和滑行距离在目标内；
- 起跑期间 `rate` 为 1.0；
- 转身最多 5 tick，途中反向会重新开始；
- 移动中落地：先出现 `jump_land`，3 tick 内接 `run`；
- 不移动落地：完整 `jump_land`，之后回到 idle，无滞留；
- 重落地：不移动时保持至少 7 tick；有输入时第 7 tick 接 `run`；
- 满跳滞空比旧值多 4±1 tick，峰值差不超过 1 px（旧值写成常量，并在注释里说明来自 98c5274）；
- 滑铲约 105 px，R1 电缆一次滑过。

**扩展 `game/tests/reachability_checks.gd`**：
- R7 现实层（桥未升起）和记忆层、R4 断层现实层：扫描助跑起跳点（含走出边缘后 coyote 内起跳）和二段跳时机，至少覆盖 77 种组合，全部不得越过；
- 一段跳同样不得越过；
- 正向路线：R4 现实层起跳、半空切到记忆层、闸门前切回现实层能够通过。R7 升桥后能够通过由 `slice_route_playthrough` 覆盖。
- 启动时打印实际组合数和最远到达位置。

## 3. 证据

存到 `production/qa/evidence/slice-review-2026-11-03/stage-2/`。

旧版工程已备好：`.scratch/stage2-old/game/`（98c5274，含导入缓存）。用同一个采集脚本，分别在旧版和当前工程上运行：

```bash
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path .scratch/stage2-old/game -s res://tests/capture_motion_compare.gd
```

脚本 `game/tests/capture_motion_compare.gd` 需要先复制进旧版工程，运行时不要写入 `.scratch` 之外的旧版文件。起跑、刹停、转身、轻落地、重落地、跳跃各采一段帧序列，再用 Python/Pillow 拼成 `旧 | 新` 并排 GIF。截图要真实窗口渲染；打开至少看两张，确认不是空帧。

## 4. 检查与汇报

Codex 只跑这些（沙箱不能写 `user://`，全量回归由 Claude 在沙箱外运行）：

```bash
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --headless --path game -s res://tests/motion_feel_checks.gd
```
```bash
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --headless --path game -s res://tests/reachability_checks.gd
```
以及 `action_checks`、`traversal_checks`、`slice_route_playthrough`、`combat_checks`。

把红灯和绿灯输出存到 `.scratch/stage2-red.txt`、`.scratch/stage2-green.txt`。

最后写 `production/qa/slice-review-2026-11-03-stage2.md`（中文）：改了什么、最终数值（`run_decel`、`apex_hang_speed`、`dodge_distance_scale`、地图间距）、实测结果、证据位置、没做完的部分。不要声称手感已确认，那要主程试玩。做完就停。
