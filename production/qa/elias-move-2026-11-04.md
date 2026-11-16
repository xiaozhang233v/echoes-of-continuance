# 跑停、跳跃、二段跳与色调接入记录（2026-11-04）

按 `CODEX_TASK_move-integration-2026-11-04.md` 完成局部接入。保留当前 `fix/slice-review-2026-11-03` 分支，没有提交、推送、切分支、联网或生成新美术。任务开始前已有的其他工作区改动未处理。主程尚未试玩确认，本记录不作“手感已确认”的结论。

**修改文件与行为**

- `assets/characters/elias_final/source/export_godot.py`：在既有 `--clips` 路径内读取 `final_move/pixel/` 的 15 张图和 `tone-attacks/frames/` 的 43 张图，按原文件字节复制至被忽略的 `out_final_bh120/frames/`。移动帧加 `move_` 前缀，直接组条图，不重新像素化、对齐或叠武器。色调帧本身就是完整导出画布，直接替换对应单元。
- `source/retime_final.py`：记录 11 个移动片段的批准时序与 7 个空中平移。使用 200×175 画布、pivot `[100,158]`；不需要额外扩高，所有可见像素均在画布内。源图脚底基准为第 158 行，j1、j6、rs*、st* 不移动。
- `source/register.py`：新增 `--move-only`，明确保留预对齐画布，不重新计算 anchors。
- `game/assets/characters/elias/manifest.json` 和指定 17 张 `sprites/char_elias_*.png`：11 个移动片段更新数据与条图；`attack_1`、`attack_2`、`attack_3`、`deflect`、`idle_armed`、`stow` 只换条图，六个片段的数据保持原字节。
- `game/player/elias_visual.gd`：`run_stop_from_tick` 从 8 改为 0；新增 `moving_land_from_tick := 2` 并用于移动落地；`light_land_ticks` 保持 3。`player.gd`、物理参数和跳跃高度没有修改。
- `game/tests/motion_feel_checks.gd`：更新旧刹停与落地入口断言，完整刹停序列按 manifest 总 tick 检查。停止距离、跳高、锁定时长等行为断言没有放宽。检查过 `hound_interaction_checks.gd`，其中硬编码对应未改的弹刀、受击等行为，没有需要替换的旧移动 tick，保持文件原样。
- 新增 `source/check_move_pixels.py`：检查源文件字节、逐单元 RGBA、空中平移、画布边界、参考位移总量、7 张收刀尾帧、非目标 PNG 哈希，以及去除 11 个允许修改值之后的 manifest 原始字节。
- 新增 `game/tests/capture_move.gd`（含 Godot `.uid`）及 `make_move_evidence.py`：复用现有真实窗口采集场景，保存原帧、CSV，打包和核对 GIF。证据与本报告新增在 `production/qa/`。

**片段时序**

帧名均带导出前缀 `move_`；tick 为 60 Hz。

| 片段 | 帧与 tick | 总 tick | next | loop | cancel_from |
|---|---|---:|---|---|---:|
| run_start | rs1:3、rs2:3、rs3:3 | 9 | run | 否 | 0 |
| run_stop | st1:3、st2:2、st3:2 | 7 | idle | 否 | 0 |
| jump_takeoff | j1:3、j2:2 | 5 | jump_rise | 否 | 0 |
| jump_rise | j3:6 | 6 | 无 | 是 | 0 |
| jump_apex | j4:9 | 9 | jump_fall | 否 | 0 |
| jump_fall | j5:6 | 6 | 无 | 是 | 0 |
| jump_fall_long | j5:6 | 6 | 无 | 是 | 0 |
| jump_land | j6:5 | 5 | idle | 否 | 4 |
| double_jump | d1:3、d2:3 | 6 | double_jump_rise | 否 | 0 |
| double_jump_rise | d3:6 | 6 | 无 | 是 | 0 |
| double_jump_apex | j4:6 | 6 | jump_fall | 否 | 0 |

