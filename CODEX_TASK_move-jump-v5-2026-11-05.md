# 新跳跃和二段跳预览（2026-11-05）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`**，也不要用 computer-use。工作目录是 `assets/characters/elias_final/source/final_move/`。主程已选定候选和方案，这一轮只出预览。
>
> **续做说明：** 上一次运行因额度中断，`fix4/` 里已有 L1–L3 的部分结果，可以检查后沿用或重做。**不要开子代理，不要用 computer-use 或浏览器，全部自己在这个进程里完成。** 背后武器放置不要穷举大范围搜索，按第 2 节的规则算，失败再微调。
>
> **范围上限：** 复用 `compose_move.py`、`tone_correct.py`、`make_move_previews.py` 的现有流程和 `--fix3` 入口的做法。不写新管线，不改色调算法，不动 `fix3/frames/` 的攻击帧和 `fix3/vfx/`。物理参数不改。

## 1. 新帧

来源（5 帧都用）：

| 编号 | 文件 | 第几个姿势 |
|---|---|---|
| L1–L5 | `v5/raw/leap_arc_body_c2.png` | 1–5：起跳拉伸、上升抬膝、顶点收腿、下落探腿、将落地 |
| D1–D5 | `v5/raw/dj_kick_body_c2.png` | 1–5：收腿、双腿下蹬、全身拉伸、回收、收拢 |

`j1`（下蹲）、`j6`（落地）保持现有帧。`j3`、`j4`、`j5`、`d1`、`d3` 不再使用。

每帧走现有流程：连通域切分、按头部校正比例、标头部/肩/胯/脚踝、120 px 采样、`tone_correct` 全部材质修正（含头发、围巾精确匹配、深色衣物上限）。输出放 `fix4/frames/`。

## 2. 背后武器

用 `back_tool_pixel.png` 原像素，不旋转，在身体后面。规则：

1. 以头发质心为基准，`idle` 的“武器左上角减头发质心”偏移是 `(-21.1, +2.1)`。
2. 这个偏移绕头发质心旋转 θ，θ 是躯干前倾角，限制在 0–20°。
3. 向左滑动，直到可见像素不少于 100，最多滑 4 px。
4. 保留 `place_back_tool` 的断言：截断端被身体盖住、可见部分连通、下半部重叠不少于 6 px。过不了时只对这一帧微调，x、y 各不超过 ±3 px，写进 `fix4/back_track.json` 和报告。

## 3. 空中身高

沿用 `pose_origin` 的方法：让骨盆保持在物理弧线上。基准取 L1 的胯部（上移 0）。算出 L2–L5、D1–D5 的上移量，写进 `fix4/pose-origin.json`。

`L5` 是将落地，上移量如果让脚底离地超过 12 px，就限制到 12 px 并在报告里说明。

## 4. 时序和切换

预览按下面的逻辑模拟，tick 级别，物理用实际游戏的数值：`gravity 2522.725`、`jump_speed 730.44`、`double_jump_speed 595.51`、`apex_gravity_scale 0.5`、`apex_hang_speed 100`。写清你用的积分方式。

| 片段 | 帧（tick） | 切出条件 |
|---|---|---|
| `jump_takeoff` | j1 2、L1 3 | 播完进 `jump_rise` |
| `jump_rise` | L2（保持） | `vy >= -100` 进 `jump_apex` |
| `jump_apex` | L3（保持） | `vy >= 100` 进 `jump_fall` |
| `jump_fall` | L4 6、L5（保持） | 落地 |
| `jump_fall_long` | L5（保持） | 落地 |
| `jump_land` | j6 5 | 播完进 `idle` |
| `double_jump` | D1 2、D2 3、D3 3、D4 2、D5 2 | 这 12 tick 不被速度切换打断，只有落地或受击能打断 |
| `double_jump_rise` | D5（保持） | `vy >= -100` 进 `double_jump_apex` |
| `double_jump_apex` | D5（保持） | `vy >= 100` 进 `jump_fall` |

二段跳在第一段跳的顶点附近触发。预览里画一个二段跳粒子占位标记，放在 D2 第 1 tick，用来确认时机。

如果实际算出的 `jump_rise`、`jump_apex` 时长明显偏离主方案（上升约 12、顶点约 10、总空中约 40 tick），把算出的数字写进报告，不要改物理去凑。

## 5. 输出

放在 `fix4/`：

- `jump_preview.gif`、`jump_preview_slow4.gif`、`double_jump_preview.gif`、`double_jump_preview_slow4.gif`：地面线固定，人物按物理弧线移动，头尾接 `idle`，慢放版标帧名和 tick；
- `pose-sheet.png`：`idle` 和 10 帧新姿势并排，放大 4 倍，带背后武器；
- `arc-strip.png`：跳跃和二段跳各一条，把关键帧按实际高度画在同一张图上；
- `timing.json`：每个 tick 的高度、`vy`、片段、帧；
- `report.md`（中文）。

检查：10 帧色调验收和之前相同（五类材质偏差不超过 4，暖棕头发不超过 4，围巾逐色占比），头部比例误差不超过 2%，人物不能换人或换服装。逐帧打开看 `pose-sheet.png` 和 `arc-strip.png`，确认从起跳到落地同一条腿在前，二段跳的下蹬看得清，武器贴着后颈。

报告写：各片段实际 tick、上移量、武器位置、仍不理想的帧。做完就停。
