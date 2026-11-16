# 二段跳对比与第一击中间帧预览（2026-11-05）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/final_move/`，所有输出放 `fix9/`。这一轮只出预览，不接入游戏。
>
> **范围上限：** 最简单能跑通的做法。复用 `compose_move.py`、`tone_correct.py`、`vfx_combo.py`、`vfx_airflow.py`、`fix8/build_previews.py` 和 `final_combo/` 里的放置函数，只加一个 `fix9/build_fix9.py`。不写新管线，不加新特效，不改任何已有帧和物理。图已经生成并由主程序选定，下面的编号就是最终来源，不要重新挑。

主程试玩反馈两条：

1. 二段跳像在空中“蛄蛹”。已量到：身高 90→122→113→105→86 px，全在 12 tick 内；D1→D2 脚向下跳 18 px，同时身体在上升。
2. 第一击没有“从一侧到另一侧”的感觉。已量到：a2→a3 武器转 177°、刀尖跳 88 px；a4→a5 转 130°、刀尖跳 105 px，都只隔一帧。

## 1. 二段跳方案 A：不重画，只改时序和身体位置

原型在 `fix9/proto_a_reference.py`，已确认方向可行，按它实现：

- 帧序（tick）：`D1 1, D3 1, D2 5, D3 5, D4 3, D5 1`，共 16 tick。之后 D5 保持到 `vy >= 100`，再接 L4 6、L5。
- 这 16 tick 里，身体位置不再把胯部钉在物理位置上。设 `p(t)` 为物理胯部高度，每帧头到胯距离 `a`、胯到脚距离 `b`（从帧的不透明范围和 `pose-origin.json` 的胯部计算），上一 tick 脚高 `foot_prev`、头高 `head_prev`：
  `s(t) = max(p(t), foot_prev + b, head_prev - a)`。这样头和脚的世界高度都只升不降：先脚踩住、身体向上伸，再把腿收上来。
- 16 tick 后，`s - p` 每 tick 减 1 px，归零后完全跟物理。

## 2. 二段跳方案 B：空中前翻一圈

- 来源：`v11/raw/flip_body_c1.png`，从左到右 8 个姿势，记作 R1–R8。走完整流程：切分、头部比例对齐 L3（±3%）、120 px 采样、`tone_correct` 全部修正，和 L、D 帧相同。画布 200×175，pivot `(100,158)`。
- 位置：R1–R8 的身体质心（不含围巾）对齐 `pose-origin.json` 的基准胯高，并固定 x。一圈里身体中心走平滑的物理轨迹，不抖。
- 时序：`R1 2, R2 2, R3 2, R4 2, R5 2, R6 2, R7 3, R8 3`，共 18 tick。之后 D5 保持到 `vy >= 100`，再接 L4 6、L5。
- 背后武器跟身体一起转：R1–R8 的旋转角 θ 依次是 45、90、135、180、225、270、315、360 度（顺时针）。武器 = 直立时的背后武器，绕头发质心把固定偏移 `(-21,-8)` 和武器一起转 θ。用 `final_combo/tool_master.png` 同一段高清图旋转后再下采样，不要直接旋转 `back_tool_pixel.png` 的像素。放在身体后层，截断端被身体盖住。对不上时最多偏 ±3 px，写进报告。
- 手不做额外设计，就用来源里的样子。

A、B 的云团都用 `fix8/vfx/` 现成条图，位置规则和现在相同：二段跳第 2 tick 的脚底世界位置，留在原地。B 用当前版同一 tick 的脚底位置，保证三列对比一致。

## 3. 第一击中间帧

来源：`v11/raw/amid_body_c1.png`，3 个姿势，记作 m1、m2、m3。走和其他 `combo_*` 相同的流程：切分、`body_calibration` 头部比例、手部标注、放武器、采样、`tone_correct`，再按 `fix3` 的常数偏移（x +22）对齐。画布 304×151，pivot `(152,149)`。

| 帧 | 武器角度（顺时针，0 指向右） | layer |
|---|---|---|
| a2（现有） | -140 | front |
| **m1** | -85 | front |
| **m2** | -20 | front |
| a3（现有） | 37 | front |
| a4（现有） | 38 | front |
| **m3** | 100 | front |
| a5（现有） | 168 | behind |

- 握点在新身体的拳心上手工标注，写进 `fix9/tool_track_m.json`。不要改 `final_combo/tool_track.json`。
- 脚：m1、m2 的后脚 x、脚底线和 a3 相同，m3 和 a4 相同。头部中心落在前后两帧之间，偏差不超过 2 px。胯部相邻帧 x 变化不超过 6 px，写成检查。
- 其他帧字节不变。

新时序（总 31 tick，`hit` tick 9、时长 4，全部不变）：

| 帧 | 旧 tick | 新 tick | phase |
|---|---|---|---|
| a1 | 4 | 2 | startup |
| a2 | 2 | 2 | startup |
| m1 | — | 2 | startup |
| m2 | — | 1 | startup |
| a3 | 3 | 2 | startup |
| a4 | 4 | 2 | active |
| m3 | — | 2 | active |
| a5 | 3 | 3 | recovery |
| a6 | 3 | 3 | recovery |
| h1a | 7 | 7 | hold |
| c6 | 5 | 5 | recovery |

前冲总量保持 12 art px，在 a2、m1、m2、a3 这 7 tick 里匀速分配。

**电弧：** 用 `vfx_combo.py` 重新生成第一击的条图到 `fix9/vfx/`，`SWINGS['attack_1']` 改为 `{m1, m2, a3, a4, m3, a5}`，算法和参数不变。电弧路径必须沿真实武器轨迹，从身后经头顶到身前，再经身下到身后。第 2、3 击条图不动。

## 4. 输出

放在 `fix9/`。所有 GIF 都放大 2 倍、最近邻、深灰背景，顶部标签用英文：

- `dj_compare.gif`、`dj_compare_slow4.gif`：三列 `NOW`、`A timing`、`B flip`，原地起跳到顶点后接二段跳，一直到落地，带云团，物理完全相同；
- `dj_compare_run.gif`、`dj_compare_run_slow4.gif`：同样三列，人物向右移动，每列各自有地面刻度；
- `attack_compare.gif`、`attack_compare_slow4.gif`、`attack_compare_slow8.gif`：两列 `NOW`、`NEW`，第一击带电弧；
- `attack_tip_track.png`：新旧两条刀尖轨迹叠在第一击身体上，标出每帧刀尖；
- `flip-sheet.png`：R1–R8 放大 3 倍；`attack-sheet.png`：第一击全部帧放大 2 倍；
- `frames/`（R1–R8、combo_m1–m3）、`timing.json`、`report.md`（中文）。

## 5. 检查

逐帧打开看，确认：武器方向连续、没有手和武器脱开；翻滚时武器不离开身体；人物不左右闪现。

`report.md` 写：各方案实际 tick、A 的逐 tick 头高和脚高、武器微调、电弧路径、仍不理想的帧。确认 `game/` 所有文件哈希不变。不要声称手感已确认。做完就停。
