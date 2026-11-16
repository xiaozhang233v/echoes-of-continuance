# 跳跃最终预览：收小腿部幅度（2026-11-05）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/final_move/`，输出放 `fix6/`。
>
> **范围上限：** 沿用 `compose_move.py --fix4`、`make_move_previews.py --fix4` 的做法，加 `--fix6` 入口。不写新管线，不改物理、时序和色调算法。

主程已选定 `fix4` 的跳跃，只要求收小腿部前后幅度，让不按方向键的原地跳也自然。

## 帧

| 编号 | 来源 |
|---|---|
| L1–L5 | `v9/raw/leap_narrow_body_c2.png` 第 1–5 个姿势，替换 `fix4` 的 L1–L5 |
| j1、j6 | 现有帧 |
| D1、D2、D4、D5 | 直接复用 `fix4/frames/` |
| D3 | 直接复用 `fix5/frames/D3` |

L1–L5 走完整流程：切分、头部比例、标点、120 px 采样、`tone_correct` 全部修正。

**背后武器：** 这一行上半身和 `fix4` 基本相同，先用 `fix4/back_track.json` 里同编号帧的位置。过不了连接断言时才在 ±3 px 内微调，写进 `fix6/back_track.json`。L4、L5 的可见像素不少于 50 即可。

**空中身高：** 按 `pose_origin` 方法重算 L2–L5，基准同 `fix4`。

## 时序

和 `fix4` 完全相同：`jump_takeoff` j1 2、L1 3；`jump_rise` L2 保持到 `vy >= -100`；`jump_apex` L3 保持到 `vy >= 100`；`jump_fall` L4 6、L5 保持；`jump_land` j6 5。二段跳 D1 2、D2 3、D3 3、D4 2、D5 2，这 12 tick 不被打断，之后 D5 保持到 `vy >= 100`，再接 L4、L5。

## 输出

放在 `fix6/`：

- `stand_jump.gif`、`stand_jump_slow4.gif`：**原地跳，水平不动**；
- `run_jump.gif`、`run_jump_slow4.gif`：跑跳，人物向右移动；
- `double_jump.gif`、`double_jump_slow4.gif`：跑跳接二段跳；
- `pose-sheet.png`、`timing.json`、`report.md`（中文）。

检查同 `fix4`：色调、头部比例、武器连接。逐帧打开看，确认原地跳看着自然。报告写实际 tick、武器位置、仍不理想的帧。做完就停。
