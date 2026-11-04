阶段 1 执行记录（2026-11-03）

仅执行任务书 1-A、1-B、1-C、1-D。保留当前 `fix/slice-review-2026-11-03` 分支；未提交、推送或切换分支。未修改 CLAUDE.md、project.yaml、.gitignore、exports/、production/session-logs/ 或根 project.godot；这些路径里运行前已有的工作区改动原样保留。R7 重生、电源保存及三机关重排留到阶段 3。

本次修改的游戏文件：

| 文件 | 改动 |
|---|---|
| `game/slice/slice_builder.gd` | 只加一个小的 `state_piece()` 帮助函数，将层分组放到父节点，状态图保留自身显隐；记忆闸门碰撞高度限制为现有贴图高度。 |
| `game/slice/rooms/r2_corridor.gd` | 通风口使用状态图帮助函数；扑击提示改为本地化英文，教后滑或跳开、等扑空。K 仍只在被压住后提示。 |
| `game/slice/rooms/r5_staff.gd` | 现实/记忆面板隔离；状态图、主拉杆、服务门碰撞和交互提示统一从 progress/is_powered 刷新，覆盖错误顺序、重生和直接通电。 |
| `game/core/feel/feel_fx.gd` | 顿帧发出冻结信号，保持正的物理步长；FX 按原实时期限恢复；返工将 `slow_motion` 恢复为原赋值。 |
| `game/slice/slice_world.gd` | 维护冻结标志，暂停玩法物理回调并恢复先前启用者；保留碰撞、FX、镜头、HUD 和卡片暂停所有权。 |
| `game/slice/rooms/r7_hydraulics.gd` | 两段楼梯最后一幅美术裁到剩余 87 px，保留 435×300 原坡道、记忆层限定、房间布局和旧机关规则；桥中屏障改为上下两道 304 px 闸门，下道 y=296..600 不变，上道 y=-8..296，碰撞与各自贴图一致。 |
| `game/data/text.csv`、`game/data/text.en.translation` | 新增并由 Godot 导入 `R2_POUNCE_HINT`。 |

新增 `game/tests/layer_state_checks.gd`、`moving_bridge_hitstop_checks.gd`、`slice_collision_checks.gd`、`capture_stage1.gd` 及各自 Godot UID；返工新增仅覆盖真实 R7 的 `reachability_checks.gd`，并为现有截图脚本增加 `--r7-barrier-only` 参数。新增本记录和指定目录的证据。没有新增玩法系统、框架、依赖或游戏素材。1-B 使用首选玩法冻结方案，未用 time_scale 下限替代顿帧；返工删除慢镜头参数的正值防护，`slow_motion` 恢复为 `_slow_scale = time_scale`。

使用指定的 `output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe`（实际版本 4.7.2.stable.official.ed1daf0bf）。**任务书旧基线 27/29 成立**，由 Claude 在 Codex 沙箱外实测：旧非渲染 `*_checks.gd`、`slice_route_playthrough.gd`、`playthrough.gd` 合计 29 套旧套件，27 套通过；仅 `foreground_freight_checks` 有 2/9 失败，`foreground_motion_checks` 超时。

上一轮漏跑 `tests/playthrough.gd`，并错误将 26 套无头模式等待绘制帧的 `*_render_checks.gd` 纳入任务书基线；这些渲染套件不属于上述 29 套。`run_checks` 的沙箱内 5/82 失败，以及 `pressure_checks` 的存档断言失败、空 FileAccess 错误和超时，均由沙箱不能写用户目录造成；Claude 在沙箱外实测两套均通过，不能记为既有游戏失败。上一轮原始记录保留在 `.scratch/stage1-baseline.txt`、`.scratch/stage1-baseline-logs/` 和 `.scratch/stage1-regression.txt`，原报告据此作出的基线及全量回归结论由本段替换。

上一轮新增测试先在旧代码上失败，合并输出在 `.scratch/stage1-red.txt`，之后才开始修复。下表前三套的最初红灯为上一轮记录；碰撞检查的最新绿灯及 R7 可达性红绿结果已按本轮更新：

| 新测试 | 红灯 | 绿灯 |
|---|---|---|
| `layer_state_checks.gd` | 1371/2834 失败 | 2834 项通过；R5 四阶段各切层 20 次，R2 伏击前后各切层 20 次，并复核 R1/R3/R6/R7 原安全显隐结构。 |
| `moving_bridge_hitstop_checks.gd` | 5/17 失败；真实 R7 桥上出现非有限坐标/速度 | 连续 20 次顿帧通过，位置/速度有限且无瞬移，冻结/恢复、动画、FX/HUD/镜头、迟加入弹体、卡片暂停重叠、原先禁用敌人的恢复均通过。采样断言数随实际帧数变化。 |
| `slice_collision_checks.gd` | 9/33 失败 | 返工前七道记忆闸门版本：33 项通过，两段 R7 楼梯止于原坡道终点。返工后八道闸门版本：35 项通过。 |
| `reachability_checks.gd`（本轮新增） | 当前返工前代码 9/36 失败：九次均落到记忆层 F2 东侧 | 增加上层闸门后 36 项通过，九次均被挡在 x≈16853.92，未落到 F2 东侧。 |

返工前绿灯输出在 `.scratch/stage1-layer-green.txt`、`.scratch/stage1-bridge-green.txt`、`.scratch/stage1-collision-green.txt`；上一轮全量运行的新测试输出合并在 `.scratch/stage1-green.txt`。上一轮沙箱内回归记录见 `.scratch/stage1-regression.txt` 和 `.scratch/stage1-regression-logs/`；当时渲染/前景运动套件每套 60 秒，其他套件每套 180 秒。

