# Elias 三段攻击接入记录（2026-11-04）

按根目录 `CODEX_TASK_combo-integration-2026-11-04.md` 执行。沿用现有管线；没有联网、生成原画、提交、推送或切换分支。启动时已有的用户改动保留。高清 `final_combo/composed/` 的 21 帧未改姿势、内容或时序；源文件 SHA256 比较通过。

## 修改

- `assets/characters/elias_final/source/build_all.py`：增加 `--combo-only`，输出 `out_final_bh120/frames/combo_*.png`。固定密度 `5.993983926191674` 来自 `final_combo/tool_track.json`／`combo_scale.json` 的 120 px 头部校准；复用 `pix_rows.down/pixel`、`final_air/pal_v6.png` 的 29 色，保留青色灯带并在采样前清除品红污染。与原管线相同，29 个基础色之外还有固定描边色和锁定青色，21 帧实际共 31 个不透明颜色。人体保留原 1 px 外描边；武器改用 1 px 内描边，避免把已确认的 46 px 母版扩大成 48 px。母版最终 46×16 px。
- `register.py`：增加 combo 局部注册；新帧按站地帧锚在后脚跟。`build_all.keep_cycles` 同步跳过 combo 不适用的躯干平滑。
- `actions.py`、`retime_final.py`：接入 21 张定稿，三击分别 31／24／41 tick；`chain_from` 为 26／19／无，`cancel_from` 为 16／12／30，`chain_input_from` 仍为 6。前冲分别 12／10／14 美术像素，只分配到 a2+a3、b3+b4、c2+c3。第一、二击未连按时分别播放 5 tick c6，再接持武待机；连按跳过该尾段。
- `actions.py`：复用 `crescent` 和 `dust_at`，分别制作右上至左下斜弧、胸高扁椭圆横弧和头顶至低位竖弧；弧尾对齐实际刀头，第三击尘土落在刀头对应的地面 x，保留镜头震动。删除旧第三击突刺 `GLINT`。
- `export_godot.py`：增加 `--clips` 选择导出，只覆盖目标片段和对应条图，保留原 manifest 其余字段及其他 PNG。目标片段使用自己的画布与 pivot，避免高举武器挤大其他动作的画布。
- `game/player/player.gd`、`elias_visual.gd`：修复实测出现的地面攻击时钟偏差。原 Float32 秒数组与累计双精度时间比较，会把 tick 26 的连招推迟到 27；现在 manifest 地面攻击按整数 tick 比较边界，视觉起手同步已经推进的攻击时间。空中斩和旧非 manifest 行为保持原比较方式。
- `idle_armed` 全部 12 帧及 `stow` 前 5 帧：复用像素化母版，按原握点、角度贴合；清掉暴露的旧武器，手指覆盖握柄。只在这两片段导出时处理，共享源帧不变。逐帧拼图已检查。
- 新增 `source/check_combo_pixels.py` 和 `game/tests/compare_three_hit_assets.py`、`three_hit_checks.gd`、`capture_three_hit.gd`、`make_three_hit_evidence.py`，分别负责像素尺度、范围比较、实际运行时序及真实窗口证据。

当前中间产物原本缺少 24 张呼吸帧和 `anchors.json`；从仓库已有 `.scratch/sprite-gen-baseline-work/` 恢复缺失文件。已核对重合的原始帧像素一致，未重建其他动作。该目录属于本地中间产物，最终导出另以 SHA256 逐文件验证。

## 判定点

单位为 120 px 美术像素，相对角色 pivot，+x 向前、+y 向下。点位取 a4／b4／c4 刀头最前列的中间 y；伤害仍为 1／1／2。

| 击 | 原判定点 | 新判定点 | 水平距离比例 | 命中窗口 |
|---|---|---|---|---|
| 1 | (78.7, -87.0) | (101.1, -38.0) | 128.46% | tick 9 起，4 tick |
| 2 | (93.4, -72.0) | (101.1, -72.5) | 108.24% | tick 5 起，4 tick，跨 b4／b5 |
| 3 | (107.0, -63.0) | (98.1, -24.5) | 91.68% | tick 18 起，6 tick |

