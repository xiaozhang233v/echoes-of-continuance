# 炮犬 Gun

背着单管发射器的纯远程机械犬：不扑不冲，Elias 靠近就往后退，站定是预警，每轮连射后的装填空档是弱点。行为规则见 `design/gdd/enemies.md` 的 C2 节。**8 个片段的时长 2026-10-27 主程已锁定。** 素材按 Elias 120 像素的比例做：待机高 65 像素，世界画布 1280×720，节点缩放 1。

## 片段

时长单位是 tick，1 tick = 1/60 秒。

| 片段 | 帧（画名 × tick） | 总长 | 接 | 说明 |
|---|---|---|---|---|
| `idle` | idle 32 → idle_sink 32 | 64（循环） | — | |
| `walk` | walk_1 … walk_6，每帧 6 | 36（循环） | — | 走向射程；第 0、18 tick 各一个 `footstep` |
| `walk_back` | walk_6 … walk_1，每帧 6 | 36（循环） | — | 往后退回射程，身体仍面朝 Elias（同一组画倒放） |
| `plant` | plant 8 → plant_flare 6 → plant 10 | 24 | `volley` | 站定，是射击唯一的预警；第 8 tick `flash_amber`。不占近身预警名额 |
| `volley` | (recoil 3 → plant 5) × 3 | 24 | `reload` | 第 0、8、16 tick 各一个 `fire`，生成 `projectiles.shell`，出膛点 `point` = [-51, -54]（相对轴心） |
| `reload` | reload_1 12 → reload_2 14 → reload_3 14 | 40 | `idle` | 弹鼓掉下、新弹鼓翻上、锁定。第 4 tick 起 36 tick 是 `weak_point`（`reload_gap`）：不进 hurt、不被击退，三连击能打满，和巡犬扑空一样 |
| `hurt` | hurt_1 4 → hurt_2 8 | 12 | `idle` | 第 0 tick `flash_white` 和 `knockback` |
| `death` | collapse 6 → down 54 | 60 | — | 第 0 tick `death`，第 60 tick `despawn`，不爆炸 |

## 特效

`projectiles.shell`：实体弹，2 帧，17 × 6，每帧 3 tick，循环，轴心 (0, 3) 在弹头。画的是深色弹体加一条琥珀热尾。墙能挡住，闪避的无敌时间能穿过；速度和伤害归战斗设计。炮口火光直接画在 `recoil` 那张图上。

## 文件

- `godot/sprites/enemy_gun_<片段>.png`：每帧 145 × 90 像素，轴心 (72, 89)，画的是朝左。
- `godot/vfx/vfx_gun_shell.png`：实体弹。
- `godot/manifest.json`：和巡犬同一格式，另有 `ranged_only`、`weak_point`。
- `design/previews/`：
  - 每个片段的 GIF；
  - 全部画面；
  - `scene_gun_elias.gif`：主程审核时看的场景，依次是后退、站定、连射三发、装填空档挨一套连击。

颜色是炮犬待机帧的颜色，装填那两张支架上的绿色抠图残留已换成调色板颜色，`../check_colours.py` 检查通过。

## 怎么做的

1. **生成：** `source/rows/` 是一个 sprite-gen 行，三行各 2 个候选，共 6 次 codex 出图。
   - **walk：** 附 `../hound/source/walk_guide.py` 画的四足慢走分解图。
   - **attack 五个姿势：** 站定、后坐、装填三张。
   - **damage 四个姿势：** 受击、硬直、倒下、躺倒。
   - **生成脚本：** `source/run_rows.sh`。
2. **选择：** 三行都选第 1 个，理由记在 `source/rows/qa-notes.md`。
3. **处理：** `../hound/source/process_rows.py --palette-from`。
4. **组装：** `source/build_gun.py`，共用 `../hound/source/variant_clips.py`。实体弹由程序画；出膛点在站定那张图的炮管最前端。

## 重建（不重新生成）

先按同样的 `ELIAS_BH` 重建巡犬和变体，再在 `source/` 运行：

```bash
ELIAS_BH=120 bash rebuild_gun.sh
```

2026-10-27 验证过：连跑两次，`godot/` 和预览逐字节相同。
