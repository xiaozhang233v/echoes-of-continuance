# 阶段 2 执行记录（2026-11-04）

## 第二次返工（fix2，最新记录）

本节对应 `CODEX_TASK_slice-review-stage2-fix2-2026-11-04.md`，在已有阶段 2 工作树上仅处理四项。以下旧记录作为历史保留；本轮结果以本节为准。仍在 `fix/slice-review-2026-11-03` / `98c5274`，不提交、不推送、不切分支。

### 四项处理及实测

1. **受击时关闭顶点减重。** `game/player/player.gd` 的减重条件增加 `reaction_remaining <= 0`，中弹、触电等 reaction 期间使用原重力；未更改受击参数、跳跃补偿或其他动作逻辑。修前实跑 `shot_reaction_checks`，复现低跳落地硬直断言失败（1/38）；修后同套断言全部通过。红灯：`.scratch/stage2-fix2-shot-red.txt`。
2. **滑铲测试按设计收近起手点。** `vertical_slice_checks.gd` 和 `slice_route_playthrough.gd` 的 R1 起手位置均为 `CABLE_X - 110`，原通行、恢复站立断言保留。`motion_feel_checks.gd` 新增真实 R1 电缆扫描：从 20 到 200 px、步长 10 px，每次静止起手、只发一次滑铲、不输入走路，保留原有低顶下自动爬出的游戏规则，并要求完整身体过线且站起。新旧结果如下。

| 同一探针的测量 | 98c5274 旧版 | 本轮新版 |
|---|---:|---:|
| 平地滑铲完整结束周期位移 | 141.676590 px | 104.692276 px |
| 10 px 网格中的最远一次通过起手距离 | 150 px | **110 px** |
| 紧邻的更远失败距离 | 160 px | 120 px |
| 极限通过后的玩家中心 x | 1259.0992 | 1254.4967 |
| 完整身体过线所需中心 x | >1252 | >1252 |

这里的“极限”是 10 px 步长的实测下界，未声称精确到 1 px。旧版平地数值按完整 dodge 结束周期采样，与任务中的约 136 px 口径不同；新旧电缆扫描使用完全相同的函数。旧工程位于 `.scratch/stage2-old/game`，已核对其 `player.gd`、`player_texel1.tscn`、manifest 与 `98c5274` 一致；只向该临时工程复制测试脚本。旧版日志 `.scratch/stage2-fix2-cable-old.txt`（61 项通过，退出 0）。新版滑铲参数仍为 `dodge_distance_scale=0.745`，没有为了过测试延长滑铲。

3. **R6 是路线脚本的起跳前提失效。** 从平台向左走到 `PLATFORM.x - 70` 后，`walk_to()` 只等横向减速，返回时实际位置 `(13196.85, 529.362)`，`vy=693.749`、`is_on_floor=false`、coyote 已为 0。此时按第一次跳就花掉唯一的空中跳，最高中心只有 `y=462.358`，达不到平台所需约 `y=426`，最后重现原失败位置 `(13283.92, 545.996)`。在 `double_jump_while_walking()` 首次按跳前等待 `is_on_floor()`，恢复地面跳再二段跳，最高中心 `y=399.943`，落在平台 `(13403.52, 425.925)`；原通关断言不改，游戏跳跃参数不改。

地面探针共 8 种起跳均成功，最高中心 `y=399.944–399.959`、最终平台中心 `y=425.925`：

| 距平台的目标距离 | 静止起跳实际距离 | 助跑起跳实际距离 | 静止 / 助跑结果 |
|---|---:|---:|---|
| 40 px | 40 px | 34.93 px | 均成功 |
| 70 px | 70 px | 64.93 px | 均成功 |
| 100 px | 100 px | 94.93 px | 均成功 |
| 140 px | 140 px | 134.93 px | 均成功 |