前两击均满足原水平距离 85% 的下限。18 张非透视帧按实际工具栅格投影测宽，15.0～16.464 px，取整为 15～16 px，符合母版宽 16±1；b3／b4／b5 为已确认透视帧，单列。母版长度 46 px，旋转采样后的轴向长度误差在 1 px 内。

## 检查结果

使用仓库现有 Godot `4.7.2.stable.official.ed1daf0bf`、`D:\download\Anaconda\python.exe`，未安装依赖。

| 检查 | 最终结果 |
|---|---|
| `check_combo_pixels.py` | 通过，21 帧采样／颜色／后脚跟锚及武器尺度检查 |
| `compare_three_hit_assets.py` | 通过，非目标资源及高清源未变 |
| `three_hit_checks` | 52/52，通过 |
| `combat_checks` | 45/45，通过 |
| `defense_checks` | 51/51，通过 |
| `hound_interaction_checks` | 43/43，通过 |
| `variant_and_feel_checks` | 52/52，通过 |
| `plunge_pulse_checks` | 56/56，通过 |
| `motion_feel_checks` | 458/458，通过 |
| `slice_route_playthrough` | 52/52，通过；完整到达 R8，health=4，deaths=0，退出 0 |

六套指定检查在运行时修正后重新通过。新增三击检查没有降低原断言：左右两向均严格验证连招起手 tick 为 0／26／45、总时长 86、有效判定 4／4／6 tick，以及未连按时 5 tick c6 后回到 `idle_armed`。没有为更长的第三击前摇缩短设计时序。

八套合计 809 项断言通过。最终 Godot 采集脚本解析、Python 编译和 `git diff --check` 均退出 0。

首轮完整路线 51/52：R6 重装犬被打掉 2 HP 后转身，旧路线机器人持续正面打盾，剩余 1 HP 无法过载。跟踪日志确认刀头判定与身体相交；失败来自较慢连招下的绕后策略，敌人没有独立的通风口高度判定。仅更新 `slice_route_playthrough.gd` 的战斗输入：被盾挡住后再次使用现有切层→行走绕后→切回，最多重试 3 次，仍受原 900 次循环对应的 2700 tick 总预算限制。原有过载、通路等断言全部保留，不改敌人、伤害或连招速度。修正后再次完整等待到 R8，52/52 通过。

日志在 `.scratch/combo-integration/`。Godot 仍输出沙箱证书库读取、编辑器设置保存限制、着色器缓存写入失败及退出时 RID／ObjectDB／资源残留信息，不能将退出码 0 表述为无警告运行。未绕过沙箱；全量回归未执行。

局部重建命令（PowerShell，仓库根目录；首次修改前先运行比较脚本的 `--snapshot`，该参数拒绝覆盖已有基线）：

```powershell
$env:ELIAS_SET='final'
$env:ELIAS_BH='120'
$env:PYTHONIOENCODING='utf-8'
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/build_all.py --combo-only
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/register.py --combo-only
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/export_godot.py game/assets/characters/elias --clips attack_1 attack_2 attack_3 idle_armed stow
& 'D:\download\Anaconda\python.exe' assets/characters/elias_final/source/check_combo_pixels.py
& 'D:\download\Anaconda\python.exe' game/tests/compare_three_hit_assets.py
```

Godot 检查使用 `--headless --fixed-fps 60 --path game --log-file <工作区内日志> --script res://tests/<检查名>.gd`；窗口证据使用 `--windowed --fixed-fps 60 --path game --script res://tests/capture_three_hit.gd`，随后运行 `game/tests/make_three_hit_evidence.py` 打包。

## 证据与已知未完成项

证据目录：`production/qa/evidence/elias-three-hit-2026-11-04/`。

