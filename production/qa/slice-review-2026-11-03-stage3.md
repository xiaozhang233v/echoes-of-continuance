# 垂直切片修改：阶段 3（2026-11-04）

执行依据：仓库根目录 `CODEX_TASK_slice-review-stage3-2026-11-04.md`，仅做阶段 3。实现、指定七套检查和窗口证据均已完成。

工作分支保持 `fix/slice-review-2026-11-03`。未提交、未推送、未切换分支。进入任务时已有的配置、日志和导出改动原样保留；受保护文件的 SHA-256 对比无变化。

## 改了什么

- 共用：新增唯一的类 `PowerLine`（及 Godot UID），宽 3、无抗锯齿、亮色 `#3fe0f5`；支持沿折线运行亮点、完成信号和取消。`SliceBuilder.power_line()` 创建所属图层的线路，不增加碰撞。
- `SliceRoom.hint_camera()` 临时切换镜头目标并将移动倍率设为 0，结束或重生后恢复目标、倍率和房间取景边界。测试／减少动态效果时跳过。截图发现正常房间边界会裁掉边缘出口，已用失败回归确认，再将提示期间的边界暂时解除。
- R5：入房、房内首次切记忆层从头演示，终端可重播；A、C 接点当帧换图并闪火花，对应线段点亮；拉杆立即压下，亮点运行约 1 秒后才供电开门；错误提示点名断路器，火花出现在按错位置，闭合接点每 0.18 秒逆序释放。通电和复位期间忽略输入，重生取消未完成的过程。
- R7：删除阀门和泵的旧流程，使用电源、桥／门分流、锁销三项状态。实现未锁拒绝切门、未到位拒绝插销、断电防夹、锁后保桥、失电关门及恢复供电重开。重生保留三项状态。
- R7 反馈：电源和分流拉杆状态图、常亮灯、上下标牌、两层相同折线、0.2 秒销杆插入、仅桥贴图轻沉回弹、现实层火花及轻震。工程师约 20.6 秒循环，无碰撞演示桥、线路和销杆同步，终端可重播。
- Arc：`HoundVariant` 原先没有休眠接口，因此在这个现有类中补充 `DORMANT`、`sleep()`、`wake()`，没有调整敌人数值。休眠时可见但不攻击、不受击或推击；供门且 Elias 到达现实层 F2 东才唤醒并进入 C4，未清除时重生回到休眠。
- 文字：向 `game/data/text.csv` 增加 40 个键，R5／R7 使用 `tr()`；已用 Godot 重新导入 `text.en.translation`。
- 同步更新：新测试 `puzzle_feedback_checks.gd`；既有 `vertical_slice_checks`、`slice_route_playthrough`、`moving_bridge_hitstop_checks`、`layer_state_checks`、`reachability_checks` 和 `capture_vertical_slice.gd`；`game/README.md` 与关卡文档的 R7、P4 部分。

没有新增图片／音频素材，没有新增机关碰撞，没有改 Elias 动作、敌人数值、v0.28 开场、`pressure_checks.gd` 或 R4 美术。

## 最终布局与路线

| 设施 | 位置 | 行为 |
|---|---|---|
| R5 面板／主拉杆／服务门 | 保持原位置 | A → C → 拉杆 → 线路亮点 → 开门 |
| R7 演示终端 | F1，x=15600 | 仅记忆层交互重播 |
| R7 电源 | F1，x=15780 | 开／关供电 |
| R7 分流 | F2 西，x=16470，半径 60 | 上为桥，下为门；未插销不能由桥切门 |
| R7 锁销 | F2 西桥头，x=16585，半径 60 | 桥到上止点后插入，不可拔出 |
| R7 检查点 | F2 西，`r7_f2` | 首次到达记录，Arc 失败后不用重爬西楼梯 |
| Arc | F2 东，`F2_EAST.x + 220` | 完成机关并走上东平台才开始战斗 |
| R7 出口 | F3，原 GATE | 供门后打开；断电关闭，保留防夹 |

