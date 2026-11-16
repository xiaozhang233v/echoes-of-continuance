# 动作定稿接入记录（2026-11-05）

按 `CODEX_TASK_move-integration2-2026-11-05.md` 接入批准的 fix3 / fix8 素材，沿用上一轮局部管线。当前分支仍为 `fix/slice-review-2026-11-03`，HEAD 保持 `878bdf9c106611082a82567e1aa2b0bca1edb4b3`；没有提交、推送、切分支、联网、生成美术或使用 computer-use / 浏览器。任务开始前已有未提交改动，本轮比较基线另存于 `.scratch/move-integration2-baseline/`，没有用 Git HEAD 冒充上一轮接入后的基线。

**修改文件与实现**

- `assets/characters/elias_final/source/export_godot.py`：只扩充既有 `export_fixed_moves` / `--clips` 路径。直接读取 fix3 攻击帧、电弧及尘云，fix8 跳跃帧及二段跳云团；不重新像素化、配准或叠画武器。每次导出会重建被忽略的中间源帧。manifest 原文件使用 CRCRLF 换行，现仅替换发生变化的获准字段值及插入云团项，保留其他原始字节。
- `assets/characters/elias_final/source/retime_final.py`：更新 `MOVE_CLIPS`，`MOVE_UP` 从 `fix8/pose-origin.json` 的 `lift_px` 读取并四舍五入；单帧保持与非循环落下不再自动切走。
- `assets/characters/elias_final/source/check_move_pixels.py`：独立列出批准时序，检查 38 个条图单元 RGBA、源图整数平移、裁切边界、源文件哈希、非目标导出与 manifest 字节、三击胯部 x 连续性和左右镜像坐标。
- `game/assets/characters/elias/manifest.json` 与 `sprites/char_elias_*.png`：修改 `attack_1`、`attack_2`、`attack_3`、`jump_takeoff`、`jump_rise`、`jump_apex`、`jump_fall`、`jump_fall_long`、`jump_land`、`double_jump`、`double_jump_rise`、`double_jump_apex` 这 12 张角色条图。
- `game/assets/characters/elias/vfx/`：替换 `vfx_elias_attack_1_front.png`、`vfx_elias_attack_2_front.png`、`vfx_elias_attack_3_back.png`、`vfx_elias_attack_3_front.png`、`vfx_elias_jump_takeoff_back.png`、`vfx_elias_jump_land_back.png`；新增 `vfx_elias_double_jump_air.png` 及 Godot 生成的 `.png.import`。
- `game/player/elias_visual.gd`：新增导出 `apex_enter_vy=-100.0`、`fall_enter_vy=100.0`，两段跳共用包含等号的阈值。`double_jump` 的 tick 0–11 不被速度切换打断，落地、受击照常打断；平台走落仍直接进入 `jump_fall`。初始二段跳 replacement 事件延迟到 `step()` 后显示 tick 2 时发出一次，提前打断则取消待发事件。
- `game/slice/slice_world.gd`：二段跳 replacement 改用 `manifest.effects.double_jump_cloud` 创建世界节点 `FeelFx.StripFx`。云团位置固定，保留原 alpha。新增 `strike_spark_strength=[1.6,1.6,2.4]`、`weak_spark_bonus=0.6`，仅成功命中分支采用新强度；打空无火花，护甲挡住的 0.6 白火花保持。
- `game/core/feel/feel_fx.gd`：`StripFx.setup` 增加默认值为 true 的 `skip_first_frame` 可选参数；旧枪击调用维持跳过首帧，云团传 false，完整播放五帧各 3 tick。
- `game/tests/motion_feel_checks.gd`、`three_hit_checks.gd`、`variant_and_feel_checks.gd`：增加精确速度边界、12 tick 保护、落地/受击打断、原地/跑跳同片段、命中/打空/护甲火花和云团首帧、15 tick、左右镜像、固定落点断言；更新旧 replacement 瞬时触发断言。没有降低行为阈值。
- `game/tests/capture_move.gd`、`make_move_evidence.py`：复用真实窗口采集和 GIF 打包，扩展左右跑跳、三连击、真实敌人命中、独立首击逐帧以及云团/火花 CSV 证据。

