# 跑停和跳跃：第二版合成预览（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不改 `game/`。只在 `assets/characters/elias_final/source/final_move/` 下工作，复用 `compose_move.py`、`make_move_previews.py`、`back_tool.png`、`back_track.json` 的做法。上一版产物已存 `round1/`。起跑 `rs1–rs3` 不变。

## 新选定的原画（`v2/raw/`，无武器）

| 片段 | 文件 | 帧 |
|---|---|---|
| 刹停（滑停） | `skid_body_c1.png` | `st1 st2 st3` |
| 跳跃 | `leap_body_c1.png` | `j1 下蹲、j2 蹬地、j3 上升、j4 顶点、j5 下落、j6 落地` |
| 二段跳（前空翻） | `flip_body_c2.png` | `f1 f2 f3 f4` |

## 处理

- 头部校正、脚底对齐、像素化，都同上一版。`st1`、`j1`、`j6` 的落地帧高度用 `head_path` 做法平滑，`|dy|` 不超过 5。空中帧姿势不改。
- 空翻帧头部方向不一样，头模板不可靠：`f1`–`f3` 用 `f4` 的校正系数，整组一致，形体大小不许变。
- 背上武器同一张贴图。空翻时武器跟随身体旋转（`f1` 约 45°、`f2` 约 180°、`f3` 约 270°、`f4` 0°），在身体后面。这几帧允许超过上一版 ±15° 的限制。
- `st1` 身体后仰，武器挂点跟随。

## 预览

| GIF | 序列 |
|---|---|
| `run_stop_preview.gif` | `idle` 12 → `rs1 3、rs2 3、rs3 3` → `run` 一个循环 → `st1 4、st2 3、st3 3` → `idle` 12，刹停时身体按减速滑动约 16 px |
| `jump_preview.gif` | `idle` → `j1 3、j2 2、j3 16、j4 9、j5 12、j6 5` → `idle`，按真实抛物线（满跳 41 tick，峰值 114 px） |
| `double_jump_preview.gif` | 同样起跳，上升到接近顶点时接 `f1 2、f2 3、f3 2、f4 3`，再 `j5 16、j6 5` |

都再出 4 倍慢放。更新 `move-sheet.png`。

打开确认：像素化后 `st1` 的后仰和前脚读得清；跳跃全程同一条腿在前；空翻大小不变、身体和武器不错位；`j4 → j5`、`f4 → j5`、`j5 → j6` 接得上。

中文汇报：最不自然的 3 帧。做完就停。
