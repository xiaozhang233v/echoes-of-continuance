# 巡犬 · Godot 素材

**2026-10-26 起这里是跟 Elias 120 像素配套的版本：** 巡犬高 65 像素，放在 1280×720 的世界画布上，一个美术像素对应一个画布像素，节点缩放 1。画、颜色和每帧 tick 都和 10-15 的 48 像素版一样，只是从同一批生成图用更细的像素重新取样。48 像素版仍可以重建，见 [source 说明](../source/readme_zh_cn.md)。

14 个动画片段，另有 1 个爆炸特效。其中 8 个 2026-10-15 锁定，6 个和 Elias 交互的片段 2026-10-27 锁定（`timing_status` 里分开记）。时长单位是 tick，1 tick = 1/60 秒，和 Elias 的 `manifest.json` 同一套时钟。

- **全部已锁定：** 8 个片段的时长，2026-10-15 主程确认。
- **还没定的：** 爆炸的伤害半径和伤害值，归战斗设计。

## 片段

| 片段 | 帧（画名 × tick） | 总长 | 接 | 说明 |
|---|---|---|---|---|
| `idle` 🔒 | idle 32 → idle_sink 32 | 64（循环） | — | 身体每秒下沉 1 像素一次，像在呼吸 |
| `windup` 🔒 | tw_idle_windup 4 → windup 14 → windup_flare 6 → windup 4 | 28（0.47 s） | `pounce` | **唯一的预警**：下蹲，第 18 tick 面罩和电池闪一下 |
| `pounce` 🔒 | tw_launch 3 → pounce 停在最后一帧 | 3 + 落地前一直 | 物理决定 | 从第 3 tick 离地起都有攻击判定，直到落地；扑中触发扑倒，用推击 K 甩开 |
| `whiff` 🔒 | tw_touchdown 4 → (whiff 6, whiff_sputter 6) × 3 | 40 | `recover` | 落地后有 36 tick（0.6 s）侧腹电池外露，这是弱点 |
| `recover` 🔒 | tw_rise1 6 → tw_rise2 6 | 12 | `idle` | 起身，面罩重新亮起 |
| `run` 🔒 | run_1 … run_6，每帧 4 | 24（循环） | — | 6 帧转体奔跑：收拢 → 后腿蹬地 → 腾空伸展 → 前爪落地 → 前腿支撑 → 后腿前收。第 0 tick 后爪落地、第 12 tick 前爪落地，各有一个 `footstep` |
| `hurt` 🔒 | hurt_1 4 → hurt_2 8 | 12 | `idle` | 被打得后仰、前爪离地、胸甲冒火花，然后撑稳。第 0 tick 触发 `flash_white`（白闪，引擎实现，同 Elias）和 `knockback` |
| `death` 🔒 | death_1 6 → death_2 6 → 倒地（death_3 / death_overload 交替） | 192 | — | 见下 |
| `prowl` 🔒 | prowl_1 … prowl_6，每帧 6 | 36（循环） | — | 等名额时在攻击距离外压低身子绕着走（状态 `WAIT`）；第 0、18 tick 各一个 `footstep` |
| `pin` 🔒 | pin_press 36 → pin_bite 12 → pin_press 12 | 60（循环） | — | 扑中后压在倒地的 Elias 身上（状态 `PIN`），第 36 tick `pin_bite`，对上引擎每秒一次的压制伤害。`elias_offset_art_px` = [37, 0]：巡犬轴心在 Elias 轴心前方 37 像素，Elias 播 `pinned` |
| `stagger` 🔒 | hurt_1 6 → hurt_2 12 | 18（0.3 s） | `idle` | 被推击 K 甩开或推开时的硬直，沿用受击的画 |
| `dormant` 🔒 | dormant | 循环 | — | 休眠：趴着，面罩全黑 |
| `wake` 🔒 | dormant 8 → dormant_lit 8 → tw_rise1 10 → tw_rise2 10 | 36 | `idle` | 苏醒：第 8 tick 面罩亮起（`flash_amber`），然后起身 |
| `shocked` 🔒 | shock_1 … shock_6 每帧 3 tick，循环 5 遍 | 90（1.5 s） | `recover` | 在带电的水里触电：落空的姿势，身上爬着琥珀白电弧，身体抖 1 像素；全程 `weak_point`，侧腹电池外露 |