烘焙上移量（px）：j2=0、j3=18、j4=26、j5=9、d1=25、d2=-2、d3=18。d2 的负数表示下移 2 px。没有改变任何源图姿势或颜色。

`phase`、`y_ref` 使用对应旧姿势的参考数据。跑起、跑停把旧帧分成连续三组，保留每组 `dx`，用与新帧时长对应的恒定 `vx` 表示同一参考位移；总量分别仍为 32.14、12.26 美术 px。空中各片段的水平参考位移仍为 0。玩家实际移动由原 `player.gd` 决定，未应用新根运动改变距离。

**验证结果**

使用本地 Godot `4.7.2.stable.official.ed1daf0bf` 与已有 `D:\download\Anaconda\python.exe`，没有安装依赖。十项检查均使用 `--headless --fixed-fps 60 --path game`，全部实际等待进程退出，退出码均为 0。

| 检查 | 通过数／结果 |
|---|---:|
| motion_feel_checks | 449 |
| reachability_checks | 2818，561 次尝试 |
| three_hit_checks | 52 |
| air_moves_off_checks | 53 |
| combat_checks | 45 |
| defense_checks | 51 |
| hound_interaction_checks | 67 |
| variant_and_feel_checks | 52 |
| vertical_slice_checks | 74 |
| slice_route_playthrough | 52；完整抵达 R8，health=4、deaths=0 |
| check_move_pixels.py | 通过；15 张移动源帧、43 张色调源帧及收刀后 7 帧 |
| 局部重放 | 通过；58 个中间帧可重建，132 个导出文件字节一致 |
| VFX 独立时钟探针 | 通过；动作切换后继续到原特效总时长 |

十套共 3713 项。`motion_feel_checks` 从原 458 项变成 449 项，来自缩短片段和七 tick 刹停使循环逐 tick 检查次数改变；行为阈值未降低。新入口断言在运行时修改前产生 5 个预期失败，记录在 `logs/move-runtime-red.txt`，不属于最终回归失败。

修改前后测量一致：全速松键 5 tick 停下、距离 12.0453 px；移动轻落地锁定 3 tick；完整跳跃 41 tick、顶点 113.915573 px；滑铲 20 tick、104.692276 px。特效探针对刹停、起跳、落地、二段跳逐 tick 验证，身体／特效长度分别为 7/14、5/14、5/18、6/19。现有 `ClipPlayer` 已有独立特效时钟，因此没有修改播放器。探针检查原生条图；真实 texel-1 场景的二段跳继续使用原有物理特效替代。最终 Python 语法检查、采集器 GDScript 解析和 `git diff --check` 均通过。

仅指定 17 张角色条图变化；其他 48 张 PNG（含全部 VFX）逐字节不变。manifest 去掉允许修改的 11 个移动片段值后，剩余原始字节完全相同。六个只换色调片段的数据、所有事件、物理参考、全局画布均未改变；`heavy_land`、`turn`、`crouch_*`、`slide` 等原样保留。

**重放方式**

从仓库根目录执行；比较基线已保存在 `.scratch/elias-move-baseline/game_assets/`。新一轮需要新基线时，应在导出前运行 `check_move_pixels.py --snapshot --baseline <新的目录>`；脚本拒绝覆盖已有基线。

```powershell
$env:ELIAS_SET='final'
$env:ELIAS_BH='120'
$env:PYTHONIOENCODING='utf-8'
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/register.py --move-only
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/export_godot.py game/assets/characters/elias --clips run_start run_stop jump_takeoff jump_rise jump_apex jump_fall jump_fall_long jump_land double_jump double_jump_rise double_jump_apex attack_1 attack_2 attack_3 deflect idle_armed stow
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/check_move_pixels.py
```

实际做过删除并重新导入 58 张中间帧、以及指向空中间目录的重放验证。导出本身每次从 `final_move/` 导入，不依赖手动复制。此保证针对任务指定的局部路径；普通全量 register／不带 `--clips` 的全量导出仍是历史流程，未扩展为另一条新管线，不能把它当成本次接入的重放命令。历史目录 `assets/characters/elias_final/godot/` 没有修改，游戏使用的是 `game/assets/characters/elias/`。

