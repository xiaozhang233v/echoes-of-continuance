# 阶段 4 执行单：场景结构与美术逻辑（2026-11-04）

> **给 Codex：** 这是 `CODEX_TASK_slice-review-2026-11-03.md` 第 5 节（阶段 4）的执行单。两者冲突时以本文件为准。工作约定仍按原任务书第 0 节：不提交、不推送、不切分支、不改 `CLAUDE.md`、`project.yaml`、`.gitignore`、`exports/`、`production/session-logs/`、根目录 `project.godot`。阶段 3 已提交为 065f91b。
>
> **范围上限（重要）：** 主程已多次发现方案过度设计。这一阶段的目标是"让场景讲得通、看得懂"，不是堆细节。
> - 不加新系统、新类、配置文件。
> - **不生成新素材。** 只用 `kit_v1` 现有部件。确实缺的列进报告，不要自己画。
> - **每个房间新增摆件不超过 8 件，R4 的断层因果链不超过 14 件**（重复铺贴的同一部件算 1 件）。宁可少而清楚。
> - 不改敌人数值、机关规则、Elias 动作、跳跃参数。
> - 美术改动不新增碰撞。下面明确写到的才改碰撞。

设计都已定好，不要反问；确实走不通时停下，写明原因。

## 1. 统一视觉语言（全切片）

每种信号只表示一种意思：

| 含义 | 信号 |
|---|---|
| 能站 | 台面亮边（`light_floor_glint_a` 或现有亮边），只用在**最后一块能站的边缘** |
| 能操作 | 青色灯和青色线路 |
| 危险 | 琥珀色火花 + 斜纹（`decal_hazard_floor_*`、`prop_hazard_plate_*`） |

装饰物不得使用青色灯或斜纹。检查全部房间，把违规处改掉，结果列进报告。

## 2. R4：坑要有破坏原因（4-A）

改 `game/slice/rooms/r4_transfer.gd`。全部只放现实层；记忆层保持完好。

**断层 `(7400, 7910)` 的因果链，从上到下：**
1. 天花板缺口：断层上方用 `wall_upper_breach_*`、`girder_broken_*` 表现屋顶塌开，缺口方向与下面的落板对得上；
2. 掉落的大块楼板：`collapse_block_*` 或 `prop_panel_fallen_*`，一两块斜插在坑里，形成重量感；
3. 坑口：左右不对称。西口保持较直，东口破碎并带翘起的断面；断面露钢筋（`girder_broken_*`）；
4. 坑底：`collapse_heap_*` 堆积，少量 `prop_rubble_*`。

**最后一块能站的边缘必须清楚：** 破损主要放在断面、侧壁和坑下，东西两侧台面顶线保持干净，并加亮边。破损图不能盖住台面顶线造成"看起来能站"的假象。

**转运平台：** 塌完后留下残骸。平台坑内用 `b.state_piece()` 放一处 `collapse_heap_*`，塌陷前不可见；塌落时补尘土。重生后状态保持正确。

**`FAR_BURIED` 隐形碰撞（世界 x=8900–8980，y=168–295）：** 碰撞保留，这是现实层的路障。用 `collapse_block_*` 或 `collapse_doorway_*` 把埋堵的画面一直堆到屋顶，让玩家看见挡路的东西。

**其他：** `prop_rubble_a`、`prop_roots_a` 和 `fg_girder_a` 按新的因果链调整或删掉，别让它们和坑口打架。

**R6 检修盖板和 R7 机械槽：** 确认边框规整，有铰链、螺栓或轨道；缺的话用现有部件补，最多 2 件。

## 3. 逐房间

### R1
- 医疗区：用 `prop_gurney_*`、`prop_cart_*`、`prop_stool_*`、`prop_terminal_wall_*` 摆成一排床位感，再加现有部件能表达的隔断或轨道。不够就列缺件。
- 电缆：琥珀斜纹 + 周期性小火花，与普通装饰线明显不同。
- 提示改成 `Shift  slide through`，走 `tr()`。

### R2
- 确认教学顺序：看预警 → 躲开 → 等扑空 → 反击。被压住时才提示 K（阶段 1 已做，确认即可）。
- 过载自爆预告：读 `game/enemies/hound/` 的实现，保证从死亡到爆炸的预告时长固定，全程有闪烁或范围提示。时长不足 0.6 s 就调到 0.6 s（仅这一项视觉预告，不改爆炸伤害和范围）。
- 把这两条提示文字走 `tr()`。

