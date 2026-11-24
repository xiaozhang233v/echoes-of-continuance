# 弹开动作接入记录（2026-11-04）

按 `CODEX_TASK_deflect-integration-2026-11-04.md` 完成局部接入。以接手时已有未提交修改的工作区为基线，未提交、未推送、未切分支；分支仍为 `fix/slice-review-2026-11-03`。全程离线，未生成新画帧。全量回归按任务安排留给 Claude。

2026-11-04 起手修正（以下保留原接入记录及旧影像）：按 `CODEX_TASK_deflect-fix-2026-11-04.md` 仅调整 deflect 根运动并经 `export_godot.py --clips deflect` 局部导出，d1/d2/d3 的 vx 为 -180/-120/-72（画布后退速度 90/60/36 px/s），首 tick 即后退；运行时先推进反应计时，d1 实际积分两 tick，dx 对应 -3/-5/-3，总后退 11 美术 px，d4/d5 静止；更新旧 d1 静止合约并增加减速及左右首 tick 位移检查，未放宽原失败断言；`variant_and_feel_checks` 52/52、`hound_interaction_checks` 67/67、`combat_checks` 45/45 通过，日志仍含证书库与退出资源残留警告；相对本次工作区快照，仅 manifest 的六个 vx/dx 字段变化，其余 639 个实际资源（含全部 602 张 PNG）、602 个 import sidecar 和 26 张 composed 源逐字节不变；日志及校验在 `.scratch/deflect-fix-2026-11-04/`，未联网、未出图、未提交、未推送、未切分支，未声称试玩手感已确认。

## 改动

- `source/build_all.py`：增加 `--deflect-only`，复用三连击的 `combo_pixel`、`combo_clean` 和工具母版遮罩。5 张 composed 按固定密度 `5.993983926191674` 高清像素/美术像素采样，使用 `final_air/pal_v6.png` 的同一 29 色调色板、青色灯带和 1 px 描边；清除品红残边。来源密度与 `final_combo/deflect/compose-report.json` 一致。
- `source/register.py`：增加 `--deflect-only`，仅登记 `deflect_d1`～`deflect_d5` 的后脚跟锚；其他锚不变。禁用这 5 张图的额外水平平滑，避免覆盖脚锚。
- `source/actions.py`、`export_godot.py`、`retime_final.py`：120 px final 集使用新五帧，通过已有 `--clips deflect` 只导出该片段。最终输出为 `game/assets/characters/elias/manifest.json` 的 `deflect` 和 `sprites/char_elias_deflect.png`。
- `game/player/player.gd`：清除反应倒计时接近零的浮点尾数，确保第 16 tick 解锁、第 26 tick 结束；正面弹开时立即同步 tick 0，让撞击顿帧显示 d1，后续根运动与换画对齐；通过原有条件检查后，闪避会清除 deflect 并显示 slide。未增加无敌，未修改伤害或撞击火花、顿帧、震屏逻辑。
- `game/tests/hound_interaction_checks.gd`：新增合约、左右实际位移、取消边界与受伤检查。固定断言任务规定的 26/16 和五帧时序；行为推进从 manifest 读取。原有断言保留。
- 新增 `source/check_deflect_pixels.py`、`game/tests/compare_deflect_assets.py`、`capture_deflect.gd`、`make_deflect_evidence.py`，分别检查像素/注册/头部落差、资源范围、真实窗口采集与证据打包。

此处 `source/` 均指 `assets/characters/elias_final/source/`。中间像素帧写入 `source/out_final_bh120/frames/deflect_d*.png`，沿用现有管线，没有建立新生产管线。

| 图 | tick 区间（从 0 开始） | 时长 | 根位移（美术 px） |
|---|---|---:|---:|
| d1 | 0–2 | 3 | 0 |
| d2 | 3–7 | 5 | -5.5 |
| d3 | 8–12 | 5 | -5.5 |
| d4 | 13–18 | 6 | 0 |
| d5 | 19–25 | 7 | 0 |