助跑从目标点后方 220 px 加速，以 368.18 px/s 跨过目标阈值时按跳；实际距离差来自 60 Hz 离散步进。探针 `.scratch/stage2-fix2-r6-probe.gd`，修前/后日志为 `.scratch/stage2-fix2-r6-red-engine.txt`、`.scratch/stage2-fix2-r6-green-engine.txt`；分别是 1/20 项失败、20/20 项通过。探针终端包装带有证书/资源警告，不将包装退出状态写成干净通过。

4. **可达性复用和计时。** `reachability_checks.gd` 在同一世界内复用 R7 两层、R4 扫描与正向路线，世界创建从 4 次减到 2 次；每次直接重置位置、速度、输入、coyote、空中跳与顶点状态，取消反复 `respawn()` 和全房间换层遍历，仅真正换层时刷新。保留全部 11 个起跳位置和 16 个二段时机（包括 32、34、36、38、40、42、44、46），记忆层也未减组合：528 次二段跳 + 33 次单跳 = **561 次尝试、2818 项断言**。三个扫描各有 80 次 coyote 二段跳，所有二段跳都实际执行；没有放宽越岸断言。

为移除实时等待，单独运行使用以下命令，物理仍为 60 Hz / 每步 1/60 秒、`Engine.time_scale=1`，没有跳过输入或观测 tick：

```powershell
& 'output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe' --headless --fixed-fps 60 --path game -s res://tests/reachability_checks.gd
```

首次独占计时内部 **25.670 s**、含启动总耗时 **26.571 s**；最终顺序复核内部 **23.405 s**、总耗时 **24.162 s**，退出均为 0，满足该命令单独运行 <120 s。普通不带 `--fixed-fps 60` 的命令仍按实时推进，未声称该运行方式也在 120 s 内；Claude 后续全量回归需要对这套测试使用上述参数。

| 扫描 | 台面高度内最远中心 x | 对岸起点 x |
|---|---:|---:|
| R7 现实层、未升桥 | 17097.60 | 17130 |
| R7 记忆层 | 16828.93 | 17130 |
| R4 现实层 | 7877.55 | 7910 |

以上数值与上一轮完整绿灯一致。R4 正向切层路线落在 `(8049.163, 545.924)`、现实层；两处间距仍为 510 px。独占计时日志 `.scratch/stage2-fix2-reachability-green.txt`。

### 本轮顺序检查

五套按任务顺序运行，完整输出与退出码保存在 `.scratch/stage2-fix2-green.txt`。除可达性按上述固定步长加速外，其余使用普通无头命令。

| 套件 | 结果 | 含启动耗时 |
|---|---|---:|
| `shot_reaction_checks` | 38 项通过，退出 0 | 7.635 s |
| `vertical_slice_checks` | 71 项通过，退出 0 | 89.089 s |
| `motion_feel_checks` | 426 项通过，退出 0 | 21.863 s |
| `reachability_checks` | 2818 项 / 561 次尝试通过，退出 0 | 24.162 s |
| `slice_route_playthrough` | 44 项通过，退出 0；到达 R8，health=5、deaths=0 | 100.126 s |

本轮动作复核仍为：刹停 5 tick / 12.0453 px；移动轻落地 3 tick；满跳 41 tick（旧 37），峰值 113.915573 px（旧 114.035706）；滑铲 20 tick / 104.692276 px。未改 `run_decel=4500`、顶点系数 0.5 / 阈值 100 等已定参数。

完整路线按普通实时无头模式运行至正常结束，没有以超时或提前退出代替结果。`git diff --check` 通过；本轮开始/结束的受保护文件与 manifest SHA256 一致，分支及 HEAD 不变。当前工作树内原有的其他改动均保留。

日志保留沙箱无法写 `user://` 日志、根证书库读取错误，以及部分套件退出时的 RID / ObjectDB / 资源残留警告；“通过”指断言和进程退出结果，不表示无环境警告。全量回归仍由 Claude 再跑。**主观手感仍待主程试玩确认。** 本轮未改美术素材，沿用下方此前留存的截图与 GIF，不将旧证据称为本轮重新采集。

---

## 之前两轮记录（历史）

