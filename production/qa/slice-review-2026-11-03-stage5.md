# 阶段 5：已知问题收尾与总验收

执行依据：`CODEX_TASK_slice-review-stage5-2026-11-04.md` 及返工单 `CODEX_TASK_slice-review-stage5-fix-2026-11-04.md`。只执行阶段 5，不提交、推送或切换分支。返工采用 Bulwark **1.35／120 px**，并只将对应陷阱断言的等待上限由 120 改为 150 帧；**中性待机最大重叠 2.93 px，严格 3 px 检查及三套指定检查全部通过**。本文保留上一轮阶段 5 的历史证据；返工重拍并打开确认 10 号截图，非待机姿态遗留和全量回归仍分别记录。

2026-11-04 第二次返工（`CODEX_TASK_slice-review-stage5-fix2-2026-11-04.md`）：将 `plunge_pulse_checks.gd` 六处贴近落点的敌人布置改为生成后按双方身体半宽之和加 2 px 间隙定位，保持在落地判定框内；断言及游戏代码不变，仅运行 `plunge_pulse_checks`，修前复现 2/56 失败（退出 1），修后 **56/56 通过（退出 0）**；原有日志写入、根证书读取及退出资源残留提示仍存在。

## 修改与取舍

生产代码仅修改 `game/enemies/hound/hound.gd:49`、`game/enemies/bulwark/bulwark.gd:47` 的 `body_ratio.x`。本次返工保留猎犬 108 px，将 Bulwark 从上一轮的 112 px 加至 120 px；测试代码只改 `vertical_slice_checks.gd` 中 `the open hatch drops it` 的等待上限并补原因注释，断言内容不变。高度、Elias、动作 manifest、陷阱规则均未改；变体场景没有覆盖该字段。

`enemy_body_checks.gd` 上一轮先增加红灯：真实走到身体接触位置，再按 manifest 帧、pivot、缩放和朝向，取 alpha ≥ 0.5 的逐行不透明轮廓，计算两套中性待机动画所有帧组合的最坏水平交叠，覆盖双朝向。原始红灯 `.scratch/stage5-red.txt` 为 **4/47 失败**，不是脚本错误。本次返工改宽前复跑为 **2/47 失败、退出 1**，均为 112 px Bulwark，双朝向重叠 6.92／6.93 px；日志 `.scratch/stage5-fix-enemy-body-before.txt`。

| 对象 | 原 ratio.x／身体 | 最终 ratio.x／身体 | 原待机重叠 | 最终待机重叠 |
|---|---|---|---:|---:|
| 猎犬 | 1.05／68×51 px | 1.66／108×51 px | 22.93 px | 2.93 px |
| Bulwark | 1.15／102×82 px | 1.35／120×82 px | 11.93 px | 2.93 px |

猎犬 108 px 是满足中性待机目标的最小整数身体宽度，少 1 px 时重叠为 3.43 px。Bulwark 最终 120 px 的双朝向待机重叠最大为 2.93 px，少 1 px 时最坏为 3.43 px。上一轮 120 px 曾使 `vertical_slice_checks` 出现 **1/74 失败：the open hatch drops it**，原日志 `.scratch/stage5-vertical-slice-wide120-failed.txt` 保留为等待窗口不足的历史证据。

上一轮定向探针复用原陷阱流程：前缘进入盖板 20 px 就开盖，较宽身体的后缘仍由右侧地板支撑，必须多走一段才能落下。120 px 宽在第 128 个物理帧进入 `falling`，112 px 为第 119 帧，相差约 0.15 秒；前者超出原 `until(...,120)` 的 0–119 帧窗口。证据 `.scratch/stage5-hatch-probe.txt`。**最终保留 120 px，以 150 帧等待窗口覆盖原有落下过程，取代上一轮为迁就等待常数而回退到 112 px 的结论。** `hatch_trap.gd` 的开盖时间仍为 3.0 秒，R6 没有覆盖该值；本次完整陷阱检查在 150 帧（60 Hz 下 2.5 秒）窗口内通过，验证落下早于盖板最早关闭时间。陷阱提示、绕后、坑内过载和 C3 重生相关断言均通过，未修改陷阱行为。

严格 3 px 检查覆盖猎犬与 Bulwark 的中性待机双朝向；最终套件结果见下表。3 px 不代表全姿态承诺：诊断覆盖常见非攻击接触姿态，在最终身体接触间距下得到以下双朝向最大几何上限。

