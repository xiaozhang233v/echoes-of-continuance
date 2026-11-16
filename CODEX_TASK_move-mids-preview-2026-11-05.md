# 翻滚定稿、补中间帧、放慢连击的预览（2026-11-05）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图，**不改 `game/`，不用 computer-use 或浏览器**。可以开子代理。工作目录是 `assets/characters/elias_final/source/final_move/`，所有输出放 `fix10/`。这一轮只出预览，不接入游戏。
>
> **范围上限：** 复用 `fix9/build_fix9.py` 和它调用的 `compose_move.py`、`tone_correct.py`、`vfx_combo.py`、`final_combo/` 放置函数，只加 `fix10/build_fix10.py`。不写新管线，不加新特效，不改任何已有帧和物理。图已由主程序选定，不要重新挑。上一轮 `fix9` 的输出不动。

主程选定了二段跳方案 B（翻滚），并要求：动作更流畅，有卡顿的地方补中间帧；三连击之间的间隔更长；两次按键能接上连击的时间更长。

## 1. 新帧来源

都走和同类帧相同的完整流程（切分、头部比例、握点标注、放武器、120 px 采样、`tone_correct` 全部修正、常数偏移）。

| 帧 | 来源 | 武器角度（顺时针，0 指向右） | 用在 |
|---|---|---|---|
| bm1 | `v12/raw/bmid_body_c1.png` 第 1 个 | 265（即 -95），front | b2→b3 |
| bm2 | `v12/raw/bmid_body_c1.png` 第 2 个 | 90，front | b5→b6 |
| cm1 | `v12/raw/cmid_body_c1.png` 第 1 个 | -28，front | c3→c4 |
| r1 | `v12/raw/cmid_body_c1.png` 第 2 个 | 100，front | h1a→c6、h2a→c6 |
| dm1 | `v12/raw/dmid_body_c1.png` 第 1 个 | -60，front | d1→d2 |
| dm2 | `v12/raw/dmid_body_c1.png` 第 2 个 | -60，front | d3→d4 |
| jt | `v12/raw/jmid_body_c1.png` 第 1 个 | 背后武器 | j1→L1 |
| jl | `v12/raw/jmid_body_c1.png` 第 2 个 | 背后武器 | j6→idle |

- `m1`、`m2`、`m3` 直接用 `fix9/frames/`，字节不变。
- 攻击帧画布 304×151，pivot `(152,149)`，常数偏移 x +22。闪避帧画布 228×139，pivot `(114,137)`，角度和握点约定见 `final_combo/deflect/tool_track.json`。跳跃帧画布 200×175，pivot `(100,158)`。
- 脚：每个新帧的后脚 x 和脚底线取相邻两帧里站姿更接近的那一帧，地面线不变。
- `jt`、`jl` 背后武器用头发质心加 `(-21,-8)`，不抬高（`lift_px = 0`）。

## 2. 翻滚修武器

只改 R1–R8 的武器，身体像素不动。

- 旋转角 θ 改为实测身体方向：R1 15，R2 90，R3 135，R4 180，R5 225，R6 270，R7 315，R8 0。
- 位置允许偏 ±6 px。截断端还露出时，把露出的这一段裁掉，只留 C 形头。
- 验收：8 帧截断端外露像素都是 0，武器和身体相连。

## 3. 时序

**attack_1**（总 45 tick，原 31；`chain_from` 34，原 26；`cancel_from` 16、`chain_input_from` 6、hit tick 9 时长 4 不变）

`a1 2, a2 2, m1 2, m2 1, a3 2 | a4 2, m3 2 | a5 3, a6 4, h1a 14, r1 3, c6 8`

前冲：`a2` 改为 0；`m1`、`m2`、`a3` 保持 vx 288，dx 4.8、2.4、4.8，总量 12 不变。

**attack_2**（总 38 tick，原 24；`chain_from` 27，原 19；`cancel_from` 12、hit tick 5 时长 4 不变）

`b2 2, bm1 1, b3 2 | b4 2, b5 2 | bm2 2, b6 3, h2a 13, r1 3, c6 8`

前冲不变（b3、b4 各 5）。

**attack_3**（总 41 tick，`cancel_from` 30、hit tick 18 时长 6 全部不变）

`t2 3, t3 3, t4 6, c2 4, c3 1, cm1 1 | c4 6, c5 8, c6 9`

前冲：c3 与 cm1 平分原来 c3 的 4.67。

**deflect**（总 26 tick 不变）

`d1 2, dm1 2, d2 4, d3 4, dm2 3, d4 4, d5 7`

**jump_takeoff**（5 tick 不变）：`j1 2, jt 1, L1 2`。**jump_land**（5 tick 不变）：`j6 3, jl 2`。

**double_jump**：`R1 2, R2 2, R3 2, R4 2, R5 2, R6 2, R7 3, R8 3`，之后 D5 保持到 `vy >= 100`，再接 L4 6、L5。

这样两击的命中间隔从 22、32 tick 变成 30、40 tick。第一击打出后到 45 tick 内按键都能接上第二击（原 31），第二击到 38 tick 内能接第三击（原 24）。

## 4. 电弧

用 `vfx_combo.py` 重新生成三击条图到 `fix10/vfx/`，算法和参数不变，只改 `SWINGS`：

- `attack_1`：`{m1, m2, a3, a4, m3, a5}`
- `attack_2`：`{bm1, b3, b4, b5}`
- `attack_3`：`{c3, cm1, c4}`

路径沿真实武器轨迹。

## 5. 输出

放在 `fix10/`。GIF 都放大 2 倍、最近邻、深灰背景，顶部标签用英文：

- `combo_compare.gif`、`combo_compare_slow4.gif`：两列 `NOW`、`NEW`，完整三连击，每次都在 `chain_from` 接下一击，带电弧，有前冲位移；
- `deflect_compare.gif`、`deflect_compare_slow4.gif`：两列；
- `jump_compare.gif`、`jump_compare_slow4.gif`：两列，原地跳到落地接 `idle`；
- `dj_final.gif`、`dj_final_slow4.gif`：单列，跑跳接翻滚到落地，带云团；
- `motion-audit.png`：`NOW`、`NEW` 三击刀尖轨迹各一张；
- `new-frames.png`：所有新帧放大 2 倍，含修过武器的 R1–R8；
- `frames/`、`timing.json`、`report.md`（中文）。

## 6. 检查

- 相邻帧武器转角、刀尖位移逐帧列表。目标：转角不超过 90°，刀尖位移不超过 75 px，超了列出来。
- 胯部 x：每个新帧前后的变化不大于原来这两帧之间的跳变。这是观察项，写进报告，不算失败。
- 逐帧打开看：武器方向连续，手和武器不脱开，人物不闪现。报告写仍不理想的帧。
- 确认 `game/` 所有文件哈希不变。不要声称手感已确认。做完就停。
