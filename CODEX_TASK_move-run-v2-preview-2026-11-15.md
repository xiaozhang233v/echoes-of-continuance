# 新跑步循环合成预览（2026-11-15）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/`，所有输出放 `final_move/fix20/`。这一轮只出预览。
>
> **范围上限：** 在 `final_move/fix18/build_fix18.py`（跑步源分辨率处理、`head_path.py` 的 `warp_body`、采样、材质、`tone_correct`、背后武器）的基础上加 `final_move/fix20/build_fix20.py`。只换 `run` 片段的画面，其他帧和片段沿用 `fix18`，字节不变。不写新管线。图已选定，不要重新挑。

主程决定重做整个跑步循环：先在人体模型上设计了均匀的跑步动作（`final_move/run_v2/run_mannequin.py`，16 个姿势），再按模型生成了角色图。

## 1. 来源

- `final_move/v32/raw/runK1_body_c1.png`：从左到右 8 个姿势，记作 R1–R8（第一步）。
- `final_move/v32/raw/runK2_body_c1.png`：从左到右 8 个姿势，记作 R9–R16（第二步）。
- 对应模型姿势：`final_move/run_v2/guide_row1.png`、`guide_row2.png`，可用 `run_mannequin.pose(i/16)` 取每个姿势的关节坐标。

## 2. 合成

- 画布、pivot、地面线和现在的 `run` 条图相同（228×135）。
- 头部比例：16 张统一对齐到现在 `run` 的头部大小（±2%）。
- 水平对位：16 张的胯部 x 固定在同一位置。
- 背后武器：头发质心加 `(-21,-8)`，连接断言保留，最多偏 ±3 px；过不了就裁掉外露的截断端。
- 材质：工作服归“深色衣裤”，只有皮革部件归“皮带和绑腿棕色”，再跑 `tone_correct`。验收：16 张的平均亮度彼此相差不超过 4。
- 头部：用 `warp_body` 让头部落在每步一次的平滑起伏上，y(t) = 均值 + A·cos(4πt/48)，A ≤ 1.5 px，相位让最低点落在支撑腿中段；x 漂移 ≤ 1 px。

## 3. 时序

`run`：R1–R16 各 3 tick，共 48 tick，循环。`footstep` 事件保持 tick 0 和 24；如果实际触地帧不是 R1、R9，就改到实际触地帧的起始 tick，写进报告。`vx`、`dx`、跑步尘土特效条图不变。`run_start`、`run_stop` 不动。

## 4. 验收

- **膝盖：** 逐帧追踪两只膝盖护垫中心（亮色、低饱和、在身体下半部的连通块），16 帧循环里每只护垫相邻帧位移不超过 8 px（每帧 3 tick），被遮挡的帧不算。列出位置表。
- **手：** 相邻帧两只拳头位置变化不超过 10 px。
- **头：** 和目标曲线相差 ≤ 0.5 px。
- **支撑脚：** 量支撑脚在画布内每帧向后移动的距离，和跑步速度对应的每帧位移（约 18.4 art px）对比，只报告，不算失败。
- 确认 `game/` 所有文件哈希不变。

## 5. 输出

放在 `final_move/fix20/`：

- `run_compare.gif`、`run_compare_slow4.gif`：两列 `NOW`（当前游戏）、`NEW`，原地跑 2 个循环，头顶压一条水平参考线；
- `run_start_stop.gif`：用新循环衔接现有 `run_start`、`run_stop` 的起步、跑几步、急停；
- 常速 GIF 每 2 tick 一帧、30/40 ms 交替、循环前停 0.5 秒；
- `run-sheet.png`：16 帧放大 3 倍，每帧下面配对应的模型姿势；
- `knee-track.png`、`run-head-path.png`：新旧轨迹对比；
- `frames/`、`timing.json`、`report.md`（中文）。

逐帧打开看。报告写所有实测值、`run_start→run`、`run→run_stop` 衔接是否有跳变、仍不理想的帧。不要声称手感已确认。做完就停。
