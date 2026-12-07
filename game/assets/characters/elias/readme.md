# Elias final edition · Godot assets

The final player character assets are ready to use in Godot 4.7.2. Elias keeps his v6 design. In-betweens connect each change of pose, and the run now shows one drawing per tick.

**As of 2026-10-26, this is the 120-pixel edition.** The lead programmer changed the character height from 88 to 120 art pixels on a 1280×720 world canvas, with one art pixel per canvas pixel. The drawings, clips and ticks per frame match the 88-pixel edition. The same high-resolution artwork was resampled at finer resolution, and all pixel distances, speeds and heights were multiplied by 120/88. The 88-pixel edition can still be rebuilt. See the [source guide](../../../../assets/characters/elias_final/source/readme.md).

The 2026-10-14 export follows the [motion feel spec](../../../../design/quick-specs/elias-motion-feel-tweak-2026-10-14.md). It shortens the run start, stop, three-hit combo, push, pulse, slide, hurt and heavy landing. Attacks gain forward motion and the clips have a new cancel timing field. The thrust blade flashes, airborne poses gain scarf animation, and there is a long-fall clip. All v6 originals are intact. Of the 34 strips from 10-08, 32 are byte-identical to the previous version, as are all 19 effects images. Only `jump_rise` and `jump_fall` gained a frame after their original frames.

## Files

| Path | Contents |
|---|---|
| `sprites/char_elias_<clip>.png` | Character strips for 42 clips, with each clip's frames arranged horizontally |
| `vfx/vfx_elias_<clip>_back.png` / `_front.png` | Effects overlays. Draw `back` behind the character and `front` in front |
| `vfx/vfx_elias_pulse_bolt.png` | Pulse bolt (independent projectile) |
| `vfx/vfx_elias_shot_impact.png`, `_smoke.png` | Gun Hound missile impact effects (2026-10-28). The game plays them at the contact point. See the top-level `vfx` entry in the manifest |
| `manifest.json` | Frames, durations, speeds, events, effects and next clip for each clip |

## Import settings

- **Texture filter.** Use Nearest to keep pixels sharp. Set `rendering/textures/canvas_textures/default_texture_filter` to Nearest or set it on the individual node.
- **Display size.** The character is 120 art pixels tall (119 measured at idle) on a 1280×720 world canvas at node scale 1. At 1080p the canvas scales by 1.5, giving about 180 screen pixels, close to the 176 pixels of the 88-pixel edition at ×2.
- **Mipmaps.** Disable them.
- **Facing.** The sprites face right. Flip horizontally about the pivot to face left. The same art works in both directions.

## Frames and pivots

- All character frames share a 228 × 135 pixel canvas. The pivot (114, 133) is where the body centerline meets the ground.
- Strip frame n occupies `x = n × 228, y = 0, width 228, height 135`.
- Effects overlays have their own frame sizes and pivots. See each clip's `vfx` and play the overlay using its own `frame_ticks`.

## Reading manifest.json

- `tick_rate` = 60. One tick is 1/60 second.
- `clips.<clip>` contains:
  - `frames[]`: each frame's `ticks` (display duration), `phase` (startup / active / recovery / hold / move), `vx`, `dx` (distance moved in art pixels), `y_ref` (preview height above ground; game physics determines jump height) and `drawing` (source drawing name, with `tw_` for in-betweens).
  - `vx` keeps the 88-pixel edition's unit: art pixels/second × 2, or screen pixels/second at ×2 in that edition. Values were scaled by 120/88. **On the 1280×720 canvas, canvas pixels/second = vx ÷ 2.** Each tick covers vx ÷ 120 art pixels.
  - `ticks`, `loop`, `next` (clip that follows) and `hold_last` (hold on the final frame).
  - `events[]`: `hit` (hit detection, including contact point and duration in ticks), `iframes` (invulnerability), `fire` (spawn a bolt), `footstep`, `land_impact`, `camera_shake`, `flash_white`.
  - `vfx`: overlay strip, frame size, pivot and duration per frame.
  - `cancel_from`: first tick where movement, jumping or dodging can interrupt a clip. A value of `null` makes `turn`, `death`, `plunge_start` and `plunge_fall` uninterruptible.
  - `chain_from`, `chain_input_from` (attacks only): buffer the next attack from tick `chain_input_from` and chain into it on tick `chain_from`.
  - `retime`: points to the corresponding spec for clips adjusted on 2026-10-14.
