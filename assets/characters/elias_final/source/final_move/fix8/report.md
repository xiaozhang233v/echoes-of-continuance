# Double-jump thin clouds v2: fix8 offline preview (2026-11-05)

Under `CODEX_TASK_move-cloud-vfx-v2-2026-11-05.md` the expanding cloud became thinner, fainter and shorter in this offline preview. Scope: `vfx_airflow.py`, two files under this directory's `vfx/`, `airflow-sheet.png`, two double-jump GIFs and this report, 7 files total. Jump frames, weapon, pose sheet, all timing files and `game/` retain their original bytes.

This directory was originally generated under `CODEX_TASK_move-jump-v11-2026-11-05.md`. The D2 back weapon's exposed cut end was previously fixed using the nearest qualifying position `(83,40)`, adjusted `(+5,+3)` from the rounded baseline. Evidence for that finalized weapon follows. The weapon is unchanged in this pass.

## Final weapon results (historical; rechecked only)

Bodies are read strictly from `fix7/frames/`. At the old weapon position, clear only opaque pixels exactly matching the RGBA of `back_tool_pixel.png`, as in `.scratch/jump-ref/nape_reference.py`. No resampling, color or pose changes to the 12 body frames. The weapon is the 13×18 master with 149 opaque pixels, scale 1 and angle 0, composited behind the body.

The head window, palette mask and centroid of the largest dark eight-connected component follow the reference `nape()`. Local Python lacks SciPy. The generator uses a standard-library queue for equivalent eight-connected labeling. An independent verifier runs the original reference `nape()` body and cross-checks labels implemented by eight-neighbor dilation. No dependency installation or network access.

Default position is `round(hair centroid + (-21,-8))`. Keep it when valid. Otherwise choose the nearest valid position by Euclidean distance from the rounded baseline within the allowed range, breaking ties by Manhattan distance, dx and dy.

| Frame | Final top left | Adjustment from rounded baseline | Visible pixels | Exposed cut-end pixels | Result |
|---|---|---|---:|---:|---|
| j1 | (97,74) | (0,-4) | 70 | 0 | Passed, using j1 exception |
| L1 | (92,53) | (0,0) | 115 | 0 | Pass |
| L2 | (87,60) | (0,0) | 114 | 0 | Pass |
| L3 | (88,73) | (0,-1) | 119 | 0 | Passed, local exception |
| L4 | (91,63) | (0,0) | 72 | 0 | Pass |
| L5 | (90,50) | (0,0) | 96 | 0 | Pass |
| D1 | (90,75) | (0,0) | 74 | 0 | Pass |
| D2 | (83,40) | (+5,+3) | 79 | 0 | Passed, using D2 ±8 px exception |
| D3 | (87,51) | (+2,0) | 126 | 0 | Passed, local exception |
| D4 | (92,54) | (0,0) | 124 | 0 | Pass |
| D5 | (96,71) | (0,0) | 128 | 0 | Pass |
| j6 | (102,74) | (0,0) | 95 | 0 | Pass |

The weapon is visible in all 12 frames. j1 meets the 60-pixel minimum, others reach 70. Excluding j1 and D2, approved for individual adjustment, max minus min of actual "weapon top left minus hair centroid" is **2.483654485 px** in x and **1.825714286 px** in y, both within 3 px. Excluding j1 alone while including D2 gives `(5.910827068,4.694135338)` px. D2 is verified independently under its ±8 px exception and does not meet the old cross-frame 3 px limit. Positions, centroids, body hashes and full verification are in `back_track.json`.

### D2 repair and nearest-position evidence

- Hair centroid `(98.5263157895,44.6315789474)`. Rounding with the fixed offset gives `(78,37)`.
- The cut end is the last two nonempty master rows (16, 17), totaling 6 pixels, matching the reference script.
- Before repair, baseline `(78,37)` shows 146 pixels, with 6 cut-end pixels exposed, only 3 total overlapping and 0 overlap in the lower half. No valid position existed within the original ±3 px range.
- Enumerated **289** candidates across ±8 in x and y. Required visibility ≥70, fully covered cut end, total and lower overlap both ≥6, plus single connected components for the weapon, visible part and composited outline. **12** candidates qualified.
- Nearest candidate `(83,40)` is **`(+5,+3)` px** from the rounded baseline, squared distance **34** (about 5.831 px). No closer point qualified. Ties follow the original sorting rule.
- Final visibility **79/149**, total overlap **70**, lower overlap **22**, exposed cut end **0**. The complete weapon is behind the body at angle 0 and scale 1, with unchanged body and master pixels. All connectivity checks passed.
- Equivalent nominal offset is `(-16,-5)`: fixed `(-21,-8)` plus adjustment `(+5,+3)`. With integer rounding the actual top-left offset from the exact hair centroid is `(-15.5263157895,-4.6315789474)`.
- Regenerated `frames/D2.png`, `pose-sheet.png` and four GIFs, removing obsolete D2 failure markers and updating positions, pixel hashes and acceptance metadata. The other 11 frames and positioning records are unchanged.

## Clouds in this pass

