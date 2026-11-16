# 补帧、下落、跑步修正接入记录（2026-11-15）

按 `CODEX_TASK_move-integration4-2026-11-15.md` 完成指定动作接入。13 套指定检查全部 exit 0，共 **4264 项断言**；81 格源像素检查通过。真实窗口采集 1120 帧，输出双向动作的 24 个 GIF，证据目录小于 40,000,000 字节。**没有确认游戏手感。**

分支仍为 `fix/slice-review-2026-11-03`，HEAD 仍为 `878bdf9c106611082a82567e1aa2b0bca1edb4b3`。未提交、推送、切分支、联网、生成美术、使用 computer-use 或浏览器。比较基线是本轮开始时的实际工作区，保留原有未提交修改：`.scratch/move-integration4-baseline/`。

## 修改文件与范围

本轮在基线的 10,562 个文件中仅修改以下 **16 个文件**，没有删除文件或范围外变化。另新增本报告及 `production/qa/evidence/elias-move-2026-11-15b/` 的验证记录与证据。

- `assets/characters/elias_final/source/export_godot.py`：扩展既有 `--clips` 局部导出，读入指定来源；已烘焙下落帧直接拼接，避免再次平移。保留原 manifest 的局部值替换方式。
- `assets/characters/elias_final/source/retime_final.py`：更新既有 `MOVE_CLIPS`、`MOVE_TIMING`、`MOVE_UP`，保留游戏使用的 phase／y_ref，去掉预览字段。
- `assets/characters/elias_final/source/check_move_pixels.py`：更新本轮目标及独立时序期望，逐格校验源帧、平移、镜像和非目标字节。
- `game/assets/characters/elias/manifest.json` 及 `sprites/char_elias_{jump_rise,jump_fall,jump_fall_long,jump_land,deflect,run_start,run_stop,run}.png` 共 9 个文件。
- `game/tests/motion_feel_checks.gd`、`game/tests/hound_interaction_checks.gd`：更新旧时序断言并增加保持帧、入口时刻检查，未放宽行为约束。
- `game/tests/capture_move.gd`、`game/tests/make_move_evidence.py`：沿用现有采集／打包脚本，新增 `--movement-only` 模式，保留原模式；补充起跑到急停、弹刀及下落七格检查页。

`player.gd`、`player_texel1.tscn`、`elias_visual.gd`、物理、攻击、敌人参数和关卡均与本轮基线逐字节一致。全部 **3421 个 final_move 文件未改、未删**；其中导出直接依赖的 fix3／fix8／fix15／fix17／fix18／fix21 共 668 个文件另有专门哈希核验。

## 片段时序与来源

所有 tick 均为 1/60 秒；jr2 的 1 tick 是进入保持帧的最短时长。

| 片段 | 最终帧序列与 tick | 总长及结束方式 |
|---|---|---|
| jump_takeoff | 原 j1 2、jt 1、L1 2，未改 | 5，接 rise |
| jump_rise | fix17 jr1 3、原 L2 5、fix17 jr2 1 | 9，非循环、hold_last |
| jump_apex | 原 L3，未改 | 9，原速度切换逻辑 |
| jump_fall | fix18 ja1 七格，1／1／1／1／1／1／8 | 14，hold_last |
| jump_fall_long | fix18 ja1 末格 | 6，非循环、hold_last |
| jump_land | 原 j6 2、原 jl 2、fix17 jl2 2 | 6，接 idle |
| deflect | d1 2、dm1 2、dm1b 2、d2 3、d3 3、dm2 2、dm2b 2、d4 3、d5 7 | 26，接 idle_armed |
| run_start | rs1 2、rsA 2、rs2 2、rsB 2、rs3 1 | 9，接 run |
| run_stop | st1 2、stA 2、st2 2、st3 1、stB 1 | 8，接 idle |
| run | fix21 run48_0 至 run48_47，各 1 tick | 48，原循环 |