`player.gd`、`ClipPlayer`、物理参数、伤害、命中点、前冲 dx、连招及取消窗口没有改动。`run_start`、`run_stop`、`deflect`、`idle_armed`、`stow` 的条图和数据保留本轮开始时的字节。

**片段时序与坐标**

所有 tick 均为 60 Hz。下表省略导出帧名的 `move_` 前缀。

| 片段 | 帧与 tick | 播放及切出 |
|---|---|---|
| jump_takeoff | j1:2、L1:3 | 5 tick 后进入 jump_rise |
| jump_rise | L2，名义周期 6 | 循环保持，vy >= -100 进入 jump_apex |
| jump_apex | L3，名义周期 9 | 循环保持、next=null；vy >= 100 进入 jump_fall |
| jump_fall | L4:6、L5:6 | 非循环，最后一帧保持到落地；较长下落沿用 fall_long 逻辑 |
| jump_fall_long | L5，名义周期 6 | 循环保持到落地 |
| jump_land | j6:5 | 播完 idle；移动落地仍从 tick 2 开始、保留 3 tick 锁定 |
| double_jump | D1:2、D2:3、D3:3、D4:2、D5:2 | 完整 12 tick 后进入 double_jump_rise |
| double_jump_rise | D5，名义周期 6 | 循环保持，vy >= -100 进入 double_jump_apex |
| double_jump_apex | D5，名义周期 6 | 循环保持、next=null；vy >= 100 进入 jump_fall |

单帧循环周期不改变可见姿势；L5 的名义 6 tick 结束后仍保持，并不自动切出。攻击时序保持 31 / 24 / 41 tick；角色画布改为 304×151，pivot `[152,149]`，电弧使用 fix3 的 frame_size、pivot、frame_ticks。跳跃画布保持 200×175、pivot `[100,158]`。

烘焙上移量（px）：L1–L5 为 `0,18,30,20,12`；D1–D5 为 `27,1,5,17,31`；j1、j6 为 0。源帧姿势与颜色未改。

云团在 double_jump tick 2，即 D2 第一个 tick 生成，尺寸 120×60、pivot `[60,8]`、五帧各 3 tick。D2 最底行像素为 x99/100、y157，烘焙上移 1 px 后，脚底边界相对视觉 pivot 为 `[0,-1]`；运行时取 `visual.global_position + Vector2(0,-art_scale)`。x 采用像素区域 `[99,101)` 的中心 100，离线预览按整数像素索引平均得到 99.5，二者属于半像素坐标约定差，没有据此改批准素材。云团挂在世界 fx 下，不跟玩家走；其他 `air_kick` 调用点未改。

三击对齐检查覆盖内部相邻帧、持武待机进入第 1 击、c6 进入第 2/3 击，共 25 项，最大胯部 x 变化为 5.052565 px。已知 c6→idle_armed 为右向 -8.968366 px、左向 +8.968366 px，单独列为例外，没有伪装成通过 6 px 限制。胯部坐标采用 fix3 已批准 landmark 并与实际条图逐像素绑定；部分手工 landmark 约有 ±2 px 测量误差。镜像围绕每片段 pivot 进行，攻击脚底边界均为 pivot-relative y=0。

**检查结果**

本地 Godot `4.7.2.stable.official.ed1daf0bf`；十套均使用 `--headless --fixed-fps 60 --path game -s res://tests/<name>.gd`，等待进程真实退出。最终全部退出码为 0，共 **3850 项**。

| 检查 | 通过数／结果 |
|---|---:|
| motion_feel_checks | 491 |
| reachability_checks | 2818；561 次尝试 |
| three_hit_checks | 145 |
| air_moves_off_checks | 53 |
| combat_checks | 45 |
| defense_checks | 51 |
| hound_interaction_checks | 67 |
| variant_and_feel_checks | 54 |
| vertical_slice_checks | 74 |
| slice_route_playthrough | 52；R1→R8 完成，health=4、deaths=0 |
| check_move_pixels.py | 38 个单元 RGBA 精确通过；源图/非目标字节检查通过 |
| 局部导出重放 | 当前结果重放 134 文件一致；起点基线重放 133 文件一致，新增 .import 由 Godot 生成 |

