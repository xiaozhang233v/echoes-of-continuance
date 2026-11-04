# 阶段 2 返工单（2026-11-04）

> **给 Codex：** 工作区已有阶段 2 的改动，在此基础上修。不提交、不推送、不切分支。约定同 `CODEX_TASK_slice-review-stage2-2026-11-04.md`。只做下面四项，最简改法，做完就停。

## 1. 贴墙按方向键不能原地跑（回归）

`game/player/elias_visual.gd` 的 `_grounded()` 把 `moving` 改成了 `p.move_input != 0.0`。Elias 顶着墙、关闭的门或实心敌人时，速度为 0、状态是 idle，但这个条件仍为真，会播 `run_start` / `run`。旧版在这种情况下是 idle。

先在 `motion_feel_checks.gd` 加测试：把 Elias 放在墙边静止，按住朝墙方向 30 tick，断言片段始终是 `idle`（或 `idle_armed`），并保存红灯。再把条件改为 `p.move_input != 0.0 and not p.is_on_wall()`。全速撞墙后要进入刹停再回 idle，转身和轻落地的现有测试不得变差。

## 2. R4 地标柱悬空

`game/slice/rooms/r4_transfer.gd` 的 `COLUMNS` 里 `7830.0` 现在落在断层 `(7400, 7910)` 内，现实层会悬在坑上。改成 `7956.0`（与旧版相同，距断层东缘 46 px）。给 `reachability_checks.gd` 或 `motion_feel_checks.gd` 加一条断言：`COLUMNS` 都不在 `CRACK`、`FAULT` 区间内。

## 3. 可达性扫描覆盖不到最佳时机

`game/tests/reachability_checks.gd` 的 `DOUBLE_AT` 只到第 35 tick，而最远距离的二段跳时机约在第 36–40 tick。改为 `[5, 10, 15, 20, 25, 30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50]`，并相应调整依赖组合数的断言。

判定越过时注意 Elias 身宽：中心 x 达到 `far_edge - body_size.x / 2` 且落在对岸台面高度即算越过。确认现有判定是这样，不是的话改掉。

扫描有穿越时，按原执行单把 R7 桥洞和 R4 断层各加到 550 px（`BRIDGE.x` 改为 16580，`FAULT.y` 改为 7950，`GATE_X` 改为 8140，`COLUMNS` 的 `7956.0` 改为 7996.0，`F2_WEST.y` 同步），并同步关卡文档 P2。仍有穿越就停下汇报。

## 4. 地图改动截图

在 `production/qa/evidence/slice-review-2026-11-03/stage-2/` 存真实窗口截图：
- R4 断层全段，现实层、记忆层各一张，要能看到两侧台面、闸门和地标柱；
- R7 桥洞全段，现实层桥放下、桥升起各一张，记忆层一张，要能看到桥面贴图覆盖完整、分流器和闸门。

优先扩展 `game/tests/capture_stage1.gd` 或 `capture_motion_compare.gd`，不要新建大框架。打开每张看过，确认没有空帧，并在报告里写看到的实际情况。

## 检查与汇报

只跑 `motion_feel_checks`、`reachability_checks`，输出存到 `.scratch/stage2-fix-green.txt`，红灯存 `.scratch/stage2-fix-red.txt`。全量回归由 Claude 在沙箱外运行，`slice_route_playthrough` 也由 Claude 运行。

更新 `production/qa/slice-review-2026-11-03-stage2.md`：加上本次四项，更新扫描组合数和最远位置；把 `slice_route_playthrough` 那一行写成"由 Claude 在沙箱外运行"，不要填结果。不要声称手感已确认。
