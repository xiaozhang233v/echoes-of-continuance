# 原地跳和二段跳中间帧预览（2026-11-05）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/final_move/`，输出放 `fix5/`。
>
> **范围上限：** 沿用 `compose_move.py --fix4`、`make_move_previews.py --fix4` 的做法，加 `--fix5` 入口即可。`fix4/frames/` 里的 L1–L5、D1、D2、D4、D5 直接复用，不重算。不写新管线，物理参数不改。

## 1. 新帧

| 编号 | 文件 | 姿势 |
|---|---|---|
| S1–S6 | `v6/raw/stand_jump_body_c2.png` | 1–6：下蹲、蹬起、收膝上升、顶点、下落、落地下蹲 |
| D3 | `v6/raw/dj_mid_body_c1.png` | **只取第 2 个姿势**，替换旧 D3 |

流程和 `fix4` 相同：切分、头部比例、标点、120 px 采样、`tone_correct` 全部修正。

**背后武器：** 按 `fix4` 任务第 2 节的头发规则放，连接断言全部保留。可见像素目标 100，围巾挡住时不少于 50 即可。过不了就在 ±6 px 内微调，写进 `fix5/back_track.json`。

**空中身高：** 沿用 `pose_origin` 方法，原地跳以 S2 的胯部为 0，S1、S6 贴地不上移。新 D3 用 `fix4` 的 L1 基准。

## 2. 时序

物理和积分方法同 `fix4`。

原地跳片段（水平速度为 0 时使用）：

| 片段 | 帧（tick） | 切出条件 |
|---|---|---|
| 起跳 | S1 2、S2 3 | 播完进上升 |
| 上升 | S3（保持） | `vy >= -100` 进顶点 |
| 顶点 | S4（保持） | `vy >= 100` 进下落 |
| 下落 | S5（保持） | 落地 |
| 落地 | S6 5 | 播完进 `idle` |

二段跳片段不变：D1 2、D2 3、D3 3、D4 2、D5 2，这 12 tick 不被打断。原地起跳后接二段跳，之后下落用 S5 和 S6；跑跳后接二段跳，下落用 L4、L5 和 j6。

## 3. 输出

放在 `fix5/`：

- `stand_jump.gif`、`stand_jump_slow4.gif`：原地跳；
- `stand_double_jump.gif`、`stand_double_jump_slow4.gif`：原地起跳加二段跳；
- `run_double_jump.gif`、`run_double_jump_slow4.gif`：跑跳加二段跳，人物向右移动；
- `pose-sheet.png`：`idle`、S1–S6、D1–D5 并排，放大 4 倍；
- `timing.json`、`report.md`（中文）。

检查同 `fix4`：色调、头部比例、武器连接。逐帧打开看，确认原地跳双腿始终并在身下，没有前后错开。

报告写各片段实际 tick、武器位置、仍不理想的帧。做完就停。
