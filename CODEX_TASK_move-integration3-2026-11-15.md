# 动作定稿第三轮接入游戏（2026-11-15）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不用 computer-use 或浏览器。可以开子代理。主程已确认全部预览，**不要改任何帧的像素、姿势、颜色和下面的时序。**
>
> **范围上限：** 沿用 `CODEX_TASK_move-integration2-2026-11-05.md` 建立的局部管线（`export_godot.py --clips` 的 `export_fixed_moves`、`retime_final.py` 的 `MOVE_CLIPS`、`MOVE_UP`、`check_move_pixels.py`），只改下面列出的内容。不写新管线、新系统、新特效。下面没列出的导出物和 manifest 条目必须逐字节不变，写比较确认。

路径都在 `assets/characters/elias_final/source/final_move/` 下。

## 1. 帧和时序：以 `fix15` 为准

- 帧：`fix15/frames/` 全部。特效：`fix15/vfx/`（三击电弧，含 `manifest.json` 片段）。时序：`fix15/timing.json` 的 `new_clips`，逐帧照抄 `ticks`、`phase`、`dx`、`vx`、`dx_per_tick`、`vx_per_tick`。
- 涉及的片段：`attack_1`、`attack_2`、`attack_3`、`deflect`、`jump_takeoff`、`jump_land`、`double_jump`、`jump_fall`、`jump_fall_long`。去掉 `preview_only`、`source_sheet` 这类预览字段。
- `jump_fall` 是 `fix15` 的逐 tick 条图：F1 6 帧（每帧 1 tick，`lift` 按 `fix15/pose-origin.json` 与 timing 里的 `baked_shift_y_px`）、F2 保持。`jump_fall_long` 是 F2。
- `double_jump`：R1–R8 共 18 tick，pivot `(100,158)`；播完进 `double_jump_rise`。`double_jump_rise`、`double_jump_apex` 仍是 D5 保持。旧的 D1–D4 不再被引用。
- 连击数值写进 manifest：`attack_1` 总 45 tick、`chain_from` 34；`attack_2` 总 38 tick、`chain_from` 27；`attack_3` 总 41 tick 不变。所有 hit 的 `tick`、`ticks`、`point`，`cancel_from`、`chain_input_from` 不变。
- 二段跳云团：位置规则不变，仍在 `double_jump` 第 2 tick 生成。

## 2. 物理：加长顶点悬停

- `game/player/player_texel1.tscn`：`apex_hang_speed = 230.0`。`apex_gravity_scale` 保持 0.5。`player.gd` 的起跳补偿公式已按这个值自动计算，不改公式。
- `elias_visual.gd` 的 `apex_enter_vy`、`fall_enter_vy` 保持 -100、100（主程看过的预览就是这组阈值）。
- 二段跳的悬停随之变长，不另调。
- 验收：单跳顶点高度和改前相差不超过 1 art px；单跳滞空约 42 tick，写实测值；跑跳水平距离变长约 10%，写实测值。

## 3. 敌人弱点窗口：36 → 52 tick

- `game/assets/characters/hound/manifest.json` 的 `whiff`：末尾追加 `whiff 6`、`whiff_sputter 6`、`whiff 4`，总 40 → 56；`weak_point` 事件 `ticks` 36 → 52。其他片段不动。
- `game/assets/characters/gun/manifest.json` 的 `reload`：`reload_2` 14 → 22、`reload_3` 14 → 22，总 40 → 56；`weak_point` 事件 `ticks` 36 → 52。
- 更新设计文档里的 36 tick：`design/gdd/enemies.md`、`design/levels/vertical-slice-outer-core.md`，并写一句原因：连击放慢后要让三连击仍能在窗口内打满。

## 4. 检查和测试

- 更新 `check_move_pixels.py`：逐帧确认条图等于源帧加平移；其他片段哈希不变。
- 更新绑了旧 tick、旧滞空、旧窗口的断言（`three_hit_checks`、`motion_feel_checks`、`slice_foundation_checks`、`hound_interaction_checks` 等）。**不要放宽行为断言。** 手感、可达性断言失败先报告，不要改关卡来让它通过。
- 新增断言：二段跳前 18 tick 不被速度切换打断；第一击在第 45 tick 前按键能接第二击；巡犬扑空窗口内能打满三连击。
- 跑 `motion_feel_checks`、`reachability_checks`（`--fixed-fps 60`）、`foreground_freight_checks`（`--fixed-fps 60`）、`three_hit_checks`、`air_moves_off_checks`、`combat_checks`、`defense_checks`、`hound_interaction_checks`、`variant_and_feel_checks`、`slice_foundation_checks`、`vertical_slice_checks`、`slice_route_playthrough`（等它跑完）。全量回归由 Claude 在沙箱外运行。

## 5. 证据

存到 `production/qa/evidence/elias-move-2026-11-15/`，控制在 40 MB 内，原始帧放 `.scratch/`，复用 `game/tests/capture_move.gd`：

- 真实窗口截图拼成的 GIF：三连击（带电弧）、原地跳、跑跳、二段跳（带云团）、闪避，右向和左向；
- **常速 GIF 每 2 tick 一帧，帧间隔 30/40 ms 交替**（浏览器会把 10 ms 帧当 100 ms 播）；另出 4 倍慢放；
- 巡犬扑空被三连击打满的一段。

都打开看过。写 `production/qa/elias-move-2026-11-15.md`（中文）：改了哪些文件、片段时序、物理实测、测试结果、证据位置、没做干净的地方。不要声称手感已确认。做完就停。
