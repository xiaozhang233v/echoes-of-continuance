# 电弧犬 Arc

背着两个铜线圈的机械犬，放电会麻痹 Elias，没有弱点，死后留下 5 秒电弧区。行为规则见 `design/gdd/enemies.md` 的 C2 节。**7 个片段的时长 2026-10-27 主程已锁定。** 素材按 Elias 120 像素的比例做：待机高 68 像素，世界画布 1280×720，节点缩放 1。电只用白和琥珀，不用蓝。

## 片段

时长单位是 tick，1 tick = 1/60 秒。

| 片段 | 帧（画名 × tick） | 总长 | 接 | 说明 |
|---|---|---|---|---|
| `idle` | idle 32 → idle_sink 32 | 64（循环） | — | |
| `run` | run_1 … run_6，每帧 4 | 24（循环） | — | 第 0、12 tick 各一个 `footstep` |
| `charge` | charge 10 → charge_up1 10 → charge_up2 10 | 30 | `discharge` | 线圈充能，是唯一的预警：发光每 10 tick 亮一档，第 20 tick `flash_amber` |
| `discharge` | discharge 18 | 18 | `recover` | 第 0 tick 生成 `vfx.discharge_ring`；第 2 tick 起 10 tick 判定，圆形，半径 76 美术像素（约 0.6 个 Elias 身高），打中麻痹 |
| `recover` | charge 12 | 12 | `idle` | |
| `hurt` | hurt_1 4 → hurt_2 8 | 12 | `idle` | 第 0 tick `flash_white` 和 `knockback` |
| `death` | collapse 6 → down 66 | 72 | — | 第 0 tick `death`；第 12 tick 生成 `vfx.arc_field`（`lifetime_ticks` 300，即 5 秒，碰到会掉血并麻痹，对其他敌人也有效）；第 72 tick `despawn` |

## 特效

| 名字 | 帧 | 说明 |
|---|---|---|
| `vfx.discharge_ring` | 6 帧，161 × 100，每帧 3 tick，不循环 | 一圈锯齿电弧扩到判定半径再碎掉。轴心是圆心 (80, 50)，`offset_from_pivot` = [0, -41]，放在身体中部 |
| `vfx.arc_field` | 4 帧，109 × 25，每帧 4 tick，循环 | 地上跳动的小电弧，轴心 (54, 24) 在地面中点 |

## 文件

- `godot/sprites/enemy_arc_<片段>.png`：每帧 142 × 98 像素，轴心 (64, 97)，画的是朝左。
- `godot/vfx/`：两个特效。
- `godot/manifest.json`：和巡犬同一格式，`weak_point` 为 null。
- `design/previews/`：
  - 每个片段的 GIF；
  - 全部画面；
  - `scene_arc_elias.gif`：主程审核时看的场景，依次是充能、放电麻痹 Elias、被打死、留下电弧区。

颜色是电弧犬待机帧的颜色，`../check_colours.py` 检查通过。

## 怎么做的

1. **生成：** `source/rows/` 是一个 sprite-gen 行，两行各 2 个候选，共 4 次 codex 出图。
   - **run：** 附巡犬的奔跑分解图。
   - **actions 六个姿势：** 充能、放电、受击、硬直、倒下、躺倒。
   - **生成脚本：** `source/run_rows.sh`。
2. **选择：** 两行都选第 1 个，理由记在 `source/rows/qa-notes.md`。
3. **处理：** `../hound/source/process_rows.py --palette-from`。
4. **组装：** `source/build_arc.py`，共用 `../hound/source/variant_clips.py`。线圈变亮用发光色升档；放电圈和电弧区由程序画。

## 重建（不重新生成）

先按同样的 `ELIAS_BH` 重建巡犬和变体，再在 `source/` 运行：

```bash
ELIAS_BH=120 bash rebuild_arc.sh
```

2026-10-27 验证过：连跑两次，`godot/` 和预览逐字节相同。