路线为：F1 现实层开电源 → 记忆层西楼梯 → F2 西现实层升桥、插销、分流到门 → 过桥 → Arc → 记忆层东楼梯 → F3 现实层过门。两段楼梯和记忆层闸门原有碰撞均保留。

## 检查结果

Godot：仓库便携版 `4.7.2.stable.official.ed1daf0bf`。仅运行执行单指定的七套检查，另执行必需的资源导入和窗口截图。

| 检查 | 结果 |
|---|---|
| `puzzle_feedback_checks` | 78 项通过，退出 0 |
| `layer_state_checks` | 2,836 项通过，退出 0 |
| `moving_bridge_hitstop_checks` | 435 项通过，20 次顿帧，退出 0 |
| `slice_collision_checks` | 35 项通过，退出 0 |
| `vertical_slice_checks` | 74 项通过，退出 0 |
| `slice_route_playthrough` | 52 项通过，零死亡，退出 0 |
| `reachability_checks` | 2,818 项通过，561 次尝试，退出 0 |

原始红灯保存在 `.scratch/stage3-red.txt`：旧代码 60 项检查中 45 项失败，无脚本解析错误。随后增加防夹、重生回调取消、火花位置及镜头检查，最终新套件为 78 项。镜头取景新增断言先以 1/78 失败，记录为 `.scratch/stage3-camera-red.txt`。

最终七套输出合并到 `.scratch/stage3-green.txt`，各套原始输出也保存在 `.scratch/stage3-<suite>.txt`。检查驱动有两处必要修正：

1. 新测试按真实物理帧推进移动桥，等待 `AnimatableBody2D` 提交坐标；保留所有行为断言。
2. R7 新增检查点会改变旧可达性扫描所复用的出生位置，因此扫描改为每次使用原来固定的助跑坐标和站立高度。保留全部 2,818 项断言和 561 次尝试，未降低门槛。对应失败记录为 `.scratch/stage3-reachability-checkpoint-red.txt`。

| 扫描 | 改动前最远落点 x | 改动后最远落点 x |
|---|---:|---:|
| R7 现实层 | 17097.60 | 17097.60 |
| R7 记忆层 | 16828.93 | 16828.93 |
| R4 现实层 | 7877.55 | 7877.55 |

可达性没有变差。改动前结果保存在 `.scratch/stage3-reachability-before.txt`。`git diff --check` 通过，受保护文件对比记录为 `.scratch/stage3-protected-before.json`。

## 窗口证据

采集命令：

```powershell
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/capture_vertical_slice.gd -- --stage3 --window=1280x720
```

Run result: OBSERVED — 真实窗口渲染的最终 18 张 1280×720 截图已逐张打开；可见 R5 亮点与通电差异、R7 销杆位移、线路分支、关门后保桥及两层演示。提示镜头中的出口门完整进入画面。

证据目录：[stage-3/](evidence/slice-review-2026-11-03/stage-3/)。采集退出 0，日志为 `.scratch/stage3-capture.txt`。

| 文件 | 核对内容 |
|---|---|
| `01-r5-initial.png` | 初始断路器和暗线路 |
| `02-r5-a-closed.png` | A 闭合、第一段点亮 |
| `03-r5-a-c-closed.png` | A+C 闭合、第二段点亮 |
| `04-r5-power-pulse-halfway.png` | 亮点在途中、服务门尚未开 |
| `05-r5-power-restored.png` | 全线常亮、服务门已开 |
| `06-r5-breaker-b-tripped.png` | B 跳闸提示和对应接点火花 |
| `07-r5-memory-demonstration.png` | 记忆职员在面板演示 |
| `08-r7-initial.png` | 电源关闭、总线暗 |
| `09-r7-power-on.png` | 电源压下、总线亮，门仍联锁 |
| `10-r7-bridge-raised.png` | 分流朝桥、桥升到 F2，Arc 仍休眠 |
| `11-r7-reroute-refused.png` | 未插销切门被拒绝 |
| `12-r7-pin-inserted.png` | 销杆滑入桥架、接点火花 |
| `13-r7-gate-camera-hint.png` | 实际镜头提示中的出口 |
| `14-r7-gate-open.png` | 闸门上移，通路打开 |
| `15-r7-supplied-lines-overview.png` | 供门支线亮、桥支线暗，现实层走线全览 |
| `16-r7-power-off-bridge-held-gate-closed.png` | 断电线路暗、桥保持、门关闭 |
| `17-r7-memory-bridge-demonstration.png` | 工程师、演示桥和插入销杆 |
| `18-r7-memory-lines-overview.png` | 对应的记忆层折线和演示桥 |

