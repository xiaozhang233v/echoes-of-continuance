# 重装犬 Bulwark

正面免疫的重装机械犬。行为规则见 `design/gdd/enemies.md` 的 C2 节。**10 个片段的时长 2026-10-27 主程已锁定。** 素材按 Elias 120 像素的比例做：重装犬待机高 89 像素，世界画布 1280×720，节点缩放 1。

## 片段

时长单位是 tick，1 tick = 1/60 秒，和巡犬、Elias 同一套时钟。

| 片段 | 帧（画名 × tick） | 总长 | 接 | 说明 |
|---|---|---|---|---|
| `idle` | idle 32 → idle_sink 32 | 64（循环） | — | 呼吸时身体下沉 1 像素 |
| `walk` | walk_1 … walk_6，每帧 8 | 48（循环） | — | 慢慢逼近，盾始终朝前；第 0、24 tick 各一个 `footstep` |
| `turn` | idle 21 → turn_1 22 → turn_2 22 → turn_3 22 | 87 | `walk` | 和引擎的 0.35 s + 1.1 s 一致。全程 `weak_point`（`rear_vent`），背后散热箱能打。播完把节点翻到新朝向 |
| `tell` | shield_up 22 → shield_up_flare 6 → shield_up 6 | 34 | `bash` | 举盾，是盾撞唯一的预警；第 22 tick `flash_amber` |
| `bash` | bash_launch 4 → bash_impact 10 | 14 | `recover` | 盾撞。第 2 tick 起 12 tick 有判定，打中带击退，Elias 播 `knockdown` |
| `recover` | settle 20 → idle 26 | 46 | `walk` | 收招，正面仍然免疫 |
| `block` | block 3 → idle 7 | 10 | `walk` | 正面挨打：盾往后一挫、迸出火花，`deflect` 事件让 Elias 播 `deflect` |
| `vent_hurt` | vent_hit 4 → vent_stagger 8 | 12 | `turn` | 背后散热箱挨打；第 0 tick `flash_white` |
| `death` | collapse 6 → down 6 → 倒地（down / down_overload 交替） | 192 | — | 和巡犬一样：倒地过载闪烁 180 tick，第 192 tick `explode` 加 `despawn`。爆炸特效和巡犬相同，伤害半径归战斗设计 |
| `fall` | fall 4 → fall_jolt 4 | 8（循环） | — | 掉进地板陷阱，下坠多久由物理决定 |

## 文件

| 路径 | 内容 |
|---|---|
| `godot/sprites/enemy_bulwark_<片段>.png` | 横向条图，每帧 158 × 136 像素，轴心 (73, 135)，是身体和地面的交点。画的是朝左 |
| `godot/vfx/vfx_bulwark_explode.png` | 爆炸：5 帧，每帧 92 × 77 像素，轴心 (46, 76)，每帧 4 tick |
| `godot/manifest.json` | 和巡犬同一格式（`echoes-enemy-sprites/2`）：`frames[]`、`events`、`next`、`timing_status`、`vfx`，另有 `immune_from_front`、`weak_point`、`world_canvas`、`scaled_from` |
| `design/previews/` | 每个片段的 GIF、全部画面放大 3 倍，以及主程审核时看的两段交互：`scene_bash_elias.gif`（举盾、盾撞、Elias 被撞飞）、`scene_deflect_elias.gif`（砍在盾上被弹开） |
| `source/` | 生成和处理的全部源文件，见下 |

导入设置和巡犬一样：纹理过滤 Nearest，关闭 mipmap；朝右时绕轴心水平翻转。颜色是重装犬待机帧的颜色，加上发光亮一档时用到的琥珀色，共 39 色（含描边色 `#181615`），`../check_colours.py` 检查通过（只有琥珀发光，没有青蓝绿和洋红，没有骨白色）。

## 怎么做的

1. **生成：** `source/rows/` 是一个 sprite-gen 行，共 4 行：walk、turn、attack（举盾、冲出、撞击、收招）和 damage（背后受击、硬直、倒下、躺倒过载、掉落）。
   - **底图：** 89 像素的重装犬待机放大 10 倍（`source/refs/ref_bulwark89_x10.png`）。
   - **请求：** `source/requests/rows_2026-10-27.json`。
   - **生成脚本：** `source/run_rows.sh`，每行 2 个候选，共 8 次 codex 出图。慢走另附 `../hound/source/walk_guide.py` 画的四足慢走分解图。
2. **选择：** walk 选 1，turn、attack、damage 选 2，理由记在 `source/rows/qa-notes.md`。
3. **处理：** `../hound/source/process_rows.py --palette-from`。每行共用一个像素格大小，按整行平均身体面积对齐到重装犬待机，颜色就近换成待机帧的颜色。
4. **组装：** `source/build_bulwark.py`，和其他三个变体共用 `../hound/source/variant_clips.py`。
   - **对齐：** 着地的姿势按脚对齐，下坠按躯干对齐。
   - **程序生成的帧：** 呼吸下沉、举盾时发光亮一档、倒地过载亮两档、格挡火花、下坠时抖 1 像素。
   - **输出：** 写出 `godot/` 的条图和 manifest，以及 `design/previews/`。

## 重建（不重新生成）

先按同样的 `ELIAS_BH` 重建巡犬和变体（`../hound/source/rebuild_all.sh`、`../hound_variants/source/rebuild_variants.sh`），再在 `source/` 运行：

```bash
ELIAS_BH=120 bash rebuild_bulwark.sh
```

要用 sprite-gen 自带 venv 里的 python。`source/out*/`、`source/rows/frames/` 和日志是构建产物，已加入 `.gitignore`。`source/` 和 `design/` 有 `.gdignore`，Godot 不会导入。
