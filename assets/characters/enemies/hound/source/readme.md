# Hound · Sources and rebuild

## Process

1. **Concept art.** GPT Image generated `../../design/concepts/concept_hound_sheet_a2.png` through sprite-gen `gen --provider codex`.
2. **Key poses: idle, windup, pounce and whiff.**
   - **Generation:** two references. Idle defines appearance and pixel block size; concept a2 defines motion. Use green keying because magenta would damage the purple brand stripes.
   - **Post-processing with `process_keys.py`:**
     1. Align each image to its own pixel grid and reduce to native pixels.
     2. Check size by comparing body area against idle.
     3. Scale all four drawings together to idle height 48 (65 with `ELIAS_BH=120`; palette selection stays at 48, see "2026-10-26" below).
     4. Use one shared 30-color palette.
     5. Normalize dark edges to `#181615`.
3. **Color correction with `fix_palette.py` and `palette_fix.json`:**
   - Change paint from brown to olive gunmetal.
   - Remove the red cast from the chassis shadows to produce neutral charcoal.
   - Change the brand stripe from pink-magenta (hue 335°, too close to ARGUS magenta at 328°) to muted blue-violet `#7C4F7A`.
   - Dim the visor in the whiff pose.

   Keep each color at its original brightness while adjusting hue and saturation.
4. **Five in-betweens:**
   - **Generation:** use both adjacent color-corrected keys as references for GPT, with 2 candidates each.
   - **Post-processing with `process_tweens.py`:** align to the pixel grid, match body area to the mean of the adjacent keys, then remap to the nearest colors in those keys.
   - **Selections:** recorded in `tween_picks.json`.
5. **Run, hurt, death and explosion using the sprite-gen row workflow:**
   - **Preparation:** `prepare` creates two working directories. `rows/` contains the Hound run (6 frames), hurt (2 frames) and death (4 frames), requested in `requests/rows_run_hurt_death.json`. `fx_rows/` contains the 5-frame explosion requested in `requests/fx_explosion.json`. Both use green keying and 1000 × 800 cells.
   - **Generation:** hurt and death use `gen-set`.
     - **Run:** rejected `raw/run_a.png` because the gait looked like hopping. Use the rotary-gallop stick-figure breakdown `rows/references/gallop_pose_guide.png` from `gallop_guide.py` for motion reference. Two manual `gen` runs produced b1 and b2. Copy the selected b1 to `raw/run.png`. Its native pixel size nearly matches Hound proportions without rescaling.
     - **Explosion:** separate prompt `fx_rows/prompts/explode.txt` because the generic template prohibits impact bursts and smoke and treats the Hound as the subject to draw.
     - See `rows/qa-notes.md` for selection notes.
   - **Keying:** use the standard sprite-gen `extract`.
   - **Post-processing with `process_rows.py`:**
     1. Frames in each row share one grid size (median of the detected frame values) and one scale.
     2. Align the mean body area over each character row to idle. Remap colors to the nearest Hound palette entries.
     3. Set the largest explosion frame to 64 art pixels wide (87 in the 120-pixel edition). Use a separate 14-color palette selected at width 64 in all editions.
6. **Assembly with `build_clips.py`:**
   - Add four procedural variants: `idle_sink` dips the body 1 pixel, `windup_flare` brightens glow one shade, `whiff_sputter` brightens battery sparks one shade with the visor dark, and `death_overload` brightens glow on the prone drawing by two shades.
   - The three-second death overload flash rhythm is in `OVERLOAD`.
   - Place the airborne run drawing `run_3` using the torso height of its two neighbors. See `VERT_FROM`.
   - Set clip timing on uniform 110 × 50 frames. Grounded poses align by the paws, airborne poses by torso.
   - Write strips and `manifest.json` under `../godot/`, then preview GIFs to `../design/previews/`.

## 2026-10-26 update to match 120-pixel Elias

The lead programmer changed Elias from 88 to 120 pixels on a 1280×720 canvas with one art pixel per canvas pixel. Enemies scale by the same factor. `ELIAS_BH` in `enemy_scale.py` controls the scale for Hounds, variants and elites:

- **Dimensions:** target Hound height = 48 × BH/88, or 65 at 120. Explosion width = 64 × BH/88, or 87 at 120. Other art-pixel distances scale as well, including the visor glow area in the whiff pose. Small details such as the 1-pixel idle dip and 1-pixel airborne run lift retain their minimum of 1 pixel.
- **Colors unchanged:** derive the 30-color palette from the 48-pixel set and apply it to the 65-pixel art. The exact-color corrections in `palette_fix.json` still apply to paint, chassis and stripes. The explosion palette of 14 colors is also sampled at width 64. The test image in `assets/environment/lookdev_v1/hound65/` resampled colors directly at 65, bypassing the correction table and retaining pink-magenta stripes. Do not use it as a production asset.
- **Durations unchanged:** clips, frames and ticks all match 10-15.
- **Manifest:** `display_scale` is 1, with new `world_canvas` and `scaled_from` fields.
- **Color checks:** `../../check_colours.py` checks strips for all three enemy groups: amber-only glow; no cyan, blue, green, magenta or bone white. The 120-pixel sprites had 0 violations. The white-hot explosion core matches 10-15.

## 2026-10-27 Elias interaction clips

The first interaction set includes `prowl`, `pin`, `stagger`, `dormant`, `wake` and `shocked`. The lead programmer approved the clips, durations and previews for the 120-pixel edition only.

