# Elias 最终版 · Godot 素材

这里是可以直接放进 Godot 4.7.2 使用的主角素材，最终版（final）。人物形象就是 v6；在每次换姿势的地方补了中间帧，奔跑改成每 tick 一张。

**2026-10-26 起这里是 120 像素版。** 主程定下人物身高从 88 改成 120 美术像素，世界画布 1280×720，一个美术像素对应一个画布像素。画、片段、每帧 tick 都和 88 版一样，只是从同一批高清原画用更细的像素重新导出；所有以像素计的长度、速度和高度都乘了 120/88。88 版仍可以重建，见 [source 说明](../source/readme_zh_cn.md)。

2026-10-14 按 [手感调整 spec](../../../../design/quick-specs/elias-motion-feel-tweak-2026-10-14.md) 重新导出：起跑、刹停、三连击、推、脉冲、滑铲、受击、重落地压短，攻击加了前冲，新增可取消时机字段，突刺刀刃加了闪光，空中加了围巾飘动帧和长下落片段。v6 原图一张没改；10-08 版的 34 张条图里 32 张、19 张特效图全部与旧版逐字节相同，只有 `jump_rise`、`jump_fall` 在原帧后面多了一帧。

## 文件

| 路径 | 内容 |
|---|---|
| `sprites/char_elias_<片段>.png` | 42 个片段的人物条图，每张图横向排列该片段的所有帧 |
| `vfx/vfx_elias_<片段>_back.png` / `_front.png` | 特效叠加层，`back` 画在人物后面，`front` 画在人物前面 |
| `vfx/vfx_elias_pulse_bolt.png` | 脉冲光弹（独立的抛射物） |
| `vfx/vfx_elias_shot_impact.png`、`_smoke.png` | 炮犬导弹打中时的冲击爆点（2026-10-28），游戏在接触点播放，见 manifest 顶层的 `vfx` |
| `manifest.json` | 每个片段的帧、时长、速度、事件、特效和下一个片段 |

## 导入设置

- **纹理过滤：** Nearest，不要线性过滤，否则像素会糊。项目设置 `rendering/textures/canvas_textures/default_texture_filter` 设为 Nearest，或在节点上单独设置。
- **显示大小：** 人物高 120 美术像素（待机实测 119），放在 1280×720 的世界画布上，节点缩放 1。1080p 下整个画布放大 1.5 倍，人物约 180 屏幕像素高，和 88 版 ×2 的 176 差不多。
- **mipmap：** 关掉。
- **朝向：** 画的是朝右。朝左时绕轴心水平翻转，不需要另一套图。

## 帧与轴心

- 所有人物帧画布相同，228 × 135 像素；轴心 (114, 133) 是身体中线和地面的交点。
- 条图第 n 帧的区域是 `x = n × 228, y = 0, 宽 228, 高 135`。
- 特效叠加层有自己的帧大小和轴心，见各片段的 `vfx`，按它自己的 `frame_ticks` 播放。

## manifest.json 怎么读

- `tick_rate` = 60：1 tick 是 1/60 秒。
- `clips.<片段>`：
  - `frames[]`：每帧的 `ticks`（显示几 tick）、`phase`（startup / active / recovery / hold / move）、`vx`、`dx`（这一帧移动的美术像素）、`y_ref`（预览里离地高度，游戏中跳跃高度由物理决定）、`drawing`（源画名，`tw_` 开头的是中间帧）。
  - `vx` 的单位沿用 88 版：美术像素/秒 × 2（88 版里就是 ×2 显示时的屏幕像素/秒），数值乘了 120/88。**在 1280×720 画布上，画布像素/秒 = vx ÷ 2**，每 tick 移动 vx ÷ 120 美术像素。
  - `ticks`、`loop`、`next`（播完接哪个片段）、`hold_last`（停在最后一帧）。
  - `events[]`：`hit`（攻击判定，含命中点和持续 tick）、`iframes`（无敌）、`fire`（生成光弹）、`footstep`、`land_impact`、`camera_shake`、`flash_white`。
  - `vfx`：叠加层的条图、帧大小、轴心和每帧时长。
  - `cancel_from`：从第几 tick 起，移动、跳跃、闪避可以打断这个片段；`null` 表示不能打断（`turn`、`death`、`plunge_start`、`plunge_fall`）。
  - `chain_from`、`chain_input_from`（只有攻击）：攻击开始后第 `chain_input_from` tick 起记下下一次攻击输入，到第 `chain_from` tick 接下一击。
  - `retime`：这个片段在 2026-10-14 调整过时，指向对应的 spec。