窗口采集命令为 Godot `--windowed --resolution 1280x720 --fixed-fps 60 --path game --script res://tests/capture_move.gd`，完成后运行 `D:\download\Anaconda\python.exe -B game/tests/make_move_evidence.py`。采集器可加 `-- --hold-window`，在结束后暂停于真实跳跃姿势；创建 `.scratch/elias-move-capture/close-window.ready` 可让其退出。`-- --inspect-window` 仅用于检查窗口，不覆写原采样文件。本次启动的 Godot 进程已全部退出。

**证据位置与限制**

证据目录：`production/qa/evidence/elias-move-2026-11-04/`，最终合计 **20,416,929 字节（20.42 MB）**，低于 40 MB。原始 648 张 1280×720 PNG 保存在 `.scratch/elias-move-capture/frames/`，没有放入交付证据目录。

- `run-right/left-1x.gif`、`run-right/left-4x-slow.gif`：左右起跑、跑动、停止，每向 78 帧。
- `jump-right/left-1x.gif`、`jump-right/left-4x-slow.gif`：左右完整跳跃，每向 90 帧。
- `double-jump-right/left-1x.gif`、`double-jump-right/left-4x-slow.gif`：左右二段跳，每向 120 帧。
- `attack-return-right-1x.gif`、`attack-return-right-4x-slow.gif`：攻击接回持武待机，72 帧，用于查看色调衔接。
- `jump-pivot.png`：未编辑的完整跳起截图；`samples.csv` 记录每张画面的物理序号、片段、tick、姿势、位置、速度、朝向和 pivot。
- `capture-verification.json`、`inspect-*.png`：GIF 解码／时长／源帧对照及逐姿势展开检查。
- `move-pixel-checks.json`、`pipeline-replay.json`：逐帧像素、哈希范围和重放结果。
- `test-results.json`、`logs/`：十套测试结果、原日志、VFX 与导入记录。完整工作日志仍在 `.scratch/move-regression/`。

采集器使用真实 Godot OpenGL 窗口，拒绝 headless；在 `RenderingServer.frame_post_draw` 后读取窗口 viewport，未用条图拼成动画。每个场景的物理帧序号连续，15 个新姿势全部被采到。测试场景隔离敌人，并开启已有二段跳能力；没有调物理值。GIF 从窗口帧固定裁切，不缩放、不重画；1 倍和 4 倍慢放使用累计取整处理 GIF 的 10 ms 时间粒度。系统桌面工具没有列出沙箱 Godot 窗口，因此未获得独立的 Windows 窗框截图，保留的是游戏窗口实际渲染内容。

14 个 GIF 均逐个打开，完整解码并按时间区间对照源图；10 页原始 RGB 姿势展开图和完整跳起截图均已查看。查看中地面姿势脚底贴地，空中姿势没有因条图裁切或错误 pivot 产生额外偏移；精确平移另由逐像素检查确认。攻击采集的首样本为 tick 1，回到 `idle_armed` 的过程完整；完整攻击时序另由 `three_hit_checks` 验证。

初次每帧独立调色板的 GIF 打包达到 128.2 MB，被体积断言拒绝。最终改用每个场景共用 256 色调色板，并固定裁去无关背景，保留全部 60 Hz 样本。跑停裁切为 `(320,420)-(800,660)`，跳跃／二段跳为 `(480,240)-(800,640)`，攻击为 `(400,420)-(820,640)`；左向刹停尘土曾贴近旧裁切左边，已扩大跑停取景。GIF 有颜色量化，源 PNG、条图和原始 RGB 展开图均不受量化影响。

保留的边界：`stow` 后 7 帧仍是原图；全量回归按任务安排留给 Claude 在沙箱外运行。Godot 日志仍有沙箱证书库读取、编辑器设置／着色器缓存写入以及部分退出时 RID、ObjectDB、资源未释放提示；退出码 0 不代表没有这些提示。本次证据与自动检查不能替代主程试玩确认手感。
