# 跳跃、闪避、跑步起停补中间帧预览（2026-11-15）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/final_move/`，所有输出放 `fix16/`。这一轮只出预览，不接入游戏。
>
> **范围上限：** 复用 `fix15/build_fix15.py` 和它调用的切分、头部比例、握点标注、武器合成、120 px 采样、`tone_correct`、材质掩膜流程，只加 `fix16/build_fix16.py`。不写新管线，不改任何已有帧。图已由主程序选定，不要重新挑。

主程试玩后觉得跳跃、闪避、跑步起停不流畅。

## 1. 新帧来源

| 帧 | 来源（从左数第几个姿势） | 用在 | 武器 |
|---|---|---|---|
| jr1 | `v30/raw/jmid2_body_c1.png` 第 1 个 | L1→L2 | 背后武器 |
| jr2 | 同上第 2 个 | L2→L3 | 背后武器 |
| ja1 | 同上第 3 个 | L3→F1 | 背后武器 |
| jl2 | 同上第 4 个 | jl→idle | 背后武器 |
| dm1b | `v30/raw/dmid2_body_c1.png` 第 1 个 | dm1→d2 | 手持，角度 -90，front |
| dm2b | 同上第 2 个 | dm2→d4 | 手持，角度 -14，front |
| rsA | `v30/raw/rmid_body_c2.png` 第 1 个 | rs1→rs2 | 背后武器 |
| rsB | 同上第 2 个 | rs2→rs3 | 背后武器 |
| stA | 同上第 3 个 | st1→st2 | 背后武器 |
| stB | 同上第 4 个 | st3→idle | 背后武器 |

- 跳跃、跑步帧：画布 200×175，pivot `(100,158)`；背后武器用头发质心加 `(-21,-8)`，连接断言保留，最多偏 ±3 px。闪避帧：画布 228×139，pivot `(114,137)`，握点和角度约定见 `final_combo/deflect/tool_track.json`。
- 地面帧（jl2、闪避、跑步）脚底线和相邻帧相同，后脚 x 取站姿更接近的相邻帧。空中帧（jr1、jr2、ja1）按 `pose_origin` 方法算 `lift`。
- **材质**：先按 `fix15` 的颜色规则分材质，工作服归“深色衣裤”，只有皮革部件归“皮带和绑腿棕色”，再跑 `tone_correct`。验收：每张新帧平均亮度和它前后两帧的平均值相差不超过 4。
- 头部比例和相邻帧相差不超过 3%。

## 2. 时序

| 片段 | 新时序（tick） | 总长 |
|---|---|---|
| `jump_takeoff` | j1 2、jt 1、L1 2（不变） | 5 |
| `jump_rise` | jr1 3、L2 5、jr2 保持（不循环，`hold_last`） | 由速度切出 |
| `jump_apex` | L3 保持（不变） | 由速度切出 |
| `jump_fall` | ja1 2，然后 F1 逐 tick 6 帧（`lift` 斜坡同 `fix15`），然后 F2 保持 | — |
| `jump_land` | j6 2、jl 2、jl2 2 | 6（原 5） |
| `deflect` | d1 2、dm1 2、dm1b 2、d2 3、d3 3、dm2 2、dm2b 2、d4 3、d5 7 | 26（不变） |
| `run_start` | rs1 2、rsA 2、rs2 2、rsB 2、rs3 1 | 9（不变） |
| `run_stop` | st1 2、stA 2、st2 2、st3 1、stB 1 | 8（原 7） |

- 闪避：每帧位移按 `fix15` 的逐 tick 位移表重新分组，每帧 `vx` 取该帧位移的平均速度，总后退仍是 11 px。
- 跳跃：ja1 接 F1 时，胯部相对物理位置的变化每 tick 不超过 1.5 px，写成检查。
- 跳跃物理用游戏现在的参数（`apex_hang_speed` 230、`apex_compensation_scale` 0.78）。

## 3. 输出

放在 `fix16/`：

- 两列 `NOW`（当前游戏）、`NEW`：`jump_compare`（原地跳到落地接 idle）、`run_compare`（起步、跑几步、急停到 idle）、`deflect_compare`；
- **常速 GIF 每 2 tick 一帧，帧间隔 30/40 ms 交替，循环前停 0.5 秒**（浏览器会把 10 ms 帧当 100 ms 播）；另出 `_slow4` 版本；
- `new-frames.png`：10 张新帧放大 3 倍，每张夹在它连接的前后两帧中间；
- `frames/`、`timing.json`、`report.md`（中文）。

## 4. 检查

逐帧打开看：人物不闪现、武器连续且不脱开、脚不滑、颜色和相邻帧一致。报告写每张新帧的亮度、头部比例、武器位置、`lift`，相邻帧胯部 x 变化，仍不理想的帧。确认 `game/` 所有文件哈希不变。不要声称手感已确认。做完就停。