总长 26 tick，`next = idle_armed`，`cancel_from = 16`。d2、d3 的导出速度为 -132（manifest 单位），对应游戏 -66 canvas px/s；左右翻转后各后退约 11 美术 px。实际窗口记录两向总位移均约 10.9997 px，d1、d4、d5 内位置恒定。

## 头部转换与像素检查

原高清合成报告的 d5→idle 落差为 **4.698109 美术 px**。本次在最终导出条图上重新测量：各自按 clip pivot 对齐，在最近邻放大 8 倍的像素图上复用原 identity 头部模板，头部中心为 d5 `y=-107.4375`、idle_armed 首帧 `y=-110.5625`，故最终落差约 **3.125 美术 px，d5 较低**。这是模板匹配的几何估计，不应把小数位当作亚像素绘制精度；匹配分数分别为 0.701265、0.771984。

已打开左右向真实窗口的五姿势拼图及 d5 tick 25→idle tick 0 相邻画面，未见明显的竖直跳变，因此没有追加 head_path 位移，也没有改源图或新画帧。残余落差保留在 `deflect-pixel-checks.json`，不声称完全无缝或手感已确认。

像素检查验证 5 帧源采样、调色板/描边、青色像素、后脚锚、最终条图放置全部通过；每帧品红残边像素均为 0。`deflect-pixel-contact.png` 已打开查看。

## 测试结果

Godot 使用仓库自带 `4.7.2.stable.official.ed1daf0bf`；Python 使用 `D:\download\Anaconda\python.exe`。未安装依赖。

| 指定检查 | 最终结果 |
|---|---|
| `hound_interaction_checks` | 64/64，通过 |
| `combat_checks` | 45/45，通过 |
| `defense_checks` | 51/51，通过 |
| `vertical_slice_checks` | 74/74，通过 |
| `three_hit_checks` | 52/52，通过 |
| `air_moves_off_checks` | 53/53，通过 |
| `slice_route_playthrough` | 52/52，通过；完整等待至 R8，health=4、deaths=0，退出 0 |

合计 **391 项断言通过**。新检查验证两向都在 cancel_from 前拒绝闪避、到点允许并显示 slide；在 deflect tick 0、16、25 均会实际掉血，不获得伤害保护。左右实际根位移保持严格约 11 px，未放宽行为断言。

计时归零修复位于共享反应倒计时，因此也会消除 pin_break、shot_hit、shot_hit_air 等反应可能遗留的浮点尾数；没有修改这些片段的配置时长。受击检查调用实际 `take_damage()` 验证规则，没有新增敌人碰撞场景。

首轮新增边界检查 8/64 失败，暴露浮点倒计时尾数、闪避未清除 deflect 及反应首帧同步问题；修正倒计时和取消后还剩返回待机的 2 项失败，补上撞击时 tick 0 同步后 64/64 全过。其余六套在最终运行时代码下执行并通过。

Godot 重新导入、8 个相关 Python 文件语法编译、`git diff --check` 均完成。日志位于 `.scratch/deflect-integration/`。日志仍含沙箱下 user 路径、证书库、编辑器设置、着色器缓存写入限制，以及退出时 RID/ObjectDB/资源残留信息；不能把通过解释为无警告运行。全量回归未执行。

## 范围验证

`compare_deflect_assets.py` 基于接手后的当前工作区快照，而非 Git HEAD：扫描 `game/assets` 全部实际资源，排除 Godot 自动生成的 `.import` sidecar；manifest 按 JSON 内容验证其余片段和所有顶层字段。

最终仅 `characters/elias/manifest.json` 和 `characters/elias/sprites/char_elias_deflect.png` 改变；**其他 638 个资源文件逐字节一致，其中 601 张 PNG 一致**。manifest 除 deflect 外内容不变。三连击 21 张和 deflect 5 张 composed 源共 **26 张 SHA256 全部不变**。比较结果保存在 `asset-comparison.json`。

