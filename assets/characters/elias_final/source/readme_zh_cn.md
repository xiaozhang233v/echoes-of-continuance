# Elias 最终版：源文件与重建

从 sprite-gen 原画行到 Godot 导出，最终版（final）的全部源文件都在这里。

最终版的形象就是 v6：131 张 v6 原画一张没改，只做了两件事：

1. **奔跑：** 16 张补到 48 张，每 tick 一张；
2. **其他动作：** 换姿势的地方补了中间帧。

本目录有 `.gdignore`，Godot 不会导入这里的文件。

## 原画行（sprite-gen 运行目录）

每个目录都有：

- `sprite-request.json`
- `prompts/`
- `raw/`：生成的原画行和备选版本
- `frames/`：提取出的单帧
- `qa-notes.md`：附加参考和选版理由

| 目录 | 动作 |
|---|---|
| `v2_stowed/` | 起跑、刹停、转身、下蹲、滑铲、跳跃、二段跳、重落地、推、脉冲、受击、死亡、互动（另有已停用的旧跑步行） |
| `v2_armed/` | 收刀 |
| `v3_armed/` | 第 2 击横斩（slash2a、slash2b 两行） |
| `v4_draw/` | 第 1 击拔刀斩 |
| `run_attacks/` | 第 3 击突刺、空中斩、下砸 |
| `v6_run/` | v6 奔跑：8 张原画按骨架参考生成，补 8 张中间帧，合成 `derived/run16`（16 张） |

## 最终版新增

| 路径 | 内容 |
|---|---|
| `final_run/` | 48 张奔跑：`derived/run48/frame-<n>.png`，第 3i 张就是 v6 第 i 张；`mids/` 是 codex 重画的中间帧；`qa-notes.md` 是过程记录 |
| `final_tweens/` | 其他动作的 243 张中间帧，说明见 [final_tweens](final_tweens/readme_zh_cn.md) |
| `actions_final.py` | final 时间轴：v6 时间轴（`actions.py`，未改）换上 48 张奔跑，再插入中间帧 |
| `inbetween_final.py` | 生成 48 张奔跑（RIFE 递归补帧），可以逐位重现现有文件 |
| `gen_mid_final.py` | 奔跑中 RIFE 跟不上的两处（腿交叉换位），用 codex 重画中间帧 |
| `fixscale_final.py` | 把重画的帧按关键帧 A 的头部模板校正到与前后两张同样大小 |

## 2026-10-14 手感调整

依据 [手感调整 spec](../../../../design/quick-specs/elias-motion-feel-tweak-2026-10-14.md)，改动都在导出这一步完成，不碰原画和中间帧：

| 路径 | 内容 |
|---|---|
| `retime_final.py` | 新的逐帧 tick、攻击前冲和刹停的根运动、`cancel_from`/`chain_from`、突刺刀刃闪光（写进 `attack_3` 的前景特效层）、空中飘动帧和 `jump_fall_long` 片段 |
| `final_air/` | 4 张新增空中图：`jump_1b`、`jump_3b`（围巾飘动变体）、`fall_long_0`、`fall_long_1`（长下落）。说明见 [final_air](final_air/readme_zh_cn.md) |

`export_godot.py` 在 `ELIAS_SET=final` 时自动套用这些改动。设 `ELIAS_RETIME=off` 会导出 2026-10-08 的旧版，和旧文件逐字节相同。

## 2026-10-26 改为 120 像素

主程定下：人物身高从 88 改成 120 美术像素，世界画布 1280×720，一个美术像素对应一个画布像素（节点缩放 1）。原画、中间帧和每个片段的 tick 都不变，只是从同一批高清原画用更细的像素重新取样。

由参数 `ELIAS_BH` 控制，定义在 `pix_rows.py`：

- **不设或设 88：** 和以前一模一样。2026-10-26 验证过，重建出的 56 个导出文件和 `out_final/frames/` 的 424 张图都与改动前逐字节相同。
- **设 120：**
  - 取样比例 `K` 乘 88/120，人物按 120 像素高取样；
  - 调色板沿用 v6 的 29 色（`final_air/pal_v6.png`，就是 88 版 median cut 的结果），一个颜色都不变；
  - 所有以美术像素计的长度乘 120/88：特效的半径、长度和粗细，根运动 `vx`/`dx`，跳跃高度 `y`，脚跟偏移，空中图的尾巴区域。1 像素描边、特效的 1 像素边和抖动图案仍是 1 像素；
  - 时间轴先按 88 的数值排好，最后才把速度和高度乘上去，所以 tick 一个都不会变；
  - 中间帧：从 `final_tweens/hires/` 按 `crops.json` 放回原来的工作画布，用同一方法像素化（在 88 下逐像素还原 `final_tweens/px/` 的 243 张），锚点按 `final_tweens/scripts/moves13_build.py` 的 `anchor()` 规则重新量（在 88 下与 `final_tweens/anchors.json` 完全相同）；
  - 空中图：`final_air/air.py` 在 120 下重新像素化和合成，写到 `out_final_bh120/air/`；
  - 构建产物写到 `out_final_bh120/`，不会和 88 的 `out_final/` 混在一起。
