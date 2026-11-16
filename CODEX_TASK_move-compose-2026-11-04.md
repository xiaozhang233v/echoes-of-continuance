# 跑停和跳跃：合成预览（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不改 `game/`。只在 `assets/characters/elias_final/source/final_move/` 下工作，复用 `final_combo/normalize_combo.py`、`compose_combo.py` 和 `build_all.py --combo-only` 的做法。这一步只做预览，不接入游戏。

主程反馈：起跑和刹停幅度太大、腿不该前伸；跳跃腿先后甩再前甩；二段跳后腿在空中乱晃。

## 选定的原画（`body/raw/`，无武器）

| 片段 | 文件 | 帧 |
|---|---|---|
| 起跑 | `run_start_body_c1.png` | `rs1 rs2 rs3` |
| 刹停 | `run_stop_body_c2.png` | `st1 st2 st3` |
| 跳跃 | `jump_body_c2.png` | `j1 下蹲、j2 离地、j3 上升、j4 顶点、j5 下落、j6 落地` |
| 二段跳 | `double_jump_body_c2.png` | `d1 上升、d2 收腿、d3 展开、d4 顶点` |

连通域切分。逐帧头部校正到 `idle` 大小（用现有头模板），脚底对齐。

## 背上的武器

这些帧里 Elias 背着 Arc Cutter。不要让它变样：

- 从 `assets/characters/elias_final/design/identity/S1_idle_cut.png` 切出背上武器露出的部分，存 `back_tool.png`，透明背景。切的时候用手工掩膜，只保留武器，不带衣服和围巾。
- 全部帧只用这一张，`layer = behind`（在身体和围巾后面），挂点在肩胛位置，跟随躯干平移和小幅旋转（跟躯干倾角一致，不超过 ±15°），不缩放。挂点写进 `back_track.json`，可手调。
- 大小必须和现有 `idle`、`run` 里背着的武器一致。

## 头部和身体连续

- 地面段（`rs*`、`st*`、`j1`、`j6`）用 `head_path` 的做法让头高平滑，`|dy|` 不超过 5 美术像素，脚底不动。
- 空中帧（`j2–j5`、`d1–d4`）腿的姿势不要变。腿部角度保持原画。

## 像素化预览

按 `build_all.py --combo-only` 的做法像素化到 120 px（同调色板、同描边、清掉品红残边），输出到 `pixel/`。预览全部用像素帧，和实际游戏一致。

用现有 `game/assets/characters/elias/sprites/` 的 `idle`、`run` 条图和新帧拼预览，背景 `#262A32`，放大 2 倍，不用引擎：

| GIF | 序列 |
|---|---|
| `run_stop_preview.gif` | `idle` 12 tick → `rs1 3、rs2 3、rs3 3` → `run` 一个循环 → `st1 2、st2 2、st3 2` → `idle` 12 tick |
| `jump_preview.gif` | `idle` → `j1 3、j2 2、j3 16、j4 9、j5 12、j6 4` → `idle`，身体按真实跳跃抛物线移动（满跳 41 tick，峰值 114 px，起跳 730 px/s，重力 2522） |
| `double_jump_preview.gif` | 同上起跳，上升到接近顶点时接 `d2 3、d3 3、d4 9`，再 `j5 16、j6 4` |

每个 GIF 再出 4 倍慢放版。再出 `move-sheet.png`：全部 16 帧排一起，第一列 `idle` 对照。

## 检查

打开确认：起跑和刹停时前脚不超过髋部前方太远；跳跃全程同一条腿在前；背上武器大小不变、没有穿到身体前面；`rs3 → run`、`run → st1` 没有明显跳变。

用中文汇报：选用情况、挂点、头部处理、最不自然的 3 帧。做完就停。
