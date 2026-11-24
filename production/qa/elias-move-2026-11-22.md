# 固定头跑步接入记录（2026-11-22）

按 `CODEX_TASK_run-head-integration-2026-11-22.md` 完成四点补洞及 `run` 接入。五套指定测试全部 exit 0，共 **752 项断言通过、0 项失败**；81 格源像素检查通过。真实窗口采集双向起跑、各 120 tick（2 秒）持续跑步、急停，输出四个 GIF。**没有确认游戏手感。**

分支仍为 `fix/slice-review-2026-11-03`，HEAD 仍为 `7819e43f4fe02e2911e18dc2962a7ecbb6feb0ff`。未提交、推送、切分支、联网、生成美术、使用 computer-use 或浏览器。原有未提交修改保留。

## 起因与已完成的镜头修复

跑步头部抖动有两部分来源：镜头与角色的位置分别取整，导致屏幕相对偏移变化；旧跑步帧逐帧重画头部，导致轮廓和特征摆动。

主程已完成并审查 `game/core/feel/game_camera.gd` 和 `game/tests/camera_pixel_checks.gd`。镜头保留原浮点 `_focus` 平滑状态；跟随未被房间边界夹紧时，用 `target.x + roundf(_focus.x - target.x)` 输出，使镜头和角色保留相同的小数部分；夹紧时仍使用原 `_focus.x`。y、震动及其他行为保持原逻辑。

本轮没有修改这两个文件，已与开始时的实际工作区逐字节比较；只重新运行镜头测试。`fix22/report.md` 的 Stage A 表格保留历史结果，本轮重新测试结果以下表为准。

## 四个补点

以下帧号采用文件名的零基编号，坐标为 228×135 原画布像素。

| 帧 | 补点 | 扣除偏移后的参考31坐标 | 实际取色的右邻头块像素 | RGBA |
|---|---|---|---|---|
| 4 | [129,48] | [129,47] | [130,48] | [24,22,21,255] |
| 7 | [129,47] | [129,47] | [130,47] | [24,22,21,255] |
| 11 | [129,46] | [129,47] | [130,46] | [24,22,21,255] |
| 40 | [129,47] | [129,47] | [130,47] | [24,22,21,255] |

参考31对应位置透明，因此按授权规则回退到四邻域头块的不透明轮廓色。四个右邻点均属于头块、不是围巾或手臂前景；第40帧上邻点属于围巾，未采用它。

`fix22/edits.json` 仅增加四条 `pixel_fills`，原分类数据不变。现有 `build_fix22.py` 原先不读取直接补点数据，本轮在合成末尾增加最小读取逻辑，断言目标透明、参考透明、取色点四邻接且属于非前景头块，再写入指定 RGBA。未新增管线。

48 帧与修补前 fix22 基线逐像素比较，差异**恰好只有上述四点**；其他44张 PNG 的文件字节也未改变。四邻域和八邻域均独立 flood fill，对比 fix21 的封闭透明坐标集合：新增均为0。结果见 `evidence/elias-move-2026-11-22/four-pixel-verification.json`。

## 修改文件与导出范围

开始时记录的 10,808 个文件中，仅16个已有文件变化，无删除或范围外变化；完整清单见 `scope-verification.json`。

- `assets/characters/elias_final/source/final_move/fix22/edits.json`、`build_fix22.py`：四点数据、读取及报告生成说明。
- 同目录四张 `frames/run48_{4,7,11,40}.png`；三个 GIF、`contact.png`、`seam_check.png`、`verification.json`、`report.md`：现有生成器重新生成。
- `assets/characters/elias_final/source/export_godot.py`：仅将局部 `run` 帧路径从 `fix21/frames` 换成 `fix22/frames`。
- `assets/characters/elias_final/source/check_move_pixels.py`：跑步源路径更新；收紧为只有跑步条图可以变化，整个 manifest 及所有非 run 导出字节必须不变，仍保留原81格时序、像素、镜像及行为数据检查。
- `game/assets/characters/elias/sprites/char_elias_run.png`：新的48格条图。

另新增本报告和 `production/qa/evidence/elias-move-2026-11-22/` 的证据。临时脚本和原始帧放在 `.scratch/`。

沿用 `export_godot.py --clips run` 和已有 `retime_final.py` 管线，后者不需要修改。每格逐 RGBA 等于 fix22 源帧加原平移 `[0,0]`；画布228×135、pivot `[114,133]`、48帧各1tick完全不变。整个 manifest 与基线逐字节一致，包含 drawing 名、vx、dx、事件及尘土特效。

