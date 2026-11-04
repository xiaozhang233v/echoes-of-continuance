# 阶段 3 返工单（2026-11-04）

> **给 Codex：** 工作区已有阶段 3 改动，在此基础上修。不提交、不推送、不切分支。只做下面三项，都在 `game/slice/rooms/r7_hydraulics.gd`，最简改法，不改任何机关逻辑。

## 1. 销杆要真的插进桥架

截图 `stage-3/12-r7-pin-inserted.png`：销杆是一根青色长条，浮在桥面上方约 18 px，看起来没有插进去，也和"青色 = 线路 / 可操作"冲突。

- 把销杆的 y 下移到桥架结构高度，让插入后的一段压在桥面端部结构上，看得出插进了桥架。插入前收在 `tower_pin_a` 底座里。
- 颜色改为金属灰（比如 `#8a959b`），上沿加 1 px 亮边。可以用两个 `ColorRect`，也可以换成一个 `Polygon2D`，取最简单的。
- 记忆层共用同一段代码，一起生效。
- 桥未升起时，销杆不能穿到空中的桥洞里。

## 2. 门线末端的残段

截图 `stage-3/13-r7-gate-camera-hint.png` 的 (545, 272)、`15-r7-supplied-lines-overview.png` 的 (1254, 220)：门线末端在门下方多出一小段，和前段交叉成"十"字。把 `_build_lines()` 里 `to_gate` 的末段改成干净地接到门框上，不要穿过门洞。

## 3. 记忆层演示桥用记忆层贴图

`_build_deck()` 的贴图写死了现实层，所以记忆层演示桥带着藤蔓和破损。给它加一个 layer 参数，记忆层用 `b.tex("bridge_deck_a.png", SliceBuilder.MEMORY)`（按 `KitCatalog` 的 layer 取值方式传参）。销钉底座 `tower_pin_a` 同样确认两层用的是各自的贴图。

## 检查与汇报

重拍 `stage-3/` 下的 `12`、`13`、`15`、`17` 四张（覆盖原文件），打开确认问题已解决。

只跑 `puzzle_feedback_checks` 和 `layer_state_checks`。全量回归由 Claude 运行。在 `production/qa/slice-review-2026-11-03-stage3.md` 末尾补一小段写明这三项。