按 `CODEX_TASK_slice-review-stage2-2026-11-04.md` 及本次 `CODEX_TASK_slice-review-stage2-fix-2026-11-04.md`，在现有阶段 2 工作树上返工。保留 `fix/slice-review-2026-11-03` 分支和阶段 1 的 HEAD `98c5274`；未提交、推送或切换分支。没有修改 manifest、精灵图或重导出美术，没有进入阶段 3/4。

## 本次返工四项

1. **贴墙不能原地跑：** 先加左右两侧各连续 30 tick 的真实墙体检查和全速撞墙检查，再把 `_grounded()` 的移动条件改为 `p.move_input != 0.0 and not p.is_on_wall()`。静止顶墙保持 `idle` / `idle_armed`；全速撞墙先显示 `run_stop` tick 8–13，再回 idle，持续按键也不重启跑步。
2. **R4 地标柱落地：** 将 `COLUMNS` 的 7830 改为 7956，距 `FAULT.y = 7910` 东缘 46 px；新增所有柱中心均在 `CRACK`、`FAULT` 区间外的断言。修柱前完整扫描只剩该断言失败（1/2818）。
3. **补齐可达性时机：** `DOUBLE_AT` 改为指定的 16 个时机，覆盖 36–40 tick；同时修正测试的掉落早停，使第 48/50 tick 的第二跳能实际发生。越岸条件原本已包含半身宽和对岸台面落地高度，保留该判定并加注释。561 次尝试均未穿越，因此保留两处 510 px 间距及 P2 的现有 510 px 记录，不触发扩大到 550 px 的条件。
4. **地图截图：** 最小扩展 `capture_stage1.gd` 的 `--stage2-maps-only` 模式，用真实窗口渲染保存 R4 两层、R7 现实层桥放下/升起及记忆层共 5 张 PNG，已逐张打开检查，见下方实际观察记录。

## 改动

| 文件 | 改动 |
|---|---|
| `game/player/player.gd` | 导出地面刹停、顶点减重和滑铲距离参数；仅地面松键/反向采用新减速；两种跳跃按执行单公式补偿起跳速度。滑铲仅缩放自身 root motion，时长和无敌窗口保留。 |
| `game/player/elias_visual.gd` | 起跑固定速率，刹停从 tick 8 播最后 6 tick；转身即时跟随输入，从 tick 3 重启；移动轻落地显示 3 tick，重落地第 7 tick 接跑，静止落地播完整动作。 |
| `game/player/player_texel1.tscn` | 只在切片玩家启用新数值；视觉使用现有 `motion_from_manifest` 区分切片与 v0.28，旧开场保留原起跑、转身和落地行为。旧转身状态仅保留为 `_opening_turn_to`。 |
| `game/slice/rooms/r4_transfer.gd` | 断层为 `(7400, 7910)`，闸门为 8100，竖井宽度随断层计算；本次将悬空柱移至 7956。 |
| `game/slice/rooms/r7_hydraulics.gd` | 桥洞改为 `(16620, 17130)`，同步两侧平台端点；用现有桥面贴图补足加宽后的桥面，末块裁切。机关规则未改变。 |
| `game/tests/motion_feel_checks.gd` | 真实 `player_texel1` 的逐 tick 行为检查，本次增加双向静止顶墙和全速撞墙刹停；保留转身中攻击、完整静止落地、R1 电缆及开场检查。 |
| `game/tests/reachability_checks.gd` | 扫描三个房间/层组合的助跑、coyote、单双跳，本次扩至 561 次并修正晚二段跳的早停；验证 R4 正向切层路线与地标柱落点。 |
| `game/tests/background_seam_checks.gd` | 同步 R7 桥洞矩形坐标；按执行单未运行此套件。 |
| `game/tests/slice_route_playthrough.gd` | R1 滑铲起手点从旧的提前 170 px 改为按玩家身宽靠近电缆，保留真实按键通关断言。 |
| `design/levels/vertical-slice-outer-core.md` | P2 正常断层更新为 4.25 EH / 510 px，注明包含 coyote 的二段跳和约 190 px 切回窗口。 |
| `game/tests/capture_motion_compare.gd` | 同一脚本在旧、新工程采集六段真实窗口渲染帧及逐帧数据。 |
| `game/tests/capture_stage1.gd` | 本次复用原采集器，新增 5 张阶段 2 地图截图；取景按房间常量计算，R7 通过真实机关和平台物理升桥。 |