134个导出目录文件中只有跑步 PNG 变化，另外65张 PNG 哈希全部不变。再次局部导出后134个文件逐字节一致。新 run 文件 SHA-256 为 `ba2ac4ada8083b4fadfc4584a5cea622ba06c946a2c4dae6d0e1868b950055f5`。

没有修改任何游戏脚本、行为断言或物理参数。未发现需要替换的旧 run 像素哈希断言，五套测试也没有此类失败。更新像素检查后、导出前先观察到 `run/0: RGBA mismatch`，导出后通过；没有放宽行为条件。

## 测试结果

本地 Godot 实测 `4.7.2.stable.official.ed1daf0bf`。指定测试统一使用 `--headless --fixed-fps 60 --path game --log-file <工作区日志绝对路径> -s res://tests/<suite>.gd`，等待进程实际退出。

| 套件 | 通过断言 | 退出码 |
|---|---:|---:|
| motion_feel_checks | 575 | 0 |
| camera_pixel_checks | 4 | 0 |
| variant_and_feel_checks | 55 | 0 |
| slice_foundation_checks | 44 | 0 |
| vertical_slice_checks | 74 | 0 |
| 合计 | 752 | 全部0 |

完整命令、时长、结果见 `test-results.json`，详细输出在 `logs/`。未执行清单外的全量回归；按任务由 Claude 在沙箱外运行。

`build_fix22.py` 生成和 `--check` 均返回1，原因是下面明确接受的五项严格失败；不是补洞失败。48张PNG可重建、三个预览GIF及检查图的像素和时序核验均完成，四邻域和八邻域无新增封闭透明点检查均通过。详见 `logs/fix22-build.log`、`logs/fix22-check.log`。

## 真实窗口证据与查看范围

证据目录为 `production/qa/evidence/elias-move-2026-11-22/`，最终总字节数、清单及SHA-256见 `evidence-inventory.json`，小于20,000,000字节。360张1280×720原始PNG只放在 `.scratch/run-head-capture/frames/`。

复用 `game/tests/capture_move.gd`；原文件与 `make_move_evidence.py` 均未改。原采集场景在frame78松键，持续跑步不足2秒，因此临时 `.scratch/capture_run_head.gd` 继承原脚本，沿用原采集方法，仅延后至frame135松键并追加屏幕坐标用于取景。左向起点移至x1100，保证两秒内不撞左墙。没有建立新采集系统。

实际使用非headless窗口、OpenGL Compatibility及RTX4070 Laptop GPU渲染。左右各180个连续物理帧，frame6起跑，frame15–134为120tick的run，frame135进入急停，最终回到静止idle；两向均覆盖全部48张跑姿。采集exit0、failures=[]、无跳帧。

复用现有GIF函数，每2tick取一帧，每个GIF90帧。`run-stop-{right,left}-1x.gif` 严格交替30/40ms，总3150ms；对应 `4x-slow.gif` 交替120/160ms，总12600ms。四个GIF均打开解码，逐帧验证时长、帧数和调色后RGB一致；规定的35ms平均帧长比两物理tick的33.33ms约慢5%，未擅改要求。

人工查看已覆盖四个GIF的解码总览，以及双向24页实际窗口头部/围巾检查图（右72格、左71格），含每一张run姿势、全部起停tick及衔接。另逐页查看离线seam图的12行，覆盖48帧，并查看三个离线GIF的解码样帧。四个修补点不再出现独立背景漏点，头部/围巾未见裁切或脱离；已接受的开放凹口仍存在。

这里的查看方式是本地图像工具查看解码帧和逐帧检查页，不是桌面播放器动态播放，也不声称手感确认。每2tick采样可能漏过单tick姿势，因此60Hz原帧及完整姿势检查页均保留。查看记录见 `visual-review.md`，采集数值见 `capture-verification.json`，逐tick数据见 `samples.csv`。

## 保留问题与复现

主程已看过预览并接受的五项严格失败均保留，没有继续改像素或放宽检查：

| 严格检查 | 实际结果 |
|---|---|
| non_front_identical | 补缝恢复原像素，去偏移后非前景RGBA仍存在跨帧差异 |
| no_original_head_outside_new_head | 旧头残留；其中295点来自原2b补缝恢复 |
| head_centroid_spread_at_most_0_5 | 0.508848px，约0.509px |
| top16_centroid_spread_at_most_0_5 | 0.583609px |
| no_head_scarf_gap | 严格四邻接缺口91点、分布于46帧；开放凹口并未全部消失 |

四个新增封闭透明点已补完；不能把这一结果写成所有透明缺口都已消失。

