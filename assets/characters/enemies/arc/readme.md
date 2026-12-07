# Arc Hound

A mechanical hound carries two copper coils. Its discharge stuns Elias. It has no weak point and leaves a 5-second arc field on death. See section C2 of `design/gdd/enemies.md`. **The lead programmer locked the durations of 7 clips on 2026-10-27.** Scaled to the 120-pixel Elias: idle height 68 pixels, world canvas 1280×720, node scale 1. Electricity uses white and amber only, with no blue.

## Clip

Durations are in ticks. One tick = 1/60 second.

| Clip | Frames (drawing × ticks) | Total | Next | Notes |
|---|---|---|---|---|
| `idle` | idle 32 → idle_sink 32 | 64 (loop) | — | |
| `run` | run_1 … run_6, 4 ticks each | 24 (loop) | — | `footstep` on ticks 0 and 12 |
| `charge` | charge 10 → charge_up1 10 → charge_up2 10 | 30 | `discharge` | Coil charging is the only tell. The glow brightens one shade every 10 ticks, with `flash_amber` on tick 20 |
| `discharge` | discharge 18 | 18 | `recover` | Tick 0 spawns `vfx.discharge_ring`. A circular hitbox is active for 10 ticks starting on tick 2, radius 76 art pixels (about 0.6 Elias heights), stunning on hit |
| `recover` | charge 12 | 12 | `idle` | |
| `hurt` | hurt_1 4 → hurt_2 8 | 12 | `idle` | `flash_white` and `knockback` on tick 0 |
| `death` | collapse 6 → down 66 | 72 | — | `death` on tick 0. Tick 12 spawns `vfx.arc_field` (`lifetime_ticks` 300, or 5 seconds, damaging and stunning on contact, including other enemies). `despawn` on tick 72 |

## Effects

| Name | Frame | Notes |
|---|---|---|
| `vfx.discharge_ring` | 6 frames, 161 × 100, 3 ticks each, no loop | A jagged arc ring expands to the hit radius and breaks apart. Center pivot (80, 50), `offset_from_pivot` = [0, -41], at mid-body |
| `vfx.arc_field` | 4 frames, 109 × 25, 4 ticks each, loop | Small arcs flicker along the ground, pivot (54, 24) at ground center |

## File

- `godot/sprites/enemy_arc_<clip>.png`: frames 142 × 98 pixels, pivot (64, 97), facing left.
- `godot/vfx/`: two effects.
- `godot/manifest.json`: same format as the Hound, with null `weak_point`.
- `design/previews/`:
  - GIF for each clip.
  - All drawings.
  - `scene_arc_elias.gif`: lead programmer review scene showing charge, discharge stunning Elias, death and the lingering arc field.

Colors come from the Arc idle drawing. `../check_colours.py` passed.

## Production method

1. **Generation:** `source/rows/` uses the sprite-gen row workflow. Two rows with 2 candidates each, 4 codex image calls.
   - **run:** includes the Hound run breakdown as a reference.
   - **Six action poses:** charge, discharge, hurt, stagger, collapse, prone.
   - **Generation script:** `source/run_rows.sh`.
2. **Selection:** candidate 1 for both rows. Reasons are in `source/rows/qa-notes.md`.
3. **Processing:** `../hound/source/process_rows.py --palette-from`.
4. **Assembly:** `source/build_arc.py` shares `../hound/source/variant_clips.py`. Coil brightening steps up the glow color. Code draws the discharge ring and arc field.

## Rebuild without regenerating artwork

First rebuild the Hound and its variants with the same `ELIAS_BH`, then run from `source/`:

```bash
ELIAS_BH=120 bash rebuild_arc.sh
```

Verified 2026-10-27: two consecutive builds of `godot/` and previews were byte-identical.