先增加断言的红灯日志保留在证据 logs。十套初跑唯一失败来自 `variant_and_feel_checks` 仍要求 `play(double_jump)` 立即发 replacement；已先报告，再改成 tick 0/1 无事件、tick 2 恰一次，并保留 ring strip 不播放的原断言。仅此套复测至 54 项通过；旧失败日志未覆盖。原有手感行为断言没有放宽。

前后测量逐行相同：满速松键 5 tick、12.0453 px；移动轻落地 3 tick；满跳 41 tick、顶点 113.915573 px；滑铲 20 tick、104.692276 px。物理高度/速度未为了新图调整。

132 个原有导出文件中，18 张获准 PNG 和 manifest 发生修改，另外 113 文件逐字节不变；新增云团 PNG 与它的 `.import`。47 张非目标 PNG 保持原哈希，全部 fix3/fix8 源文件及目录清单保持原哈希。manifest 只掩去获准字段值及新增云团项后，剩余原始字节完全一致。所有攻击 frame/event/chain/cancel 数据另做语义比较。范围与重放证据见 `scope-preservation.json`、`pipeline-replay.json`、`move-pixel-checks.json`。

重放命令（仓库根目录，已有本轮基线不得覆盖）：

```powershell
$env:ELIAS_SET='final'
$env:ELIAS_BH='120'
$env:PYTHONDONTWRITEBYTECODE='1'
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/export_godot.py game/assets/characters/elias --clips attack_1 attack_2 attack_3 jump_takeoff jump_rise jump_apex jump_fall jump_fall_long jump_land double_jump double_jump_rise double_jump_apex
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/check_move_pixels.py --baseline .scratch/move-integration2-baseline
```

**证据位置与查看记录**

证据目录：`production/qa/evidence/elias-move-2026-11-05/`。原始窗口帧留在 `.scratch/elias-move2-capture/frames/`。采集命令为 Godot `--windowed --resolution 1280x720 --fixed-fps 60 --path game --script res://tests/capture_move.gd`，打包用 `D:\download\Anaconda\python.exe -B game/tests/make_move_evidence.py`。

最终证据包 **38,845,779 字节（约 38.85 MB）**，低于 40,000,000 字节；原始 1134 张 1280×720 PNG 未放入交付目录。采集器报告 `CAPTURE_MOVE 1134 rendered frames; failures=[]`，进程正常结束，采用 NVIDIA OpenGL Compatibility 真实窗口 renderer，在 `frame_post_draw` 后读取 viewport，拒绝 headless；没有用条图拼成游戏录像。

- `jump-{right,left}-{1x,4x-slow}.gif`：左右原地跳，各 90 帧。
- `run-jump-{right,left}-{1x,4x-slow}.gif`：左右跑跳，各 100 帧。
- `double-jump-{right,left}-{1x,4x-slow}.gif`：左右二段跳及固定云团，各 120 帧。
- `combo-{right,left}-{1x,4x-slow}.gif`：左右带电弧三连击，各 110 帧；全程 spark_nodes=0，证明这两段打空没有产生命中火花。
- `duel-right-{1x,4x-slow}.gif`：真实敌人受击，150 帧；第 15、39、73 帧生命值分别 4→3、3→2、2→0，同时各出现一个 spark 节点。另存 `duel-hit-1.png`～`duel-hit-3.png` 全窗口原图。
- `first-strike-every-tick-{right,left}-01.webp`～`06.webp`：来自额外两段各 72 帧的独立首击，覆盖实际显示 tick 1–30、c6 尾帧和回到 idle_armed。玩家逻辑先推进再同步视觉，首个捕获画面为 tick 1；没有伪造 tick 0，a1 姿势及所有 8 个绘制帧均覆盖。
- `inspect-*.webp`：35 页按姿势展开图；加首击 12 页，共 47 页无损 RGB 展开图。`jump-pivot.png` 为完整跳跃窗口截图；`gif-overview.webp` 含每个 GIF 的一张实际解码缩略图。
- `samples.csv`：1134 行实际物理序号、片段/tick/姿势、位置、速度、朝向、pivot、敌人生命、云团/火花节点与世界位置。左右二段跳均完整显示 tick 0–11；云团首次出现于采集第 30 帧、double_jump tick 2、cloud frame 0，连续 15 帧播放 tick 0–14，世界位置 `(640,460.0421)` 不变。
- `capture-verification.json`：18 个 GIF 均逐个打开、完整解码，合计 1980 个源时间区间逐项比较调色板 RGB，累计时长按 60 Hz/4 倍慢放核对。`visual-inspection.json` 与 `capture-visual-inspection.json` 记录实际查看的文件、分工和方法；其他 JSON 与 `logs/` 保留测试、字节范围、重放、采集命令及原始日志。

