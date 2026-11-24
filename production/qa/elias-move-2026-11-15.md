# 动作定稿第三轮接入第二次修正记录（2026-11-15）

按 `CODEX_TASK_move-integration3-fix2-2026-11-15.md` 完成两项修正。指定 **11 套检查全部 exit 0**：10 套共 **4097 项断言**，另有接缝审计 **0 observations / 9 accepted**。未新增系统，最终玩家动作、物理和敌人参数保持本轮开始时的值；没有进行手感确认。

本轮仅修改两个房间脚本、两个相关检查、关卡尺寸文档及本报告，新增文字日志和测量 JSON。分支仍为 `fix/slice-review-2026-11-03`，HEAD 仍为 `878bdf9c106611082a82567e1aa2b0bca1edb4b3`。未提交、推送、切分支、stash、联网、出图、使用 computer-use 或浏览器。工作区原有改动保留；本轮字节基线在 `.scratch/move-integration3-fix2-baseline/`。

## 本轮：房间边界与间隙

`slice_layout.gd` 保持原字节。R4 撤掉新增的 `x1` 和 `frame_rect.size.x` 扩张；R7 撤掉新增的 `x1 = F3_SPAN.y`，保留 HEAD 原有的三层房间高度计算，使相机范围恢复原宽。

| 项目 | 本轮开始 | 本轮完成 |
|---|---|---|
| R4 房间范围 | 6400..9532 | **6400..9472**，宽 3072 |
| R4 FAULT | 7400..7970 | **7400..7970，570 px** |
| R7 房间范围 | 15104..18236 | **15104..18176**，宽 3072 |
| R7 BRIDGE | 16620..17190 | **16560..17130，570 px** |
| R7 西楼梯 | 15960..16395 | 15900..16335 |
| R7 F2 西平台 | 16395..16620 | 16335..16560 |
| R7 分流器 / 锁销 | 16470 / 16585 | 16410 / 16525 |
| R7 东楼梯 / 出口门 x | 17520..17955 / 18196 | 17460..17895 / 18136 |

R4 保留断层远端至 `FAR_GATE_X=9360` 的东移 60 px；末门碰撞右端 9400 到房间东界尚有 72 px。R7 近端路线西移 60 px，派生地板、楼梯、交互点、检查点、灯和演示路线随常量移动；东侧地形、灯及 Arc 恢复原位置，Arc x=17350。`POWER=15780`、`TERMINAL=15600`、入口均不动。西楼梯起点 15900 距供电交互范围右端 15870 为 30 px，距最近固定接线盒美术右端约 15882 为 18 px；距终端美术右端约 15628 为 272 px，距入口检查点触发区右端 15204 为 696 px，没有空间不足的停止条件。

接缝审计先复现 **27 observations / 4 accepted**。随后通过 `git show HEAD:<path>` 临时读取 HEAD 的两个房间脚本作受控几何对照，其他文件保持一致；运行后用 `finally` 按字节恢复当前脚本，没有 stash 或分支操作。对照为 **0 observations / 9 accepted**。

仅修正几何、仍用旧审计坐标时，所有 R4/R5、R7/R8 交界重叠和断头消失，剩余 5 项恰好是已批准的 R4 记忆层屋顶缺口随宽度变为 460 px，以及 R7 桥槽西端原有四个断口西移 60 px。因此 `background_seam_checks.gd` 将这两条既有例外的矩形改为从 `FAULT`、`BRIDGE` 常量计算，种类、层和批准理由不变。最终 **0 observations / 9 accepted**；全部八个房间的 `frame_rect` 与 HEAD 几何对照完全一致，九条例外在坐标归一化后逐项相同，没有增加例外种类或掩盖交界问题。

尺寸说明已同步到 `design/levels/vertical-slice-outer-core.md`。静态坐标及净空记录在 `fix2-measurements.json`，原始审计 JSON 在 `fix2-logs/background_seam_checks-{before,head-rooms,geometry-fixed,final}.json`。

## 本轮：堡垒头顶滑落断言

先以原检查复现 **32 tick > 30 tick**。随后仅临时把真实玩家场景的 `apex_hang_speed` 从 230 改为 100，运行原头顶滑落用例的诊断副本，再恢复 230 重跑；其他玩家和敌人值保持不变。按物理帧记录如下：

| 悬停阈值 | 堡垒头上滑动 | 离开头顶后至地面 | 总时间 | 巡犬总时间 |
|---|---:|---:|---:|---:|
| 100（临时对照） | 12 tick | 18 tick | **30 tick** | 25 tick |
| 230（恢复后） | 12 tick | 20 tick | **32 tick** | 27 tick |