本地旧全量图像流程缺少scipy/skimage。复用前轮临时离线入口的“调用即报错”占位方式，仅将参数收窄为 `--clips run`；局部导出未调用缺失功能，未联网安装依赖。Godot日志仍记录Windows根证书读取、shader缓存/编辑器设置保存及退出资源清理诊断；没有最终脚本错误或失败测试断言。Pillow另有既存 `getdata()` 弃用提示。

独立只读复核确认四点、导出和镜头文件范围；发现的一处历史Stage A报告措辞已澄清。未发现像素、时序或行为回归。

复现命令（仓库根目录；Python输出使用UTF-8）：

```powershell
$env:PYTHONIOENCODING='utf-8'
$env:PYTHONUTF8='1'
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix22/build_fix22.py --check
# 上条按已接受的严格失败返回1；四邻域和八邻域补洞检查应为true。
& output/tools/sprite-gen/.venv/Scripts/python.exe -B .scratch/run_selected_export_head.py
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/check_move_pixels.py
```

开始时的全部文件哈希及fix22原帧保存在 `.scratch/run-head-integration-baseline/`；初始导出快照在 `.scratch/run-head-export-baseline/`。最终像素检查默认基线为 `.scratch/run-head-export-final-baseline/`：游戏资源是初始导出快照的原样副本，源哈希在最终报告措辞修正后固定；初始快照未覆盖。真实窗口完整命令在 `capture-result.json`；打包入口为 `.scratch/package_run_head.py`。

指定工作完成，到此停止。


## 起跑三帧时序调整（CODEX_TASK_run-start-retime-2026-11-22.md）

**起因与改动。** 原起跑使用 `rs1, rsA, rs2, rsB, rs3`（2/2/2/2/1 tick），两张中间帧头部比前后关键帧低，产生三段顿挫。按主程已选定的方案，`retime_final.py` 直接取 `final_move/fix17/timing.json` 的 `old_clips.run_start`：`move_rs1 → move_rs2 → move_rs3`，每张3 tick，总长仍为9 tick；dx 为4.35 / 10.97 / 16.82，vx 为174 / 438.8 / 672.8，phase 为 `startup`，y_ref 为0。`retime` 改为本任务文件名。`next: run`、`cancel_from: 0`、loop、hold_last、画布200×175及pivot `[100,158]` 均保持不变。

仅沿用 `export_godot.py --clips run_start` 局部导出。起跑条图改为600×175，三格RGBA逐字节等于导出前同名格及 `final_move/pixel/{rs1,rs2,rs3}.png`；没有修改源图像素、生成新美术或修改任何 `game/` 下的 `.gd`。`run_stop` 和 `run` 均未改动。当前环境沿用既有 `.scratch/run_selected_export_head.py` 的离线入口，仅在新临时副本中将选择参数改为 `run_start`；未调用缺失的scipy/skimage功能、未联网安装依赖，未新增生产管线。

**范围和断言。** `check_move_pixels.py` 的 `MOVE['run_start']` 改为三张各3 tick；manifest仅允许该片段的 `frames`、`retime` 字段变化，PNG仅允许起跑条图变化。新增逐帧与 `old_clips.run_start` 完全相等及源PNG的RGBA检查；既有位移、状态转换、事件、镜像、骨盆与特效断言保留。起跑位移检查的参考改为任务指定的三帧原值，急停仍使用原参考。未发现绑定旧起跑帧数/哈希的游戏测试断言。导出前验收先在旧五帧上得到预期的 `AssertionError: run_start`，导出后79格像素检查通过。

134个导出目录文件中仅 `manifest.json` 和 `sprites/char_elias_run_start.png` 变化，其余132个文件逐字节一致；其他41个片段的manifest原文逐字节一致。另65张导出PNG哈希不变，run的SHA-256仍为 `ba2ac4ada8083b4fadfc4584a5cea622ba06c946a2c4dae6d0e1868b950055f5`。再次执行局部导出，134个文件的字节均与首次结果一致。详细比较见 `run-start-export-verification.json`、`run-start-pixel-checks.json` 和 `run-start-scope-verification.json`。

**本轮测试。** Godot实测 `4.7.2.stable.official.ed1daf0bf`。五套均使用既有 `--headless --fixed-fps 60 --path game --log-file <绝对路径> -s res://tests/<suite>.gd`，并等待进程退出。

| 套件 | 通过断言 | 退出码 |
|---|---:|---:|
| motion_feel_checks | 575 | 0 |
| variant_and_feel_checks | 55 | 0 |
| slice_foundation_checks | 44 | 0 |
| vertical_slice_checks | 74 | 0 |
| camera_pixel_checks | 4 | 0 |
| 合计 | 752 | 全部0 |

