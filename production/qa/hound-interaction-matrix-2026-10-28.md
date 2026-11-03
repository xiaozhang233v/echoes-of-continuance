# 巡犬交互矩阵（2026-10-28）

- **范围：** 五种机械犬（巡犬、侦查犬、电弧犬、炮犬、重装犬）和 Elias 之间的每一次出手，两个方向。
- **方法：** 先读代码，再用两轮 headless 探针实测（`--headless --path game`），记录双方的动画、闪白、火花、顿帧、震屏和击退。
- **页面版：** https://claude.ai/artifact/FG4q2ZYz9vmwrqx4uhXP4V （含三张图：麻痹帧、受击后倒着跑、空中斩判定框）。
- **主程决定（2026-10-28）：** P1 + P2 都做，P3 按推荐；G1 新画 Elias `shocked`；可以改 player.gd、elias_visual.gd、hound.gd、hound_variant.gd、bulwark.gd、core/feel/。
- 炮弹打 Elias 由"炮弹受击动画与交互（Elias）"session 负责，这里只记结果，不动。

## 统计（审计时）

56 格：完成 15，部分 25，缺失 11，待定 3，设计如此 1，另一 session 负责 1。另有 2 个游戏里还没有的招式（下劈、脉冲）。

## 矩阵 A：狗打 Elias（19 格）

| # | 攻击 | Elias 反应 | 特效 · 顿帧 · 震屏 · 击退 | 狗的后续 | 状态 | 代码 | 缺口 |
|---|---|---|---|---|---|---|---|
| A1 | 巡犬 飞扑扑中 | pinned 循环；扑中闪白 | 火花 0.8，震屏 0.24；无顿帧 | pin，站在他身上 37 px | 部分 | `hound.gd:417` | G3 |
| A2 | 巡犬 压住时每秒一咬 | 仍 pinned，闪白 | 只有闪白；pin_bite 事件没人接 | pin 循环 | 部分 | `player.gd:463` | G3 |
| A3 | 巡犬 被 K 甩开 | pin_break + 气流 | 甩开无顿帧；推的判定第 7 tick 又打中狗（只剩 2 tick 顿帧） | stagger 被重播，抛物线 vy −200 → −65 | 部分 | `player.gd:615`、`slice_world.gd:477` | G3 |
| A4 | 巡犬 飞扑撞上无敌或滑铲 | 无（设计如此） | 落地尘土 | 落在他跟前 whiff 40 tick，电池外露 | 完成 | `hound.gd:423` | — |
| A5 | 巡犬 死亡自爆 | 普通 hurt 14 tick，击退 180 | 爆炸条、琥珀闪光、火花 1.8、碎片、顿帧 4、震屏 0.75 | 消失 | 部分 | `slice_world.gd:589` | G6 |
| A6 | 侦查犬 快咬 | hurt 14 tick，击退 180 | 火花 0.4，震屏 0.12；无顿帧 | retreat，再追 | 部分 | `hound_variant.gd:369` | G4 |
| A7 | 侦查犬 咬在受击无敌上 | 无 | 仍冒火花、震屏（假命中） | retreat | 部分 | `hound_variant.gd:371` | G4 |
| A8 | 侦查犬 烟雾罐 | 无，不伤人 | 落地尘土，烟 3 s | 投完回追 | 设计如此 | `hound_variant.gd:437` | — |
| A9 | 侦查犬 咬完以后 | — | — | retreat 16 tick，再追 | 完成 | `hound_variant.gd:513` | — |
| A10 | 电弧犬 放电 | hurt 14 tick，然后 21 tick 麻痹期间播 idle | 火花 0.9 在狗脚下，一道电弧连到他；无顿帧、无震屏 | recover 12 | 缺失 | `hound_variant.gd:390`、`elias_visual.gd:115` | G1 |
| A11 | 电弧犬 死后电弧区 | 同上；每 0.8 s 再中一次（探针 2 s 扣 3 血） | 身上无火花、无震屏、无顿帧 | — | 缺失 | `arc_field.gd:48` | G1 |
| A12 | 电弧犬 放电以后 | — | — | recover 12 | 完成 | `hound_variant.gd:513` | — |
| A13 | 炮犬 炮弹 | shot_hit / shot_hit_air | 冲击爆点，顿帧 6/3，震屏 0.45 | — | 另一 session | `hound_variant.gd:670` | — |
| A14 | 炮犬 连射以后 | — | — | reload 40 tick，弱点 36 tick | 完成 | `hound_variant.gd:513` | — |
| A15 | 重装犬 盾撞 | knockdown 48 tick，全程无敌 | 火花 0.7，震屏 0.21；无顿帧 | 撞中后顶住 → recover 46 | 部分 | `bulwark.gd:180` | G4 |
| A16 | 重装犬 撞在受击无敌上 | 无 | 仍冒火花、震屏（假命中） | recover | 部分 | `bulwark.gd:182` | G4 |
| A17 | 重装犬 盾撞落空 | — | — | 撞墙或被滑铲躲开 → recover 46 | 完成 | `bulwark.gd:187` | — |
| A18 | 重装犬 死亡自爆 | 普通 hurt | 同 A5 | 消失 | 部分 | `slice_world.gd:589` | G6 |
| A19 | 所有普通 hurt 收尾（A5 A6 A10 A11 A18） | 锁 11 tick 结束时击退余速约 −100 px/s：面朝敌人往后滑，画面播 run 再接 run_stop | — | — | 部分 | `elias_visual.gd:187` | G5 |

