# 三段攻击：尺寸和形状一致性（第一步，只量不改图）（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不改 `game/` 下任何文件，不覆盖现有素材。主程已确认动作。这一步先量清楚差多少，并做人物整体比例校正，武器不动。设计见 `docs/superpowers/specs/2026-11-04-elias-three-hit-attack-design.md`。
>
> **范围上限：** 一个脚本加一份报告，不加框架。sprite-gen 在 `output/tools/sprite-gen`，脚本优先复用现有的 `pix_rows.py`、`scale_final_v3.json`、`fixscale_final.py` 的头部模板做法。

## 选定的原画

目录 `assets/characters/elias_final/source/final_combo/`：

| 行 | 文件 | 用哪几帧 |
|---|---|---|
| 第 1 击 | `rows/raw/combo_a_c2.png` | 1–6 |
| 第 2 击 | `rows/raw/combo_b_c2.png` | 2–6（第 1 帧与第 1 击末帧同姿势，不用） |
| 过渡 | `rows/raw/combo_t_c2.png` | 2–4 |
| 第 3 击 | `rows/raw/combo_c_c2.png` | 2–6（过渡第 4 帧代替第 1 帧） |

每行背景是品红 `#FF00FF`。姿势之间在 x 方向有重叠，要用连通域切分，不能等宽切。去背时注意不要吃掉青色灯带。

## 目标

主程要求：人物和武器的大小、形状在动作中不能变。参考基准是现有的 `idle_armed` 和 `stow`（`game/assets/characters/elias/sprites/`，120 px）以及原画 `assets/characters/elias_final/design/identity/key_A_cut.png`、`design/keys/S2_arc_cutter.png`。

## 第一步要做的

写 `final_combo/normalize_combo.py`：

1. 切出上表 19 帧。
2. 对每帧测量（高清原画像素，并换算成 120 px 美术像素）：
   - 头部：高度和宽度（用头部模板匹配）；
   - 身体：肩到胯的长度、靴子长度；
   - 武器：端盖到 C 形刀头顶端的总长、圆形轮毂直径、刀头厚度、握柄长度；
   - 这一帧武器是否透视缩短（第 2 击第 2–5 帧等）。透视帧单独标记，只比较轮毂和可见厚度，不比较总长。
3. 只做一种校正：每帧一个统一缩放系数，让头部大小与 `idle_armed` 一致（目标误差 ±2%）。不做非等比缩放。
4. 校正后再测一遍。

## 输出

- `final_combo/combo_scale.json`：每帧的系数。
- `final_combo/normalized/`：校正后的高清帧。
- `final_combo/consistency-report.md`（中文）：逐帧表格，列校正前后的头部、身体和武器数值，和基准的偏差百分比，超过下列容差的标红：

| 项 | 容差 |
|---|---|
| 头部 | ±3% |
| 肩到胯、靴长 | ±6% |
| 武器总长（非透视帧） | ±5% |
| 轮毂直径 | ±5% |
| 刀头厚度 | ±8% |

- 明确列出：校正后仍超差的帧、差多少、是什么超差，以及建议（缩放武器局部，还是这一帧要重出）。不要自己改武器，也不要出图。
- `final_combo/consistency-sheet.png`：19 帧缩放到 120 px 身高下排在一起，每帧叠一条人物身高基准线和头顶线，第一列放 `idle_armed` 作对照。再做一张只有武器的并排图 `consistency-weapon.png`，把各帧武器按轮毂中心对齐后放在一起。

打开这两张图确认。

## 汇报

用中文汇报：总体结论、最差的 5 帧、建议怎么处理。做完就停。