截图通过房间入口定位和直接调用真实交互流程布置状态；部分全览调整相机中心／缩放，镜头提示图则使用真实 `hint_camera()`。演示截图等待真实职员／工程师循环到达相应步骤。截图不代表首次玩家盲玩结果。R7 长横线位于站立区上方，竖线沿设施及墙面，检查中未见线路横穿 Elias 的站立身体区域；记忆演示没有现实层状态图串入。

## 日志限制与尚未完成的验证

- 沙箱无法写入 `user://` 日志、编辑器设置／缓存，另有根证书库读取错误、窗口着色器缓存写入错误。已保留原始日志，不算作游戏逻辑失败。
- 部分既有脚本退出时有 1 个 CanvasItem RID、7 个 ObjectDB 对象、4 个资源残留提示。阶段 2 的 `.scratch/stage2-regression2/vertical_slice_checks.gd.txt` 已有相同记录；本次未扩展到退出清理工作。这里的“通过”指断言及进程退出结果，不表示日志无警告。
- 独立只读审查未发现必须修复的实现问题。两项后续自动化覆盖建议保留：R7 全部控制图／线路的跨层状态组合，以及演示桥／线路／销杆复原输出的完整断言。目前自动化检查规则与重播时机，窗口证据核对代表性显示状态。
- 本阶段要求的实现和窗口证据没有遗留项。全量回归由 Claude 在沙箱外运行；5 名首次玩家试玩由主程安排。**未声称手感或首次玩家可读性已确认。** 阶段 4 未开始。

## 缺少的声音

本阶段按执行单不新增音频系统或音效文件，以下声音仍缺失：

- R5 断路器接点闭合、主拉杆动作和电流通电声；以即时换图、接点火花、沿线亮点替代。
- R5 错误跳闸与逐个复位声；以点名提示、错误接点火花和可见逆序复位替代。
- R7 电机启动／停机和分流档位切换声；以拉杆方向、常亮灯和有效支线替代。
- R7 锁销插入、机械锁定及承重落座声；以销杆滑动、桥贴图轻沉回弹、火花和轻微震屏替代。
- R7 桥升降及闸门驱动／开闭的机械声；以实际运动、线路状态和首次开门镜头提示替代。

## 阶段 3 返工（2026-11-04）

仅调整 `r7_hydraulics.gd` 的三项表现：两层共用的销杆下移至桥端结构高度，收回位置落在底座内，改为金属灰并加 1 px 亮边，接点火花同步下移；门线末段改接左门框顶部，移除门下残段；`_build_deck()` 新增 layer 参数，记忆桥传入 KitCatalog 的 `&"memory"`，确认 `tower_pin_a` 原有 BOTH 调用已分别使用两层贴图。未改机关状态、联锁、碰撞或动画时长；未升起及移动中的桥仍拒绝插销。

Run result: OBSERVED — 已用真实窗口重拍并逐张打开 `stage-3/` 的 **12、13、15、17**（1280×720），确认销杆压住桥端、门下无交叉残段、记忆桥无现实层藤蔓和破损；其余 14 张文件哈希未变。定向采集复用原脚本的 R7 流程，临时入口为 `.scratch/stage3-fix/capture_selected.gd`。仅运行 `puzzle_feedback_checks`（78 项通过）和 `layer_state_checks`（2836 项通过），两项及截图采集均退出 0，`git diff --check` 通过；日志保存在 `.scratch/stage3-fix/`，仍有上文已记录的沙箱日志／证书／缓存与退出资源警告。全量回归留给 Claude；未提交、推送或切换分支。
