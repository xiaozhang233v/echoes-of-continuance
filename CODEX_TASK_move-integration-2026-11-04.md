# 跑停、跳跃、二段跳和色调修正接入游戏（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图。主程已确认预览，**不要改任何帧的姿势、颜色和下面的时序。** 新帧在 `assets/characters/elias_final/source/final_move/pixel/`（15 张），色调修正后的帧在 `final_move/tone-attacks/frames/`（43 张）。
>
> **范围上限：** 走现有局部管线（`register.py`、`export_godot.py --clips`、`retime_final.py`），不写新管线。除下面列出的片段外，导出的条图和 manifest 必须逐字节不变，写比较脚本确认。物理参数和跳跃高度不改。

## 1. 素材进入管线

- 15 张新帧命名 `move_rs1`…`move_d3`，放进 `out_final_bh120/frames`，已经是 120 px，不要重新像素化。背后武器已在帧里。
- `tone-attacks/frames/` 的 43 张覆盖同名帧。`stow` 后 7 张保持原样。
- 这一步要能重放：在 `build_all.py` 或 `export_godot.py` 里加最小的一段，从 `final_move/` 读取这些帧，不要依赖手动复制。`out_final_bh120/` 是 git 忽略的。
- `register.py` 不要重新对齐这些帧，它们已经按脚底（第 158 行）对齐。

## 2. 空中帧的身体高度

新帧的原图按脚底对齐，预览里空中帧靠整图平移让骨盆保持在同一高度。游戏里把这个平移**固定写进条图**：

| 帧 | j2 | j3 | j4 | j5 | d1 | d2 | d3 |
|---|---|---|---|---|---|---|---|
| 上移（px） | 0 | 18 | 26 | 9 | 25 | -2 | 18 |

`j1`、`j6`、`rs*`、`st*` 不移动，脚底贴地。数值来自 `preview-timing.json` 的 `pose_origin` 四舍五入。这些片段用足够高的画布，脚底基准和 `pivot` 要写对。

## 3. 片段

全部使用预览确认的时序：

| 片段 | 帧（tick） | 总 tick | `next` | `loop` | `cancel_from` |
|---|---|---|---|---|---|
| `run_start` | rs1 3、rs2 3、rs3 3 | 9 | `run` | 否 | 0 |
| `run_stop` | st1 3、st2 2、st3 2 | 7 | `idle` | 否 | 0 |
| `jump_takeoff` | j1 3、j2 2 | 5 | `jump_rise` | 否 | 0 |
| `jump_rise` | j3 6 | 6 | 无 | 是 | 0 |
| `jump_apex` | j4 9 | 9 | `jump_fall` | 否 | 0 |
| `jump_fall` | j5 6 | 6 | 无 | 是 | 0 |
| `jump_fall_long` | j5 6 | 6 | 无 | 是 | 0 |
| `jump_land` | j6 5 | 5 | `idle` | 否 | 4 |
| `double_jump` | d1 3、d2 3 | 6 | `double_jump_rise` | 否 | 0 |
| `double_jump_rise` | d3 6 | 6 | 无 | 是 | 0 |
| `double_jump_apex` | j4 6 | 6 | `jump_fall` | 否 | 0 |

- `phase`、`vx`、`dx`、`y_ref` 保持和旧片段同样的含义。玩家实际速度由 `player.gd` 决定，这些片段不许改变移动距离。
- 现有 `vfx` 条图不改。如果某处假设特效长度等于片段长度，就让特效自己播完，不要截断。
- `heavy_land`、`turn`、`crouch_*`、`slide` 等不动。

**只替换条图、其他数据不变：** `attack_1`、`attack_2`、`attack_3`、`deflect`、`idle_armed`、`stow`。

## 4. 代码

只改必须改的：

- `elias_visual.gd`：`run_stop_from_tick` 默认改成 0（旧值 8 对应旧片段的后半段）。
- `elias_visual.gd`：移动中落地的 `play_at(&"jump_land", 4)` 改成导出变量 `moving_land_from_tick := 2`。`light_land_ticks` 保持 3，这样移动落地的锁定时长不变。
- 其他绑了旧 tick 的地方同样处理。

`motion_feel_checks`、`hound_interaction_checks` 里绑旧值的断言更新成新值或从 manifest 读取，并说明。**不要放宽行为断言。** 手感相关的断言如果失败，先报告，不要改成通过。

## 5. 检查

- 新增 `assets/characters/elias_final/source/check_move_pixels.py`：逐帧确认条图内容等于源帧（加上第 2 节的平移），其他片段条图的哈希不变。
- 跑 `motion_feel_checks`、`reachability_checks`（`--fixed-fps 60`）、`three_hit_checks`、`air_moves_off_checks`、`combat_checks`、`defense_checks`、`hound_interaction_checks`、`variant_and_feel_checks`、`vertical_slice_checks`、`slice_route_playthrough`（等它跑完）。全量回归由 Claude 在沙箱外运行。

## 6. 证据

存到 `production/qa/evidence/elias-move-2026-11-04/`，控制在 40 MB 内，原始帧放 `.scratch/`：

- 真实窗口 GIF，1 倍速和 4 倍慢放，右向、左向各一段：起跑加停下、跳跃、二段跳；
- 攻击接回持武待机一段，用来看色调衔接；
- 真实窗口里跳起时一张截图，确认 `pivot` 和脚底对齐，没有帧位跳动。

都打开看过。写 `production/qa/elias-move-2026-11-04.md`（中文）：改了哪些文件、片段时序、测试结果、证据位置、没做干净的地方。不要声称手感已确认。做完就停。