## 矩阵 B：Elias 打狗（37 格）

下劈、脉冲没有列：清单里有动画，游戏里没有这两招（G14）。"甩开"只对巡犬有意义。

| 狗 · 状态 | 连击 1–3 | 空中斩 | 推 K | 甩开 pin |
|---|---|---|---|---|
| 巡犬：站岗、追、等名额、预警、飞扑中、收招 | 完成：hurt 12 tick，击退 150，闪白，火花 1.0，顿帧 3/4/7，震屏 0.22/0.22/0.45；击杀：倒地、3 s 过载、自爆，顿帧 8，碎片 | 缺失：打不到（G2） | 完成：stagger 18 tick，推开 240 带小跳，顿帧 2，尘土，震屏 0.15 | 部分：被重复命中（G3） |
| 巡犬：弱点窗（扑空 36 tick、触电 1.5 s） | 完成：不进 hurt、不退；闪白，火花 1.4，顿帧 +2，首次 0.25 s 慢动作 | 缺失（G2） | 部分：狗无反应，Elias 照样顿帧 2 加尘土（G10） | — |
| 巡犬：休眠 | 缺失：刀穿过实心身体，无任何反应（G12） | 缺失（G2、G12） | 缺失：只有 Elias 的气流（G12） | — |
| 巡犬：死亡过载 3 s | 待定 → 主程定为保持穿过（G13） | 待定 → 同左 | 待定 → 同左 | — |
| 侦查犬：任意状态 | 完成：shatter 36 tick，顿帧 8，火花加碎片 | 缺失（G2） | 部分：推碎只有推的手感（G11） | — |
| 电弧犬：常态、充能、放电中 | 完成：hurt，击退 160，放电被打断；击杀：death 72 tick + 5 s 电弧区 | 缺失（G2） | 部分：hurt 12 tick 后站着 idle 滑 6 tick（G9） | — |
| 炮犬：常态、站定、连射中 | 完成：hurt，击退，连射被打断；击杀：death 60 tick | 缺失（G2） | 部分：同电弧犬（G9） | — |
| 炮犬：装填弱点 36 tick | 完成：不进 hurt；闪白，火花 1.4，顿帧 +2 | 缺失（G2） | 部分：狗无反应（G10） | — |
| 重装犬正面：站岗、逼近、收招 | 完成：block，散热灯闪；Elias deflect，后退 150；白火花 0.6，顿帧 2 | 部分：只在离地 36 px 内（G2） | 部分：狗 block，Elias 没被弹回（G7） | — |
| 重装犬正面：预警、盾撞、转身、搜寻、硬直 | 部分：Elias deflect，盾牌没反应（G7） | 部分（G2、G7） | 部分：盾牌没反应，Elias 没被弹回（G7） | — |
| 重装犬背面：站岗、逼近、收招 | 完成：vent_hurt 12 tick，弱点手感；击杀：3 s 过载后自爆 | 部分（G2） | 部分：硬直推动 200，但 vent_hurt 后先转 5 tick 再从头转（G8） | — |
| 重装犬背面：转身、预警、盾撞 | 部分：只有闪白和弱点火花，没有散热箱读法（G8） | 部分（G2） | 完成：硬直，打断，推动 200 | — |

## 缺口和修法（主程已批，按推荐）

