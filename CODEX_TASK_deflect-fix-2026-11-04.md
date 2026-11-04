# 弹开起手后退（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图。

全量回归里 `variant_and_feel_checks` 失败：`a strike that bounces off the front pushes Elias back`。新 `deflect` 的 d1 根运动是 0，撞击后 3 tick 才开始后退。旧行为是撞击当帧就后退，这条断言不能放宽。

修法：把后退分配到 d1、d2、d3，让 d1 第一个 tick 就有向后速度，由快到慢，总后退仍约 11 美术像素。只改 `deflect` 的 `vx`/`dx`，走同一条局部导出，其他资源逐字节不变。d1 的脚不能明显滑：d1 只有 3 tick，速度要和撞击的后坐力匹配。

跑 `variant_and_feel_checks`、`hound_interaction_checks`、`combat_checks`。更新 `production/qa/elias-deflect-2026-11-04.md` 一行。中文汇报，做完就停。
