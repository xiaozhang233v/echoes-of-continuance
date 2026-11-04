# 第 1、2 击末尾缓冲帧（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不改 `game/`。只改 `assets/characters/elias_final/source/final_combo/` 下的合成脚本和 `tool_track.json`。

主程要求：第 1、2 击末尾的停留不能完全静止，否则像动作没做完。把静止停留换成有缓冲的 4 帧。

## 新增帧

| 来源 | 取用 | 帧名 |
|---|---|---|
| `hold/raw/combo_ahold_body_c1.png` | 第 2、3、4 个姿势（连通域从左到右） | `h1a`、`h1b`、`h1c` |
| `hold/raw/combo_bhold_body_c1.png` | 第 2、3、4 个姿势 | `h2a`、`h2b`、`h2c` |

每帧做头部校正，脚底和前一帧对齐（前脚位置不动，脚不能滑）。

## 武器

用同一张母版，`length_scale`、`width_scale` 都是 1.0。

- `h1a`–`h1c`：`layer = behind`，握点沿用 a6 的估计位置并跟随身体。角度相对 a6：`h1a` 多转 6°，`h1b` 多转 2°，`h1c` 与 a6 相同。
- `h2a`–`h2c`：`layer = front`，握点对准拳心。角度相对 b6：`h2a` 向后多转 8°，`h2b` 多转 3°，`h2c` 向上抬 8°，朝 t2 的方向走。

## 时序

序列改为：a1–a5 不变，然后 `a6 3、h1a 5、h1b 4、h1c 4`，b2–b5 不变，然后 `b6 3、h2a 5、h2b 4、h2c 4`，t2–c6 不变。整套 98 tick。

## 输出

更新 `composed/`、`composed-sheet.png`、`combo_fixed.gif`（覆盖）、`combo_fixed_slow8.gif`（覆盖）。原 19 帧的像素不得改变，写断言。打开确认停留段在动：围巾在飘、身体下沉再回来，且 h1c → b2、h2c → t2 接得上。中文汇报，做完就停。
