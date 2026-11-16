# 动作定稿接入游戏（2026-11-05）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不用 computer-use 或浏览器。可以开子代理。主程已确认全部预览，**不要改任何帧的姿势、颜色和下面的时序。**
>
> **范围上限：** 在 `CODEX_TASK_move-integration-2026-11-04.md` 建立的局部管线上改（`export_godot.py --clips` 的 `export_fixed_moves`、`retime_final.py` 的 `MOVE_CLIPS`、`MOVE_UP`、`check_move_pixels.py`）。不写新管线。除下面列出的内容外，导出物和 manifest 必须逐字节不变，写比较确认。物理参数、伤害、判定点、连招窗口不改。

路径都在 `assets/characters/elias_final/source/final_move/` 下。

## 1. 攻击对齐和电弧

- **帧：** 用 `fix3/frames/` 的全部 `combo_*`，常数 x 偏移已做好。画布 304×151，pivot `(152,149)`，见 `fix3/attack-clips.json`。`attack_1`、`attack_2`、`attack_3` 的 `frame_size`、`pivot` 同步改。
- **特效：** 用 `fix3/vfx/` 的 `vfx_elias_attack_1_front`、`attack_2_front`、`attack_3_back`、`attack_3_front`，以及它的 `manifest.json` 片段（`frame_size`、`pivot`、`frame_ticks`）。这是电弧版。
- **尘云：** `fix3/vfx/` 的 `jump_takeoff`、`jump_land` 尘云条图一起换。
- `deflect`、`idle_armed`、`stow`：沿用上次已接入的条图，不变。

判定点、前冲 `dx`、`chain_from`、`cancel_from` 全部不变。左向也要正确：`attack_*` 的 pivot 变了，确认镜像后人物位置不跳。

## 2. 跳跃和二段跳

帧来自 `fix8/frames/`：`j1`、`L1–L5`、`D1–D5`、`j6`，已含背后武器。空中上移量读 `fix8/pose-origin.json`，写进 `MOVE_UP` 烘进条图。

| 片段 | 帧（tick） | 切出 |
|---|---|---|
| `jump_takeoff` | j1 2、L1 3 | 播完进 `jump_rise` |
| `jump_rise` | L2（循环保持） | `vy >= -100` 进 `jump_apex` |
| `jump_apex` | L3（循环保持，**去掉自动 next**） | `vy >= 100` 进 `jump_fall` |
| `jump_fall` | L4 6、L5（保持，不循环） | 落地 |
| `jump_fall_long` | L5（循环保持） | 落地 |
| `jump_land` | j6 5 | 播完进 `idle` |
| `double_jump` | D1 2、D2 3、D3 3、D4 2、D5 2 | 这 12 tick 不被速度切换打断，只有落地或受击能打断；播完进 `double_jump_rise` |
| `double_jump_rise` | D5（循环保持） | `vy >= -100` 进 `double_jump_apex` |
| `double_jump_apex` | D5（循环保持） | `vy >= 100` 进 `jump_fall` |

`run_start`、`run_stop` 不变。

## 3. 代码

只改必须改的：

`game/player/elias_visual.gd`：

- 现在的顶点阈值 `-p.jump_speed * 0.28` 改成导出变量 `apex_enter_vy := -100.0`，下落阈值 `fall_enter_vy := 100.0`。第一段和二段跳用同一组。
- 二段跳 12 tick 期间，`_airborne` 这段逻辑不能把 `double_jump` 切走；落地和受击照常打断。
- 飞行起跳状态切换要处理：从平台走落直接进 `jump_fall`，已有逻辑保留。

**二段跳云团：**

- `fix8/vfx/` 的云团条图导入游戏，走 `FeelFx` 已有的 `StripFx`（manifest effects 条目）。保留条图里的 alpha。
- `_replace_vfx` 的 `&"double_jump"` 不再调用 `fx.air_kick`，改成播云团。
- 位置是 D2 第 1 tick（`double_jump` 第 2 tick 起）时的脚底世界位置，留在原地。不跟人走。`air_kick` 其他调用点不动。

**命中火花：** 在 `game/slice/slice_world.gd` 现有的命中分支：

- 新增导出 `strike_spark_strength := PackedFloat32Array([1.6, 1.6, 2.4])`、`weak_spark_bonus := 0.6`。
- `fx.sparks(contact, Vector2(player.facing, -0.4), ...)` 改用它们，取代现在的 `1.4 if weak or step == 2 else 1.0`。
- 只在真正打中时出。打空没有。护甲挡住的 `0.6` 白火花不变。

## 4. 检查

- 更新 `check_move_pixels.py`：逐帧确认条图等于源帧加平移；其他片段哈希不变；新增“相邻帧胯部 x 变化不超过 6 px”的对齐检查，覆盖三击（`c6 → idle_armed` 约 9 px 是已知项，单独记录）。
- 更新绑了旧 tick 或旧阈值的断言。**不要放宽行为断言。** 手感断言失败先报告。
- 新增断言：二段跳前 12 tick 片段不被切走；原地跳和跑跳用同一组片段；命中产生火花，打空不产生。
- 跑 `motion_feel_checks`、`reachability_checks`（`--fixed-fps 60`）、`three_hit_checks`、`air_moves_off_checks`、`combat_checks`、`defense_checks`、`hound_interaction_checks`、`variant_and_feel_checks`、`vertical_slice_checks`、`slice_route_playthrough`（等它跑完）。全量回归由 Claude 在沙箱外运行。

## 5. 证据

存到 `production/qa/evidence/elias-move-2026-11-05/`，控制在 40 MB 内，原始帧放 `.scratch/`，复用 `game/tests/capture_move.gd`：

- 真实窗口 GIF，1 倍速和 4 倍慢放，右向、左向：原地跳、跑跳、二段跳（带云团）、三连击（带电弧）；
- 打中敌人的一段，确认火花；
- 第 1 击逐帧图，确认人物不闪现。

都打开看过。写 `production/qa/elias-move-2026-11-05.md`（中文）：改了哪些文件、片段时序、测试结果、证据位置、没做干净的地方。不要声称手感已确认。做完就停。
