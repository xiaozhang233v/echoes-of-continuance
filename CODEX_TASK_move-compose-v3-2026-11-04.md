# 跑停和跳跃：第三版合成预览（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不改 `game/`。在 `assets/characters/elias_final/source/final_move/` 下工作，沿用第二版的合成和预览脚本。先把第二版产物存到 `round2/`。

主程反馈：刹停动作太大，跳跃手部不自然。

## 换原画

| 片段 | 文件 | 帧 |
|---|---|---|
| 刹停 | `v3/raw/stop_small_body_c2.png` | `st1 st2 st3` |
| 跳跃 | `v3/raw/leap_arms_body_c1.png` | `j1–j6` |

起跑 `rs1–rs3`、二段跳 `f1–f4` 不变。

## 修背上武器的碎片

上一版 `f1`、`j4` 等帧里，武器被身体挡掉后只露出和身体断开的小碎片。修法：逐帧检查 `back_tool` 露出的连通块，每帧只能有一块，并且必须贴着身体。

- 不满足就微调挂点（±8 美术像素内）和旋转；
- 还不行，这一帧把武器藏到身体后面完全不露，记入 `back_track.json` 的 `hidden`；
- 写断言：每帧露出的武器连通块不超过 1 个。

## 预览时序

刹停改小后时长：`st1 3、st2 2、st3 2`，身体滑动约 12 px。其他序列同第二版。

重新生成 `run_stop_preview.gif`、`jump_preview.gif`、`double_jump_preview.gif` 及 4 倍慢放，更新 `move-sheet.png`。打开确认碎片已消失、手臂自然。中文汇报，做完就停。