| 缺口 | 格 | 修法 | 类型 |
|---|---|---|---|
| G1 电弧麻痹没有动作 | A10 A11 | 新画 Elias `shocked`（触电一抖、僵直颤抖 ×2、松开），麻痹多久抖多久；身上琥珀电弧、顿帧 4、震屏 0.3；先出 1 张样图 | 代码 + 特效 + 新动画（2–3 次 codex） |
| G2 空中斩打不到 | B 空中斩列 | 空中出招用 air_slash 的判定窗（tick 4 起 7 tick）和打击点 (50.4, −49)；一次按键一刀，伤害 1 | 代码 |
| G3 巡犬压人一套 | A1 A2 A3 | 扑中顿帧 5；每咬（pin_bite）小火花、震屏 0.15、顿帧 2；被甩开的狗不吃这次推的判定；甩开顿帧 4，狗闪白加火花 | 代码 + 特效 |
| G4 重击顿帧、假命中 | A6 A7 A15 A16 | 盾撞顿帧 8，快咬 3；打在受击无敌上改成"挡下"小火花 0.35，不震屏 | 代码 |
| G5 受击后倒着跑 | A19 | hurt 播满；余速和朝向相反时不算在跑，直接回 idle | 代码 |
| G6 被自爆炸到太轻 | A5 A18 | 用现成的 knockdown | 代码 |
| G7 重装犬正面 | B 正面两行 | 忙时不打断，盾面白火花加盾灯闪；正面推和正面打一样，Elias deflect 被弹回，没有推中的顿帧和尘土 | 代码 + 特效 |
| G8 重装犬背面 | B 背面两行 | 忙时不打断，散热口火花加灰白蒸汽，散热灯亮；背推硬直期间停在 vent_hurt 最后一帧 | 代码 + 特效 |
| G9 电弧犬、炮犬被推 | B 推 K | 硬直期间停在 hurt 最后一帧 | 代码 |
| G10 推在弱点窗里 | B 弱点窗推 K | 保持不退；狗闪白 0.4 加一小团灰尘，Elias 去掉顿帧 | 代码 |
| G11 侦查犬被推碎 | B 侦查犬推 K | 用击杀手感：顿帧 8，震屏 +0.25，碎片 | 代码 |
| G12 打休眠的狗 | B 休眠行 | "无效"读法：白色钝火花，Elias deflect 被弹回，狗闪白，不扣血不醒 | 代码 + 特效 |
| G13 打过载中的尸体 | B 过载行 | 保持穿过（GDD：尸体没有判定） | 不改 |
| G14 下劈、脉冲还不是招式 | — | 不在本任务，建议单开 | — |

## 旁注

- Elias 的 hurt、knockdown、death、shot_hit、shot_hit_air 第 0 帧都是导出时画进去的纯白剪影，同时还有 `flash_white` 事件；狗的精灵没有。新画的 `shocked` 沿用 Elias 现有的导出方式。
- 探针脚本留在会话临时目录，没有进仓库；本任务的检查会写进 `game/tests/hound_interaction_checks.gd`。

## 实施结果（2026-10-28 晚）

- **矩阵：** 56 格里完成 51 格；3 格由主程决定保持现状（G13 尸体照旧穿过）；1 格设计如此（烟雾罐）；1 格由另一个 session 负责（炮弹）。下劈、脉冲两招不在本任务（G14）。
- **规格：** `design/quick-specs/hound-interaction-pass-2026-10-28.md`。GDD `design/gdd/enemies.md` 改了三处：C1-3 休眠、C2 巡犬死亡、C2 电弧犬攻击。
- **代码：** player.gd、elias_visual.gd、hound.gd、hound_variant.gd（没碰 Slug 和 shot_hit）、arc_field.gd、bulwark.gd、slice_world.gd、core/feel/feel_fx.gd（新增 `steam()`、`crackle()`）。
- **新动画 `shocked`：** 42 tick，`cancel_from` 36。
  - 素材在 `assets/characters/elias_final/source/final_shock/`，codex 用了 3 次。c1、c2 是青色底，作废，留作记录；c3 是品红底，按 c1 的姿势画。
  - 两张颤抖画的腿是同一份（`lock_legs.py`）。
  - 120 版只多了这个片段，其他文件逐字节不变；88 版 424 个文件逐字节不变。
- **测试：**
  - 新的 `game/tests/hound_interaction_checks.gd` 43 条。在改动前的代码上，覆盖改动格的 26 条全部失败；改动后 43/43 通过。
  - `variant_and_feel_checks` 的麻痹检查改成认 `shocked` 的锁定，要求不变，52/52。
  - 其余：enemy_body 39、vertical_slice 71、slice_foundation 38、slice_route_playthrough 44、shot_reaction 38、combat 45、defense 51，全部通过。
