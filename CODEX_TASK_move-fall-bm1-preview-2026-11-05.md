# 第二击起手修正和下落手臂预览（2026-11-05）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/final_move/`，所有输出放 `fix11/`。这一轮只出预览，不接入游戏。
>
> **范围上限：** 在 `fix10/build_fix10.py` 的基础上加 `fix11/build_fix11.py`，只改下面三件事，其他帧、时序、参数全部沿用 `fix10`，字节不变。不写新管线。`fix10` 的输出不动。图已选定，不要重新挑。

主程反馈：第一击接第二击插入中间帧后出现问题；下落时手臂不要一前一后，双臂横摆在身侧。

原因已查明：第二击是水平横砍，`bm1` 却把武器指向头顶，人也站直，武器路线从腰后窜到头顶再落回身前。`bm2` 同样把武器甩到正下方，也偏离水平路线。

## 1. 第二击的水平路线

- **新 bm1：** 身体来源 `v13/raw/bm1b_body_c1.png`。走完整流程，替换 `fix10` 的 bm1。握点标在新身体拳心。
- **bm1 武器：** 角度 -30，`length_scale` 0.55，`width_scale` 1.0，layer front。表示武器水平扫向镜头，所以变短。
- **bm2 武器：** 身体不变，角度改为 150，`length_scale` 0.55，`width_scale` 1.0，layer front。表示水平扫过腹前回到身后。
- 验收：`b2 → bm1 → b3`、`b5 → bm2 → b6` 的刀尖 y 变化都不超过 25 px。

## 2. 电弧

- `SWINGS['attack_2']` 改回 `{b3, b4, b5}`。`bm1`、`bm2` 不产生电弧，避免路径插值绕过头顶。
- 三击统一：`hold` 和 `recovery` 帧的电弧只显示前 4 tick，之后这些 tick 全透明。定格时不能留下静止的残留电弧。

## 3. 下落帧

- 来源 `v13/raw/fall_body_c1.png`，两个姿势记作 F1、F2，分别替换 L4、L5。走完整流程：切分、头部比例对齐 L3（±3%）、120 px 采样、`tone_correct` 全部修正。画布 200×175，pivot `(100,158)`。手臂不要被画布裁掉。
- 背后武器：头发质心加 `(-21,-8)`，连接断言保留，过不了最多偏 ±3 px。
- 空中身高：按 `pose_origin` 方法算 F1、F2 的上移量，对齐基准胯高。
- 时序不变：`jump_fall` 是 F1 6、F2 保持；`jump_fall_long` 是 F2。二段跳翻滚后也接 F1、F2。

## 4. 输出

放在 `fix11/`。GIF 放大 2 倍、最近邻、深灰背景，顶部标签用英文：

- `combo_compare.gif`、`combo_compare_slow4.gif`：两列 `NOW`（当前游戏）、`NEW`，完整三连击；
- `attack2_ticks.png`：第二击起手到 `b6` 的逐 tick 图，带电弧；
- `jump_compare.gif`、`jump_compare_slow4.gif`：两列，原地跳到落地；
- `dj_final.gif`、`dj_final_slow4.gif`：跑跳接翻滚到落地；
- `fall-sheet.png`：L3、F1、F2、j6 放大 3 倍并排；
- `frames/`、`timing.json`、`report.md`（中文）。

## 5. 检查

逐帧打开看：武器方向连续，手和武器不脱开，人物不闪现，定格时没有残留电弧，下落手臂完整。报告写刀尖 y 变化、F1/F2 的武器位置和上移量、L3→F1 和 F2→j6 的轮廓切换、仍不理想的帧。确认 `game/` 所有文件哈希不变。不要声称手感已确认。做完就停。