**4–5 puffs** per frame. The first is small and tight against the soles. Frame 2 is largest at **75×21 px**. Later puffs move outward, shrink and separate. Maximum measured individual puff height is **13 px**, below the 14 px limit. The bursting cloud shape retains a solid center without a ring.

Uses only gray shades `#AEB6BA` and `#7F888D`, removing white highlights. All visible pixels in a frame share alpha, with no opacity accumulation on overlap. Target alpha decreases linearly from **0.65** to **0.15**, saved as 8-bit alpha. Native hard pixel edges, no blur. The last 3 frames erode randomly selected edge pixels instead of cutting uniform triangular notches. Fixed random seed **20261105**.

| Frame | Effect tick | Range | Puff count | Visible pixels | Target alpha | Saved alpha |
|---|---|---|---:|---:|---:|---:|
| 1 | 1–3 | 37×13 | 5 | 315 | 0.650 | 166/255 |
| 2 | 4–6 | 75×21 | 5 | 858 | 0.525 | 134/255 |
| 3 | 7–9 | 73×17 | 5 | 427 | 0.400 | 102/255 |
| 4 | 10–12 | 69×15 | 5 | 184 | 0.275 | 70/255 |
| 5 | 13–15 | 68×10 | 4 | 54 | 0.150 | 38/255 |

Single-frame canvas remains **120×60**, pivot **`(60,8)`**. The horizontal strip becomes **600×60**, five frames at 3 ticks each, **15 ticks** total. 4× nearest-neighbor sheet: **2400×272**.

World placement follows saved timing: spawn on D2's first tick (global **36** / airborne **24**) at world sole point **`(306.5,190)`**, draw top left **`(246,182)`**. It plays in place during global ticks **36–50** and **disappears from 51**, without following the character.

`timing.json` retains its original bytes as required, including the old 7-frame / 21-tick effect. New `vfx/manifest.json` defines the actual effect length. `vfx_airflow.py` reads the spawn point and `age_ticks` from frozen timing data, drawing only the first 15 ticks without changing character trajectory, jump timing or spawn timing.

## Outputs and visual review

| File | tick | Encoded frames | Encoded duration | Dimensions |
|---|---:|---:|---:|---|
| `double_jump.gif` | 91 | 65 | 1520 ms | 1440×720 |
| `double_jump_slow4.gif` | 91 | 91 | 6080 ms | 1440×720 |

Both GIFs first blend real alpha into the background, then encode with an exact RGB palette. Translucent clouds are not treated as opaque. The strip also displays with actual alpha compositing.

Opened the strip, all 5 stages decoded from the GIF and the disappearance frame in a local image viewer, comparing the same ticks to the old version. The thin clouds are visibly smaller and darker, remaining less prominent than the character even at peak. The final two frames approach the background without competing with the silhouette. This was offline image review without launching the game. `stand_jump.gif`, `run_jump.gif`, the pose sheet and 12 character frames were not rewritten.

## Verification and reproduction

Reproduce clouds, sheet and two double-jump GIFs from the repository root:

```powershell
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -X utf8 -B 'assets/characters/elias_final/source/final_move/vfx_airflow.py'
```

This command checks the two-color palette, uniform alpha per frame, overall dimensions, individual puff height, puff count, largest second frame, subsequent decreasing area, solid fill and fixed-seed repeatability. It rechecks the saved PNG strip. GIF encoding checks exact colors, decoded pixels and total duration. `build_previews()` reads only original `fix8/timing.json` and does not recalculate trajectories or invoke old `fix8/build_previews.py`, which would rewrite timing.

Additional independent read-only checks all passed:

- The saved strip matches all 5 regenerated frames byte for byte. Maximum measured individual puff height is 13 px. Colors and alpha meet the requirements, including overlap areas.
- Independently reconstructed the scene with integer formula `(foreground×alpha + background×(255−alpha) + 127) // 255` and compared all **91 ticks** decoded from both GIFs. The scene below the top text matches pixel for pixel. Neither visible character nor cloud pixels are clipped. The generator separately verifies complete encoded images including text.
- Checked D2's first-tick trigger, playback on 36–50, disappearance from 51 and fixed world position independently from global ticks. Both GIF durations remain 1520 / 6080 ms.
- Before changes recorded SHA-256 for **9488** files (Git tracked files and all of `final_move/` and `game/`). Only the 7 files above may change. Also rechecked all **2882** protected inputs from original `session-protected-inputs.json`.
- An independent read-only agent reviewed generation code, saved PNGs, uniform alpha, dimensions, edge dissipation and the transition from old to new timing. No issues found.

**Old verification entry point inapplicable:** `fix8/verify.py` and its old dependencies still require 7 frames, 0/255 alpha, the old three-color palette and old manifest. Its GIF scene verification does not composite translucent alpha. These assumptions conflict with this task, so the old entry point was not used as its acceptance criterion. Neither it nor `verification.txt` was rewritten. Old logs document the preceding weapon phase. This pass uses the new generator's self-checks and independent pixel checks above.

This pass used local Python/Pillow and a read-only agent. It did not change `game/` or use the network, image generation services, computer-use or a browser. No commit, push or branch switch. Stopped at completion.