本轮先写 R7 测试并保存失败输出 `.scratch/stage1-fix-red.txt`，再加上层闸门，成功输出保存到 `.scratch/stage1-fix-green.txt`。每次先移除 `room.arc`，同时设置世界层、玩家层和 `player.collision_mask = world.body_mask(1)` 后调用 `apply_layer()`。从 F2 西侧 x=16480 助跑，三种起跳阈值 16704/16708/16712 与三种首次按住帧数 34/38/42 组合为九次；松开 2 帧，再按 14 帧，全程向右。离散物理帧实际起跳点一并打印，分别约 16705.07/16711.21/16717.34。执行完两次按键后等到落地或 y≥700；旧代码可能先落在下道闸门顶部，不能提前结束而漏掉第二次按键。

本轮只运行用户限定的五套检查，全量回归由 Claude 在 Codex 沙箱外运行：

| 检查 | 本轮结果 | 输出 |
|---|---|---|
| `reachability_checks` | 36 项通过，九次均未越过记忆层闸门 | `.scratch/stage1-fix-green.txt` |
| `slice_collision_checks` | 35 项通过，检查八道记忆闸门 | `.scratch/stage1-fix-collision.txt` |
| `moving_bridge_hitstop_checks` | 437 项通过，连续 20 次顿帧 | `.scratch/stage1-fix-bridge.txt` |
| `layer_state_checks` | 2834 项通过 | `.scratch/stage1-fix-layer.txt` |
| `slice_route_playthrough` | 44 项通过，102.4 秒，health=5、deaths=0 | `.scratch/stage1-fix-route.txt` |

截图保存在 `production/qa/evidence/slice-review-2026-11-03/stage-1/`：上一轮记录为 61 张实际运行截图，另有 7 张检查汇总图。本轮只用现有 `capture_stage1.gd -- --r7-barrier-only` 重拍 R7 记忆层桥中闸门，新增 `01-r7-memory-bridge-gates.png`，未重拍其他房间。原截图保留为历史证据。

| 文件范围 | 内容 |
|---|---|
| `01-r5-…` 至 `08-r5-…` | R5 通电前后、现实/记忆层的面板和服务门。 |
| `09-collision-…` 至 `50-collision-…` | R1–R8 两层，共 42 张分幅碰撞视图。 |
| `01-hitstop-old-…` 至 `05-hitstop-old-…` | 修复前五帧：旧代码顿帧后实际将 Elias 移到 x≈6271。 |
| `51-hitstop-new-…` 至 `55-hitstop-new-…` | 修复后五帧：Elias 保持在桥上 x=16900，FX 继续，之后桥和人物恢复运动。 |
| `56-r2-pounce-hint.png` | 新英文提示完整显示，无提前提示 K。 |
| `qa-contact-r1.png` 至 `qa-contact-r7.png` | 从原始截图生成并查看的检查汇总图。 |
| `01-r7-memory-bridge-gates.png`（本轮） | R7 记忆层桥中上下两道闸门及碰撞调试视图，一张截图覆盖 y=-8..600。 |

Run result: OBSERVED — 已打开本轮 `01-r7-memory-bridge-gates.png`，确认上下两道闸门完整可见，在 y=296 相接；F2 桥洞和闸门位置清楚。实际窗口运行保存一张截图，日志为 `.scratch/stage1-fix-capture.txt`。主程对主观手感的确认仍可在审查时完成。

碰撞检查清单（保留上一轮逐房间核对记录，R7 已按本轮测试及截图更新）：

| 房间 | 结果及遗留 |
|---|---|
| R1 | 地板顶面、柜子堆叠和电缆下沿与碰撞基本一致；舱门状态图切层保留。 |
| R2 | 连续地板和顶棚未发现新增明显错位；通风口状态与切层一致。 |
| R3 | 坍塌物与约 304 px 通道结构对应；记忆闸门无上方隐藏碰撞；工作台状态保留。 |
| R4 | 四道记忆闸门碰撞从 432 px 缩至贴图 304 px；两层断层区别保留。仍有既存 FAR_BURIED 埋堵上方约 127 px 隐形碰撞：世界 x=8900–8980、y=168–295；证据 `23-collision-r4-present-3.png` 屏幕约 x=708–788、y=168–295。本次列出，留后续布局/美术阶段处理。 |
| R5 | 未通电时服务门两层都阻挡，通电后解除；门图、断路器、拉杆及提示与逻辑一致。 |
| R6 | 平台与地板、低顶走廊、盖板表面对应；盖板原有父节点分组正确，开闭碰撞回归通过。水洼视觉可读性仍属后续阶段。 |
| R7 | 两段楼梯美术终点与原坡道一致，仍仅记忆层可走；桥中屏障改为上下两道 304 px 闸门，下道 y=296..600 不变，上道 y=-8..296，碰撞与各自贴图一致；桥/出口闸门保持旧规则。现实层塌落坡板仍为不可行走装饰，有可读性遗留，未补现实层楼梯碰撞。 |
| R8 | 两层连续地板与顶棚未发现新增明显错位；观景窗及结束逻辑本阶段不改。 |

Godot 的碰撞调试绘制会同时显示两层碰撞；蓝框出现在某层截图不等于该层实际阻挡，上一轮已核对 collision_layer。没有据此给现实层补记忆层楼梯或地板。

现实层另有旧问题：未升桥时能通过二段跳跨越。Claude 在沙箱外 77 次尝试中成功 6 次，属于帧级窗口；非本阶段引入，留阶段 2/3 处理，本轮不修。

沙箱内无法写 `user://logs`，旧存档套件也遇到用户目录写入失败；未改存档位置或绕过沙箱。本轮检查及窗口截图的原始日志保留了用户目录日志、证书库和渲染缓存等环境错误，截图文件已实际保存并查看。未进入阶段 2–5；R7 重生条目明确留到阶段 3。