**弱点窗口为什么是 36 tick：**
- **Elias 连击的出手节点：** 第 1 击在第 9 tick 判定，第 15 tick 接第 2 击，第 3 击在第 38 tick 判定。
- **反应及时：** 落地一瞬间就出手，正好打满三连击。
- **反应慢：** 只来得及打两下。

### 死亡与自爆

这是你方案里的"核心过载，倒地 3 秒后小范围爆炸"。

1. **第 0 tick：** 触发 `death`，判定关掉，不再攻击。
2. **第 12 tick 起倒地：** 电池过载闪烁 180 tick（3 s），闪得越来越快。`death_overload` 是同一张倒地画，只把发光色调亮两档，所以闪烁时身体不会抖。
3. **第 192 tick：** 触发 `explode`，在巡犬轴心处生成特效 `explode`，同一刻 `despawn`，身体消失。

**爆炸的伤害半径和伤害值还没定**（`damage_radius_art_px: null`），由战斗设计决定。

## 文件

| 文件 | 内容 |
|---|---|
| `sprites/enemy_hound_<片段>.png` | 横向条图，每帧 153 × 85 像素，顺序和 `frames[]` 一致；`death` 条图把重复的帧也按顺序排进去了 |
| `vfx/vfx_hound_explode.png` | 爆炸特效：5 帧，每帧 92 × 77 像素，轴心 (46, 76) 是地面中心，每帧 4 tick |
| `manifest.json` | 帧尺寸、轴心、每个片段的 `frames[]`（drawing、ticks、phase）、`loop`、`next`、`hold_last`、`events`、`timing_status`，以及 `vfx` |

`events` 的类型：
- `tell`：预警时段；
- `flash_amber`：预警闪光；
- `leave_ground`：离地；
- `hit`：从离地到落地 `until: landed`，扑中时 `on_hit: pin`；
- `land_impact`：落地冲击；
- `weak_point`：弱点开放，部位 `flank_battery`；
- `footstep`：脚步，`feet` 是 `hind`（后爪）或 `front`（前爪）；
- `flash_white`：受击白闪；
- `knockback`：击退；
- `death`：死亡；
- `overload`：过载；
- `explode`：爆炸；
- `despawn`：身体消失。

## 尺寸与轴心

- **帧大小：** 所有帧都是 153 × 85 像素，轴心在 (67, 84)，是身体和地面的交点。
- **水平对齐：** 落地的姿势按爪子对齐，换帧时脚不会在地上滑；腾空和奔跑的帧按躯干对齐，奔跑时身体平稳，腿在下面轮转。
- **奔跑的腾空帧：** run_3 的高度取前后两帧躯干的平均，再往上 1 像素，不会被压回地面。
- **大小：** 待机身高 65 美术像素，约 0.55 个 Elias（Elias 120）。和 Elias 一样放在 1280×720 世界画布上，节点缩放 1。`manifest.json` 的 `world_canvas` 和 `scaled_from` 记着画布大小和放大倍数。

## 导入设置

- **纹理过滤：** Nearest，关掉 mipmap。
- **朝向：** 画的是**朝左**，和 Elias 相反。要朝右时绕轴心水平翻转。
- **调色板：** 31 色，含描边色 `#181615`。发光的只有琥珀一个色系；涂装是橄榄炮铜色，配炭黑骨架和低饱和兰紫条纹。爆炸特效另用 15 色：白热、琥珀、焦橙和烟灰。

## 预览

`../design/previews/` 里有：
- `hound_attack_sequence.gif`：完整一次扑击；
- `hound_death_with_explosion.gif`：死亡加爆炸；
- 每个片段各一个 GIF；
- `hound_all_drawings_x4.png`：全部画面放大 4 倍。
