# Elias 最终版 · Godot 素材

这里是可以直接放进 Godot 4.7.2 使用的主角素材，最终版（final）。人物形象就是 v6；在每次换姿势的地方补了中间帧，奔跑改成每 tick 一张。

## 文件

| 路径 | 内容 |
|---|---|
| `sprites/char_elias_<片段>.png` | 34 个片段的人物条图，每张图横向排列该片段的所有帧 |
| `vfx/vfx_elias_<片段>_back.png` / `_front.png` | 特效叠加层，`back` 画在人物后面，`front` 画在人物前面 |
| `vfx/vfx_elias_pulse_bolt.png` | 脉冲光弹（独立的抛射物） |
| `manifest.json` | 每个片段的帧、时长、速度、事件、特效和下一个片段 |

## 导入设置

- **纹理过滤：** Nearest，不要线性过滤，否则像素会糊。项目设置 `rendering/textures/canvas_textures/default_texture_filter` 设为 Nearest，或在节点上单独设置。
- **显示大小：** 人物高 88 美术像素，按 ×2 显示（节点缩放 2）。
- **mipmap：** 关掉。
- **朝向：** 画的是朝右。朝左时绕轴心水平翻转，不需要另一套图。

## 帧与轴心

- 所有人物帧画布相同，170 × 99 像素；轴心 (85, 97) 是身体中线和地面的交点。
- 条图第 n 帧的区域是 `x = n × 170, y = 0, 宽 170, 高 99`。
- 特效叠加层有自己的帧大小和轴心，见各片段的 `vfx`，按它自己的 `frame_ticks` 播放。

## manifest.json 怎么读

- `tick_rate` = 60：1 tick 是 1/60 秒。
- `clips.<片段>`：
  - `frames[]`：每帧的 `ticks`（显示几 tick）、`phase`（startup / active / recovery / hold / move）、`vx`（屏幕像素/秒）、`dx`、`y_ref`（预览里离地高度，游戏中跳跃高度由物理决定）、`drawing`（源画名，`tw_` 开头的是中间帧）。
  - `ticks`、`loop`、`next`（播完接哪个片段）、`hold_last`（停在最后一帧）。
  - `events[]`：`hit`（攻击判定，含命中点和持续 tick）、`iframes`（无敌）、`fire`（生成光弹）、`footstep`、`land_impact`、`camera_shake`、`flash_white`。
  - `vfx`：叠加层的条图、帧大小、轴心和每帧时长。
- `physics_reference`：跑速 540 像素/秒、跳跃高度、重力、下砸速度、光弹速度、持武待机最多 90 tick 后收刀。
- `projectiles.pulse_bolt`：光弹的条图、速度和存活时间。

## 片段（34 个）

| 类别 | 片段 |
|---|---|
| 待机 | `idle`（循环）、`idle_armed`（循环，最多 90 tick 后接 `stow`） |
| 奔跑 | `run_start` → `run`（48 帧循环，每帧 1 tick）→ `run_stop`；`turn`（播完翻转朝向再接 `run`） |
| 下蹲 | `crouch_enter` → `crouch`（循环）→ `crouch_exit` |
| 滑铲 | `slide`（active 段无敌） |
| 跳跃 | `jump_takeoff` → `jump_rise`（循环）→ `jump_apex` → `jump_fall`（循环）→ `jump_land`；`double_jump` → `double_jump_rise` → `double_jump_apex`；`heavy_land` |
| 攻击 | `attack_1` 拔刀斩、`attack_2` 横斩、`attack_3` 突刺，均接 `idle_armed`；`stow` 收刀；`air_slash` 空中斩；`plunge_start` → `plunge_fall`（循环）→ `plunge_land` 下砸 |
| 其他 | `push` 推、`pulse` 脉冲（`fire` 事件生成光弹）、`hurt` 受击、`death` 死亡（停在最后一帧）、`interact_enter` → `interact`（循环）→ `interact_exit` |

有些片段以 `tw_` 中间帧开头，例如 `run_stop`、`turn`、`slide` 从 `run48_47` 接过来，`run_start`、`attack_1`、`push` 从 `idle` 接过来，`attack_2` 从第 1 击的最后一张接过来。中间帧的名字写明了从哪张画到哪张画（`tw_<A>__<B>_<m|1|2>`）。如果从别的帧切进这个片段（比如奔跑中途刹停），这一两 tick 的过渡帧照常播放即可，也可以跳过。

## 重新生成

这些文件由 `../source/export_godot.py` 生成（`ELIAS_SET=final`），重建方法见 [source 说明](../source/readme_zh_cn.md)。每个片段的预览 GIF 见 [design/previews/clips](../design/previews/clips)。
