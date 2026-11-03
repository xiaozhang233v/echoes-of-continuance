# 已知问题（2026-11-02，先挂着不修）

主程 2026-11-02 决定：没修好的问题先挂着，下一轮再处理。这份清单只记录现象和线索，不下结论。

| # | 问题 | 怎么出现 | 线索 | 状态 |
|---|---|---|---|---|
| 1 | 顿帧时站在会动的东西上，位置变成 NaN，Elias 被瞬移到 x≈4108 | 站在会动的平台上（比如 R7 升起的桥）时触发顿帧 | `core/feel/feel_fx.gd` 的顿帧把 `Engine.time_scale` 设成 `0.0`。录视频时把顿帧关掉，NaN 警告为 0；改成 0.001 也没有了。10-29 录制展示视频时发现 | 未修。回归测试只起了草稿，在录视频那个会话的临时目录里 |
| 2 | R2 的提示文字和新规则不符 | R2 猎犬扑过来时，提示写着 "Shift slide through the pounce" | 敌人现在是实体，滑铲撞上飞扑会被压住；往回滑才躲得开。文字在 `slice/rooms/r2_corridor.gd:88` | 未改 |
| 3 | 身体相碰时贴图还是盖住约 7–20 px | 贴着猎犬或 Bulwark 时 | 碰撞框比画面窄：Elias 宽 32 px，猎犬的头和 Bulwark 的盾伸出碰撞框。建议加宽敌人的 `body_ratio`，Elias 的不动 | 待主程决定 |
| 4 | 炮弹受击还没有窗口截图证据 | — | `tests/capture_shot_reaction.gd` 已写好，但 `production/qa/evidence/elias-shot-reaction/` 还没拍 | 待拍 |
| 5 | 素材总览图还是旧的地板舱盖 | `assets/environment/kit_v1/previews/` 的两张总览 | 舱盖素材在接缝清理时重做过，总览图没重新生成 | 未更新 |
| 6 | v0.28 开场的前景货运测试 2/9 不通过 | `tests/foreground_freight_checks.gd` | 失败项是"货物匀速左移、不停不倒退"和"货物都在可见范围外重置"。在 adcb120 的干净副本上结果一样，说明这次之前就有 | 未修 |
| 7 | v0.28 开场的前景运动测试卡住 | `tests/foreground_motion_checks.gd` 跑满 10 分钟被强制结束，没有输出结果 | 在 adcb120 的干净副本上也一样卡住，说明这次之前就有 | 未修 |
