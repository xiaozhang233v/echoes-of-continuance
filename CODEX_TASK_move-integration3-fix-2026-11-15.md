# 第三轮接入的修正（2026-11-15）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不用 computer-use 或浏览器。可以开子代理。接着 `CODEX_TASK_move-integration3-2026-11-15.md` 的结果改，只改下面五件事，其他保持现状。
>
> **范围上限：** 每件事用最小的改动。不加新系统。帧像素、动作时序、攻击命中参数一律不动。

## 1. 起跳高度补回 3.1 px

加长悬停后单跳顶点低了 3.11 px。原因是 `player.gd` 的起跳补偿公式按连续运动推导，离散积分在悬停范围加大后误差变大。

- `player.gd` 加导出变量 `apex_compensation_scale := 1.0`，补偿项乘以它。默认 1.0，旧行为不变。
- `player_texel1.tscn` 里设一个值，让单跳和跑跳的实测顶点与改前（113.915573 px）相差不超过 0.5 px。二段跳额外高度同理验证，写实测值。
- 滞空按实测记录，不设目标。

## 2. 弹刀后退距离回到 11 px

运行时不读 `dx_per_tick`、`vx_per_tick`，只读每帧的 `vx`。

- 把 `deflect` 每帧的 `vx` 改为该帧 `dx_per_tick` 之和对应的平均速度，使每帧位移和 `fix15` 一致，总后退 11 px。删掉逐 tick 数组，避免误导。
- 把上一轮新增的“逐 tick 弹刀速度”断言改为逐帧位移断言；左右后退距离断言保持 11 px。

## 3. 巡犬扑空：不加新帧，只延长现有帧

上一轮在 `whiff` 末尾追加了三帧，但条图没有对应的列，末尾会短暂不可见。

- 撤掉追加的三帧。把原有最后三帧 `whiff`、`whiff_sputter`、`whiff_sputter` 的 tick 从 6、6、6 改成 11、11、12，总长仍是 56，`weak_point` 仍是 52。条图不动。
- 炮犬 `reload` 已是延长现有帧，保持。

## 4. 三连击断言改成“前两击在窗口内，第三击击杀”

三击命中间隔 70 tick，第三击本来就落在窗口外（改前的 36 tick 窗口也一样，第三击靠 2 点伤害直接击杀）。上一轮“三击都在窗口内”的断言是我写错了。

- 断言改为：第一、二击命中时弱点窗口打开、巡犬不进 hurt 不被击退；第三击命中后巡犬死亡。炮犬同理。
- `design/gdd/enemies.md`、`design/levels/vertical-slice-outer-core.md` 的说明改成同样的意思。
- 巡犬证据录像重新采集一次，确认前两击在窗口内、第三击击杀。

## 5. R4、R7 的跳跃间隙加宽

跳得更远后，可达性检查有 92 项失败：跑跳接二段跳能越过 R4 的断层（`FAULT`）和 R7 的桥洞（`BRIDGE`），绕开谜题。主程已接受跳得更远，关卡跟着调。

- 先从失败用例算出每个间隙至少要加宽多少，再加 20 px 余量，向上取整到 10 px。
- 加宽方式：间隙远端及其以东的所有坐标常量整体东移同样距离（地板、天花板、竖井、门、平台、敌人和触发点一起移），间隙近端和以西不动。只改 `r4_transfer.gd`、`r7_hydraulics.gd` 里的常量和直接由它们算出的值。
- 验收：`reachability_checks`（`--fixed-fps 60`）全部通过，包括 R4 的切层路线和远端落脚；`slice_route_playthrough`、`vertical_slice_checks` 通过。
- 更新 `design/levels/vertical-slice-outer-core.md` 里对应的尺寸。报告写两个间隙改前改后的宽度和东移量。
- 如果单纯加宽会让必经路线也跳不过去，停下来报告，不要改别的东西。

## 6. 测试和证据

- 跑 `motion_feel_checks`、`reachability_checks`、`foreground_freight_checks`（后两个 `--fixed-fps 60`）、`three_hit_checks`、`combat_checks`、`defense_checks`、`hound_interaction_checks`、`variant_and_feel_checks`、`slice_foundation_checks`、`vertical_slice_checks`、`slice_route_playthrough`。
- 证据补到 `production/qa/evidence/elias-move-2026-11-15/`：巡犬三连击、R4 和 R7 加宽后的跑跳截图各一张。常速 GIF 规则同上一轮。
- 更新 `production/qa/elias-move-2026-11-15.md`，写清楚这五处改了什么、实测值、仍未解决的问题。不要声称手感已确认。做完就停。