| 帧组合 | 最大重叠 px |
|---|---:|
| Elias idle × 猎犬 dormant／windup／run／whiff | 4.93／5.93／7.93／10.93 |
| Elias idle × Bulwark walk／tell／turn | 0.00／13.93／8.93 |
| Elias idle_armed × 猎犬 idle／Bulwark idle | 16.93／3.93 |

`idle_armed` 包含武器轮廓；所有帧组合的上限不表示每种组合会在实战中同时出现。攻击伸展、压住时的有意重叠也不能混写为“已消除”。中性待机与非待机姿态分别记录，后续姿态／碰撞取舍留主程。表中最终值来自 `.scratch/stage5-fix-enemy_body_checks.txt` 的运行诊断；独立标准库 PNG 复算脚本 `.scratch/stage5-pose-audit.py` 及原输出 `.scratch/stage5-pose-audit.txt` 保留为上一轮 112 px 配置的历史记录，没有当作 120 px 的新复算。

旧双犬测试和截图将中心放在相距 100 px 的位置，108 px 身体在第 0 帧、尚未运行追击前就已重叠。将这两处布置同步为真实 R6 的 120 px 出生间距（`r6_service.gd:81–84`），保留全部逐帧不重叠断言；真实房间未挪位。截图脚本另补阶段 4 的 C2 清场前置以唤醒 Bulwark，末段依据身体边缘放置 Elias，避免人为起始重叠。

## 指定检查

使用仓库 Godot **4.7.2.stable.official.ed1daf0bf**。本次返工仅重跑 `enemy_body_checks`、`vertical_slice_checks`、`room_readability_checks`；全量回归由 Claude 运行。上一轮阶段 5 的六套检查及两套旧开场诊断保留为历史记录，不代表在最终 120 px 配置下全部重跑。

| 检查 | 本次返工结果 |
|---|---|
| `enemy_body_checks` | **47/47 通过，退出 0**；Bulwark 双朝向待机重叠 2.93／2.92 px，严格 3 px 断言通过；跳过猎犬、头顶滑落、滑铲停止并保留保护、压住与分开、双犬排队等行为断言全部通过 |
| `vertical_slice_checks` | **74/74 通过，退出 0**；含 C3 陷阱落下／过载、绕后与重生，只有落下等待上限改为 150 帧 |
| `room_readability_checks` | **75/75 通过，退出 0**；陷阱提示与房间可读性检查通过 |

本次三套日志为 `.scratch/stage5-fix-enemy_body_checks.txt`、`.scratch/stage5-fix-vertical_slice_checks.txt`、`.scratch/stage5-fix-room_readability_checks.txt`。

上一轮在 Bulwark 112 px 下的结果为：`enemy_body_checks` 45/47、退出 1；`combat_checks` 45 项、`hound_interaction_checks` 43 项、`vertical_slice_checks` 74 项、`room_readability_checks` 75 项、`slice_route_playthrough` 52 项均通过、退出 0。历史路线运行 97.6 秒，到达 R8、health=4、deaths=0；本次未重跑完整路线、combat 或 hound interaction。原六套输出汇总 `.scratch/stage5-green.txt` 原样保留，**green 是旧执行单要求的文件名，不表示该历史批次全部通过**；各套旧日志为 `.scratch/stage5-<suite>.txt`。

## 窗口与素材证据

上一轮阶段 5 的 Run result: OBSERVED — 身体阻挡、跳越、头顶滑落、滑铲保护、压住／分开、排队、切层拒绝轮廓、Bulwark 贴身和 C2/C3 边界已逐张查看；地面与空中炮弹受击及爆点已打开确认。本次返工只更新 10 号 Bulwark 截图，其余保留历史证据。

