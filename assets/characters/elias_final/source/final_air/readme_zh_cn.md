# 空中新增图（2026-10-14）

依据 [手感调整 spec](../../../../../design/quick-specs/elias-motion-feel-tweak-2026-10-14.md) 第 5 条，给空中补的 4 张图。v6 原图一张没改。

| 图 | 用在 | 怎么来的 |
|---|---|---|
| `jump_1b` | `jump_rise` 第 2 帧 | `jump_1` 的围巾飘动变体：上升时尾巴略往下压 |
| `jump_3b` | `jump_fall` 第 2 帧 | `jump_3` 的围巾飘动变体：下落时尾巴往上飘 |
| `fall_long_0` | `jump_fall_long` 第 1 帧 | 新姿势：长距离下落，双臂上扬保持平衡，屈膝准备落地，围巾往上冲 |
| `fall_long_1` | `jump_fall_long` 第 2 帧 | `fall_long_0` 的围巾飘动变体：尾巴呈 S 形，末端甩向后方 |

## 做法

1. **生成：** sprite-gen `gen --provider codex`，以高清原画为参考（`../v2_stowed/frames/jump/frame-1.png`、`frame-3.png`，长下落另加关键帧 A），洋红抠底。提示词在 `prompts/`，原图在 `raw/`（`*.raw.png` 是抠底前的原图），生成报告在 `reports/`。共 4 次生成。
2. **缩放：** codex 画得比原画大，先按人物高度缩到和参考图相近，再用关键帧 A 的头部模板量比例，按"新图头部 / 参考图头部 × jump 行比例 0.467"换算（`scales.json`）。`fall_long_1` 是 `fall_long_0` 的重画，直接沿用它的比例。
3. **像素化：** 与 v6 同一套方法和同一个 29 色调色板（`pal_v6.png`，由 `build_all.py` 的做法重建，可以逐像素还原 5 张 jump 原图）。
4. **飘动变体只换围巾尾巴：** 在参考图的尾巴区域内整块换成新图的尾巴；新尾巴只能长到参考图原本空白的地方，最后补 1 像素描边。区域之外与参考图逐像素相同（`report.json` 的 `changed_outside_zone` 都是 0）。

输出在 `px/`，`../export_godot.py` 通过 `../retime_final.py` 读取。

## 重新运行

在 `source/` 目录：

```bash
python final_air/air.py jump_1b jump_3b fall_long_0 fall_long_1
```

只重做像素化和合成，不会重新生成。重新生成要用 codex，每张都消耗 ChatGPT 出图额度。
