# 取消张臂下落、稳住跑步头部的预览（2026-11-15）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/`，所有输出放 `final_move/fix18/`。这一轮只出预览。
>
> **范围上限：** 在 `final_move/fix17/build_fix17.py` 的基础上加 `final_move/fix18/build_fix18.py`，只改下面两件事，其他帧和时序沿用 `fix17`，字节不变。不写新管线。头部修正复用 `final_combo/head_path.py` 已有的 `warp_body` 做法，不另写变形算法。

主程试玩反馈：下落时双臂张开的姿势看着很怪，取消；跑步时头不稳。

## 1. 取消双臂张开的下落帧

- 不再使用 F1、F2。下落改用 `fix17` 的 ja1（从抱膝转入下落的那张，膝盖放下、拳头在身前）。
- `jump_fall`：ja1 保持，不循环（`hold_last`）。`jump_fall_long`：ja1。二段跳翻滚后、D5 之后也接 ja1。
- ja1 的 `lift` 按 `pose_origin` 方法正常算；为了减小落地下跳，上限 12 px，和旧 L5 相同，标记 `landing_cap_applied`。如果加上限后 L3→ja1 胯部每 tick 变化超过 1.5 px，就像 `fix15` 的 F1 那样在 ja1 的前 6 tick 逐 tick 烘焙斜坡。
- 报告写单跳和二段跳落地的脚底下跳量，和 `fix17` 对比。

## 2. 跑步循环的头部稳定

已量到（游戏里的 `run` 条图，48 帧各 1 tick，画布 228×135）：头顶 y 在 24–30 间不规则跳动，第 28→29 帧突然下沉 5 px 又回弹 3 px；头部中心 x 在 117.9–121.9 间漂移。

- 目标头部轨迹：每一步一次起伏，一个循环两次，y(t) = 均值 + A·cos(4πt/48)，相位对齐现有两次脚落地（`run48_0`、`run48_24` 的 footstep 事件），A 取现有平滑后幅度的一半，不超过 1.5 px；x 固定在均值。相邻帧头部变化不超过 1 px。
- 做法：用 `head_path.py` 的 `warp_body`，按帧平移上半身并相应伸缩腿段，脚底和落地脚的位置不动。找到 `run` 条图的源帧（`export_godot.py` 里 `run48_*` 的来源）在源分辨率上做，再走原来的采样和修色，不在 120 px 成品上直接挪像素。
- 验收：48 帧头部 y 与目标相差不超过 0.5 px，x 漂移不超过 1 px；脚底接地像素和改前一致；没有断肢、错位。

## 3. 输出

放在 `final_move/fix18/`：

- `jump_compare`、`dj_compare`（两列 `NOW` 当前游戏、`NEW`，原地跳和跑跳接翻滚到落地）；
- `run_compare`（两列，原地跑 2 个循环，加一条水平参考线压在头顶）；
- 常速 GIF 每 2 tick 一帧、30/40 ms 交替、循环前停 0.5 秒；另出 `_slow4`；
- `run-head-path.png`：改前改后的头部 y、x 曲线；
- `frames/`、`timing.json`、`report.md`（中文）。

逐帧打开看。确认 `game/` 所有文件哈希不变。不要声称手感已确认。做完就停。