## 证据

目录：`production/qa/evidence/elias-deflect-2026-11-04/`。

最终共 16 个文件，约 **34.05 MB（32.47 MiB）**，小于 40 MB。首版 GIF 打包为约 48.25 MB，尺寸检查明确失败；改用 256 色无抖动量化、GIF 差分优化与保留前帧的 disposal 后达标，没有删帧、缩图或改时序。

- `deflect-right-1x.gif`、`deflect-right-4x-slow.gif`、`deflect-left-1x.gif`、`deflect-left-4x-slow.gif`：左右各 83 张真实窗口图，分别按 1 倍速、4 倍慢放编码。
- `inspect-deflect-right.png`、`inspect-deflect-left.png`：窗口中 d1～d5 与返回待机的逐帧拼图；`transition-deflect-*.png` 是相邻 d5/idle 图，均已打开检查。
- `deflect-pixel-contact.png`、`deflect-pixel-checks.json`：最终像素帧拼图、颜色/锚/条图检查和头部测量。
- `capture-verification.json`：采样与 GIF 时序、根位移、反馈和源 PNG 对照结果；`asset-comparison.json`：资源不变性结果。
- `impact-deflect-right.png`、`impact-deflect-left.png`：两向实际撞击时的完整 1280×720 窗口截图；`inspect-gif-deflect-*.png`：最终 GIF 解码后的五帧和待机展开图，均已打开查看。

真实窗口以 1280×720、60 Hz 渲染，使用实际玩家攻击触发 Bulwark 正面 block 和 deflect。采集场景把 Bulwark 的 detect_range 设为 0，使其保持防御，防止后续盾撞打断恢复；敌人物理、碰撞、block 动画、现有火花、顿帧和震屏仍正常运行，双方均未掉血。并非完整敌人 AI 对战验证。

原始 **166 张 PNG 和 samples.csv** 全部位于 `.scratch/elias-deflect-2026-11-04/`，未放入证据目录。两向完整记录 deflect tick 0～25，渲染采样的 physics serial 连续；每向窗口序列约 1.383 秒。GIF 使用累计 10 ms 取整，1 倍速总长 1380 ms，4 倍慢放总长 5530 ms，未按每帧 20 ms 人为放慢。GIF 固定裁切 `(320,340)-(960,640)`，不缩放、不重画游戏帧。

四个最终 GIF 均完整打开解码，83 个累计时间区间逐一对照源 PNG 的调色板图，解码像素完全一致；对原始 RGB 图的量化误差另列在 `capture-verification.json`。已经查看最终 GIF 解码关键帧，未将静态拼图检查表述为主程手感确认。

Run result: OBSERVED — 已查看真实窗口中的左右向 Bulwark 正面弹开五姿势、撞击反馈和返回持武待机；保留图为本目录的 `inspect-deflect-right.png`、`inspect-deflect-left.png`。主程未试玩确认手感。

## 复现

在仓库根目录运行；快照已存在，勿再次执行 `--snapshot` 覆盖基线。

```powershell
$env:ELIAS_SET='final'
$env:ELIAS_BH='120'
$env:PYTHONIOENCODING='utf-8'
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/build_all.py --deflect-only
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/register.py --deflect-only
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/export_godot.py game/assets/characters/elias --clips deflect
& 'D:\download\Anaconda\python.exe' -B assets/characters/elias_final/source/check_deflect_pixels.py
& 'D:\download\Anaconda\python.exe' -B game/tests/compare_deflect_assets.py
```

Godot 检查使用 `--headless --fixed-fps 60 --path game --script res://tests/<检查名>.gd`。窗口采集使用 `--path game --windowed --resolution 1280x720 --fixed-fps 60 --script res://tests/capture_deflect.gd`，再运行 `D:\download\Anaconda\python.exe -B game/tests/make_deflect_evidence.py` 打包。