- **manifest：** 120 版 `display_scale` 是 1，多了 `world_canvas` 和 `scaled_from` 两项；`vx` 等速度沿用 88 版的单位（美术像素/秒 × 2），画布上的像素/秒是它的一半。

`../godot/` 现在是 120 版。导出时人物画布按最高的那张图（长下落）放大了 1 行，88 版不受影响。

## 2026-10-27 与敌人的交互动作

主程确认的第一批交互动作，只做在 120 版里。不设 `ELIAS_BH` 时脚本不会加入它们，88 版仍与原来逐字节相同。

| 片段 | 画 | 说明 |
|---|---|---|
| `pinned` | `pinned_0`、`pinned_1` | 被巡犬压住，躺着挣扎 |
| `pin_break` | `pinned_2` → `heavy_land_1` → `heavy_land_2` | 护腕把敌人推开，再借重落地的画起身 |
| `deflect` | `hurt_1` → `hurt_2` | 砍在重装犬盾上被弹开，原有的画 |
| `knockdown` | `hurt_0` → `death_0` → `death_1` → `death_2` → `heavy_land_1` → `heavy_land_2` | 被盾撞飞再起身，原有的画 |

- **新画：** `final_pin/rows/` 是一个 sprite-gen 行（`final_pin/run_pin.sh`，codex 生成两个候选，选了第 1 个），和 v2 行同一画法，由 `build_all.py` 像素化。
- **比例：** 躺着的姿势头部模板对不上，所以用推开那张（坐起、头朝上）量出的 0.69，和同一底图的 hurt 0.68、heavy_land 0.71 一致，写在 `scale_final_v3.json`，理由记在 `final_pin/rows/qa-notes.md`。
- **时间轴：** 在 `actions.py` 的 `pin`、`deflect`、`knockdown` 三个预览动作里；`actions_final.py` 照常插入已有的中间帧。
- **锚点：** 躺着的画按身体中心对齐（`register.py`）。

## 2026-10-28 中弹反应

依据 [中弹反应 spec](../../../../design/quick-specs/elias-shot-reaction-2026-10-28.md)，画面经主程确认。和 10-27 那批一样，只做在 120 版里：不设 `ELIAS_BH` 时脚本不会加入，88 版逐字节不变（2026-10-28 用 HEAD 脚本对比过：424 张帧和 35 个片段的导出完全相同）。

| 片段 | 画 | 说明 |
|---|---|---|
| `shot_hit` | `shot_hit_0` → `shot_hit_1` → `shot_hit_2` | 炮犬导弹打中（地面）：后折、踉跄、稳住；根运动后退约 38 像素 |
| `shot_hit_air` | `shot_hit_air_0` → `shot_hit_air_1` → `shot_hit_air_2` | 空中被打中：后仰、后翻、回正，接 `jump_fall` |

- **新画：** 放在 `final_shot/rows/`，是一个 sprite-gen 行。用 `final_shot/run_shot.sh <状态> <候选号…>` 生成，附加参考是原有受击行 `v2_stowed/raw/hurt.png`，空中行另加 `jump.png`。地面、空中各生成 2 个候选，主程都选了第 2 个。选版理由记在 `final_shot/rows/qa-notes.md`，样张在 `final_shot/sample/`。
- **比例：** 地面行用受击的 0.68，空中行用 0.63，记在 `scale_final_v3.json`。空中行按头部匹配，再用和受击行相同的目测修正，结果和待机比过，头部大小一致。
- **时间轴：** 写在 `actions.py` 的 `shot`、`shot_air` 两个预览动作里，`cancel_from` 写在 `retime_final.py`（16 / 14）。
- **锚点：** 和受击一样，按躯干对齐（`register.py` 的 `TORSO` 加了 `shot_hit_`）。
- **冲击爆点：** 由 `shot_fx.py` 程序生成两条特效：发光的 `vfx_elias_shot_impact`（星芒、碎片、余烬）和受光的 `vfx_elias_shot_impact_smoke`（灰烟）。`export_godot.py` 把它们写进 `../godot/vfx/`，并写入 manifest 顶层的 `vfx`。游戏由 `FeelFx.shot_burst()` 在接触点播放。

## 重建 Godot 素材

在本目录运行（Git Bash）。需要 numpy、Pillow、scipy、scikit-image；sprite-gen 自带的 venv 没有 scipy，用系统 Python。