- `production/qa/evidence/enemy-body-blocking/`：上一轮 **11 张**全部覆盖并逐张打开，1920×1080；其中 10 号最后一次历史采集使用 112 px Bulwark，其余图片使用最终猎犬宽度。旧日志 `.scratch/stage5-body-capture.txt`、`.scratch/stage5-body-capture-final.txt`，均退出 0、无采集 timeout。本次以 `--only=10` 在最终 120 px 下完成 **10 号**定向复拍，已打开实际 1920×1080 PNG，确认 Elias 与 Bulwark 正面贴身、文件名标记 shift-0px；采集自然完成，无 timeout。日志为 `.scratch/stage5-fix-body-capture.txt`、`.scratch/stage5-fix-body-capture-errors.txt`；日志中的 `11 shots saved` 是脚本流程计数，不代表本次保存 11 张。08 号仍是切层过渡中的画面，单张不能证明完整追击过程；该行为由实体套件验证。
- `production/qa/evidence/elias-shot-reaction/`：真实 1280×720 窗口生成 **11 张**，采集退出 0；打开 02 地面受击、07 空中受击，可见人物受击亮身和爆点。脚本直接运行成功，没有修改炮弹或采集脚本。日志 `.scratch/stage5-shot-capture.txt`。
- `assets/environment/kit_v1/previews/pre_kit_sheet.png`、`mem_kit_sheet.png`：已重新生成并打开，当前地板舱盖位于地板组。原 `compose_frame.py` 导入缺少 NumPy／Pillow；Windows PowerShell 文件执行策略也阻止了初次备用脚本，未更改策略，最终复用 Godot 的 Image API 写成 `source/scripts/refresh_kit_sheets.gd`。按原分组、2400 px 宽度、部件原尺寸和背景缩放拼图，只读现有 PNG。最终尺寸为 2400×4984、2400×4137。哈希对照确认仅两张指定预览变化，部件、manifest 和其他预览未变；唯一新增源文件是获准的备用拼图脚本。

本次 10 号定向复拍命令：

```powershell
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64.exe --path game --windowed -s res://tests/capture_enemy_bodies.gd -- --window=1920x1080 --only=10
```

上一轮完整采集／素材总览命令（本次未重跑）：

```powershell
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/capture_enemy_bodies.gd -- --window=1920x1080
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/capture_shot_reaction.gd -- --window=1280x720
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --headless --path game --script ../assets/environment/kit_v1/source/scripts/refresh_kit_sheets.gd
```

## 两套旧开场测试：仅诊断

本节为上一轮阶段 5 的诊断记录，本次返工未重跑这两套检查或探针。

**货运检查：测试时间前提失配。** 普通 headless 复现 2/9 失败。`game/tests/foreground_freight_checks.gd:31–43` 等待 `process_frame`，却硬断言每步 `SPEED/60`，并假定 720 次处理帧能产生至少 3 次回卷；实现 `game/opening/foreground_freight.gd:22–30` 实际按 `delta` 移动，`:73–77` 按视窗裁切。

探针 720 帧只推进 5.606459 模拟秒、位移 1121.291800 px；实际步长 −4.556641 至 −0.727783 px，相对真实 travel 增量的最大误差仅 0.000241 px。只发生 1 次回卷且 `hidden_reset=true`，第二项失败来自 `resets >= 3`，不能据此说在窗内重置。原测试不改代码，加 `--fixed-fps 60` 后 **9/9 通过、退出 0**。日志 `.scratch/stage5-foreground_freight_checks.txt`、`stage5-foreground-freight-probe.txt`、`stage5-foreground-freight-fixed.txt`。

建议保留断言，先明确固定 60 FPS 调用，约 15–30 分钟；若支持可变帧率，修改测试的时间累计／回卷边界检查，约 1–2 小时。没有证据表明是本轮开场逻辑回归。

**前景运动：headless 等不到绘制信号。** 原测试 15 秒超时；8 秒诊断探针确认卡在 `game/tests/foreground_motion_checks.gd:26`、循环 `i=0` 第一次 `await RenderingServer.frame_post_draw`。世界已就绪，处理帧 71→579、物理帧 42→282，`post_draw=0`、`display=headless`；不是加载或物理循环卡死。日志 `.scratch/stage5-foreground_motion_checks.txt`、`stage5-foreground-motion-probe.txt`。

建议保留此测试，安排到真实窗口的渲染验证批次，增加明确的模式检查／超时错误，约 0.5–1 小时。本轮没有修改、删除或跳过两套测试，也没有声称运动测试的窗口断言通过。

## 性能与输入测量

本节及 CSV 保留上一轮阶段 5 的窗口测量，当时 Bulwark 为 112 px。本次返工未重测性能或输入延迟。

新增 `game/tests/measure_slice_perf.gd`，复用现有采集器，在真实 Windows／OpenGL 窗口运行，1280×720、NVIDIA GeForce RTX 4070 Laptop GPU、VSync=1、物理 60 Hz；不使用 headless 或 `--fixed-fps`。每间房先预热，再停留／往返走动约 5 秒；R4 实际塌陷、R6 战斗、R7 实际放电各额外采样约 5 秒。最终采样时没有并行 Godot 测试。

```powershell
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/measure_slice_perf.gd
```

