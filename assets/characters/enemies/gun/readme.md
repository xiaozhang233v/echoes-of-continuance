# Gun Hound

A mechanical hound with a single-barrel launcher and only ranged attacks. It backs away as Elias approaches, without pouncing or charging. Planting its feet signals a shot. The reload gap after each burst is its weak point. See section C2 of `design/gdd/enemies.md`. **The lead programmer locked the durations of 8 clips on 2026-10-27.** Scaled to the 120-pixel Elias: idle height 65 pixels, world canvas 1280×720, node scale 1.

## Clip

Durations are in ticks. One tick = 1/60 second.

| Clip | Frames (drawing × ticks) | Total | Next | Notes |
|---|---|---|---|---|
| `idle` | idle 32 → idle_sink 32 | 64 (loop) | — | |
| `walk` | walk_1 … walk_6, 6 ticks each | 36 (loop) | — | Walk into firing range. `footstep` on ticks 0 and 18 |
| `walk_back` | walk_6 … walk_1, 6 ticks each | 36 (loop) | — | Back into range while still facing Elias (reverse the same drawings) |
| `plant` | plant 8 → plant_flare 6 → plant 10 | 24 | `volley` | Planting the feet is the only firing tell. `flash_amber` on tick 8. Does not use a melee tell slot |
| `volley` | (recoil 3 → plant 5) × 3 | 24 | `reload` | `fire` on ticks 0, 8 and 16 spawns `projectiles.shell` at muzzle `point` = [-51, -54] relative to the pivot |
| `reload` | reload_1 12 → reload_2 14 → reload_3 14 | 40 | `idle` | The drum drops, a new one flips up and locks. From tick 4, `weak_point` (`reload_gap`) lasts 36 ticks. As with a missed Hound pounce, there is no hurt or knockback interruption and the full three-hit combo fits |
| `hurt` | hurt_1 4 → hurt_2 8 | 12 | `idle` | `flash_white` and `knockback` on tick 0 |
| `death` | collapse 6 → down 54 | 60 | — | `death` on tick 0 and `despawn` on tick 60, without explosion |

## Effects

`projectiles.shell`: solid projectile, 2 frames of 17 × 6 pixels, 3 ticks each, looping. Pivot (0, 3) at the nose. A dark casing has a single hot amber trail. Walls block it and dodge invulnerability lets it pass. Combat design sets speed and damage. Muzzle flash is painted into the `recoil` frame.

## File

- `godot/sprites/enemy_gun_<clip>.png`: frames 145 × 90 pixels, pivot (72, 89), facing left.
- `godot/vfx/vfx_gun_shell.png`: solid projectile.
- `godot/manifest.json`: same format as the Hound, with `ranged_only` and `weak_point`.
- `design/previews/`:
  - GIF for each clip.
  - All drawings.
  - `scene_gun_elias.gif`: lead programmer review scene showing retreat, planting the feet, a three-shot burst and a combo during reload.

Colors come from Gun Hound idle. Green key residue on the mount in the two reload drawings was replaced with palette colors. `../check_colours.py` passed.

## Production method

1. **Generation:** `source/rows/` uses the sprite-gen row workflow. Three rows with 2 candidates each, 6 codex calls.
   - **walk:** includes the quadruped slow-walk breakdown from `../hound/source/walk_guide.py`.
   - **Five attack poses:** plant, recoil and three reload drawings.
   - **Four damage poses:** hurt, stagger, collapse, prone.
   - **Generation script:** `source/run_rows.sh`.
2. **Selection:** candidate 1 for all three rows. Reasons in `source/rows/qa-notes.md`.
3. **Processing:** `../hound/source/process_rows.py --palette-from`.
4. **Assembly:** `source/build_gun.py` shares `../hound/source/variant_clips.py`. Code draws the projectile. The muzzle point is the tip of the barrel in the planted pose.

## Rebuild without regenerating artwork

First rebuild the Hound and its variants with the same `ELIAS_BH`, then run from `source/`:

```bash
ELIAS_BH=120 bash rebuild_gun.sh
```

Verified 2026-10-27: two consecutive builds of `godot/` and previews were byte-identical.