120 版（`../godot/` 现在的内容）：

```bash
ELIAS_SET=final ELIAS_BH=120 python build_all.py --pixel
```

```bash
ELIAS_SET=final ELIAS_BH=120 python register.py
```

```bash
ELIAS_SET=final ELIAS_BH=120 python export_godot.py ../godot
```

88 版：同样三条命令，去掉 `ELIAS_BH=120`，并且导出到别的目录（例如 `export_88`，已被 `.gitignore` 排除），不要覆盖 `../godot/`。敌人的 88 版重建要用到它，见 `../../enemies/hound/source/enemy_scale.py`。

1. **`build_all.py --pixel`：** 按 `scale_final_v3.json` 的比例把各行缩到 88（或 `ELIAS_BH`）像素高，用 v6 的 29 色调色板（只由 v6 的行生成），加 1 像素描边，生成待机呼吸，再把 `final_tweens/px/` 的中间帧复制过去。结果写到 `out_final/frames/`（不进 git）。
2. **`register.py`：** 计算锚点，写到 `out_final/frames/anchors.json`。
   - 站在地上的帧锚在后脚跟，腾空和移动中的帧锚在躯干；
   - 两类之间按待机的躯干与后脚跟距离换算（`_D`：88 版 8.3，120 版 11.8）；
   - 48 张奔跑的两段腾空（第 12–24 张、第 36–48 张）离地抬高；
   - 中间帧的锚点来自 `final_tweens/anchors.json`。
3. **`export_godot.py`：** 拆成 34 个游戏片段，导出人物条图、特效叠加层、光弹和 `manifest.json`。

2026-10-26 验证：120 版连续构建两次逐字节相同；88 版与改动前逐字节相同。在别的日期重建时，只有 manifest 的 `exported` 日期会不同。

不设 `ELIAS_SET` 时脚本默认是 `v6`，会读写 `out/`，导出 v6 原版（16 张奔跑、无中间帧）。脚本里还留有 v7–v10 的分支，这些版本的文件已删除，不要再用。

## 重新生成奔跑中间帧

需要 sprite-gen skill（`~/.claude/skills/sprite-gen`）和 RIFE（rife-ncnn-vulkan 20221029，模型 rife-v4.6）。本机装在 `D:\sprite-gen\rife`。

```bash
SPRITE_GEN_RIFE="D:/sprite-gen/rife/rife-ncnn-vulkan-20221029-windows/rife-ncnn-vulkan.exe" python inbetween_final.py
```

只有想重画奔跑那两处时，才需要运行 `gen_mid_final.py` 和 `fixscale_final.py`。重画用 codex CLI，每张都消耗 ChatGPT 出图额度。

## 预览与检查

| 命令 | 输出 |
|---|---|
| `ELIAS_SET=final python actions_final.py` | 各动作的 GIF 和条图，写到 `out_final/` |
| `python preview_export.py ../godot <输出目录> <片段…>` | 只用导出文件重新合成 GIF，和 Godot 读取方式一样 |

下面这些是 v6 时期的工具，读写 `out/`。要先不设 `ELIAS_SET` 运行 `python build_all.py --pixel`、`python register.py` 和 `python actions.py`：

| 命令 | 输出 |
|---|---|
| `python make_board.py` | 动作总表，写到 `../design/motion_board/` |
| `python lineup.py` | 尺寸对照图 `out/size_lineup.png` |
| `python center_check.py` | 逐帧检查躯干位置，标出突跳 |
| `python diag_run.py` / `python cal_run.py` | 跑步洋葱皮对照 / 比例校准 |

## v6 原画是怎么生成的

生成要用 sprite-gen skill 和已登录的 codex CLI，每次都消耗 ChatGPT 出图额度。

- **普通行：** `gen_v2.py`，按 gen-set 的调用方式，附基准立绘和附加动作参考。
- **v6 奔跑：**
  1. `gait_guide.py` 画骨架；
  2. `gen_v6.py` 生成原画行；
  3. `key_fix_v6.py` 和 `paste_key_v6.py` 重画单张原画；
  4. `tween_v6.py` 生成补帧，每张附该相位的骨架；
  5. `build_run16_v6.sh` 合成 16 张，过程中会跑 `make_cycle16.py`、`relscale.py`（逐帧对齐大小）和 `dehalo.py`（清除去背残色）。
- **比例：**
  - `scale_final_v3.json` 是最终比例，按眼睛与待机对齐校准过；
  - `scale_v2_*.json` 是头部匹配的缓存；
  - `scale_v6_run.json` 是奔跑的缓存（16 张和 48 张共用）；
  - `scale_final.json` 是 v3 之前的比例，`lineup.py` 用它做新旧对照。
