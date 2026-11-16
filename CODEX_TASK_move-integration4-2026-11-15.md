# 补帧、下落、跑步修正接入游戏（2026-11-15）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，不用 computer-use 或浏览器。可以开子代理。主程已确认全部预览，**不要改任何帧的像素、姿势、颜色和下面的时序。**
>
> **范围上限：** 沿用 `CODEX_TASK_move-integration3-2026-11-15.md` 的局部管线（`export_godot.py --clips`、`retime_final.py` 的 `MOVE_CLIPS`/`MOVE_UP`、`check_move_pixels.py`），只改下面列出的片段。不写新管线、新系统。没列出的导出物和 manifest 条目必须逐字节不变，写比较确认。物理、攻击、敌人参数不动。

路径都在 `assets/characters/elias_final/source/final_move/` 下。

## 1. 来源和时序

| 片段 | 帧来源 | 时序 |
|---|---|---|
| `jump_takeoff` | 不变 | 不变 |
| `jump_rise` | `fix17` 的 jr1、jr2 和现有 L2 | jr1 3、L2 5、jr2 保持（不循环，`hold_last`） |
| `jump_apex` | 不变 | 不变 |
| `jump_fall` | `fix18` 的 ja1 及其逐 tick 烘焙帧（`fix18/frames/ja1-fall-*`、`fix18/jump_fall.png`、`fix18/pose-origin.json`） | 按 `fix18/timing.json` 照抄 |
| `jump_fall_long` | `fix18` 的 ja1 | 按 `fix18/timing.json` 照抄 |
| `jump_land` | `fix17` 的 jl2 和现有 j6、jl | j6 2、jl 2、jl2 2，共 6 |
| `deflect` | `fix17` 的 dm1b、dm2b 和现有帧 | 按 `fix17/timing.json` 照抄，总 26，后退 11 px 不变 |
| `run_start` | `fix17` 的 rsA、rsB | rs1 2、rsA 2、rs2 2、rsB 2、rs3 1，共 9 |
| `run_stop` | `fix17` 的 stA、stB（含修好的背后武器） | st1 2、stA 2、st2 2、st3 1、stB 1，共 8 |
| `run` | `fix21/frames/` 的 48 帧（原跑姿、稳住头部、修过膝盖护垫） | 48 帧各 1 tick，不变；`vx`、`dx`、事件、尘土特效不变 |

- 二段跳翻滚后接 ja1，和 `fix18` 一致。
- `jump_fall` 不再引用 F1、F2；它们的条图不再被任何片段引用时，从 manifest 去掉对应引用，不删源文件。

## 2. 代码

只改必须改的：`jump_rise` 从循环改成 `hold_last` 后，确认 `elias_visual.gd` 按速度切到 `jump_apex` 的逻辑照常工作；`jump_land` 长度从 5 变 6、`run_stop` 从 7 变 8，确认 `moving_land_from_tick`、`run_stop_from_tick` 这类可取消时刻不受影响。不需要改就不改。

## 3. 检查和测试

- 更新 `check_move_pixels.py`：逐帧确认条图等于源帧加平移；其他片段哈希不变。
- 更新绑了旧时序的断言，**不要放宽行为断言**；失败先报告。
- 跑 `motion_feel_checks`、`reachability_checks`、`foreground_freight_checks`（后两个 `--fixed-fps 60`）、`three_hit_checks`、`air_moves_off_checks`、`combat_checks`、`defense_checks`、`hound_interaction_checks`、`enemy_body_checks`、`variant_and_feel_checks`、`slice_foundation_checks`、`vertical_slice_checks`、`slice_route_playthrough`。全量回归由 Claude 在沙箱外运行。

## 4. 证据

存到 `production/qa/evidence/elias-move-2026-11-15b/`，控制在 40 MB 内，原始帧放 `.scratch/`，复用 `game/tests/capture_move.gd`：真实窗口的原地跳、跑跳、二段跳、闪避、跑步起步到急停，右向和左向；常速 GIF 每 2 tick 一帧、30/40 ms 交替；另出 4 倍慢放。都打开看过。

写 `production/qa/elias-move-2026-11-15b.md`（中文）：改了哪些文件、片段时序、测试结果、证据位置、没做干净的地方。不要声称手感已确认。做完就停。
