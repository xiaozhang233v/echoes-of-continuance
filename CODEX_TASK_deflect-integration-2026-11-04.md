# 弹开动作接入游戏（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图。走 `CODEX_TASK_combo-integration-2026-11-04.md` 建立的同一条局部管线（`build_all.py --combo-only` 的做法、`export_godot.py --clips`）。除 `deflect` 片段和它的条图外，其他资源必须逐字节不变，用 `compare_three_hit_assets.py` 的做法确认。

## 内容

- 把 `assets/characters/elias_final/source/final_combo/deflect/composed/` 的 5 帧像素化到 120 px，同样的调色板、描边和密度，清掉品红残边。
- `deflect` 片段：`d1 3、d2 5、d3 5、d4 6、d5 7`，共 26 tick，`next = idle_armed`，`cancel_from = 16`。
- 根运动：总后退约 11 美术像素，放在 d2、d3 换画时，d1 和 d4、d5 不滑步。
- d5 到 `idle_armed` 头部有约 4.7 px 落差。真实窗口看，如果切换明显，就在 d5 上用 `head_path` 的竖直调整再减少，不超过 5 px；不要新画帧。把最终落差写进报告。
- 撞击火花等现有弹开反馈保留。
- 更新依赖旧 16 tick 的代码或测试：断言绑了 tick 数的改成从 manifest 读取或更新新值，行为断言不放宽。玩家在 `deflect` 期间能被打、能在 `cancel_from` 后闪避的规则不变。

## 检查

跑 `hound_interaction_checks`、`combat_checks`、`defense_checks`、`vertical_slice_checks`、`three_hit_checks`、`air_moves_off_checks`、`slice_route_playthrough`（等它跑完）。全量回归由 Claude 运行。

## 证据

存到 `production/qa/evidence/elias-deflect-2026-11-04/`：真实窗口打 Bulwark 正面被弹开的 1 倍速和 4 倍慢放 GIF，右向、左向各一段；弹开逐帧拼图。原始帧不要留在这个目录，放 `.scratch/`，这个目录控制在 40 MB 以内。

写 `production/qa/elias-deflect-2026-11-04.md`（中文）：改了什么、测试结果、证据位置。不要声称手感已确认。做完就停。
