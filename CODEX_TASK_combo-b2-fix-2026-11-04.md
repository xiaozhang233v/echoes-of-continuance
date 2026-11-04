# 第 2 击起手帧替换（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不改 `game/`。只改 `assets/characters/elias_final/source/final_combo/` 下的合成脚本和 `tool_track.json`。

主程发现第 2 击开头的 b2 不对：手臂出现在人物右侧（靠近镜头一侧）。

- 把 b2 的无武器人物换成 `bfix/raw/combo_bfix_body_c1.png` 的第 2 个姿势（连通域切分，从左到右第 2 个）：手臂横过身前，拳头在身前偏远侧。
- 这一帧重新做头部校正，脚底对齐，和 b3 的后脚位置衔接。
- 武器：`layer = behind`，握点对准拳心，`angle` 让武器几乎水平指向身后（刀头从背后露出，和 a6 的武器方向接近，略向上转），`length_scale`、`width_scale` 都是 1.0。拳头按现有手部遮罩盖在最上层，看起来武器从拳头穿过身体后面。
- 不改其他 18 帧，写断言确认它们的像素不变。

重新生成 `composed/b2.png`、`composed-sheet.png`、`combo_fixed.gif`、`combo_fixed_slow.gif`，再生成 8 倍慢动作 `combo_fixed_slow8.gif`。打开确认 a6 → b2 → b3 手臂和武器连续。中文汇报，做完就停。
