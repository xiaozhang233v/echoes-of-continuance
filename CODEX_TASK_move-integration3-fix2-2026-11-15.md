# 第三轮接入的第二次修正（2026-11-15）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不用 computer-use 或浏览器。可以开子代理。接着 `CODEX_TASK_move-integration3-fix-2026-11-15.md` 的结果改，只改下面两件事。
>
> **范围上限：** 最小改动。不加新系统。动作、物理、敌人参数一律不动。

Claude 在沙箱外跑了全量回归，34 套里 32 套通过，下面两套失败。

## 1. 加宽间隙后房间互相重叠（`background_seam_checks` 失败）

上一轮在 `r4_transfer.gd` 里做了 `x1 += EAST_SHIFT`，在 `r7_hydraulics.gd` 里做了 `x1 = F3_SPAN.y`，但 `game/slice/slice_layout.gd` 里的房间范围没变：R4 现在伸进 R5 60 px，R7 伸进 R8 60 px，接缝审计在 R8 开头报出重叠。

**规则：房间范围（`slice_layout.gd`）不变，加宽用房间内部的空余吸收。**

- 撤掉两处改 `x1` 和 `frame_rect` 的代码。
- **R4：** 远端东移 60 px 的做法保留，但只移到 `FAR_GATE_X` 为止。东墙到 `x1 = 9472` 之间原有约 170 px 空余，不改 `x1`。
- **R7：** 东端没有空余（`F3_SPAN.y` 就是 `x1`），改成**近端西移 60 px**：桥洞西边、属于这段路线的常量（`WEST_STAIRS`、`F2_WEST`、`DISTRIBUTOR`、`PIN`，以及由它们算出的地板、楼梯、触发点、检查点、灯、敌人位置）整体西移 60 px；桥洞东边恢复原坐标。西移后不能压到 `POWER`、`TERMINAL` 或房间入口；如果空间不够，停下来报告。
- 两个间隙的宽度仍是 570 px。
- 验收：`background_seam_checks` 的观察项和改动前（`git stash` 之外，用 HEAD 的结果对比；或按日志里 R4/R5、R7/R8 交界不再出现新的重叠和断头）一致，不新增；`reachability_checks`（`--fixed-fps 60`）、`vertical_slice_checks`、`slice_route_playthrough`、`room_scale_checks`、`room_readability_checks`、`structure_checks` 通过。
- 更新 `design/levels/vertical-slice-outer-core.md` 的尺寸说明。

## 2. 落到堡垒头上滑下来多用了 2 tick（`enemy_body_checks` 失败）

`FAIL: landing on the Bulwark's head slides Elias off to the floor within 30 ticks (32)`。

- 先确认原因：把 `apex_hang_speed` 临时设回 100 跑这条，记录 tick 数，再改回 230。
- 如果确实是加长悬停造成的（离开头顶后在低速段多停留），把这条断言的上限改成新的实测值加 2 tick 余量，注释写明原因和主程 2026-11-15 接受了加长悬停；滑下的行为本身不改。
- 如果不是悬停造成的，停下来报告原因，不要改断言。

## 3. 测试和报告

跑上面列出的检查和 `enemy_body_checks`、`motion_feel_checks`、`three_hit_checks`、`hound_interaction_checks`。更新 `production/qa/elias-move-2026-11-15.md`，写这两处改了什么、实测值。做完就停。
