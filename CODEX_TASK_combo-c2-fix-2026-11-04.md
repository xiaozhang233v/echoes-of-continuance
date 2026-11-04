# 第 3 击 c2 手臂修正（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不改 `game/`。只改 `assets/characters/elias_final/source/final_combo/` 下的脚本和数据。

主程发现第 3 击开头 c2 的手臂举过头顶后反拧到了背后。

- 把 c2 的无武器人物换成 `cfix/raw/combo_cfix_body_c2.png` 的第 2 个姿势（连通域从左到右第 2 个）：双臂在额头前方举起，面部可见。
- 头部校正，脚底对齐。头部高度沿用 `head_path.json` 的 c2 目标值，`|dy|` 仍不超过 5 美术像素。
- 武器：`layer = front`，握点在两只拳头中点，角度取 t4 与 c3 的中间值（武器高举，朝后微倾），`length_scale`、`width_scale` 都是 1.0。两只拳头都盖在握柄上面。
- 不改其他 20 帧，写断言确认像素不变。

重新生成 `composed/c2.png`、`composed-sheet.png`、`combo_fixed.gif`、`combo_fixed_slow8.gif`。打开确认 t4 → c2 → c3 手臂和武器连续，没有反关节。中文汇报，做完就停。
