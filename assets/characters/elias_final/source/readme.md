# Elias final edition: sources and rebuild

All sources for the final edition, from sprite-gen source rows to Godot export.

The final character uses all 131 original v6 drawings unchanged, with two additions:

1. **Run:** expanded from 16 to 48 drawings at one drawing per tick.
2. **Other actions:** in-betweens at pose changes.

A `.gdignore` keeps Godot from importing this directory.

## Original drawing rows (sprite-gen working directories)

Each directory contains:

- `sprite-request.json`
- `prompts/`
- `raw/`: generated source rows and alternate candidates
- `frames/`: extracted frames
- `qa-notes.md`: additional references and reasons for candidate selection

| Directory | Action |
|---|---|
| `v2_stowed/` | Run start, stop, turn, crouch, slide, jump, double jump, heavy landing, push, pulse, hurt, death and interact (also an obsolete run row) |
| `v2_armed/` | Stow |
| `v3_armed/` | Second-strike horizontal slash (slash2a and slash2b rows) |
| `v4_draw/` | First-strike draw slash |
| `run_attacks/` | Third-strike thrust, air slash and plunge |
| `v6_run/` | v6 run: 8 originals generated with skeleton references plus 8 in-betweens assembled into `derived/run16` (16 drawings) |

## Additions in the final edition

| Path | Contents |
|---|---|
| `final_run/` | 48 run drawings: `derived/run48/frame-<n>.png`. Drawing 3i is v6 drawing i. `mids/` contains codex-redrawn midpoints; `qa-notes.md` records the process |
| `final_tweens/` | 243 in-betweens for other actions. See [final_tweens](final_tweens/readme.md) |
| `actions_final.py` | Final timeline: take the unchanged v6 timeline (`actions.py`), substitute the 48-drawing run, then insert in-betweens |
| `inbetween_final.py` | Generate 48 run drawings by recursive RIFE interpolation. Existing files can be reproduced bit for bit |
| `gen_mid_final.py` | Use codex to redraw two midpoints where RIFE loses track as the legs cross positions |
| `fixscale_final.py` | Use the key A head template to match the size of redrawn frames to the frames on either side |

## 2026-10-14 motion feel changes

Following the [motion feel spec](../../../../design/quick-specs/elias-motion-feel-tweak-2026-10-14.md), all changes happen during export, preserving original drawings and in-betweens:

| Path | Contents |
|---|---|
| `retime_final.py` | New ticks per frame, attack lunges and braking root motion, `cancel_from`/`chain_from`, a thrust blade flash written to the `attack_3` foreground effect layer, airborne scarf frames and the `jump_fall_long` clip |
| `final_air/` | 4 new airborne drawings: `jump_1b` and `jump_3b` (scarf variants), `fall_long_0` and `fall_long_1` (long fall). See [final_air](final_air/readme.md) |

`export_godot.py` applies these changes automatically when `ELIAS_SET=final`. Set `ELIAS_RETIME=off` to export the 2026-10-08 edition byte-for-byte identical to the old files.

## 2026-10-26 change to 120 pixels

The lead programmer set character height from 88 to 120 art pixels on a 1280×720 world canvas, one art pixel per canvas pixel at node scale 1. Original art, in-betweens and ticks per clip are unchanged. The same high-resolution drawings are sampled more finely.

Controlled by `ELIAS_BH` in `pix_rows.py`:

- **Unset or 88:** identical to the previous version. On 2026-10-26 a rebuild matched all 56 exports and 424 drawings in `out_final/frames/` byte for byte.
- **Set to 120:**
  - Multiply sampling ratio `K` by 88/120 to sample the character at 120 pixels tall.
  - Reuse the v6 29-color palette (`final_air/pal_v6.png`, the median-cut result from the 88-pixel edition). Every color is unchanged.
  - Multiply art-pixel lengths by 120/88: effect radii, lengths and thicknesses, root motion `vx`/`dx`, jump height `y`, heel offsets and the tails of airborne scarf drawings. The 1-pixel outline, effect edges and dithering pattern stay at 1 pixel.
  - Build the timeline at the 88-pixel values before scaling speed and height, preserving every tick.
  - In-betweens: restore `final_tweens/hires/` to the original working canvas using `crops.json` and pixelate with the same method (at 88, all 243 drawings in `final_tweens/px/` match pixel for pixel). Remeasure anchors using `anchor()` in `final_tweens/scripts/moves13_build.py` (at 88, exact match with `final_tweens/anchors.json`).
  - Airborne drawings: `final_air/air.py` repeats pixelation and composition at 120, writing to `out_final_bh120/air/`.
  - Build outputs go to `out_final_bh120/`, separate from the 88-pixel `out_final/`.