- `asset-comparison.json`：仅目标 9 张条图变化，其余 56 张 PNG 逐字节相同；manifest 除五个指定片段外内容不变，21 张 composed PNG 的 SHA256 不变。
- `combo-pixel-checks.json`、`combo-pixel-contact.png`：21 张像素化帧、母版长度、非透视宽度、颜色与锚检查；拼图已打开查看。
- `attack_1-contact.png`、`attack_2-contact.png`、`attack_3-contact.png`、`idle_armed-contact.png`、`stow-contact.png`：最终导出逐帧检查图，均已打开查看。
- `combo-right-1x.gif`、`combo-right-4x-slow.gif`、`combo-left-1x.gif`、`combo-left-4x-slow.gif`：左右三连的原速／四倍慢放。每向 110 张真实窗口帧，原速 1830 ms、慢放 7330 ms；GIF 的 10 ms 时间粒度采用累计取整，未逐帧强行取 20 ms。首张采样为第一击 tick 2，未录到开头 tick 0／1；其余攻击 tick 连续，源时序及实际完整连招由严格运行时检查另行验证。
- `duel-1x.gif`：140 张窗口帧、2330 ms，使用真实猎犬 AI 与顿帧；采集时将猎犬放入扑空起始状态，并关闭一次性的教学慢镜。CSV 记录三击让生命从 4→3→2→0；`duel-hit-1/2/3.png` 选取实际扣血的第 8／32／66 张窗口帧。刀头位置、弧线与三次命中火花已查看。
- `combo-right-hit-*.png`、`combo-left-hit-*.png`：左右每击判定开启帧，共 6 张完整窗口截图。`return-1-*.png` 的 5 张及 `return-2-*.png` 的 4 张截图展示收势→c6→持武待机。`inspect-*.png` 是对应窗口关键帧展开图，五组均已打开查看。
- `frames/` 保留共 482 张 1280×720 原始窗口 PNG；`samples.csv` 记录每张的 clip、tick、姿势、攻击状态、位置、敌人血量。GIF 仅从这些帧固定裁切 `(320,340)-(960,640)`，不缩放或重画；完整角色、武器、弧线及地面均在裁切内。命中与收势截图保持完整 1280×720。
- `gif-verification.json` 与 `gif-source-comparison.json`：5 个 GIF 均已打开并完整解码，按累计时间逐帧对照源 PNG 裁切；最大平均通道量化差低于 0.94/255。左向 GIF 将 5 对相邻相同画面合并为 105 个解码帧，仍对应 110 张源图，持续时间完整；右向 110 帧、对打 140 帧。关键帧展开图及真实命中截图已逐组查看。

首轮 `return-1` 采样在两张图之间出现约 31 秒空档，漏掉收势，采集断言明确失败；该错误 CSV 另存 `.scratch/combo-integration/capture-initial-samples.csv`，未作为通过证据。采集器补充 `--only`、每渲染帧最多一个物理步及物理帧序号连续性检查后，仅重拍该段；48 帧连续、c6 tick 26～30 完整，随后进入 `idle_armed`，重拍退出 0，最终采集失败列表为空。`render-serials-return-1.csv` 保留对应物理序号。

`stow` 后 7 帧的旧武器与头部、手臂、围巾互相遮挡，直接遮盖会破坏身体轮廓，按任务要求没有硬贴，保留原帧并明确列出：`tw_stow_1__stow_2_m`、`stow_2`、`tw_stow_2__stow_3_m`、`stow_3`、`tw_stow_3__stow_4_m`、`stow_4`、`tw_stow_4__idle_m`。因此收刀后半段仍有旧武器露出，不能称为已完全统一。

`air_slash`、全部 `plunge_*`、`deflect` 保持原样，仍使用旧武器。其他跑停、跳跃等片段未改。主程尚未试玩确认本次手感；本记录不作手感已确认的结论。全量回归按任务安排留给 Claude 在沙箱外执行。