`player.gd` 的低速半重力分支在离开头顶、竖直速度从 0 起增后生效，扩大阈值延长了这段下落；头上滑动没有增加。原因符合任务要求，因此仅把堡垒断言上限改成 **32 + 2 = 34 tick**，巡犬仍为 30；注释明确记载主程于 2026-11-15 接受加长悬停。未修改滑动行为。`player.gd`、`player_texel1.tscn` 均与本轮开始时逐字节一致，最终阈值为 **230**。

逐帧日志：`fix2-logs/enemy_head_probe-apex100.log`、`enemy_head_probe-apex230.log`；完整套件复现与修复日志：`enemy_body_checks-before.log`、`enemy_body_checks-final.log`。诊断副本位于 `.scratch/enemy_head_fix2_probe.gd`，未加入正式测试入口。

## 本轮验收

Godot 实测版本 `4.7.2.stable.official.ed1daf0bf`。11 套均使用 `--headless --fixed-fps 60 --path game --log-file <工作区绝对路径> -s res://tests/<name>.gd`，等待实际进程退出。未运行本清单以外的全量 34 套回归。

| 检查 | 结果 |
|---|---:|
| background_seam_checks | 0 observations / 9 accepted |
| reachability_checks | 2818 项，561 次尝试 |
| vertical_slice_checks | 74 项 |
| slice_route_playthrough | 52 项；health=4、deaths=0 |
| room_scale_checks | 17 项 |
| room_readability_checks | 75 项 |
| structure_checks | 7 项 |
| enemy_body_checks | 47 项 |
| motion_feel_checks | 572 项 |
| three_hit_checks | 333 项 |
| hound_interaction_checks | 102 项 |

结果汇总：`production/qa/evidence/elias-move-2026-11-15/fix2-test-results.json`；全部命令、退出码、诊断及最终日志：同目录 `fix2-logs/`。范围核验见 `fix2-scope-verification.json`：7135 个已跟踪文件的本轮基线哈希中仅五个预期文件改变；本报告本来未跟踪，单独比对。动作资源、玩家代码/场景、敌人实现与参数、全局房间布局未改；范围 `git diff --check` 通过。独立只读复核未发现问题。

日志仍含既有系统根证书读取错误及部分套件退出时的 RID、ObjectDB、资源释放提示；未出现脚本错误或失败断言，所有最终进程 exit 0。本轮按要求不采集画面，旧截图/GIF保留为历史证据，不能代表本轮新坐标。工作已完成，到此停止。

<details>
<summary>上一轮五项修正的历史记录（其房间东界扩张与重叠结论已由上文本轮结果替代）</summary>

以下保留原报告内容以便追溯。其“本轮”均指 `CODEX_TASK_move-integration3-fix-2026-11-15.md`，并非本次 fix2。

## 上一轮记录

按 `CODEX_TASK_move-integration3-fix-2026-11-15.md` 完成五项修正。指定 **11 套检查全部通过，共 4155 项断言**；真实窗口重新采集巡犬三连击，并补齐 R4、R7 加宽后的跑跳截图。**没有确认手感。**

分支保持 `fix/slice-review-2026-11-03`，HEAD 保持 `878bdf9c106611082a82567e1aa2b0bca1edb4b3`。未提交、推送、切分支、联网、生成美术、使用 computer-use 或浏览器。任务开始时已有大量未提交内容；本轮比较基线是 `.scratch/move-integration3-fix-baseline/`，其中保留修正前报告。以下为本轮最终结果，上一轮失败记录不代表当前状态。

## 1. 跳跃高度补偿

`game/player/player.gd` 增加导出变量 `apex_compensation_scale := 1.0`，只乘入原顶点补偿项；默认值保留旧公式行为。`player_texel1.tscn` 设为 **0.78**，`apex_hang_speed=230`、`apex_gravity_scale=0.5`、视觉阈值 -100/100 不变。

真实玩家场景、60 Hz 平地 fixture；最终参数每种模式重复三次，结果一致。旧参数对照为 `apex_hang_speed=100`、补偿倍率1。art_scale=1，位移数值等于 art px。

| 项目 | 旧参数 | 修正后 | 比较 |
|---|---:|---:|---|
| 原地单跳顶点高度 | 113.915573 | 113.830978 px | 比指定113.915573低0.084595 px |
| 满速跑跳顶点高度 | 113.900421 | 113.815109 px | 比指定113.915573低0.100464 px |
| 单跳／跑跳滞空 | 41 | 45 tick | 只记录，无目标约束 |
| 满速跑跳水平距离 | 251.619747 | 276.165585 px | +9.755132% |
| 二段跳额外高度（原地、跑动） | 67.004074 | 66.535187 px | 差0.468887 px，满足≤0.5 |
| 二段跳总滞空 | 64 | 70 tick | 只记录，无目标约束 |