- **证据：** 一次窗口启动，`game/tests/capture_hound_interactions.gd`，31 张，在 `production/qa/evidence/hound-interactions/`。
- **可调的地方：**
  - 身上的电弧（`FeelFx.Crackle`，2–3 道、每 3 tick 重画）和散热口蒸汽（`FeelFx.steam`）在暗处偏细、偏淡；要加强就改数量和粗细。主程 2026-10-28 看过证据后决定保持现在的强度。
  - 电弧区里每 0.8 s 还会再中一次（受击无敌照常生效），这是原有规则，没改。

## G14 下劈与脉冲（2026-10-28 晚）

- **规格：** `design/quick-specs/plunge-and-pulse-moves-2026-10-28.md`（主程批准：空中 ↓/S + J 下劈；L 脉冲，自动瞄准，3 格，每 2.5 s 回 1 格）。
- **GDD：** `design/gdd/enemies.md` 改了两处：C1-12 头顶（下劈砸头算命中、弹起）、C2 重装犬正面免疫（加下劈，写明正背怎么算）。
- **代码：**
  - `game/player/player.gd`：plunge、pulse 两个状态，充能和回充；
  - `game/player/elias_visual.gd`：片段对应，砸头弹起接 jump_rise；
  - 新文件 `game/player/pulse_bolt.gd`：光弹；
  - `game/slice/slice_world.gd`：S、↓、L 绑定，下劈判定框，自动瞄准，贴脸命中，光弹结算；
  - `game/slice/slice_hud.gd`：锚环右边 3 段充能弧。
  - 狗的脚本没有改，两招都走现有的 `take_hit`。
- **实现时补的细则：** 醒着的狗站在护腕下方（Elias 和出生点之间）时，光弹飞不下去，发射当 tick 直接打中它的顶边。已写进 spec 的边界情况。

### 矩阵 B 补两列

| 狗 · 状态 | 下劈（伤害 2） | 脉冲（伤害 1） |
|---|---|---|
| 巡犬：常态 | 完成：hurt，击退，顿帧 7 | 完成：自动瞄准，hurt，顿帧 2 |
| 巡犬：弱点窗 | 完成：不进 hurt，顿帧 9 | 完成（同一路径） |
| 巡犬：头顶 | 完成：掉 2 血，Elias 以 0.7 跳速弹起 | — |
| 巡犬：休眠 | 完成：白火花，不掉血、不醒 | 完成：光弹散掉；不当瞄准目标 |
| 巡犬：死亡过载 | 穿过（G13） | 穿过 |
| 侦查犬 | 完成：碎，顿帧 8 | 完成：碎，顿帧 8，碎片 |
| 电弧犬 | 完成：hurt，打断 | 完成：300 px 外两发打死，电弧区碰不到他 |
| 炮犬：装填弱点 | 完成：不进 hurt | 完成：不进 hurt，顿帧 4 |
| 重装犬：背面 | 完成：落在散热口那半边，掉血加蒸汽 | 完成：掉 1 血加蒸汽 |
| 重装犬：正面 | 完成：落在盾那半边被挡，播 block | 完成：光弹在盾上散掉，播 block |

### 测试与证据

- **新测试：** `game/tests/plunge_pulse_checks.gd`，56 条，全部通过。
- **验证测试有效：** 故意改坏三处（自动瞄准改成水平飞、下劈判定框放宽一倍、砸头不弹起），对应的 17 条检查全部失败；改回后全部通过。
- **其余测试：**
  - 原有：hound_interaction 43、enemy_body 39、variant_and_feel 52、vertical_slice 71、slice_foundation 38、slice_route_playthrough 44、shot_reaction 38、combat 45、defense 51；
  - 序章和其他：action 38、run 88、traversal 50、pressure 136，以及其余 headless 套件。
  - 全部通过。
- **两个只能开窗口跑的套件（与本改动无关）：**
  - `foreground_freight_checks`：前景货车按每帧 1/60 s 检查，headless 下帧不定速，失败 2/9。
  - `foreground_motion_checks`：等的是渲染帧，headless 下等不到，超时。
  - 两者都测序章前景，不碰 Elias。
- **证据：** 一次窗口启动，`game/tests/capture_plunge_pulse.gd`，26 张，在 `production/qa/evidence/plunge-pulse/`。
  - 下劈打重装犬那几张是摆拍：把重装犬挪到 C2 的高地面上拍。C3 走廊顶只有 186 px，Elias 到不了它头顶，所以在 R6 里实际打不出"下劈打重装犬"。