### R3
- 切层被拒时，轮廓、HUD 脉冲和提示要连成一套：提示改成 `Blocked here — walk a few steps to open floor`，走 `tr()`。
- 拿到 Anchor 后，确认工作台右侧一屏内有一处切层必定成功的空地；没有就调整摆件。在那里放一个青色小指示，第一次切层成功后消失。

### R4
见第 2 节。

### R5
不改（阶段 3 已做）。

### R6
- 水洼：`decal_puddle_long_*` 铺满 `PUDDLE` 全宽；在水洼一端放漏电来源（`prop_junction_broken_*` + 垂下的 `prop_cables_hanging_*`）；通电时沿水面有明显的琥珀电弧，不再是一条细线。可以改 `game/slice/props/shock_puddle.gd` 的绘制，不改判定。
- 确认炮犬和重装犬不会同时交战：`c2` 的炮犬未清除时，重装犬不进入战斗。现状已是这样就只记录。
- 解法被认可：第一次用陷阱打中、或从背后击中重装犬时，`show_message` 明确说出来（文字走 `tr()`），各只提示一次。

### R7
- 用大型液压设备撑起辨识度：桥洞两侧各立一组液压柱（现有 `prop_pipe_vertical_*`、`tower_floor_*`、`gantry_frame_*`），随桥位变化的话只动贴图。
- 现实层塌落坡板看起来要明确不可走：斜度和断口清楚，末端有断裂感。
- 不改机关规则和线路。

### R8
- 把中段三扇小窗改成宽幅观景开口，开口宽度不少于 900 px，能看到城市纵深和聚集地的暖色灯光。用现有 `wall_bay_overlook_*`、结构柱和背景层组合；如果现有背景撑不住，就列缺件并做到现有素材能做到的最好。
- Elias 能走到开口前，地面保持连续，开口外不可掉落。

**结束画面（D6）：** `game/slice/slice_hud.gd` 的结束卡片加"重玩"和"退出"两个按钮。
- 键盘（上下选择、回车确认）和鼠标都能用，默认选中"重玩"；
- 重玩：`get_tree().reload_current_scene()`；
- 退出：`get_tree().quit()`；
- 文字走 `tr()`。fade 完成后才能操作。

## 4. 测试

先写 `game/tests/room_readability_checks.gd`，在旧代码上保存红灯：
- R4 `FAR_BURIED`：埋堵贴图的矩形并集覆盖整个碰撞矩形；
- R4 塌陷后残骸可见，塌陷前不可见，重生后正确；
- `COLUMNS` 不落在 `CRACK`、`FAULT` 内（已有断言可复用）；
- R3 被拒提示文字；试切点在现实层、记忆层都能切换成功；
- R2 过载预告时长 ≥ 0.6 s；
- R6 水洼贴图覆盖 `PUDDLE` 全宽；陷阱和背击提示各只出现一次；
- R8 走到开口前不掉落；结束卡片在 fade 完成前不可操作，之后有两个按钮，默认选中重玩，选中后发出对应动作（测试里用可注入的回调，不要真的退出进程）。

## 5. 证据

存到 `production/qa/evidence/slice-review-2026-11-03/stage-4/`，真实窗口渲染：

- R1–R8 两层各一张改后全景。用同一脚本在 `.scratch/stage2-old/game` 上拍旧版，拼成 `旧 | 新` 并排图，共 16 张（R5 也要）。旧版工程虽是 98c5274，但房间美术与本阶段前一致，R7 布局差异在报告里说明即可。
- R4 断层全段，确认看得到完整因果链和东西两侧亮边；
- R4 平台塌陷后、`FAR_BURIED`；
- R6 水洼通电；
- R8 观景开口；结束卡片。

全部打开看过。报告里写看到的实际情况，不要只写"非空"。

## 6. 检查与汇报

Codex 只跑这些，输出存 `.scratch/stage4-red.txt`、`.scratch/stage4-green.txt`（全量回归由 Claude 在沙箱外运行）：

`room_readability_checks`、`slice_collision_checks`、`layer_state_checks`、`puzzle_feedback_checks`、`background_seam_checks`、`vertical_slice_checks`、`slice_route_playthrough`（约 2 分钟，要等它跑完），以及：

```bash
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/reachability_checks.gd
```

最后写 `production/qa/slice-review-2026-11-03-stage4.md`（中文）：每个房间改了什么和新增件数、视觉语言核查结果、缺件清单、测试结果、证据位置、没做完的部分。不要声称美术效果已确认，那要主程看。做完就停。
