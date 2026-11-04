# 弹开动作合成预览（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不改 `game/`。只在 `assets/characters/elias_final/source/final_combo/` 下工作，复用 `compose_combo.py` 的母版合成和头部校正。这一步只做高清合成预览。三连击的 21 帧不得改动。

## 输入

`deflect/raw/deflect_body_c2.png` 的 5 个姿势（连通域从左到右）：`d1`–`d5`。

Elias 打中重装犬的盾被弹回：撞击、武器被震起、后撤一步、卸力、回到持武。

## 要求

- 同一张 `tool_master.png`，总长 46 px，`length_scale`、`width_scale` 都是 1.0，握点对准拳心，`layer = front`，拳头盖在握柄上。
- 武器角度：

| 帧 | 武器 |
|---|---|
| d1 | 水平朝前 |
| d2 | 被震起，指向后上方约 120° |
| d3 | 仍在肩后，约 150°，略降 |
| d4 | 收到身前，朝前下方 |
| d5 | 与 `idle_armed` 接近：低位朝前下方 |

- 头部校正同三连击；用 `head_path` 的做法让头部走一条平滑路线：撞击时略前，弹回时后仰抬高，卸力时最低，回到待机高度，没有来回抖动。`|dy|` 不超过 5。
- 后脚位置不滑；d3 是向后退一步，允许前脚和整体后移，总后退约 11 美术像素，写进数据。
- 时序：`d1 2、d2 3、d3 3、d4 4、d5 4`，共 16 tick，和现有 `deflect` 片段一致。

## 输出

`deflect/composed/`、`deflect/deflect-sheet.png`（第一列放 `idle_armed`）、`deflect/deflect.gif`、`deflect/deflect_slow8.gif`（循环前放 d1 前的 `attack` 姿势不需要）。打开确认武器大小一致、手握着、没有反关节。

中文汇报，做完就停。
