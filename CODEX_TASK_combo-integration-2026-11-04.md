# 三段攻击接入游戏（2026-11-04）

> **给 Codex：** 不提交、不推送、不切分支。不联网，不出图。设计见 `docs/superpowers/specs/2026-11-04-elias-three-hit-attack-design.md`，高清帧已定稿，在 `assets/characters/elias_final/source/final_combo/composed/`，共 21 帧。主程已确认动作、节奏和武器。**不要改这 21 帧的姿势和时序。**
>
> **范围上限：** 走现有管线（`build_all.py`、`register.py`、`export_godot.py`、`actions.py`、`retime_final.py`），不写新管线。其他动作（跑停、跳跃、空中斩、下砸）不动。除下面明确写的片段外，导出的条图必须和现在逐字节相同。

## 1. 像素化

把 21 帧按现有做法像素化到 120 px：用 `final_air/pal_v6.png` 的 29 色、1 px 描边，保持青色灯带。`composed` 的密度是约 5.994 高清像素/美术像素，写成常量并注明来源。像素化时清掉手指边缘的品红残色。

武器母版在 120 px 下总长必须是 46 px，所有非透视帧的武器像素宽度一致（允许旋转取样造成 ±1 px）。写检查。

新画命名 `combo_a1`…，放进 `out_final_bh120/frames`，`register.py` 按站地帧处理（锚在后脚跟）。

## 2. 三个片段

| 片段 | 帧（tick） | 总 tick |
|---|---|---|
| `attack_1` | a1 4、a2 2、a3 3、a4 4、a5 3、a6 3、h1a 7，然后尾段 c6 5 | 31 |
| `attack_2` | b2 3、b3 2、b4 2、b5 2、b6 3、h2a 7，然后尾段 c6 5 | 24 |
| `attack_3` | t2 3、t3 3、t4 6、c2 4、c3 2、c4 6、c5 8、c6 9 | 41 |

尾段 c6 只在没有接下一击时才看得到，用来把武器从身后带回身前，再接 `idle_armed`。

| 片段 | `chain_from` | `cancel_from` | 判定起点 | 判定时长 | 前冲（美术像素） |
|---|---|---|---|---|---|
| `attack_1` | 26 | 16 | 9 | 4 | 约 12，放在 a2、a3 换画时 |
| `attack_2` | 19 | 12 | 5 | 4 | 约 10，放在 b3、b4 换画时 |
| `attack_3` | 无 | 30 | 18 | 6 | 约 14，放在 c2、c3 换画时 |

`chain_input_from` 保持 6。节奏是主程确认过的，`chain_from` 不要改小。

判定点按 120 px 下实际武器位置重新量：第 1 击取 a4 的刀头前缘，第 2 击取 b4 的刀头前缘，第 3 击取 c4 的刀头。第 1、2 击的水平距离不得小于旧值的 85%。伤害不变。

## 3. 特效

用现有 `crescent`、`dust_at`，不加新系统：

| 片段 | 弧线 |
|---|---|
| `attack_1` | 从右上斜向左下的一道弧 |
| `attack_2` | 扁椭圆，贴胸口高度从身后绕到身前，交代横砍方向 |
| `attack_3` | 从头顶竖直到地面的一道弧，落点加尘土；`camera_shake` 保留 |

旧的 `attack_3` 突刺闪光 `GLINT` 删掉。

## 4. `idle_armed`、`stow`

这两个片段的武器要和新母版一致。不重新出图：

- 把母版像素化后按原武器的位置和角度盖上去，把露在外面的旧武器像素擦掉（透明），手指盖在握柄上；
- 贴图比旧武器大，边缘要干净；
- 只改这两个片段；
- 做不干净的帧列出来，不要硬凑。

`air_slash`、`plunge_*`、`deflect` 不改，把它们还是旧武器这件事写进报告。

## 5. 接入和测试

- 导出到 `game/assets/characters/elias/`，重新导入。`manifest.json` 除这些片段外其他内容不变，写比较脚本确认。
- 更新 `elias_visual.gd` 或 `player.gd` 里依赖旧时序的地方，只改必须改的。
- 跑 `combat_checks`、`defense_checks`、`hound_interaction_checks`、`variant_and_feel_checks`、`plunge_pulse_checks`、`motion_feel_checks`。断言如果绑了旧的 tick 数，改成从 manifest 读取，或更新成新值并说明；**不要放宽行为断言**。第 3 击前摇变长是设计要求。
- `slice_route_playthrough` 要等它跑完。全量回归由 Claude 在沙箱外运行。

## 6. 证据

存到 `production/qa/evidence/elias-three-hit-2026-11-04/`：

- 真实窗口的三连击 GIF：1 倍速和 4 倍慢放，右向、左向各一段；
- 每击命中帧截图；
- 不连按时第 1、2 击收回 `idle_armed` 的截图序列；
- 和敌人对打一段，确认判定和特效对得上。

都打开看过。写 `production/qa/elias-three-hit-2026-11-04.md`（中文）：改了哪些文件、最终判定点新旧对比、测试结果、证据位置、没做干净的地方。不要声称手感已确认。做完就停。