无失败断言或SCRIPT ERROR。证书读取和退出资源清理诊断与本目录旧测试记录一致；导入及窗口采集另有既存的设置/缓存保存诊断。完整新命令、耗时、计数和诊断见 `run-start-test-results.json`，日志使用 `logs/run-start-*` 前缀，旧证据未覆盖。未执行全量回归，按任务交由Claude在沙箱外运行。

**证据。** 新的 `.scratch/capture_run_start_retime.gd` 仅覆写入口，继承并直接调用原 `capture_move("run-stop", 1, 120)`，未复制或改写采集逻辑。真实窗口以Compatibility/OpenGL渲染120帧，退出码0，`failures=[]`，物理帧号连续。frame6–14为9 tick起跑，三张图各连续3 tick；frame15–77为63 tick持续跑。原始1280×720帧和CSV保存在 `.scratch/run-start-retime-capture/`。

复用 `make_move_evidence.py` 的调色和GIF编码/解码核验函数；选取frame0–75，每2 tick一帧，共38帧，覆盖短暂静止、起跑和约1秒持续跑。为使同一证据目录总量保持20 MB以内，固定裁剪为 `[460,450,700,630]`（240×180，不缩放）。查看了覆盖全部38个采样帧的七页原图联系表，人物头、围巾和脚未被取景边界截断；两份GIF全部帧的调色后RGB、帧数和时长均通过重新解码核验。

- `run-start-retime-right-1x.gif`：30/40 ms交替，总1330 ms。
- `run-start-retime-right-4x-slow.gif`：120/160 ms交替，总5320 ms。
- `run-start-samples.csv`、`run-start-capture-result.json`、`run-start-capture-verification.json`：逐tick数据、采集命令及GIF核验。
- `run-start-evidence-inventory.json`：本轮完成后的证据目录总量、文件大小和哈希（小于20,000,000字节）。

全部新证据位于 `production/qa/evidence/elias-move-2026-11-22/`。GIF的35 ms平均帧长按任务要求保留，比60 Hz的两tick约慢5%。本轮查看为采集帧与GIF解码检查，**不声称手感已确认**。

复现本轮局部导出与像素检查（仓库根目录）：

```powershell
$env:PYTHONIOENCODING='utf-8'
$env:PYTHONUTF8='1'
& output/tools/sprite-gen/.venv/Scripts/python.exe -B .scratch/run_selected_export_start.py
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/check_move_pixels.py --baseline .scratch/run-start-export-baseline
```

未提交、推送或切换分支。任务完成后停止。


## 急停三帧时序调整（CODEX_TASK_run-stop-retime-2026-11-22.md）

**起因与改动。** 原急停使用 `st1, stA, st2, st3, stB`（2/2/2/1/1 tick），中间帧stA、stB的头部比前后关键帧低，产生上下顿挫。按已选定方案，仅在 `retime_final.py` 中将 `run_stop` 改为 `move_st1 → move_st2 → move_st3`，时长为3/2/3 tick，总长仍为8 tick。其他字段保留现有来源，沿用现有参考位移重分配逻辑，参考仍是 `fix17/timing.json` 的 `old_clips.run_stop`（7 tick），多出的最后1 tick补0。

| drawing | ticks | 实际 dx | 实际 vx（起点/终点） |
|---|---:|---:|---|
| move_st1 | 3 | 10.22 | 408.8 / 408.8 |
| move_st2 | 2 | 2.04 | 122.4 / 122.4 |
| move_st3 | 3 | 0.0 | 0.0 / 0.0 |

位移合计12.26；phase均为 `recovery`，y_ref均为0.0。`next: idle`、`cancel_from: 0`、loop、hold_last、events、VFX原有frame_ticks及14 tick总长、画布 `[200,175]`、pivot `[100,158]` 全部不变。manifest仅该片段的 `frames`、`retime` 改动，后者为本任务文件名。sheet改为600×175，三格RGBA分别逐字节等于导出前同名帧和 `final_move/pixel/{st1,st2,st3}.png`；没有修改源图像素。

**范围与检查。** 复用 `export_godot.py --clips run_stop`，没有新增生产管线。临时离线入口 `.scratch/run_selected_export_stop.py` 沿用上一轮入口，仅更换目标片段，缺失scipy/skimage功能仍为调用即报错，实际未调用。`check_move_pixels.py` 仅允许 `run_stop.frames/retime` 及急停PNG变化，保留上一轮run_start检查；位移参考改为任务指定的old_clips，另验证原始pixel目录哈希及三张源图RGBA。更新检查后，旧五帧数据先得到预期的 `AssertionError: run_stop`；导出后77格像素检查通过。未发现其他绑定旧急停帧数或哈希的当前游戏测试断言；8 tick与逐tick急停后进入idle的行为断言均未放宽。