`motion_feel_checks` 删除旧42 tick目标，单跳、跑跳和二段额外高度均按半像素验证。测量原文及16条记录在 `fix-logs/jump-fix-final.log`、`fix-physics-measurements.json`；复现脚本为 `.scratch/measure_jump_fix.gd`。

## 2. 弹刀退回11 px

`game/assets/characters/elias/manifest.json` 的 deflect 每帧改为恒速，删除 `dx_per_tick`、`vx_per_tick`。manifest 的 vx 单位是 **art px/s ×2**，运行时除以2，因此转换为 `sum(dx_per_tick) * 120 / ticks`，不是直接乘60。

| 帧 | ticks | manifest vx（首尾相同） | 目标位移 |
|---|---:|---:|---:|
| d1 | 2 | -120 | -2 px |
| dm1 | 2 | -120 | -2 px |
| d2 | 4 | -120 | -4 px |
| d3 | 4 | -72 | -2.4 px |
| dm2 | 3 | -24 | -0.6 px |
| d4 | 4 | 0 | 0 |
| d5 | 7 | 0 | 0 |

实测发现仅改manifest仍只退10 px：玩家先递减反应计时，首个物理步取tick1，漏掉tick0的1 px。`player.gd` 因此仅对deflect的根运动采样减去当前delta；反应总长26 tick、cancel_from=16、其他反应和攻击时序不动。

左右真实后退均为 **10.999939 px**；各帧实际位移为 `[-2,-2,-4,-2.399902,-0.600037,0,0]`。断言同时检查逐帧元数据、左右实际逐帧位移、总11 px、原持续时间与取消锁。证据：`fix-logs/combat-fix-final.log`。

同步修改既有 `retime_final.py` 的 deflect 转换及 `check_move_pixels.py` 的独立期望，避免再次导出恢复旧数据。已用修正前manifest回放9个目标片段的 `apply_move`，均与正式输出一致；没有重写PNG。

## 3. 巡犬扑空只延长原列

巡犬whiff恢复原7列，逐帧ticks为 **[4,6,6,6,11,11,12]**，总56；weak_point仍从tick4开始、持续52。条图保持原字节。炮犬reload整个manifest保持不变。

任务文字所列末三帧名称与原数据不同；实际原列依次为 `whiff_sputter / whiff / whiff_sputter`。本轮保留真实原列和drawing名称，只将这三列6/6/6延长为11/11/12，未重排帧。`slice_foundation_checks` 同步校验七列时序；录像展开图确认原先tick40–55短暂不可见的问题不再出现。

## 4. 前两击窗口内，第三击击杀

`hound_interaction_checks` 对巡犬及炮犬分别用真实AI进入扑空／装填窗口，验证前两击命中时窗口打开、状态不进hurt且无横向击退，第三击命中立即死亡。巡犬血量4→3→2→0；炮犬3→2→1→0。两者命中步骤均为[1,2,3]，前两击窗口tick为13、43，弱点状态为[true,true,false]。

三连击攻击起始0/34/61、命中起始9/39/79不变；首击到第三击间隔70 tick，第三击本来就在52 tick窗口外。未修改攻击伤害、命中位置、命中tick、取消或接续参数。`three_hit_checks` 原有333项无需修改，已重新通过。

`design/gdd/enemies.md`、`design/levels/vertical-slice-outer-core.md` 及采集／打包检查统一改为上述含义。

## 5. R4、R7间隙加宽

先在最终物理参数0.78下重跑旧几何：94/2818失败（上一轮参数未补偿时为92）。按失败用例最远落地中心，加玩家半宽16 px，减旧远端，得到最低增量；再加20 px余量并向上取整到10 px。

| 间隙 | 失败用例最远中心x | 最低增量 | 加20后上取整 | 原宽→新宽 | 近端→新远端 |
|---|---:|---:|---:|---:|---|
| R4 FAULT | 7932.77 | 38.77 px | 60 px | 510→570 px | 7400→7970 |
| R7 BRIDGE | 17152.83 | 38.83 px | 60 px | 510→570 px | 16620→17190 |

仅在 `r4_transfer.gd`、`r7_hydraulics.gd` 中加入东移常量并更新直接派生值。远端及房间内东侧地板、天花板、竖井、门、平台、敌人、灯、触发点、房间东界和相机范围随之移动；近端和西侧不动。R4埋堵8960–9040、末门9360；R7东楼梯17520–17955、出口门18196。设计文档同步尺寸。

