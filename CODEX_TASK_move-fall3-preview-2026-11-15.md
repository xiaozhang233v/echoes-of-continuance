# 下落手臂定稿预览（2026-11-15）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/final_move/`，所有输出放 `fix13/`。这一轮只出预览，不接入游戏。
>
> **范围上限：** 在 `fix12/build_fix12.py` 的基础上加 `fix13/build_fix13.py`，只替换下落帧 F1、F2，其他帧、时序、参数全部沿用 `fix12`，字节不变。不写新管线。`fix12` 的输出不动。图已由主程序选定，不要重新挑。

## 1. 下落帧

- 来源：`v29g/raw/fall17_body_c2.png`，左、右两个姿势记作 F1、F2，替换 `fix12` 的 F1、F2。
- 走完整流程：切分、头部比例对齐 L3（±3%）、120 px 采样、`tone_correct` 全部修正。画布 200×175，pivot `(100,158)`，手臂不能被画布裁掉。
- 背后武器：头发质心加 `(-21,-8)`，连接断言保留，过不了最多偏 ±3 px。
- 上移量：F1 按 `pose_origin` 方法正常计算；F2 的 `lift_px` 不超过 12 px，标记 `landing_cap_applied`，写进 `fix13/pose-origin.json`。
- 时序不变：`jump_fall` 是 F1 6、F2 保持；`jump_fall_long` 是 F2；二段跳翻滚后也接 F1、F2。

## 2. 输出

放在 `fix13/`。GIF 放大 2 倍、最近邻、深灰背景，顶部标签用英文：

- `jump_compare.gif`、`jump_compare_slow4.gif`：两列 `NOW`（当前游戏）、`NEW`，原地跳到落地；
- `dj_final.gif`、`dj_final_slow4.gif`：跑跳接翻滚到落地；
- `fall-sheet.png`：L3、F1、F2、j6 放大 3 倍并排；
- `fall-arms-zoom.png`：F1、F2 上半身放大 6 倍，确认 120 px 下两只手和左小臂还能看出来；
- `frames/`、`timing.json`、`report.md`（中文）。

## 3. 检查

逐帧打开看：手臂完整、两只拳头都在、背后武器不脱开、人物不闪现。报告写 F1/F2 的头部比例误差、武器位置、上移量、单跳和二段跳落地的脚底下跳量（和 `fix12` 对比）、L3→F1 与 F2→j6 的轮廓切换、120 px 下左手占多少像素、仍不理想的帧。确认 `game/` 所有文件哈希不变。不要声称手感已确认。做完就停。
