# Hound · Godot assets

**Since 2026-10-26 this edition matches the 120-pixel Elias.** The Hound is 65 pixels tall on a 1280×720 world canvas. One art pixel equals one canvas pixel at node scale 1. Drawings, colors and ticks per frame match the 48-pixel edition from 10-15. The same generated originals were resampled at finer resolution. The 48-pixel edition can still be rebuilt. See the [source guide](../../../../assets/characters/enemies/hound/source/readme.md).

There are 14 animation clips and one explosion effect. Eight clips were locked on 2026-10-15 and six Elias interaction clips on 2026-10-27, recorded separately in `timing_status`. Durations use the same clock as Elias's `manifest.json`: one tick = 1/60 second.

- **Locked:** the lead programmer confirmed the eight clip durations on 2026-10-15.
- **Open:** combat design still needs to set the explosion radius and damage.

## Clips

| Clip | Frames (drawing × ticks) | Total | Next | Notes |
|---|---|---|---|---|
| `idle` 🔒 | idle 32 → idle_sink 32 | 64 (loop) | — | Body dips 1 pixel once per second to suggest breathing |
| `windup` 🔒 | tw_idle_windup 4 → windup 14 → windup_flare 6 → windup 4 | 28 (0.47 s) | `pounce` | **Only warning:** crouch, then flash the visor and battery on tick 18 |
| `pounce` 🔒 | tw_launch 3 → pounce, hold final frame | 3 + until landing | Physics-driven | Hit detection runs from takeoff on tick 3 until landing. A hit pins Elias. Push with K to break free |
| `whiff` 🔒 | tw_touchdown 4 → (whiff 6, whiff_sputter 6) × 3 | 40 | `recover` | The exposed flank battery is vulnerable for 36 ticks (0.6 s) after landing |
| `recover` 🔒 | tw_rise1 6 → tw_rise2 6 | 12 | `idle` | Stand up and relight the visor |
| `run` 🔒 | run_1 … run_6, 4 each | 24 (loop) | — | Six-frame rotary gallop: gather → hind-leg push → airborne extension → front paw lands → front-leg support → hind legs draw forward. A `footstep` marks hind contact on tick 0 and front contact on tick 12 |
| `hurt` 🔒 | hurt_1 4 → hurt_2 8 | 12 | `idle` | Recoil, lift the front paws, spark at the chest armor, then brace. Tick 0 triggers `flash_white` (engine-driven, as for Elias) and `knockback` |
| `death` 🔒 | death_1 6 → death_2 6 → prone (alternate death_3 / death_overload) | 192 | — | See below |
| `prowl` 🔒 | prowl_1 … prowl_6, 6 each | 36 (loop) | — | While waiting for an attack slot (`WAIT` state), crouch and circle outside attack range. `footstep` on ticks 0 and 18 |
| `pin` 🔒 | pin_press 36 → pin_bite 12 → pin_press 12 | 60 (loop) | — | Hold Elias down after a successful pounce (`PIN`). Tick 36 fires `pin_bite`, matching the engine's once-per-second pin damage. `elias_offset_art_px` = [37, 0]: the Hound pivot sits 37 pixels ahead of Elias's pivot while he plays `pinned` |
| `stagger` 🔒 | hurt_1 6 → hurt_2 12 | 18 (0.3 s) | `idle` | Stagger after a K push or pin break, reusing the hurt drawings |
| `dormant` 🔒 | dormant | Loop | — | Lie down with the visor dark |
| `wake` 🔒 | dormant 8 → dormant_lit 8 → tw_rise1 10 → tw_rise2 10 | 36 | `idle` | Visor lights on tick 8 (`flash_amber`), then the Hound rises |
| `shocked` 🔒 | shock_1 … shock_6, 3 ticks each, loop 5 times | 90 (1.5 s) | `recover` | In electrified water, use the whiff pose with amber-white arcs and a 1-pixel shudder. The flank battery stays exposed during `weak_point` throughout |

**Why the weak-point window lasts 36 ticks:**
- **Elias's combo timing:** strike 1 hits on tick 9, chains to strike 2 on tick 15, and strike 3 hits on tick 38.
- **Immediate response:** attacking as the Hound lands allows the full three-hit combo.
- **Late response:** only two strikes fit.

### Death and self-destruct

This implements the proposed "core overload, followed by a small explosion three seconds after falling."

1. **Tick 0:** trigger `death`, disable hit detection and stop attacking.
2. **Prone from tick 12:** the overloaded battery flashes faster and faster for 180 ticks (3 s). `death_overload` uses the same prone drawing with the glow two shades brighter, keeping the body still as it flashes.
3. **Tick 192:** trigger `explode`, spawn the `explode` effect at the Hound pivot and `despawn` the body at the same instant.

**Explosion damage and radius are pending** (`damage_radius_art_px: null`). Combat design owns these values.

## Files

| File | Contents |
|---|---|
| `sprites/enemy_hound_<clip>.png` | Horizontal strip, 153 × 85 pixels per frame in `frames[]` order. The `death` strip includes the repeated frames in sequence |
| `vfx/vfx_hound_explode.png` | Five explosion frames at 92 × 77 pixels and 4 ticks each. The ground-center pivot is (46, 76) |
| `manifest.json` | Frame dimensions, pivot, each clip's `frames[]` (drawing, ticks, phase), `loop`, `next`, `hold_last`, `events`, `timing_status`, and `vfx` |

Event types in `events`:
- `tell`: warning window.
- `flash_amber`: warning flash.
- `leave_ground`: takeoff.
- `hit`: active until landing (`until: landed`), with `on_hit: pin` on contact.
- `land_impact`: landing impact.
- `weak_point`: expose the `flank_battery`.
- `footstep`: `feet` is `hind` (rear paw) or `front` (front paw).
- `flash_white`: flash white on hit.
- `knockback`: recoil.
- `death`: death.
- `overload`: core overload.
- `explode`: explosion.
- `despawn`: remove the body.

## Dimensions and pivot

- **Frame dimensions:** all frames are 153 × 85 pixels. The pivot (67, 84) is where the body meets the ground.
- **Horizontal alignment:** grounded poses align by the paws to keep them planted between frames. Airborne and running frames align by the torso, keeping the body steady while the legs cycle beneath it.
- **Airborne run frame:** run_3 takes the mean torso height of its neighbors, then rises another 1 pixel to stay off the ground.
- **Size:** the 65-art-pixel idle height is about 0.55 of Elias's 120. Both use the 1280×720 world canvas at node scale 1. The manifest's `world_canvas` and `scaled_from` record canvas size and scale factor.

## Import settings

- **Texture filter:** Nearest, mipmaps off.
- **Facing:** the art faces **left**, opposite Elias. Flip horizontally about the pivot to face right.
- **Palette:** 31 colors, including outline `#181615`. All glow uses amber. Olive gunmetal paint covers a charcoal chassis with muted blue-violet stripes. The explosion uses a separate 15-color palette of white heat, amber, burnt orange and smoke gray.

## Previews

`../../../../assets/characters/enemies/hound/design/previews/` contains:
- `hound_attack_sequence.gif`: complete pounce sequence.
- `hound_death_with_explosion.gif`: death and explosion.
- One GIF per clip.
- `hound_all_drawings_x4.png`: all drawings enlarged 4×.