输出目录：[stage-5/](evidence/slice-review-2026-11-03/stage-5/)。`frame-times.csv` 保留逐帧数据，`frame-summary.csv` 为下表，`input-latency.csv` 保留每次按键结果；窗口日志 `.scratch/stage5-perf-console.txt`、`.scratch/stage5-perf-godot.log`。最终 **11/11 场景事件有效、12/12 输入成功，退出 0**。

| 房间／场景 | 帧数 | 平均 ms | P95 ms | 最差 ms | >16.7 ms 帧数 | >33.3 ms 帧数 |
|---|---:|---:|---:|---:|---:|---:|
| R1 停留／走动 | 896 | 5.586 | 5.686 | 34.912 | 1 | 1 |
| R2 停留／走动 | 883 | 5.669 | 5.685 | 22.367 | 5 | 0 |
| R3 停留／走动 | 900 | 5.562 | 5.670 | 15.633 | 0 | 0 |
| R4 停留／走动 | 872 | 5.740 | 5.684 | 43.024 | 5 | 4 |
| R5 停留／走动 | 877 | 5.707 | 5.697 | 40.434 | 5 | 2 |
| R6 停留／走动 | 880 | 5.688 | 5.685 | 39.263 | 4 | 3 |
| R7 停留／走动 | 883 | 5.669 | 5.670 | 40.521 | 4 | 2 |
| R8 停留／走动 | 896 | 5.586 | 5.662 | 17.099 | 1 | 0 |
| R4 塌陷／扬尘 | 860 | 5.820 | 5.696 | 60.430 | 9 | 4 |
| R6 战斗 | 889 | 5.630 | 5.670 | 33.829 | 3 | 1 |
| R7 战斗／放电 | 867 | 5.773 | 5.666 | 133.001 | 4 | 1 |

每行时长约 5.005 秒，共 55.060060 秒、9703 帧；41 帧超过 16.7 ms、18 帧超过 33.3 ms。逐帧 CSV 独立复算与汇总一致，记录在 `.scratch/stage5-perf-verification.txt`。R4 确认 `collapsed` 且有特效节点；R6 有 184 个呈现帧检测到敌人攻击、73 帧记录玩法命中冻结；R7 有 216 个敌人攻击帧，末尾 Arc 存活且处于 `attack`、供门有效、遭遇为 C4。R7 最长帧发生于样本第 0.927511 秒，敌人在攻击、`gameplay_frozen=0`、`time_scale=1`，不是设计命中冻结。第一轮脚本的主动连击先打断了 Arc，故 R7 `event=false`、整体退出 1；只调整测量输入让 Arc 放电后重跑全部场景，失败日志保留为 `.scratch/stage5-perf-initial-*.txt/log`，未把它算作有效战斗样本。

输入采用 `InputEventKey` 注入空格、J、Shift、Q，记录到首次真实状态变化的已完成物理帧数；每项 3 次，均为 **1 个物理帧**。

| 输入 | 检测的首次状态改变 | 物理帧数（3 次） | 边界观察耗时范围 ms |
|---|---|---|---:|
| 跳跃 | 竖向速度由地面变为向上 | 1／1／1 | 16.630–26.902 |
| 攻击 | combo_step 0→1 | 1／1／1 | 16.679–16.899 |
| 滑铲 | dodge_remaining 由零变正 | 1／1／1 | 16.587–16.733 |
| 切层 | current_layer 0→1 | 1／1／1 | 16.647–35.668 |

**卡顿分类：确实观察到孤立掉帧，未观察到空闲输入额外排队的物理帧。** 最差 133.001 ms 不应被平均值或 P95 掩盖；第一次 Q 的边界观察也达 35.668 ms，但状态仍在第一个模拟步变化。R6 的命中冻结则属于设计反馈，不能把所有画面停顿都计为丢帧。动画节奏／重量感尚需主程结合阶段 2 GIF 试玩，不能据此宣称“剩下全是动画问题”。本轮没有优化。

限制：这里测的是 `frame_post_draw` 的墙钟间隔，含脚本和系统调度，不是 GPU 耗时或屏幕扫描时间；不含场景加载／预热。输入结果是从程序注入到模拟状态的空闲动作样本，不是硬件按键到屏幕发光，也未覆盖战斗中的缓冲／取消窗口。日志仍有着色器缓存写入错误，尚未定位长帧根因；本机短样本不能替代其他硬件或长期运行评估。

## 文档与总验收

