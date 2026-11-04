# 阶段 2 第二次返工单（2026-11-04）

> **给 Codex：** Claude 在沙箱外跑全量回归，发现以下问题。工作区已有阶段 2 改动，在此基础上修。不提交、不推送、不切分支。约定同 `CODEX_TASK_slice-review-stage2-2026-11-04.md`。只做这四项，最简改法。旧基线 98c5274 全部通过这三套测试，所以下面的失败都是阶段 2 引入的。不要为了变绿而放宽断言。

原始输出在 `.scratch/stage2-regression/`。

## 1. 中弹时不要顶点减重

`shot_reaction_checks` 失败：`landing inside the lock goes on in shot_hit's stagger`。低跳被击中后，顶点减重让他晚落地，错过了硬直窗口。

修法：`game/player/player.gd` 里顶点减重只在 `reaction_remaining <= 0` 时生效。中弹、触电等受击状态的空中轨迹要和 98c5274 一致。

## 2. 滑铲起手距离的测试

`vertical_slice_checks` 失败：`a slide passes under the cable bundle (1135)`。原因是 D2 按设计把滑铲从约 136 px 收到约 105 px，从电缆前 150 px 起手已够不到。这是有意的改动，不是缺陷。

- `game/tests/vertical_slice_checks.gd` 的 `test_r1_cable_needs_a_slide`：把 `CABLE_X - 150` 改为 `CABLE_X - 110`，断言保持不变。
- `game/tests/slice_route_playthrough.gd` 的 R1：把上一轮的 `CABLE_X - body_size.x * 2.0` 改为 `CABLE_X - 110`。
- 在 `motion_feel_checks.gd` 里测出真实极限：起手距离逐 10 px 扫描，打印最远能一次滑过的距离。报告里写新旧对比（旧版也测，用 `.scratch/stage2-old/game` 或按旧滑铲距离说明）。要求新版极限不小于 110 px。

## 3. R6 二段跳上平台失败

`slice_route_playthrough` 失败：`R6: double jump onto the 1 EH platform @ (13283.92, 545.9979)`，之后整条路线中断并超时。

先查明根因，再修：
- 脚本从平台上向左走到 `PLATFORM.x - 70` 后调用 `double_jump_while_walking()`。刹停更短、跳跃时序变化，都可能让脚本的前提变了（例如还在下落时按了跳，或贴着平台侧面起跳）。
- 写一个小探针，从地面上距平台 40、70、100、140 px 静止和助跑起跳，确认二段跳上 1 EH 平台对真实玩家仍然可行。
- 如果玩家能上，只是脚本时序的问题：改脚本（比如先等 `is_on_floor()`），不改断言。
- 如果玩家真的上不去：这是游戏回归，修游戏，不改测试。

报告里写清根因和探针结果。

## 4. 可达性测试太慢

`reachability_checks` 在 4 个并行任务下超过 300 秒。压到单独运行 120 秒以内。

- 优先复用世界，不要每次尝试都重建；重置玩家位置、速度和跳跃状态即可。
- 不够再减组合：记忆层 R7 可以只留 3 个二段跳时机（已被闸门挡住）。R7、R4 现实层必须保留 `DOUBLE_AT` 里 32–46 的全部时机和全部起跳位置。
- 打印耗时。

## 检查与汇报

运行模型有限制时不要跳步。按顺序先修，再跑这些，输出存到 `.scratch/stage2-fix2-green.txt`：
`shot_reaction_checks`、`vertical_slice_checks`、`motion_feel_checks`、`reachability_checks`、`slice_route_playthrough`。

`slice_route_playthrough` 需要约 2 分钟，等它跑完，把结果写进报告。

更新 `production/qa/slice-review-2026-11-03-stage2.md`，写清四项的处理和测到的数字。全量回归由 Claude 再跑一次。不要声称手感已确认。
