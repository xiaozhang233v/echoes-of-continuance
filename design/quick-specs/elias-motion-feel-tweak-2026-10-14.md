# Quick Design Spec: Elias 动作手感收紧

**Type**: Tweak
**System**: Elias 角色动作（精灵动画时序 + 玩家控制取消规则）
**GDD Reference**: 无 GDD（`workflow: minimal`）——依据 `design/game-brief.md`（Elias 固定工具组：移动、跳、闪避、短攻击、推、远程脉冲、互动）与 `assets/characters/elias_final/godot/manifest.json`
**Date**: 2026-10-14
**Status**: Approved by the lead 2026-10-14

## Change Summary

把起跑、刹停、三连击、推、脉冲、滑铲、受击、重落地的帧时长压短并给攻击加前冲步；manifest 写明每个片段从第几 tick 起可取消、可接下一击；空中补 4 张新图，突刺在特效层补刀身。v6 的 131 张原图一张不改。

## Motivation

试玩页（https://claude.ai/artifact/55xSsDW3GkKFXnyKs1JjSF）反馈：动作"慢"、空中"平"。美术时长与 `game/player/player.gd` 原型（攻击每击 0.4 s、判定 0.09–0.20 s，闪避 0.22 s，推 0.32 s，受击 0.18 s）对不上。两边往中间靠；manifest 成为唯一数据源，游戏逻辑改为读它（编码标准：玩法数值由数据驱动）。

## Design Delta

**现状**：manifest 只有每帧时长、阶段、根运动和事件，没有可取消信息；攻击判定在 16/14/13 tick，攻击开头的根运动为 0；`player.gd` 把攻击、闪避、推、受击时长写死为常量。

**改为**：

### 1. 时长表

逐帧 tick 见附录。键帧最短 1 tick；没有任何画被删除。

| 片段 | 总时长 旧→新 | 判定/发射 旧→新 | `chain_from`（接下一击） | `cancel_from`（移动/跳/闪避可打断） |
|---|---|---|---|---|
| run_start | 16→11 tick（0.27→0.18 s） | – | – | 0 |
| run_stop | 19→14 tick（0.32→0.23 s） | – | – | 6（速度已归零） |
| turn | 10→8 tick | – | – | 不可取消 |
| attack_1 | 31→22 tick（0.52→0.37 s） | 16→9（0.15 s） | 15 | 15 |
| attack_2 | 35→24 tick（0.58→0.40 s） | 14→7（0.12 s） | 14 | 14 |
| attack_3 | 46→34 tick（0.77→0.57 s） | 13→9（0.15 s） | – | 20 |
| push | 29→23 tick（0.48→0.38 s） | 9→6（0.10 s） | – | 19（= 原型 0.32 s） |
| pulse | 33→25 tick（0.55→0.42 s） | 发射 14→9 | – | 14 |
| slide | 46→33 tick（0.77→0.55 s） | 无敌 18→12 tick（tick 4–15，0.20 s） | – | 19（0.32 s） |
| hurt | 18→14 tick（0.30→0.23 s） | – | – | 11（= 原型 0.18 s） |
| heavy_land | 32→23 tick（0.53→0.38 s） | – | – | 16 |
| jump_takeoff | 7→4 tick | – | – | – |

- 攻击输入从当前一击开始后第 6 tick（0.10 s）起缓冲，在 `chain_from` 执行下一击。
- 三连击全程约 1.9 s → 约 1.05 s；三个判定都落在原型的 0.09–0.20 s 窗口内。
- 未列出的片段（idle、idle_armed、run、crouch_*、double_jump_*、air_slash、stow、plunge_*、death、interact_*、jump_apex、jump_land）时长不变；`cancel_from` 取各自第一个 recovery 帧，idle/run 类为 0。

### 2. 攻击前冲（根运动）

速度在起手最后两帧加速，在判定 tick 达到峰值，判定结束时归零。前冲距离（美术像素）：attack_1 = 8，attack_2 = 6，attack_3 = 14；push 保持现在的约 11。

### 3. 刹停

速度在 6 tick 内由 540 降到 0（屏幕 px/s），刹停滑行 ≤ 12 美术像素（现在约 20）。其后的站稳姿势原地播放，可被打断。

### 4. 落地规则

- 按着方向落地：直接接 `run`，落地尘土特效照放。
- 没按方向：播 `jump_land`。
- 离开顶点后下落 ≥ 3 个身高（264 美术像素）：播 `heavy_land`。

### 5. 空中（新增 4 张图，原图不变）

- `jump_1b`、`jump_3b`：分别是 `jump_1`、`jump_3` 的围巾/头发飘动变体。身体像素与原图逐像素相同，只替换围巾/头发区域。
- `jump_rise` 改为循环 jump_1 → jump_1b，每张 3 tick。
- `jump_fall` 改为循环 jump_3 → jump_3b，每张 3 tick。
- 新片段 `jump_fall_long`：`fall_long_0` → `fall_long_1`，每张 3 tick 循环。姿势是双臂微抬保持平衡、腿准备缓冲、围巾向上飘。离开顶点后下落超过 1.5 个身高（132 美术像素）时切入，预告重落地。