- **Manifest:** the 120-pixel edition sets `display_scale` to 1 and adds `world_canvas` and `scaled_from`. Speeds such as `vx` retain 88-pixel units (art pixels/second × 2). Canvas pixels/second is half that value.

`../godot/` now contains the 120-pixel edition. Its export adds one canvas row to fit the tallest long-fall drawing. The 88-pixel edition is unaffected.

## 2026-10-27 enemy interactions

The lead programmer approved this first batch of interactions for the 120-pixel edition only. When `ELIAS_BH` is unset the script omits them and the 88-pixel edition remains byte-identical.

| Clip | Drawing | Notes |
|---|---|---|
| `pinned` | `pinned_0`, `pinned_1` | Struggle on the ground pinned by a Hound |
| `pin_break` | `pinned_2` → `heavy_land_1` → `heavy_land_2` | Push the enemy off with the bracer and stand using the heavy-landing art |
| `deflect` | `hurt_1` → `hurt_2` | Recoil off the Bulwark shield, reusing existing drawings |
| `knockdown` | `hurt_0` → `death_0` → `death_1` → `death_2` → `heavy_land_1` → `heavy_land_2` | Get knocked away by the shield and stand, reusing existing drawings |

- **New art:** `final_pin/rows/` is a sprite-gen row (`final_pin/run_pin.sh`; codex generated two candidates and candidate 1 was selected). It follows the v2 row style and is pixelated by `build_all.py`.
- **Scale:** the head template failed on the prone pose. The upright head in the seated push-off pose gave 0.69, consistent with hurt at 0.68 and heavy_land at 0.71 from the same base. Stored in `scale_final_v3.json`, with rationale in `final_pin/rows/qa-notes.md`.
- **Timeline:** the `pin`, `deflect` and `knockdown` previews in `actions.py`. `actions_final.py` inserts the existing in-betweens as usual.
- **Anchors:** prone art aligns to the body center (`register.py`).

## 2026-10-28 shot reactions

The lead programmer approved the visuals under the [shot reaction spec](../../../../design/quick-specs/elias-shot-reaction-2026-10-28.md). Like the 10-27 batch these are exclusive to the 120-pixel edition. Without `ELIAS_BH` they are omitted, keeping the 88-pixel edition byte-identical. A 2026-10-28 comparison with the HEAD scripts matched 424 frames and 35 exported clips.

| Clip | Drawing | Notes |
|---|---|---|
| `shot_hit` | `shot_hit_0` → `shot_hit_1` → `shot_hit_2` | Gun Hound missile hit on ground: bend back, stumble and steady. Root motion carries Elias about 38 pixels back |
| `shot_hit_air` | `shot_hit_air_0` → `shot_hit_air_1` → `shot_hit_air_2` | Hit in air: lean back, flip backward, realign and enter `jump_fall` |

- **New art:** sprite-gen rows in `final_shot/rows/`. Generate with `final_shot/run_shot.sh <state> <candidate numbers…>`, using existing hurt row `v2_stowed/raw/hurt.png` as an additional reference and `jump.png` for the airborne row. Two candidates per ground/air row; the lead programmer chose candidate 2 for both. See `final_shot/rows/qa-notes.md` for the choices and `final_shot/sample/` for samples.
- **Scale:** 0.68 for the grounded row (as in hurt) and 0.63 for the airborne row, recorded in `scale_final_v3.json`. Airborne art used head matching and the same visual correction as the hurt row. A comparison with idle confirmed matching head size.
- **Timeline:** `shot` and `shot_air` previews in `actions.py`. `retime_final.py` supplies `cancel_from` (16 / 14).
- **Anchors:** align by torso as in hurt (`shot_hit_` added to `TORSO` in `register.py`).
- **Impact burst:** `shot_fx.py` generates two strips: glowing `vfx_elias_shot_impact` (starburst, fragments, embers) and illuminated gray smoke in `vfx_elias_shot_impact_smoke`. `export_godot.py` writes them to `../godot/vfx/` and the manifest top-level `vfx`. The game plays them at the contact point via `FeelFx.shot_burst()`.

## Rebuild Godot assets