134个导出文件只有 `manifest.json` 与 `sprites/char_elias_run_stop.png` 变化，其余132个文件逐字节一致；其余41个片段（含刚改好的run_start）的manifest原文逐字节一致，其他65张导出PNG哈希不变。所有169个 `game/` 下 `.gd` 均与本轮开始时相同，保留工作区已有修改。独立只读复核未发现具体问题。比较记录见 `run-stop-pixel-checks.json`、`run-stop-export-verification.json`、`run-stop-scope-verification.json`。

**本轮测试。** 本机Godot版本实测为 `4.7.2.stable.official.ed1daf0bf`。先导入更新的资源，再使用 `--headless --fixed-fps 60 --path game -s res://tests/<suite>.gd` 跑以下五套，均等待退出：

| 套件 | 通过断言 | 退出码 |
|---|---:|---:|
| motion_feel_checks | 575 | 0 |
| variant_and_feel_checks | 55 | 0 |
| slice_foundation_checks | 44 | 0 |
| vertical_slice_checks | 74 | 0 |
| hound_interaction_checks | 108 | 0 |
| 合计 | 856 | 全部0 |

无失败断言或SCRIPT ERROR。日志仍有既存的Windows根证书读取、编辑器设置/着色器缓存保存及退出资源清理诊断；Pillow像素检查有既存getdata弃用提示。未改动这些范围外问题。命令、耗时、计数和诊断见 `run-stop-test-results.json`，完整进程输出保存在新文件 `logs/run-stop-*.stdout.log`，引擎原始日志另留 `.scratch/run-stop-validation/`。未执行全量回归，按任务交由Claude在沙箱外运行。

**证据。** `.scratch/capture_run_stop_retime.gd` 仅覆写入口，继承并直接调用现有 `capture_move("run-stop", 1, 120)`。实际窗口以Compatibility/OpenGL渲染120帧，退出码0，`failures=[]`，物理帧号连续。frame15–77为63 tick右向持续跑；frame78–85为8 tick急停，st1持续3 tick、st2持续2 tick、st3持续3 tick；frame86进入idle。原始1280×720帧和CSV保存在 `.scratch/run-stop-retime-capture/`。

复用 `make_move_evidence.py` 的调色、编码及解码核验函数，选frame18–94，每2 tick一帧，共39帧，覆盖60 tick持续跑、完整急停及进入idle后的画面。固定裁剪为 `[500,475,620,605]`（120×130，不缩放）。已查看覆盖全部采样帧及额外急停过渡帧的8页原尺寸联系表，人物未被取景边界截断；联系表只留 `.scratch/run-stop-evidence-compact/`。两份GIF的全部帧、调色后RGB及帧长均通过重新解码验证。

- `run-stop-retime-right-1x.gif`：39帧，30/40 ms交替，总1360 ms，416,992字节。
- `run-stop-retime-right-4x-slow.gif`：39帧，120/160 ms交替，总5440 ms，416,992字节。
- `run-stop-samples.csv`、`run-stop-capture-result.json`、`run-stop-capture-verification.json`：逐tick数据、采集命令及GIF核验。
- `run-stop-evidence-inventory.json`：最终目录大小、新增文件大小与哈希及旧证据保持情况。

首版较宽GIF仅留 `.scratch/`；新增证据经容量检查后才加入 `production/qa/evidence/elias-move-2026-11-22/`，总量小于20,000,000字节。开始时已有的90个证据文件均保留且逐字节不变，没有删除或覆盖。30/40 ms帧长按任务要求保留，平均速度比60 Hz每两tick采样约慢5%。以上为自动化测试和采集证据，**不声称手感已确认**。

复现局部导出与检查（仓库根目录；检查会写入固定结果文件，复查时应另选证据输出位置）：

```powershell
$env:PYTHONIOENCODING='utf-8'
$env:PYTHONUTF8='1'
$env:PYTHONPATH=(Resolve-Path 'assets/characters/elias_final/source').Path
& output/tools/sprite-gen/.venv/Scripts/python.exe -B .scratch/run_selected_export_stop.py
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/check_move_pixels.py --baseline .scratch/run-stop-export-baseline
```

未联网，未使用computer-use或浏览器，未提交、推送或切换分支。任务完成后停止。