新增中间帧均来自 fix17；保留帧来自原注册源：L2 使用 fix8，起停旧帧使用与原缓存完全一致的 `final_move/pixel/`，落地和弹刀旧帧使用 fix15。rise 三格相对原画布仅平移 y=-5／-18／-24；下落的 y=-24／-22／-20／-18／-16／-14／-12 已在 fix18 帧中烘焙，导出不再移动一次。整个 jump_fall 条图的 RGBA 与 `fix18/jump_fall.png` 一致，同时每格等于 ja1 源帧加批准平移。

run 的 manifest **全部不变**，包含 vx、dx、事件和尘土特效。起跑／急停的旧参考位移按新帧区间重新分配，合计仍为 32.14／12.26 art px，急停新增末 tick 的参考位移为零；实际运动仍由原玩家物理决定。

deflect 逐帧 dx／vx 照 fix17 使用，沿用已有逐帧平均速度表示，未恢复不被运行时使用的逐 tick 预览字段；总后退保持 11 px。实测左右均为 **10.999817 px**，逐帧为约 `[-2,-2,-2,-2.599915,-1.799927,-0.599976,0,0,0]`。

二段跳翻滚的原 18 tick 及 D5 上升／顶点保持不变，之后按原速度阈值进入 ja1 下落。manifest 中 F1／F2 引用从 13 处降为 0；原文件保留。没有独立的废弃条图索引需要额外删除。

## 状态切换与字节检查

无需修改 `elias_visual.gd`：rise 非循环保持 jr2 时，`_airborne` 仍按 -100／100 的竖直速度阈值切换 apex／fall。新增检查覆盖“超过 9 tick 后保持 jr2，再按速度进入 apex”；单跳及二段跳均检查 ja1 下落。

`moving_land_from_tick=2`、落地 `cancel_from=4`、移动落地保持 3 tick、`run_stop_from_tick=0`、急停 `cancel_from=0` 均未改变。实测制动仍为 5 tick／12.0453 px，单跳仍为 45 tick／113.830978 px 顶点，跑跳仍为 45 tick／276.165585 px 距离。

像素检查通过 **81 格**；恰好 8 张目标 PNG 改变，另外 **58 张 Elias PNG 哈希不变**，导出文件集合不变。manifest 只遮蔽允许变化的字段值后比较原始 UTF-8 字节，未列出字段、run 整项、三击及全部特效保持原字节。复制最终输出后重复执行同一 `--clips` 导出，manifest 和所有 PNG 仍逐字节一致。

记录：`move-pixel-checks.json`、`export-verification.json`、`export-replay.log`、`scope-verification.json`。独立只读复核未发现需要修正的问题；本轮代码的差异空白检查通过。

## 测试结果

Godot 实测版本 `4.7.2.stable.official.ed1daf0bf`。全部指定检查使用 `--headless --fixed-fps 60 --path game --log-file <工作区绝对路径> -s res://tests/<name>.gd`，等待实际进程退出，包括完整路线。

| 检查 | 通过断言数 |
|---|---:|
| motion_feel_checks | 575 |
| reachability_checks | 2818（561 次尝试） |
| foreground_freight_checks | 9 |
| three_hit_checks | 333 |
| air_moves_off_checks | 53 |
| combat_checks | 45 |
| defense_checks | 51 |
| hound_interaction_checks | 108 |
| enemy_body_checks | 47 |
| variant_and_feel_checks | 55 |
| slice_foundation_checks | 44 |
| vertical_slice_checks | 74 |
| slice_route_playthrough | 52；health=4、deaths=0 |
| **合计** | **4264；全部 exit 0** |

