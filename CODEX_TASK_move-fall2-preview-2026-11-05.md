# 下落侧平举定稿、bm1 头高和落地下跳预览（2026-11-05）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/final_move/`，所有输出放 `fix12/`。这一轮只出预览，不接入游戏。
>
> **范围上限：** 在 `fix11/build_fix11.py` 的基础上加 `fix12/build_fix12.py`，只改下面三件事，其他帧、时序、参数沿用 `fix11`，字节不变。不写新管线。`fix11` 的输出不动。

## 1. 下落帧

主程选定 `v14/raw/fall2_body_c2.png`，两个姿势记作 F1、F2，替换 `fix11` 的 F1、F2。走完整流程：切分、头部比例对齐 L3（±3%）、120 px 采样、`tone_correct` 全部修正。画布 200×175，pivot `(100,158)`。背后武器：头发质心加 `(-21,-8)`，连接断言保留，过不了最多偏 ±3 px。时序不变：`jump_fall` 是 F1 6、F2 保持；`jump_fall_long` 是 F2。

## 2. F2 上移上限

F2 的 `lift_px` 限制到不超过 12 px，和旧 L5 相同，写进 `fix12/pose-origin.json`，标记 `landing_cap_applied`。F1 按 `pose_origin` 方法正常计算。报告写单跳、二段跳落地时的脚底下跳量，和 `fix11` 对比。

## 3. bm1 头高

`bm1` 现在头顶比 `b2`、`b3` 低 11 px，只出现 1 tick。用 `final_combo` 已有的 `head_adjustment` 做法（上半身平移，腿部 `leg_scale_y` 配合）把头顶抬到和 `b3` 相差不超过 2 px。脚底线和后脚 x 不变，武器握点跟着手走。不换图。

## 4. 输出

放在 `fix12/`，规格同 `fix11`：

- `combo_compare.gif`、`combo_compare_slow4.gif`、`attack2_ticks.png`；
- `jump_compare.gif`、`jump_compare_slow4.gif`；
- `dj_final.gif`、`dj_final_slow4.gif`；
- `fall-sheet.png`：L3、F1、F2、j6 放大 3 倍并排；
- `frames/`、`timing.json`、`report.md`（中文）。

逐帧打开看，确认手臂、武器连续，`bm1` 不再下沉，报告写仍不理想的帧。确认 `game/` 所有文件哈希不变。不要声称手感已确认。做完就停。