攻击方向测试通过，因此没有新增攻击逻辑；空中横向加速、coyote、输入缓冲、攻击前冲、连招窗口均未调整。

## 最终数值与实测

| 项目 | 最终值 / 结果 |
|---|---|
| `run_decel` | 4500；默认 1900。全速松键 5 tick 归零，滑行 12.0453 px；旧版为 12 tick / 32.6663 px。 |
| `apex_gravity_scale` / `apex_hang_speed` | 0.5 / 100；默认系数 1。满跳 41 tick，旧版 37 tick，增加 4 tick。 |
| 满跳峰值 | 新 113.915573 px，旧 114.035706 px，相差 -0.120133 px。旧值来自 98c5274，已写入测试常量。 |
| `dodge_distance_scale` | 0.745；默认 1。约 0.77 的初值实测 108.247375 px，收至 0.745 后为 104.692276 px。 |
| 滑铲时长 | 仍为同一 manifest 的取消时长；测试循环含结束 tick 共 20 tick。无敌起止不变。 |
| R1 电缆 | 一次滑铲后中心 x=1261.1921，整身越过所需 x>1252，并恢复站立。 |
| 视觉衔接 | 起跑 rate=1；刹停显示 tick 8–13；转身最多 5 tick，中途反打重启；移动轻落地 3 tick；重落地显示 tick 0–6 后第 7 tick 接跑。 |
| 地图间距 | R4、R7 均为 510 px，无需扩大至 550 px。 |

## 检查

本次使用仓库 Godot 4.7.2，仅运行 `motion_feel_checks` 和 `reachability_checks`。红灯来自本次修复前的阶段 2 工作树，不是 98c5274。前次阶段 2 的旧版对照日志仍保留在 `.scratch/stage2-motion-red.txt`、`.scratch/stage2-reach-red.txt`。

| 套件 | 红灯 / 绿灯结果 |
|---|---|
| `motion_feel_checks` | 本次红灯 122/379 项失败；修复后 367 项通过，退出 0。检查数随撞墙后分支而变：红灯持续错误跑步，绿灯其中 6 tick 播刹停，最后单独检查完整刹停序列。转身和轻落地现有检查均通过。 |
| `reachability_checks` | 扩扫描并修正早停后，修柱前红灯仅柱位置 1/2818 项失败；修柱后 2818 项通过，561 次尝试，退出 0。 |
| `action_checks` | 本次未运行；前次阶段 2 记录为 38 项通过。 |
| `traversal_checks` | 本次未运行；前次阶段 2 记录为 50 项通过。 |
| `combat_checks` | 本次未运行；前次阶段 2 记录为 45 项通过。 |
| `slice_route_playthrough` | 由 Claude 在沙箱外运行 |

可达性每个房间/层扫描 11 个起跳位置 × 16 个二段跳时机，共 176 次实际二段跳（其中 80 次 coyote），另加 11 次单跳。时机为 `[5, 10, 15, 20, 25, 30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50]`；三组共 528 次二段跳 + 33 次单跳 = 561 次，全部未绕过。R4 现实起跳 → 半空记忆 → 闸前现实的路线成功，最终站在 `(8049.163, 545.924)`。

越岸按 `is_on_floor()`、中心 `x >= far_edge - body_size.x / 2`、脚底高度 `<= floor_y + 2` 联合判定；身宽 32 px，R7 / R4 的越岸中心阈值分别为 17114 / 7894。

| 位置 | 台面高度内最远中心 x | 对岸起点 x |
|---|---:|---:|
| R7 现实层，桥未升起 | 17097.60 | 17130 |
| R7 记忆层 | 16828.93 | 17130 |
| R4 现实层 | 7877.55 | 7910 |