`reachability_checks` 保持原扫描范围和行为断言，**561次尝试／2818项全部通过**，包括R4切记忆层路线及切回现实层远端落脚。`slice_route_playthrough` 完整R1→R8通过，health=4、deaths=0；没有出现必经路线跳不过去的停止条件。

`vertical_slice_checks` 原有的现实层断口美术例外绑定旧x坐标，东移后失败；改为从两房间常量读取相同断口位置，保留西楼梯位置及其他美术检查。推导、旧宽度扫描与最终结果见 `fix-gap-measurements.json`、`fix-logs/gap-final-physics-before.log`。

## 回归与范围验证

Godot `4.7.2.stable.official.ed1daf0bf`。全部使用 `--headless --fixed-fps 60 --path game -s res://tests/<name>.gd`，日志写工作区内绝对路径，均等待进程实际退出且exit0。

| 检查 | 通过断言数 |
|---|---:|
| motion_feel_checks | 572 |
| reachability_checks | 2818（561次尝试） |
| foreground_freight_checks | 9 |
| three_hit_checks | 333 |
| combat_checks | 45 |
| defense_checks | 51 |
| hound_interaction_checks | 102 |
| variant_and_feel_checks | 55 |
| slice_foundation_checks | 44 |
| vertical_slice_checks | 74 |
| slice_route_playthrough | 52 |
| **合计** | **4155，0失败** |

本轮最终汇总：`fix-test-results.json`；日志：`fix-logs/`。本轮未重新运行不在此次清单中的 `air_moves_off_checks`，也未执行沙箱外全量回归。

本轮开始时的641个游戏资产文件中，只有Elias／巡犬两个manifest变化；**603张PNG全部字节不变**。Elias除deflect、巡犬除whiff、炮犬整个manifest保留。三击的全部manifest数据不变。既有64单元像素检查通过，批准源文件哈希保持。完整本轮文件清单与资产、导出回放结果：`fix-scope-verification.json`。范围 `git diff --check` 通过。

## 真实窗口证据

目录：`production/qa/evidence/elias-move-2026-11-15/`，含此前保留的证据，总量小于40,000,000字节；最新大小和SHA-256见 `evidence-inventory.json`。

- 巡犬重新采集300张连续物理帧，原PNG留在 `.scratch/elias-move3-fix-capture/frames/duel-right/`；`capture_move.gd -- --duel-only` 两次命中前后的位置／速度随 `fix-samples.csv` 保存。
- 新录像替换 `duel-right-1x.gif`、`duel-right-4x-slow.gif` 及三张 `duel-hit-*.png`。命中发生在frame72／104／146，前两击弱点打开且速度为0，第三击死亡；采集exit0、failures=[]。
- GIF每2 tick取一帧，常速150帧，严格30/40 ms交替；4倍慢放120/160 ms。全部帧完整解码并与共享调色板后的源RGB逐帧核对。按规定的GIF量化，播放总时长5.25秒，较300 tick的5秒长约5%。
- R4、R7各一张真实跑跳截图：`fix-r4-run-jump.png`、`fix-r7-run-jump.png`；均为现实层、跑跳第24tick、离地状态，尺寸1280×720。数据见 `fix-gap-capture.json`。
- 已查看两张间隙截图及全部12张新版巡犬展开图，包括whiff末尾、三次命中和死亡；人物与巡犬完整，扑空末尾没有消失。视图是Godot窗口视口，不含Windows窗框；没有通过浏览器／桌面播放器动态播放。

此次采集验证见 `fix-capture-verification.json`。`capture-verification.json` 已标明：仅巡犬录像为本轮重采，其他跳跃／闪避／空挥GIF仍是上一轮记录，不能作为本轮补偿参数的录像证据。旧巡犬文件另存 `.scratch/move-fix-prior-evidence/`；旧日志及非fix前缀的历史测量文件仍保留，当前验收以本报告和fix文件为准。

## 仍未解决与验证边界

1. 没有进行或声称完成主程手感确认；截图、自动化和GIF编码验证不替代主程操作体验。
2. 按仅修改两房间的范围，相邻房间与全局SliceLayout没有东移；本地东界各延伸60 px，与相邻名义房间范围重叠60 px。完整路线测试通过；未扩大范围调整全图坐标。
3. 保留既有系统根证书读取、一次GL缓存写入及部分测试退出时RID／ObjectDB／资源释放警告；没有联网或更改沙箱权限。它们未阻止本轮断言和真实渲染完成。
4. 既有c6→持武待机胯部约8.97 px差异及旧证据的文字标签裁切没有修改；本任务不涉及像素和动作姿势重做。

五项修正和要求的证据／测试已完成，本轮到此停止。

</details>
