# Scout Hound

The fastest and most fragile mechanical hound: unarmored, exposed chassis and a smoke canister on its back. See section C2 of `design/gdd/enemies.md`. **The lead programmer locked durations of 7 clips on 2026-10-27.** Scaled to the 120-pixel Elias: idle height 65 pixels, world canvas 1280×720, node scale 1.

## Clip

Durations are in ticks. One tick = 1/60 second.

| Clip | Frames (drawing × ticks) | Total | Next | Notes |
|---|---|---|---|---|
| `idle` | idle 32 → idle_sink 32 | 64 (loop) | — | The body dips 1 pixel while breathing |
| `run` | run_1 … run_6, 3 ticks each | 18 (loop) | — | Faster than the Hound (24). `footstep` on ticks 0 and 9 |
| `bite_tell` | crouch 10 → crouch_flare 4 → crouch 2 | 16 | `bite` | Lowering into a crouch is the only quick-bite tell. `flash_amber` on tick 10 |
| `bite` | lunge 3 → snap 7 | 10 | `retreat` | Hit detection for 6 ticks starting on tick 1. Bite only, without pinning |
| `retreat` | hop_back 8 → idle 8 | 16 | `run` | Jump back after the bite while still facing Elias |
| `smoke_throw` | crouch 8 → throw 12 | 20 | `run` | On tick 8, `spawn` throws the smoke canister (`projectiles.canister`). A smoke wall (`vfx.smoke`) forms at its landing point |
| `shatter` | crack 4 → fragments in 8 frames, 4 ticks each | 36 | — | Any hit shatters it, including a push. Tick 0 fires `death` and `flash_white` (engine-driven); tick 36 fires `despawn`. Code splits the idle drawing into flying fragments, leaving three large pieces on the ground |

## Effects

| Name | Frame | Notes |
|---|---|---|
| `vfx.smoke` | 10 frames, 87 × 142, ground-center pivot (43, 141); frame ticks 6,6,6,6,12,12,6,6,6,6 | The smoke wall blocks sight both ways. Gun Hounds cannot shoot through it. The first 4 frames billow out, frames 4–5 loop for the engine-defined lifetime, and the final 4 disperse. Three shades of gray are derived from a density field, without drawing circles |
| `projectiles.canister` | 2 frames, 14 × 10, 4 ticks each, loop | Thrown smoke canister. Offset hazard stripes suggest rotation. The engine computes the parabola and spawns `smoke` on landing |

## File

- `godot/sprites/enemy_scout_<clip>.png`: horizontal strip, frames 166 × 95 pixels, pivot (78, 94). Wider than the other hounds to fit the fragments. Faces left.
- `godot/vfx/`: smoke wall and canister.
- `godot/manifest.json`: same format as the Hound, plus `fragile`.
- `design/previews/`:
  - GIF for each clip.
  - All drawings enlarged 3×.
  - `scene_scout_elias.gif`: lead programmer review scene showing quick bite, back hop, canister throw, smoke wall and shattering from a single strike.

Colors come from the Scout idle drawing. `../check_colours.py` passed.

## Production method

1. **Generation:** `source/rows/` uses the sprite-gen row workflow. Two rows with 2 candidates each, 4 codex image calls.
   - **run:** includes the Hound stick-figure run breakdown.
   - **Five action poses:** crouch, lunge, bite, back hop, throw canister.
   - **Base image:** idle enlarged 12× (`source/refs/`).
   - **Request:** `source/requests/rows_2026-10-27.json`.
   - **Generation script:** `source/run_rows.sh`.
2. **Selection:** candidate 1 for both rows. Reasons are in `source/rows/qa-notes.md`.
3. **Processing:** `../hound/source/process_rows.py --palette-from` matches idle size and colors.
4. **Assembly:** `source/build_scout.py` shares `../hound/source/variant_clips.py`. Shatter, smoke wall and canister are procedural.

## Rebuild without regenerating artwork

First rebuild the Hound and its variants with the same `ELIAS_BH`, then run from `source/`:

```bash
ELIAS_BH=120 bash rebuild_scout.sh
```

Verified 2026-10-27: two consecutive builds of `godot/` and previews were byte-identical.