本次汇总红灯、绿灯输出分别为 `.scratch/stage2-fix-red.txt`、`.scratch/stage2-fix-green.txt`；可达性各次扫描及退出码另存 `.scratch/stage2-fix-reachability-red.txt`、`.scratch/stage2-fix-reachability-green.txt`。普通模式动作检查通过后，再以 `--fixed-fps 60` 对照，367 项和全部测量值一致；可达性使用该选项关闭实时等待，物理仍为 60 Hz、每帧 1/60 秒，未修改 `Engine.time_scale`。扩扫描最初暴露了 48/50 tick 第二跳前提前结束的问题，原始失败也保留在红灯日志中，修正后每组 176 次二段均真实执行。

全量回归及 `slice_route_playthrough` 由 Claude 在沙箱外运行。本次保留了沙箱不能写 `user://` 日志、证书库读取等环境错误；未改变用户目录或绕过沙箱。

## 证据

目录：`production/qa/evidence/slice-review-2026-11-03/stage-2/`。

本次 5 张均为非 headless 的真实 Godot 窗口渲染，1280×720；已逐张打开，均有完整场景，无空帧。命令：`Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/capture_stage1.gd -- --stage2-maps-only`。

| 截图 | 实际看到的情况 |
|---|---|
| `01-r4-fault-present.png` | 断层全段及左右台面同屏，东侧地标柱底座落在台面上，不再悬在坑中。现实层按原层规则不显示记忆闸门，能看到对应位置及地标柱。 |
| `02-r4-fault-memory.png` | 对应断层处为连续地板，地标柱与现实层位置对应，前方隔断与东侧闸门可见。 |
| `03-r7-bridge-present-lowered.png` | 二层桥洞完整露出，桥面位于底层；桥面贴图连续覆盖全宽。分流器在左侧，右上出口闸门可见。 |
| `04-r7-bridge-present-raised.png` | 桥面已升至二层并接到两侧台面，整段贴图连续覆盖，没有加宽后的裸露尾段；分流器和右上闸门仍在画面内。 |
| `05-r7-bridge-memory.png` | 记忆层桥洞、左侧上下两道闸门、分流器及右上闸门可见，通向上层的楼梯完整。 |

采集退出 0，日志为 `.scratch/stage2-fix-map-capture.txt`。同时保留日志中着色器缓存写入失败和退出时 RID / ObjectDB / 资源残留警告；未将这些警告写成无警告通过。

以下为前次阶段 2 留存，本次未重新采集：六段 `旧 | 新` GIF 为 `run-start-old-new.gif`、`run-stop-old-new.gif`、`turn-old-new.gif`、`light-land-old-new.gif`、`heavy-land-old-new.gif`、`jump-old-new.gif`，每侧共 296 帧；各有一张并排 PNG 预览，另有旧/新完整窗口 PNG、`samples-old.csv` 和 `samples-new.csv`。前次记录已查看多张最终图片，重落地预览 tick 44 显示新版已接 run、旧版仍在 heavy_land。

前次动作采集的旧/新均使用真实玩家、同一平地标尺与固定机位；渲染帧保留于 `.scratch/stage2-capture-old/` 和 `.scratch/stage2-capture-new/`。前次记录的同一采集脚本 SHA256 为 `521DCF2FE3F6BC054992C7DEFFF0C19AB317C3A02941D8D3822FF2AC2042686A`，两工程一致。旧工程仅写入 `.scratch` 内。拼图脚本 `.scratch/stage2_motion_gifs.py` 使用已有 Anaconda/Pillow，无新增依赖。

## 边界与待确认

`CLAUDE.md`、`project.yaml`、`.gitignore`、`exports/`、`production/session-logs/` 的运行前改动保留；受保护文件 SHA256 与运行前快照一致。根 `project.godot` 未改，manifest 和精灵图未改。

代码、自动检查与对比证据完成后停止。主观手感仍待主程试玩确认；美术动作修整、R7 三机关和 R4 塌陷美术均按执行单留待后续阶段，未声称已完成试玩验收。