Run here in Git Bash. Requirements: numpy, Pillow, scipy, scikit-image. Use system Python because the sprite-gen venv lacks scipy.

120-pixel edition (current contents of `../godot/`):

```bash
ELIAS_SET=final ELIAS_BH=120 python build_all.py --pixel
```

```bash
ELIAS_SET=final ELIAS_BH=120 python register.py
```

```bash
ELIAS_SET=final ELIAS_BH=120 python export_godot.py ../godot
```

88-pixel edition: use the same three commands, omit `ELIAS_BH=120` and export elsewhere (for example `export_88`, excluded by `.gitignore`) to preserve `../godot/`. The 88-pixel enemy rebuild requires this export; see `../../enemies/hound/source/enemy_scale.py`.

1. **`build_all.py --pixel`:** scale rows to 88 (or `ELIAS_BH`) pixels high using `scale_final_v3.json`. Apply the 29-color v6 palette generated solely from v6 rows, add a 1-pixel outline, generate idle breathing and copy in-betweens from `final_tweens/px/`. Writes to untracked `out_final/frames/`.
2. **`register.py`:** calculate anchors and write `out_final/frames/anchors.json`.
   - Grounded frames anchor to the rear heel. Airborne and moving frames anchor to the torso.
   - Convert between them using the idle torso-to-rear-heel distance (`_D`: 8.3 at 88, 11.8 at 120).
   - Lift the two airborne phases of the 48-drawing run (drawings 12–24 and 36–48).
   - In-between anchors come from `final_tweens/anchors.json`.
3. **`export_godot.py`:** split into 34 game clips and export character strips, effect overlays, the bolt and `manifest.json`.

Verified 2026-10-26: two consecutive 120-pixel builds matched byte for byte. The 88-pixel build matched the older version byte for byte. On other dates only the manifest `exported` date changes.

Without `ELIAS_SET`, scripts default to `v6`, read and write `out/` and export original v6 (16 run drawings, no in-betweens). The remaining v7–v10 branches refer to deleted files and must not be used.

## Regenerate run in-betweens

Requires the sprite-gen skill (`~/.claude/skills/sprite-gen`) and RIFE (rife-ncnn-vulkan 20221029, model rife-v4.6). Installed locally at `D:\sprite-gen\rife`.

```bash
SPRITE_GEN_RIFE="D:/sprite-gen/rife/rife-ncnn-vulkan-20221029-windows/rife-ncnn-vulkan.exe" python inbetween_final.py
```

Only run `gen_mid_final.py` and `fixscale_final.py` to redraw the two run transitions. Redrawing uses the codex CLI and consumes ChatGPT image-generation quota for each drawing.

## Previews and checks

| Command | Output |
|---|---|
| `ELIAS_SET=final python actions_final.py` | GIFs and strips for each action in `out_final/` |
| `python preview_export.py ../godot <output directory> <clips…>` | Recompose GIFs from the exported files exactly as Godot reads them |

These v6 tools read and write `out/`. First unset `ELIAS_SET` and run `python build_all.py --pixel`, `python register.py` and `python actions.py`:

| Command | Output |
|---|---|
| `python make_board.py` | Motion board in `../design/motion_board/` |
| `python lineup.py` | Size comparison `out/size_lineup.png` |
| `python center_check.py` | Check torso position frame by frame and flag jumps |
| `python diag_run.py` / `python cal_run.py` | Run onion-skin comparison / scale calibration |

## How the original v6 drawings were generated

Generation requires the sprite-gen skill and a signed-in codex CLI. Each call uses ChatGPT image-generation quota.

- **Standard rows:** `gen_v2.py` follows gen-set conventions, attaching the identity drawing and supplemental action references.
- **Run:**
  1. `gait_guide.py` draws the skeleton.
  2. `gen_v6.py` generates the original drawing row.
  3. `key_fix_v6.py` and `paste_key_v6.py` redraw individual original drawings.
  4. `tween_v6.py` generates the in-betweens with the skeleton for each phase.
  5. `build_run16_v6.sh` assembles 16 drawings, invoking `make_cycle16.py`, `relscale.py` (per-frame size alignment) and `dehalo.py` (remove residual keyed color).
- **Scale:**
  - `scale_final_v3.json` holds the final scales, visually calibrated against idle.
  - `scale_v2_*.json` caches head matches.
  - `scale_v6_run.json` caches run scales for both the 16- and 48-drawing versions.
  - `scale_final.json` holds pre-v3 scales. `lineup.py` uses them for before/after comparison.