- `physics_reference`：跑速 736.36（vx 单位，即画布上 368 像素/秒，88 版是 540）、跳跃高度 107.73 美术像素、重力、下砸速度、光弹速度（都是 vx 单位）、持武待机最多 90 tick 后收刀；`fall_long_after_body_heights`（离开顶点后下落超过 1.5 个身高，从 `jump_fall` 切到 `jump_fall_long`）、`heavy_land_drop_body_heights`（下落 ≥ 3 个身高落地播 `heavy_land`）。
- `projectiles.pulse_bolt`：光弹的条图、速度（vx 单位）和存活时间。
- `world_canvas`、`scaled_from`：画布大小，以及这套是从 88 版按多少倍重新取样的。

## 片段（42 个）

| 类别 | 片段 |
|---|---|
| 待机 | `idle`（循环）、`idle_armed`（循环，最多 90 tick 后接 `stow`） |
| 奔跑 | `run_start` → `run`（48 帧循环，每帧 1 tick）→ `run_stop`；`turn`（播完翻转朝向再接 `run`） |
| 下蹲 | `crouch_enter` → `crouch`（循环）→ `crouch_exit` |
| 滑铲 | `slide`（active 段无敌） |
| 跳跃 | `jump_takeoff` → `jump_rise`（2 帧循环，围巾飘动）→ `jump_apex` → `jump_fall`（2 帧循环）→ `jump_land`；下落超过 1.5 个身高切 `jump_fall_long`（2 帧循环）；`double_jump` → `double_jump_rise` → `double_jump_apex`；`heavy_land`。按着方向落地直接接 `run` |
| 攻击 | `attack_1` 拔刀斩、`attack_2` 横斩、`attack_3` 突刺，均接 `idle_armed`；`stow` 收刀；`air_slash` 空中斩；`plunge_start` → `plunge_fall`（循环）→ `plunge_land` 下砸 |
| 其他 | `push` 推、`pulse` 脉冲（`fire` 事件生成光弹）、`hurt` 受击、`death` 死亡（停在最后一帧）、`interact_enter` → `interact`（循环）→ `interact_exit` |
| 敌人交互（2026-10-27） | `pinned` 被巡犬压住（循环，24 tick，只能按 K 打断）→ `pin_break` 护腕推开再起身（20）；`deflect` 砍在重装犬盾上被弹开（16，不掉血、不闪白，后退约 11 像素）；`knockdown` 被盾撞飞（48，闪白、后退约 22 像素、跪地起身，全程 `iframes`，第 40 tick 起可取消） |
| 中弹（2026-10-28） | `shot_hit` 地面中弹（22 tick，第 0–1 tick 闪白，根运动后退约 38 像素，第 16 tick 起可取消，接 `idle`）；`shot_hit_air` 空中中弹（20 tick，第 14 tick 起可取消，接 `jump_fall`，空中的击退由物理给出） |
| 触电（2026-10-28） | `shocked` 被电弧犬放电或电弧区麻痹（42 tick：第 0–1 tick 闪白，触电一挺并后退约 20 像素，两张颤抖画每 3 tick 交替、脚不动，最后用 `hurt` 收尾画接两张补间；第 36 tick 起可取消，接 `idle`） |

敌人交互这 4 个片段的时长 2026-10-27 主程已确认。压住时巡犬的轴心在 Elias 轴心前方 37 像素（见巡犬 manifest 里 `pin` 的 `elias_offset_art_px`）。`deflect` 和 `knockdown` 用的都是原有的画，`pinned` 和 `pin_break` 第一张是新画（`../source/final_pin/`）。

中弹的 2 个片段和冲击爆点 2026-10-28 主程已确认画面，规则见 [中弹反应 spec](../../../../design/quick-specs/elias-shot-reaction-2026-10-28.md)，新画在 `../source/final_shot/`。

`shocked` 2026-10-28 主程选的姿势（c1，用品红底重画为 c3），规则见 [巡犬交互补全 spec](../../../../design/quick-specs/hound-interaction-pass-2026-10-28.md) G1，新画在 `../source/final_shock/`。两张颤抖画的腿是同一份（`final_shock/lock_legs.py`），所以只有上半身在抖。

`jump_fall_long` 的姿势比其他帧高，脚底最多会低于地面线 2 像素。这只在空中出现，落地时会换成别的片段。

有些片段以 `tw_` 中间帧开头，例如 `run_stop`、`turn`、`slide` 从 `run48_47` 接过来，`run_start`、`attack_1`、`push` 从 `idle` 接过来，`attack_2` 从第 1 击的最后一张接过来。中间帧的名字写明了从哪张画到哪张画（`tw_<A>__<B>_<m|1|2>`）。如果从别的帧切进这个片段（比如奔跑中途刹停），这一两 tick 的过渡帧照常播放即可，也可以跳过。

## 重新生成

这些文件由 `../source/export_godot.py` 生成（`ELIAS_SET=final ELIAS_BH=120`），重建方法见 [source 说明](../source/readme_zh_cn.md)。[design/previews/clips](../design/previews/clips) 里每个片段的预览 GIF 还是 88 版的，动作和时长相同。
