# Bulwark Hound

A heavily armored mechanical hound immune to frontal attacks. See section C2 of `design/gdd/enemies.md`. **The lead programmer locked the durations of 10 clips on 2026-10-27.** Scaled to the 120-pixel Elias: Bulwark idle height 89 pixels, world canvas 1280×720, node scale 1.

## Clip

Durations share the Hound and Elias clock: one tick = 1/60 second.

| Clip | Frames (drawing × ticks) | Total | Next | Notes |
|---|---|---|---|---|
| `idle` | idle 32 → idle_sink 32 | 64 (loop) | — | The body dips 1 pixel while breathing |
| `walk` | walk_1 … walk_6, 8 ticks each | 48 (loop) | — | Approach slowly, shield forward. `footstep` on ticks 0 and 24 |
| `turn` | idle 21 → turn_1 22 → turn_2 22 → turn_3 22 | 87 | `walk` | Matches the engine timing of 0.35 s + 1.1 s. The rear vent is vulnerable throughout (`weak_point`, `rear_vent`). Flip the node to its new facing when the clip ends |
| `tell` | shield_up 22 → shield_up_flare 6 → shield_up 6 | 34 | `bash` | Raising the shield is the only bash tell. `flash_amber` on tick 22 |
| `bash` | bash_launch 4 → bash_impact 10 | 14 | `recover` | Shield bash. Hit detection for 12 ticks starting on tick 2. Knocks the target back and makes Elias play `knockdown` |
| `recover` | settle 20 → idle 26 | 46 | `walk` | Recover, keeping frontal immunity |
| `block` | block 3 → idle 7 | 10 | `walk` | Frontal hit: the shield jolts backward and sparks. The `deflect` event makes Elias play `deflect` |
| `vent_hurt` | vent_hit 4 → vent_stagger 8 | 12 | `turn` | Rear vent hit; `flash_white` on tick 0 |
| `death` | collapse 6 → down 6 → prone (alternate down / down_overload) | 192 | — | As with the Hound, overload flashes for 180 ticks after collapse. `explode` and `despawn` on tick 192. Same explosion effect as the Hound; combat design sets damage radius |
| `fall` | fall 4 → fall_jolt 4 | 8 (loop) | — | Drop into a floor trap. Physics determines fall duration |

## File

| Path | Contents |
|---|---|
| `godot/sprites/enemy_bulwark_<clip>.png` | Horizontal strip, 158 × 136 pixels per frame. Pivot (73, 135) where the body meets the ground. Faces left |
| `godot/vfx/vfx_bulwark_explode.png` | Explosion: 5 frames, 92 × 77 pixels, pivot (46, 76), 4 ticks each |
| `godot/manifest.json` | Same format as the Hound (`echoes-enemy-sprites/2`): `frames[]`, `events`, `next`, `timing_status` and `vfx`, plus `immune_from_front`, `weak_point`, `world_canvas` and `scaled_from` |
| `design/previews/` | GIF for each clip, all drawings at 3× and two interactions reviewed by the lead programmer: `scene_bash_elias.gif` (raise shield, bash, knock Elias away) and `scene_deflect_elias.gif` (a strike rebounds off the shield) |
| `source/` | All sources for generation and processing, described below |

Same import settings as the Hound: Nearest texture filter, mipmaps off, flip horizontally around the pivot to face right. The 39 colors are the Bulwark idle palette plus amber for a brighter glow, including outline `#181615`. `../check_colours.py` passed: amber is the only glow, with no cyan, blue, green, magenta or bone white.

## Production method

1. **Generation:** `source/rows/` uses the sprite-gen row workflow with four rows: walk, turn, attack (raise shield, charge, impact, recover) and damage (rear hit, stagger, collapse, prone overload, fall).
   - **Base image:** the 89-pixel Bulwark idle at 10× (`source/refs/ref_bulwark89_x10.png`).
   - **Request:** `source/requests/rows_2026-10-27.json`.
   - **Generation script:** `source/run_rows.sh`, 2 candidates per row, 8 codex calls. Slow walk also uses the quadruped walk breakdown from `../hound/source/walk_guide.py`.
2. **Selection:** walk 1; turn, attack and damage 2. See `source/rows/qa-notes.md` for reasons.
3. **Processing:** `../hound/source/process_rows.py --palette-from`. Each row shares one pixel grid size. Match mean body area over the row to Bulwark idle, then map to the nearest idle color.
4. **Assembly:** `source/build_bulwark.py` shares `../hound/source/variant_clips.py` with the other three variants.
   - **Alignment:** align grounded poses by feet and falling poses by torso.
   - **Procedural frames:** breathing dip, one shade brighter when the shield rises, two shades brighter during prone overload, block sparks and a 1-pixel shudder while falling.
   - **Output:** strips and manifest in `godot/`, and previews in `design/previews/`.

## Rebuild without regenerating artwork

First rebuild the Hound and its variants with the same `ELIAS_BH` (`../hound/source/rebuild_all.sh` and `../hound_variants/source/rebuild_variants.sh`). Then run from `source/`:

```bash
ELIAS_BH=120 bash rebuild_bulwark.sh
```

Use Python from the sprite-gen venv. `source/out*/`, `source/rows/frames/` and logs are build products in `.gitignore`. A `.gdignore` in `source/` and `design/` keeps Godot from importing them.