旧巡犬断言在修改前先复现 **5/65 失败及旧七元素数组越界**：它仍期待七格弹刀。已先报告，再更新为 fix17 九格和相应位移；11 px 总后退、26 tick 总长、tick 16 可取消、伤害／易伤和防御约束均保留。旧失败日志为 `logs/hound-old-assertions.*`，最终成功为 `logs/hound-updated-assertions.*`。最终 13 套结果及原命令在 `test-results.json`，详细日志在 `logs/`。未执行清单外全量回归；按任务交由 Claude 在沙箱外运行。

## 真实窗口证据与查看范围

目录：`production/qa/evidence/elias-move-2026-11-15b/`。最终字节数、文件清单和 SHA-256 见 `evidence-inventory.json`，上限为 40,000,000 字节。原始 1280×720 PNG 留在 `.scratch/elias-move4-capture/frames/`，没有放进证据目录。

复用 `capture_move.gd -- --movement-only`，实际非 headless Godot 窗口渲染，采集 1120 个连续物理帧，exit 0、failures=[]。原地跳、跑跳、二段跳、闪避、起跑至急停均左右两向；另补双向 deflect，避免把 slide 闪避当成新增弹刀帧的证据。弹刀由真实玩家的 `recoil_from_block()` 触发，这段用于检查反应动画及后退，不声称记录了敌人碰撞。

每个动作／方向均输出 `*-1x.gif` 与 `*-4x-slow.gif`，共 **24 个**。常速每 2 tick 取一帧，严格 30／40 ms 交替；慢速为 120／160 ms。全部 GIF 已打开解码，帧数、每格时长、共享调色板后的 RGB 与采集源逐帧一致。规定的 30／40 ms 量化平均为 35 ms，较两个物理 tick 的 33.33 ms 约慢 5%，未擅自修改指定节奏。

每 2 tick 采样可能跳过只出现 1 tick 的姿势，例如急停 stB 位于原始 frame 85；原始 60 Hz 帧及检查页保留了该姿势，两种 GIF 使用同一抽样序列，没有为了显示它而改变时序。

左右各 29 张动作检查页及各 6 张补充下落检查页，共 **70 页**均已通过本地图像工具逐页打开查看；另查看 `gif-overview.webp` 的 24 个解码画面及 `jump-pivot.png`。覆盖全部 48 张跑姿、jr1／jr2、jl2、dm1b／dm2b、stA／stB、二段跳翻滚及 ja1 七格下落。角色和武器未见画布裁切、消失或背武器脱离；起停录像两向均回到静止 idle，二段云团仍在 tick 2 出现。

这次记录的是实际游戏窗口的视口像素，不含 Windows 窗框。查看方式是解码画面和逐帧展开图，未用桌面播放器或浏览器动态播放，也不据此声称手感已确认。数值校验见 `capture-verification.json`，人工查看记录见 `visual-review.md`，逐 tick 数据见 `samples.csv`。

## 保留问题与环境限制

- 未改批准帧的明暗、姿势和衔接；这轮只验证其正确接入，没有重新做美术或主观手感验收。部分窄检查页的长标题被截断，完整 drawing／tick 保存在 CSV 与 JSON，人物画面完整。
- 本地 Python 缺少旧全量图像流程导入的 scipy／skimage。使用 `.scratch/run_selected_export4.py` 提供“调用即报错”的临时占位，直接进入既有 `export_godot.py --clips`；局部导出没有调用这些函数。未联网安装依赖，未新增导出管线。可用 `output/tools/sprite-gen/.venv/Scripts/python.exe -B .scratch/run_selected_export4.py` 重现本轮局部导出。
- 首次导出发现 fix17 旧表缺少 jump_fall_long，读取旧元数据时中止；修复为使用现有片段元数据后完成导出和幂等验证。该中间失败未写 manifest，也未改范围外文件。
- Godot 日志保留根证书存储读取、缓存／编辑器设置保存及部分退出资源释放提示；最终指定检查与窗口采集均 exit 0，没有最终脚本错误或失败断言。未更改权限或系统配置。

指定工作完成，到此停止。