### 6. 重落地

`heavy_land_0`（轮廓偏糊的那张）停留由 12 tick 减到 7 tick；画本身不改。

### 7. 突刺刀刃闪光

在 attack_3 出刺帧（thrust3_2 到 thrust3_3，含其间中间帧）的前景特效层，沿 Arc Cutter 月牙刃的前缘画 1 像素亮边；生效第一帧在刃尖加星芒，之后逐帧减弱。

> 实现时更正（2026-10-14）：草稿原写"贴上取自 `slash2a_3` 的刀身"。放大检查发现出刺帧里刀本来就在手里，只是刃又短又宽、平刺时像拳头；再贴一把会出现两把刀。改按负责人在选项里批准的"刀身闪光"实现。

### 8. 硬约束

- 131 张 v6 原图逐像素不变。243 张中间帧不改，只改它们的停留 tick。
- 48 帧奔跑循环不变。
- 新图使用 v6 调色板，头部大小与对应原图相差 ≤ 2%。
- 新图由 sprite-gen（codex）生成，约 4–6 次，使用负责人的 ChatGPT 额度（已同意）。

## Affected Systems

| 系统 | 影响 | 需要做的 |
|---|---|---|
| `assets/characters/elias_final/source`（`actions_final.py`、`export_godot.py`） | 时间线、根运动、新片段、刀身特效 | 改源码并重建；保留 v6 原图逐字节校验 |
| `manifest.json` 结构 | 新增 `cancel_from`、`chain_from`、`jump_fall_long` | 导出脚本输出这些字段；更新 `godot/readme_zh_cn.md` |
| `game/player/player.gd` | 攻击、闪避、推、受击时长改为读 manifest | 放进 Godot 接入故事，**本次不改** |
| 关卡比例 | 原型碰撞盒 24×48 px，Elias 显示 176 px（约 3.7 倍）；跑速 250 对 540；跳高 82 px 对 158 px | **接 Godot 前单独决定**，超出本 spec 范围 |
| 试玩页 | 改读新 manifest 和取消字段 | 改完重新发布 |
| `design/art/art-bible.md`、`design/assets/specs/elias-assets.md`、`design/art/elias-motion-design.md` | 仍描述已删除的木偶路线 | 另行询问负责人 |

## Acceptance Criteria

- [ ] 重建后 manifest 中每个改动片段的 tick 序列、判定/发射/无敌 tick 与时长表和附录一致（脚本检查）
- [ ] 131 张 v6 原图在新条图里逐像素相同
- [ ] 刹停滑行 ≤ 12 美术像素；起跑在 11 tick 内达到 540 屏幕 px/s
- [ ] 攻击前冲期间，支撑脚在生效帧内的滑动 ≤ 2 美术像素（逐帧截图检查）
- [ ] 新空中图：v6 调色板，头部大小相差 ≤ 2%；飘动变体在遮罩外与原图逐像素相同
- [ ] 打开特效层时，突刺生效帧可见刀身
- [ ] 改动片段的截图和 GIF 存入 `production/qa/evidence/`，负责人试玩确认"不慢了"
- [ ] 不回退：idle、idle_armed、run（48 帧）、double_jump、crouch、interact、death 的帧与时长不变

## GDD Update Required?

否——没有 GDD，brief 无需修改。

## 附录：逐帧 tick（旧 → 新）

| 片段 | 旧 | 新 |
|---|---|---|
| run_start | 2,2,3,1,3,1,3,1 | 1,1,2,1,2,1,2,1 |
| run_stop | 1,2,1,3,1,4,1,4,1,1 | 1,2,1,2,1,2,1,2,1,1 |
| turn | 1,3,1,5 | 1,2,1,4 |
| attack_1 | 2,2,4,1,3,1,3,5,1,1,4,4 | 1,1,2,1,2,1,1,4,1,1,3,4 |
| attack_2 | 1,3,1,6,3,6,1,3,1,4,1,1,4 | 1,2,1,2,1,4,1,2,1,3,1,1,4 |
| attack_3 | 8,1,1,3,6,1,1,6,1,1,5,1,1,8,1,1 | 5,1,1,2,5,1,1,4,1,1,3,1,1,5,1,1 |
| push | 2,2,5,4,1,1,4,1,1,6,1,1 | 1,1,4,4,1,1,3,1,1,4,1,1 |
| pulse | 2,2,3,1,6,3,1,1,4,1,1,6,1,1 | 1,1,2,1,4,3,1,1,3,1,1,4,1,1 |
| slide | 1,4,10,8,4,2,2,5,1,1,6,1,1 | 1,3,7,5,3,1,1,4,1,1,4,1,1 |
| hurt | 2,2,1,1,4,1,1,4,1,1 | 2,2,1,1,2,1,1,2,1,1 |
| heavy_land | 2,2,8,2,2,6,1,1,6,1,1 | 2,2,3,1,1,5,1,1,5,1,1 |
| jump_takeoff | 2,2,2,1 | 1,1,1,1 |
