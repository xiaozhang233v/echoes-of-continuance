# 阶段 4 返工单（2026-11-04）

> **给 Codex：** 工作区已有阶段 4 改动，在此基础上修。不提交、不推送、不切分支。只做下面三项，不加新部件种类，不改碰撞和逻辑。

## 1. R4 坑里的假平台（最重要）

截图 `stage-4/new/17-r4-fault-chain.png`：坑中的 `collapse_block_a` 顶部是一块平整楼板，只比地面线低约 18 px，宽约 170 px，看起来就是能落脚的台子，实际没有碰撞。这正是任务书要避免的"看起来能站"。

- 把坑中的落板和堆积整体下移，让任何看起来平整的面都低于地面线至少 90 px；
- 如果下移后仍有平顶，改用 `prop_panel_fallen_*` 或换成断面不平的部件，让顶部一眼看出是斜的、碎的；
- 贴图的硬边矩形不要暴露在黑底上，下方用深色填充或让底部退到正常游戏视野之外。先按 1280×720、Elias 站在地面时的实际镜头位置判断，这才是玩家看到的画面。

在 `room_readability_checks.gd` 加断言：断层内所有现实层碎块贴图的顶边都低于 `ground + 90`。天花板缺口上方的悬挂构件不算。

## 2. R4 屋顶缺口的黑方块

同一张图顶部：屋顶切开后是一个边缘笔直的纯黑矩形，像缺了一块贴图。

让缺口透出和下方破口一致的天空背景，不要留黑。切口两端用现有 `girder_broken_*` 或 `prop_cables_hanging_*` 打散直边。总件数仍在 14 件以内。

## 3. 记忆层不要带锈色

`r7_hydraulics.gd` 的 `tower_floor_a` 和 `r1_ward.gd` 的 `prop_terminal_wall_a` 用了 `SliceBuilder.BOTH` 加暖色 tint。现实层的锈色保留，它让 R7 有了辨识度；记忆层是完好的旧时代，要用原色。

拆成现实层、记忆层各一件。记忆层不加 tint，并用记忆层自己的贴图。

## 检查与汇报

重拍 `stage-4/new/` 的 `01`、`02`、`07`、`08`、`13`、`14`、`17`、`19`，并更新对应 `compare-*` 图，打开确认。再按实际游戏镜头加拍一张 `24-r4-fault-gameplay-view.png`：Elias 站在断层西缘，1280×720 真实视野。

只跑 `room_readability_checks`、`layer_state_checks`、`background_seam_checks`。全量回归由 Claude 运行。在 `production/qa/slice-review-2026-11-03-stage4.md` 末尾补一小段。