- **Generation:** `rows_extra/` is a new sprite-gen row working directory. The base is the 65-pixel Hound idle enlarged 12× (`refs/ref_idle65_bh120_x12.png`). Request: `requests/rows_extra_2026-10-27.json`. Script: `run_rows_extra.sh`. Two candidates per row across two rows.
  - prowl: candidate 2 for clearer alternating legs.
  - pin (press, bite, dormant): candidate 1.
  - See `rows_extra/qa-notes.md` for selection notes.
- **Slow walk reference:** `walk_guide.py` draws a stick-figure quadruped walk with three feet planted and one leg swinging forward in each frame. Like `gallop_guide.py`, it prevents a hopping gait. Bulwark slow walk uses it too.
- **Processing:** as with other rows, use `process_rows.py` to align to the 65-pixel idle and remap to nearest Hound colors.
- **Procedural frames:**
  - Wake visor: change dark amber back to bright amber.
  - Shock: draw amber-white arcs over the whiff pose, no blue, with a 1-pixel body shudder.
  - Push recoil: reuse hurt drawings.
- **Rebuild:** `ELIAS_BH=120 bash rebuild_all.sh` includes these clips. With `ELIAS_BH` unset, it omits them. The 10-15 48-pixel edition remains byte-identical to the committed files (verified 2026-10-27).

## Rebuild without regenerating artwork

`../godot/` currently contains the 120-pixel edition:

```bash
ELIAS_BH=120 bash rebuild_all.sh
```

Unset `ELIAS_BH` for the 10-15 48-pixel edition:

```bash
bash rebuild_all.sh
```

Run steps 2 through 6 above in full. This repeats extraction and processing without regenerating art. Use the sprite-gen venv Python because the scripts import `sprite_gen.frames.extract`. Both editions write directly into `../godot/` and `../design/previews/`. Check that you intend to overwrite them before rebuilding at 48.

Verified 2026-10-26:
- The revised scripts rebuilt 48-pixel `../godot/` assets and previews byte-identically to the 10-15 commit.
- Two consecutive 120-pixel builds of `../godot/` and previews matched byte for byte.

`out*/` contains build products and is in `.gitignore`.

## Regenerate

The following two steps **use the ChatGPT quota of the account signed into codex**:

- `bash run_batch.sh` regenerates idle plus 3 key poses at 2 candidates each, overwriting `raw/k_*`.
- `bash run_tweens.sh` regenerates 5 in-betweens at 2 candidates each, overwriting `raw/tw_*`. Select candidates again and update `tween_picks.json`.
- `bash run_rows.sh` regenerates run, hurt and death rows plus the explosion row.
- `bash run_gallop.sh` regenerates two run candidates from the stick-figure reference under `rows/raw/run_b*.png`. Manually copy the chosen one to `rows/raw/run.png`.

## File

| Path | Contents |
|---|---|
| `prompts/1_*`, `2_*` | Prompts for the first two idle versions: the first is about 65 px tall natively. The second was redrawn with 15 px blocks and is about 58 px tall |
| `prompts/3_*` | Key poses: idle, windup, pounce, whiff |
| `prompts/4_tween_*` | 5 in-betweens with shared opening `4_tween_common.txt` |
| `refs/` | Generation references: Elias pixel art, enlargements of each idle version and 4 color-corrected keys (×15) |
| `raw/k_<pose>_1.png` | **Selected key poses** after keying. `.green.png` is the unkeyed original, `.report.json` the generation report and `_2` the alternate |
| `raw/tw_<in-between>_<n>.png` | Two candidates per in-between |
| `raw/hound_idle_*`, `raw/h48_idle_*` | First two idle images, used to make the references |
| `unfake_one.py` | Single-image pixel-grid and palette tool used for the first two versions |
| `enemy_scale.py` | `ELIAS_BH` and `ELIAS_GODOT` parameters shared by the three enemy groups |
| `variant_clips.py` | Assembly shared by the four variants: canvas, alignment, strips, manifest, effect strips and preview GIFs. Each variant's `build_*.py` supplies only its clip table and procedural frames |
| `hound_palette_2026-10-15.json` | 30 colors in the 10-15 Hound strips, excluding outline. Variants and elites use them as their base palette at other scales to retain the 10-15 colors |

## History

- **Why not 65 px:** on 2026-10-15 the native 65 px height was initially locked, then the lead programmer chose 48 px to fit a threat Elias could handle. Direct reduction from the 65 px set looked blurry.
- **How 48 px was obtained:** the model kept drawing at 58–63 px regardless of requested pixel block size. Reducing the entire set to 48 together looked noticeably cleaner.
- **Visual comparison:** see `../design/previews/hound_size_65_vs_48_rejected.png` and `hound_keys_set1_set2_x4.png`.
- **Fixes in the 2026-10-15 animation pass:**
  - Dimmed the still-glowing visor in the whiff pose.
  - Changed the brown-leaning paint to olive.
  - Changed the brand stripe from near ARGUS magenta to blue-violet.
- **On 2026-10-15 the lead programmer first locked timing for the pounce set.** Later that day run, hurt, death and explosion were added and their durations locked.
- **Work outstanding:**
  - Slow patrol walk loop.
  - Pounce-hit animation that pins Elias.
  - Explosion damage radius, owned by combat design.
  - Godot integration.
