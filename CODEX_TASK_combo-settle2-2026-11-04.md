# 去掉缓冲帧的后两帧（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不改 `game/`。只改 `assets/characters/elias_final/source/final_combo/` 下的合成脚本和 `tool_track.json`。

主程决定：第 1、2 击新加缓冲帧的最后两帧不自然，去掉。

- 从序列中删除 `h1b`、`h1c`、`h2b`、`h2c`，并删除它们的数据和 `composed/` 里的 PNG。
- 新时序：`a6 3、h1a 7`，然后 `b6 3、h2a 7`，其余帧的 tick 不变。整套 86 tick。
- 更新 `composed-sheet.png`、`combo_fixed.gif`、`combo_fixed_slow8.gif`。
- 其余 21 帧的像素不得改变，写断言。打开确认 `h1a → b2`、`h2a → t2` 接得上。

中文汇报，做完就停。