- `physics_reference`: run speed 736.36 in vx units (368 canvas pixels/second; 540 in the 88-pixel edition), jump height 107.73 art pixels, gravity, plunge speed and bolt speed (in vx units), and a maximum 90 ticks in armed idle before stowing. `fall_long_after_body_heights` switches from `jump_fall` to `jump_fall_long` after falling over 1.5 body heights from the apex. `heavy_land_drop_body_heights` plays `heavy_land` after a drop ≥ 3 body heights.
- `projectiles.pulse_bolt`: bolt strip, speed in vx units and lifetime.
- `world_canvas`, `scaled_from`: canvas size and resampling factor from the 88-pixel edition.

## Clips (42)

| Category | Clips |
|---|---|
| Idle | `idle` (loop), `idle_armed` (loop, followed by `stow` after up to 90 ticks) |
| Running | `run_start` → `run` (48-frame loop, one tick per frame) → `run_stop`. After `turn`, flip facing and enter `run` |
| Crouching | `crouch_enter` → `crouch` (loop) → `crouch_exit` |
| Slide | `slide` (invulnerable during the active phase) |
| Jumping | `jump_takeoff` → `jump_rise` (2-frame scarf loop) → `jump_apex` → `jump_fall` (2-frame loop) → `jump_land`. Switch to `jump_fall_long` (2-frame loop) after falling more than 1.5 body heights. `double_jump` → `double_jump_rise` → `double_jump_apex`. `heavy_land` handles heavy landings. Holding a direction on landing goes straight into `run` |
| Attacking | `attack_1` draw slash, `attack_2` horizontal slash and `attack_3` thrust all lead into `idle_armed`. `stow` sheathes the weapon, `air_slash` strikes in the air, and `plunge_start` → `plunge_fall` (loop) → `plunge_land` performs the plunge |
| Other | `push`, `pulse` (the `fire` event spawns the bolt), `hurt`, `death` (hold final frame), `interact_enter` → `interact` (loop) → `interact_exit` |
| Enemy interaction (2026-10-27) | `pinned` under the Hound (24-tick loop, only K can interrupt) → `pin_break` bracer push and stand (20). `deflect` recoils from the Bulwark shield (16, no damage or white flash, about 11 pixels back). `knockdown` follows a shield bash (48, white flash, about 22 pixels back, kneel and rise, `iframes` throughout, cancellable from tick 40) |
| Shot reactions (2026-10-28) | `shot_hit` on the ground (22 ticks, white flash on ticks 0–1, about 38 pixels of backward root motion, cancellable from tick 16, then `idle`). `shot_hit_air` in the air (20 ticks, cancellable from tick 14, then `jump_fall`; physics handles knockback) |
| Electric shock (2026-10-28) | `shocked` after an Arc Hound discharge or contact with an arc zone (42 ticks). Flash white on ticks 0–1, jerk backward about 20 pixels, then alternate two shudder drawings every 3 ticks with feet planted. Finish with the last `hurt` drawing and two in-betweens. Cancellable from tick 36, then `idle` |

The lead programmer confirmed the durations of the four enemy-interaction clips on 2026-10-27. During a pin, the Hound pivot sits 37 pixels in front of Elias's pivot (see `elias_offset_art_px` on the Hound manifest's `pin` clip). `deflect` and `knockdown` reuse existing drawings. The first drawing in `pinned` and `pin_break` is new (`../../../../assets/characters/elias_final/source/final_pin/`).

The lead programmer approved the two shot reactions and impact visuals on 2026-10-28. See the [shot reaction spec](../../../../design/quick-specs/elias-shot-reaction-2026-10-28.md) and the new drawings in `../../../../assets/characters/elias_final/source/final_shot/`.

The lead programmer picked the `shocked` pose on 2026-10-28 (c1, redrawn as c3 on magenta). See G1 in the [Hound interaction spec](../../../../design/quick-specs/hound-interaction-pass-2026-10-28.md) and the drawings in `../../../../assets/characters/elias_final/source/final_shock/`. Both shudder drawings use identical legs (`final_shock/lock_legs.py`), so only the upper body shakes.

The `jump_fall_long` pose is taller than the others. Soles may extend up to 2 pixels below the ground line. The pose occurs in the air, and landing switches clips.

Some clips begin with a `tw_` in-between. For example, `run_stop`, `turn` and `slide` transition from `run48_47`, while `run_start`, `attack_1` and `push` transition from `idle`. `attack_2` follows the last drawing of the first strike. The names identify both endpoints (`tw_<A>__<B>_<m|1|2>`). When entering from a different frame, such as stopping mid-run, play the one or two transition ticks normally or skip them.

## Regeneration

`../../../../assets/characters/elias_final/source/export_godot.py` generates these files (`ELIAS_SET=final ELIAS_BH=120`). See the [source guide](../../../../assets/characters/elias_final/source/readme.md) for rebuild instructions. Each clip's preview GIF in [design/previews/clips](../../../../assets/characters/elias_final/design/previews/clips) is still from the 88-pixel edition. Motion and timing are identical.
