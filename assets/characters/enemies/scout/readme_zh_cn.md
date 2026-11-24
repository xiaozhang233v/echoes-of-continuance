# 侦查犬 Scout

最快、最脆的机械犬：没有装甲，骨架外露，背着烟雾罐。行为规则见 `design/gdd/enemies.md` 的 C2 节。**7 个片段的时长 2026-10-27 主程已锁定。** 素材按 Elias 120 像素的比例做：待机高 65 像素，世界画布 1280×720，节点缩放 1。

## 片段

时长单位是 tick，1 tick = 1/60 秒。

| 片段 | 帧（画名 × tick） | 总长 | 接 | 说明 |
|---|---|---|---|---|
| `idle` | idle 32 → idle_sink 32 | 64（循环） | — | 呼吸时身体下沉 1 像素 |
| `run` | run_1 … run_6，每帧 3 | 18（循环） | — | 比巡犬（24）快；第 0、9 tick 各一个 `footstep` |
| `bite_tell` | crouch 10 → crouch_flare 4 → crouch 2 | 16 | `bite` | 伏低蓄势，是快咬唯一的预警；第 10 tick `flash_amber` |
| `bite` | lunge 3 → snap 7 | 10 | `retreat` | 第 1 tick 起 6 tick 有判定；只咬，不扑倒 |
| `retreat` | hop_back 8 → idle 8 | 16 | `run` | 咬完往后跳开，身体仍面朝 Elias |
| `smoke_throw` | crouch 8 → throw 12 | 20 | `run` | 第 8 tick `spawn`：抛出烟雾罐（`projectiles.canister`），落地处生成烟墙（`vfx.smoke`） |
| `shatter` | crack 4 → 碎块 8 帧，每帧 4 | 36 | — | 任何命中都会碎，推击也算。第 0 tick `death` 和 `flash_white`（闪白由引擎做），第 36 tick `despawn`。碎块由程序把待机图切开飞散，三块大的留在地上 |

## 特效

| 名字 | 帧 | 说明 |
|---|---|---|
| `vfx.smoke` | 10 帧，87 × 142，轴心 (43, 141) 在地面中点；每帧 tick 为 6,6,6,6,12,12,6,6,6,6 | 烟墙挡住双方视线，炮犬不能隔着烟射击。前 4 帧鼓起，第 4–5 帧在烟墙存在期间循环（持续多久由引擎定），最后 4 帧散掉。灰色由密度场分三档，不画圆圈 |
| `projectiles.canister` | 2 帧，14 × 10，每帧 4 tick，循环 | 抛出的烟雾罐，警示条纹错开读成在转。抛物线由引擎算，落地后生成 `smoke` |

## 文件

- `godot/sprites/enemy_scout_<片段>.png`：横向条图，每帧 166 × 95 像素，轴心 (78, 94)。比别的狗宽，是为了放下碎块。画的是朝左。
- `godot/vfx/`：烟墙和烟雾罐。
- `godot/manifest.json`：和巡犬同一格式，另有 `fragile`。
- `design/previews/`：
  - 每个片段的 GIF；
  - 全部画面放大 3 倍；
  - `scene_scout_elias.gif`：主程审核时看的场景，依次是快咬、后跳、甩烟雾罐、烟墙、被一刀打碎。

颜色是侦查犬待机帧的颜色，`../check_colours.py` 检查通过。

## 怎么做的

1. **生成：** `source/rows/` 是一个 sprite-gen 行，两行各 2 个候选，共 4 次 codex 出图。
   - **run：** 附巡犬的奔跑火柴人分解图。
   - **actions 五个姿势：** 伏低、前冲、咬合、后跳、甩罐。
   - **底图：** 待机放大 12 倍（`source/refs/`）。
   - **请求：** `source/requests/rows_2026-10-27.json`。
   - **生成脚本：** `source/run_rows.sh`。
2. **选择：** 两行都选第 1 个，理由记在 `source/rows/qa-notes.md`。
3. **处理：** `../hound/source/process_rows.py --palette-from` 对齐到待机的大小和颜色。
4. **组装：** `source/build_scout.py`，共用 `../hound/source/variant_clips.py`。碎裂、烟墙、烟雾罐都由程序生成。

## 重建（不重新生成）

先按同样的 `ELIAS_BH` 重建巡犬和变体，再在 `source/` 运行：

```bash
ELIAS_BH=120 bash rebuild_scout.sh
```

2026-10-27 验证过：连跑两次，`godot/` 和预览逐字节相同。
