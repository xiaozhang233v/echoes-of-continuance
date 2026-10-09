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

## 重建 Godot 素材

在本目录运行（Git Bash）。需要 numpy、Pillow、scipy、scikit-image；sprite-gen 自带的 venv 没有 scipy，用系统 Python。

```bash
ELIAS_SET=final python build_all.py --pixel
```

```bash
ELIAS_SET=final python register.py
```

```bash
ELIAS_SET=final python export_godot.py ../godot
```

1. **`build_all.py --pixel`：** 按 `scale_final_v3.json` 的比例把各行缩到 88 像素高，用 v6 的 29 色调色板（只由 v6 的行生成），加 1 像素描边，生成待机呼吸，再把 `final_tweens/px/` 的中间帧复制过去。结果写到 `out_final/frames/`（不进 git）。
2. **`register.py`：** 计算锚点，写到 `out_final/frames/anchors.json`。
   - 站在地上的帧锚在后脚跟，腾空和移动中的帧锚在躯干；
   - 两类之间按待机的躯干与后脚跟距离换算（`_D` = 8.3）；
   - 48 张奔跑的两段腾空（第 12–24 张、第 36–48 张）离地抬高；
   - 中间帧的锚点来自 `final_tweens/anchors.json`。
3. **`export_godot.py`：** 拆成 34 个游戏片段，导出人物条图、特效叠加层、光弹和 `manifest.json`。

2026-10-08 从本目录重建过一次，与 `../godot/` 的 54 个文件逐字节相同。在别的日期重建时，只有 manifest 的 `exported` 日期会不同。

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