GIF 采用每场景共享 256 色调色板，无抖动；两种速度使用同一批实际渲染帧，只有 duration 不同。GIF 格式的 10 ms 粒度采用累计取整，不丢 60 Hz 样本。GIF 有固有颜色量化；原始 PNG 与无损 WebP 展开图保持 RGB，WebP 回读后与原图字节精确比较。GIF 和展开图均固定裁切、不缩放；只有专用总览缩略图缩小。

最终裁切（左、上、右、下）：右原地跳 `(440,310,660,640)`、左原地跳 `(500,310,720,640)`；右跑跳 `(420,310,700,630)`、左跑跳 `(200,310,760,630)`；双跳左右沿用原地跳 x 范围，y 为 `260..640`；三连击 `(400,420,800,620)`；独立首击页 `(440,420,760,620)`；命中场景 `(340,280,900,650)`。左跑跳因相机触及房间左边界采用更宽固定裁切，人物及特效没有被裁掉。

初次证据包 82.4 MB 被体积断言拒绝；之后收紧无关背景、将展开图改为无损 WebP，并避免重复保存 GIF 每帧的同一调色表，最终通过体积上限。没有为减体积减少帧数、改动作或改色；GIF 始终保留 256 色。临时超限版本已由同名最终文件替换。

实际逐页查看：主代理打开左右三连击 10 页、命中 5 页、首击 12 页、4 张完整窗口 PNG 与 GIF 总览；采集代理打开全部 20 页跳跃/跑跳/双跳及总览。最终裁切后复核了边界。人物、背武器、电弧和云团完整，首击没有新增的配准闪现；已知 c6→idle 的姿势差保留。查看采用 `view_image` 静态展开图与解码总览，没有用浏览器或桌面播放器播放 GIF，完整时序由逐时间区间解码和运行时断言核对。

复用的采集 staging 会隔离普通动作场景的敌人、开启测试角色二段跳；duel 恢复真实敌人 AI 与 hit-stop，沿用原采集器关闭首次弱点教学慢放的设置，以提供清晰的 60 Hz 参考。没有修改游戏默认物理参数。证据是游戏窗口实际渲染内容，不包含独立 Windows 窗框截图。

Run result: OBSERVED — 真实窗口中的左右动作、电弧、脚底固定云团和三次命中火花已在留存展开图及截图中查看；例如 `evidence/elias-move-2026-11-05/duel-hit-1.png`。

**保留的限制**

- c6→持武待机的约 9 px 偏移是任务明确保留的已知项，没有擅自改帧修正。
- Godot 在沙箱内仍报告系统根证书库读取及用户目录日志/编辑器设置/GL 缓存写入问题；部分既有测试退出时有 RID、ObjectDB 或资源未释放提示。具体原始日志保留，测试通过不表示这些提示消失。没有联网或绕过沙箱权限。
- 这次仅执行要求的十套检查；全量回归按任务交给 Claude 在沙箱外运行。
- 自动检查、截图和 GIF 证明像素、时序及可见结果，不能代替主程试玩；**不声称手感已确认**。