上一轮新建 `known-issues-2026-11-04.md`，逐项接续 11-02 的七条问题，保留 Elias 动作需 `sprite-gen`、音频系统／阶段 3 音效清单、首次玩家试玩、美术四项缺件和固定帧率运行要求；README 补 R4 断层通关、R8 重玩／退出，关卡文档同步 P2、R7 510 px 桥槽和 R8 现状，P4 三机关、联锁、断电和重生规则已核对。本次返工仅同步本报告及新版已知问题清单的 Bulwark 结论。

逐条对照原任务书第 7 节；本次返工仅更新指定三套检查和 10 号截图，其他条目保留历史依据：

| 原验收项 | 状态 | 依据 |
|---|---|---|
| 全量无头套件不比 27/29 基线差；新增测试全部通过 | **本次三套通过；全量待 Claude** | 严格中性待机 3 px 新断言全部通过；本次 enemy body 47、vertical 74、readability 75 项均通过、退出 0。全量回归由 Claude 在沙箱外运行，不将历史套件记作本次重跑 |
| R5 各阶段连续切层 20 次且状态一致 | 通过（历史自动检查） | 阶段 3 `layer_state_checks` 2836 项通过及窗口证据；本轮未改该机制 |
| 移动桥反复顿帧无瞬移／NaN | 通过（历史自动检查） | 阶段 3 移动桥 435 项、20 次顿帧通过；阶段 1/3 报告与截图保留 |
| 反向输入时方向一致、落地无姿态滞留 | 待主程 | 阶段 2 最新 fix2 `motion_feel_checks` 426 项通过、六组旧新 GIF 保留；动作素材和主观手感仍待确认，不能用本次输入响应替代 |
| 新跳跃不破坏 R4/R7 切层要求 | 通过（历史扫描／路线＋返工 vertical） | 阶段 4 `reachability_checks --fixed-fps 60` 2818 项／561 次尝试；上一轮 112 px 配置的完整路线通过。本次 vertical 74 项通过，未重跑路线 |
| 主要可站／可挡结构与碰撞一致 | 通过（历史结构检查＋返工可读性），美术待主程 | 阶段 4 的两层全景、正常镜头断层证据与碰撞检查保留；返工可读性 75 项通过。非待机贴图重叠和四项美术遗留单列，没有宣称美术最终签核 |
| 各阶段截图和 GIF 齐全 | 通过（历史文件与观察＋10 号返工观察） | 上一轮清点 stage-1 有 69 PNG；stage-2 有 13 PNG＋6 GIF；stage-3 有 18 PNG；stage-4 有 60 PNG；阶段 5 两目录各 11 PNG＋两张总览及 CSV。历史数量含返工／对比图，本次只重拍并打开确认 10 号 |
| README、关卡 P4、已知问题同步 | 通过 | 两份现状文档已核对，新版已知问题清单已建立 |
| 记录帧耗时／输入延迟并判断卡顿类别 | 通过（历史测量），主观手感待主程 | 上一轮 11 个真实窗口场景及 12 次输入已记录；观察到孤立长帧，未见空闲输入额外物理帧排队，动画节奏不能仅靠本测量下结论。本次未重测、不实施优化 |

## 范围与环境

没有新增游戏系统、类、配置或素材部件。上一轮开始时已有的 `CLAUDE.md`、`project.yaml`、`.gitignore`、`exports/`、`production/session-logs/` 改动保留，根目录 `project.godot` 未改；上一轮与 `.scratch/stage5-protected-before.json` 的 SHA256 对照未发现变化。返工只涉及 Bulwark 宽度、单条陷阱断言的等待上限及注释、两份 QA 文档和 10 号截图。未提交、推送或切换分支。

引擎原始日志保留用户目录日志写入、系统根证书读取、窗口 GLES 着色器缓存写入及部分既有退出资源残留提示。它们与断言结果分别记录。上一轮文本文件 `git diff --check` 通过；包含 PNG 的全范围检查曾因 Git LFS 无权写 `.git/lfs/tmp` 失败，未改变沙箱或 LFS 配置，改用文本路径检查及资产哈希验证。首次玩家试玩、最终手感／美术签核和全量回归不在本次已完成结论内。

本次返工前后对 6885 个已跟踪及未忽略的未跟踪文件进行哈希对照，只有上述五个目标文件变化，无文件新增或删除；其余 10 张身体截图未变。四个文本文件的前后差异检查无空白错误，已跟踪代码的 `git diff --check` 也通过；`vertical_slice_checks.gd` 仅有既有 CRLF 规范化提示。结束时无残留 Godot 进程，分支仍为 `fix/slice-review-2026-11-03`。
