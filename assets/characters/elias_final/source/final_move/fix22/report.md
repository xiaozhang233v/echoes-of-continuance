# fix22: offline fixed-head run preview

Date: 2026-11-22. Based on root `CODEX_TASK_run-head-fix2-2026-11-22.md` and its two inherited task files.

**Filled 4 transparent pixels as required for integration. Other accepted strict failures are recorded without relaxing checks.**

## Stage A results

Changed only `game/core/feel/game_camera.gd` and added `game/tests/camera_pixel_checks.gd`.

- Retained the original `_focus` calculation without rounding the smoothing state.
- Both `_physics_process()` and `snap_to_target()` compare target x before and after clamping. When unclamped, output `target.x + roundf(_focus.x - target.x)`. When clamped, retain `_focus.x`.
- y remains `_focus.y` and shake still uses `shake.round()`.
- Three new checks failed before the fix and four passed afterward. Moving for 180 ticks in each direction gave maximum integral-offset error of 0.000061 px and snap error 0. At the right boundary, the ideal is 1140 and the converged value 1139.999634. It then stayed unchanged for 8 ticks without locking to the character's fractional position.

Used the specified portable Godot 4.7.2 with `--headless --path game -s res://tests/<suite>.gd` and added `--log-file` to write logs in the system temp directory.

| Suite | Pass count | Exit code |
|---|---:|---:|
| camera_pixel_checks.gd | 4 | 0 |
| motion_feel_checks.gd | 575 | 0 |
| slice_foundation_checks.gd | 44 | 0 |
| vertical_slice_checks.gd | 74 | 0 |

697 checks total. Independent read-only review found no camera code issues. No `*_render_checks.gd` ran, and actual rendering on a 180 Hz display was not verified. Godot reported a Windows root-certificate-store read failure at startup. The last two suites also logged CanvasItem/ObjectDB/resource cleanup diagnostics on exit. All test exit codes were 0.

## Stage B results

Paths below are relative to `assets/characters/elias_final/source/final_move/fix22/`.

- Reference head: `run48_31`. Compare 48×48 pairs using integer translations within ±3 px and count differing RGBA pixels. The lowest total score selects the medoid. All scores are in `verification.json`.
- The semantic head outline was checked against original pixels and the overview and saved explicitly in `edits.json`. It excludes the tool, scarf and fist. Assignment of the jaw shadow is a manual boundary decision.
- Horizontal translation uses the median registration dx. Vertical translation removes isolated single-frame spikes synchronously, including the 47→0 loop. Original and final per-frame offsets are in the following table and `verification.json`.
- Original box `[98, 27, 138, 48]`. Remove offsets from the 48 old head silhouettes and the non-foreground upper tool inside the original box, take their union and expand by 1 px on each side to obtain half-open union box `[99, 25, 140, 49]`. Canvas 228×135 and pivot `[114,133]` remain unchanged.
- Foreground samples scarf and glove/sleeve color classes below each frame's box, then expands upward through four-connected pixels of the same class. Per-frame include/exclude lists in `edits.json` correct mistaken classifications of shared colors. Foreground always retains the frame's original RGBA.
- Clear non-foreground pixels in the box, paste the reference block and restore the current foreground. All RGBA outside the box is unchanged, protecting legs, knee pads, feet and the lower tool.
- For pixels inside the box that are transparent in output but opaque in fix21, run 2a first (take reference color if the original reference is opaque), then 2b (take original fix21 color if adjacent to foreground or the new block). Add filled pixels to the new block and repeat until stable. Filled pixels remain non-foreground without reclassification to pass checks.
- 2a filled 507 points and 2b filled 518. Per-frame repair sources and iteration counts are in `verification.json`.
- All manually adjusted classification frame numbers: 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47. No generative drawing.

## Acceptance results

| Check | Result |
|---|---|
| 48 frames, 228×135 | Pass |
| Actual non-foreground inside the box matches across frames after offset removal (including transparent RGBA and filled pixels) | Fail |
| Foreground retains original per-frame RGBA | Pass |
| Outside the box, RGBA matches fix21 pixel for pixel | Pass |
| 0 original head pixels outside the union box | Pass |
| No original head RGBA remnants outside the fixed reference head | Fail |
| No newly enclosed transparent pixels (eight-connected) | Pass |
| No newly enclosed transparent pixels (separate four-connected test) | Pass |
| No transparent pixel four-connected to both the head block and foreground (scarf or arm) | Fail |
| Measured head top within y26–28 | Pass |
| Neighboring head tops in the loop differ by ≤1 px | Pass |
| Visible head x-centroid span ≤0.5 px | Fail |
| Independent top 16 rows x-centroid span ≤0.5 px | Fail |
| Maximum tool seam step ≤1 px | Pass |
| No one-sided tool break unexplained by occlusion | Pass |

Actual head top range 26–28; visible head x-centroid span 0.508848 px; top 16 rows span 0.583609 px.

Holes are compared as coordinate sets so totals cannot cancel differences. Existing lower holes in fix21 are preserved. Four- and eight-connected results are both recorded. The gap check uses the specified four-neighbor definition, including seams outside the box and pre-existing gaps.

Tool step measurements compare exposed endpoints in adjacent rows at the bottom and adjacent columns at the left of the box. Scarf-covered endpoints are marked occluded so body width is not mistaken for tool width. Endpoint coordinates and the status of each side are in `verification.json`.

| Frame | Original dx,dy | Final dx,dy | Foreground (scarf/arm) | Head top y | Maximum tool step | New holes 8/4 | Gaps |
|---|---|---|---:|---:|---:|---:|---:|
| 0 | [0, 1] | [0, 1] | 136 (112/24) | 28 | 0 | 0/0 | 4 |
| 1 | [0, 2] | [0, 1] | 108 (96/12) | 28 | 0 | 0/0 | 1 |
| 2 | [0, 1] | [0, 1] | 99 (96/3) | 28 | 0 | 0/0 | 1 |
| 3 | [0, 1] | [0, 1] | 108 (108/0) | 28 | 0 | 0/0 | 1 |
| 4 | [0, 0] | [0, 1] | 128 (128/0) | 27 | 0 | 0/0 | 1 |
| 5 | [0, 1] | [0, 0] | 107 (107/0) | 27 | 0 | 0/0 | 0 |
| 6 | [0, 0] | [0, 0] | 130 (130/0) | 27 | 0 | 0/0 | 1 |
| 7 | [0, 0] | [0, 0] | 126 (126/0) | 27 | 0 | 0/0 | 1 |
| 8 | [0, -1] | [0, -1] | 126 (126/0) | 26 | 0 | 0/0 | 2 |
| 9 | [0, -1] | [0, -1] | 114 (114/0) | 26 | 0 | 0/0 | 3 |
| 10 | [0, -1] | [0, -1] | 120 (120/0) | 26 | 0 | 0/0 | 2 |
| 11 | [0, -1] | [0, -1] | 134 (134/0) | 26 | 0 | 0/0 | 1 |
| 12 | [0, -1] | [0, -1] | 127 (127/0) | 26 | 0 | 0/0 | 2 |
| 13 | [0, -1] | [0, -1] | 119 (119/0) | 26 | 0 | 0/0 | 1 |
| 14 | [-1, -1] | [0, -1] | 122 (122/0) | 26 | 0 | 0/0 | 3 |
| 15 | [-1, -1] | [0, -1] | 136 (136/0) | 26 | 0 | 0/0 | 1 |
| 16 | [0, -1] | [0, -1] | 133 (133/0) | 26 | 0 | 0/0 | 2 |
| 17 | [0, 0] | [0, 0] | 131 (131/0) | 27 | 0 | 0/0 | 2 |
| 18 | [0, 0] | [0, 0] | 120 (120/0) | 27 | 0 | 0/0 | 1 |
| 19 | [0, 0] | [0, 0] | 136 (136/0) | 27 | 0 | 0/0 | 1 |
| 20 | [-1, 0] | [0, 0] | 119 (119/0) | 27 | 0 | 0/0 | 2 |
| 21 | [-1, 1] | [0, 1] | 149 (142/7) | 28 | 0 | 0/0 | 1 |
| 22 | [-1, 1] | [0, 1] | 145 (138/7) | 28 | 0 | 0/0 | 5 |
| 23 | [-1, 1] | [0, 1] | 143 (131/12) | 28 | 0 | 0/0 | 2 |
| 24 | [-1, 1] | [0, 1] | 115 (106/9) | 28 | 0 | 0/0 | 2 |
| 25 | [-1, 1] | [0, 1] | 123 (114/9) | 28 | 0 | 0/0 | 2 |
| 26 | [-1, 1] | [0, 1] | 112 (101/11) | 28 | 0 | 0/0 | 2 |
| 27 | [-1, 1] | [0, 1] | 96 (89/7) | 28 | 0 | 0/0 | 2 |
| 28 | [0, 0] | [0, 0] | 109 (109/0) | 27 | 0 | 0/0 | 2 |
| 29 | [-1, 0] | [0, 0] | 101 (101/0) | 27 | 0 | 0/0 | 2 |
| 30 | [0, 0] | [0, 0] | 121 (121/0) | 27 | 0 | 0/0 | 0 |
| 31 | [0, 0] | [0, 0] | 128 (128/0) | 27 | 0 | 0/0 | 3 |
| 32 | [0, -1] | [0, -1] | 122 (122/0) | 26 | 0 | 0/0 | 2 |
| 33 | [0, -1] | [0, -1] | 131 (131/0) | 26 | 0 | 0/0 | 2 |
| 34 | [0, -1] | [0, -1] | 114 (114/0) | 26 | 0 | 0/0 | 3 |
| 35 | [0, -1] | [0, -1] | 115 (115/0) | 26 | 0 | 0/0 | 2 |
| 36 | [0, -1] | [0, -1] | 112 (112/0) | 26 | 0 | 0/0 | 2 |
| 37 | [0, -1] | [0, -1] | 109 (109/0) | 26 | 0 | 0/0 | 2 |
| 38 | [0, -1] | [0, -1] | 131 (131/0) | 26 | 0 | 0/0 | 3 |
| 39 | [0, -1] | [0, -1] | 126 (126/0) | 26 | 0 | 0/0 | 2 |
| 40 | [0, 0] | [0, 0] | 142 (142/0) | 26 | 0 | 0/0 | 1 |
| 41 | [0, 0] | [0, 0] | 127 (127/0) | 27 | 0 | 0/0 | 2 |
| 42 | [0, 0] | [0, 0] | 104 (104/0) | 27 | 0 | 0/0 | 2 |
| 43 | [0, 0] | [0, 0] | 117 (115/2) | 27 | 0 | 0/0 | 3 |
| 44 | [0, 0] | [0, 0] | 115 (112/3) | 27 | 0 | 0/0 | 1 |
| 45 | [0, 1] | [0, 1] | 123 (117/6) | 28 | 0 | 0/0 | 3 |
| 46 | [0, 1] | [0, 1] | 131 (121/10) | 28 | 0 | 0/0 | 3 |
| 47 | [0, 1] | [0, 1] | 129 (114/15) | 28 | 0 | 0/0 | 2 |

## Conflicts and failed checks this pass

There are 0 old head pixels outside the union box. Outside the fixed reference head, 358 pixels still match original head RGBA, including 295 confirmed old head pixels copied back by 2b. Source tracing prevents reference scarf pixels coincidentally matching old head colors from being counted as copied old head.
For each coordinate after offset removal, compare actual RGBA across frames against the first non-foreground output at that coordinate. Seam repairs are included.

**Conflict 1: 2b must restore old hair tips four-connected to the new head, while the corresponding reference points are transparent.**

| Frame | Output coordinate | Reference coordinate | fix21 RGBA | Reference RGBA | fix22 RGBA |
|---|---|---|---|---|---|
| 4 | [125, 27] | [125, 26] | [24, 22, 21, 255] | [0, 0, 0, 0] | [24, 22, 21, 255] |
| 35 | [138, 32] | [138, 33] | [24, 22, 21, 255] | [0, 0, 0, 0] | [24, 22, 21, 255] |
| 40 | [126, 26] | [126, 26] | [24, 22, 21, 255] | [0, 0, 0, 0] | [24, 22, 21, 255] |

These points are outside the foreground and directly adjacent to the original reference head block, independently of multistep propagation. 2b cannot be arbitrarily prevented from restoring them, and they cannot be excluded from the consistency check.
Frames with non-foreground differences across frames: 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47.
Frames where 2b restored old head pixels: 0, 1, 2, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 30, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47.

**Original conflict 2: these transparent fix21 pixels previously could not be filled. The integration task now explicitly authorizes only these 4 repairs. Results follow.**

New eight-connected holes: 0. New four-connected holes: 0. Checking only eight neighbors is insufficient.

**Conflict 3: 91 strict four-connected gap pixels remain across 46 frames.**
Frame numbers: 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47.
For example, reference frame 31 pixel `(129,47)` was originally transparent but is four-connected to both head and scarf. Requiring zero such gaps conflicts with filling only points originally opaque in fix21.
The actual head centroid includes old head pixels restored by 2b. Both its span and the retained independent top 16-row centroid span exceed 0.5 px, as reported above. The measurements include restored hair tips outside the reference head mask and retain all existing checks.

## Specified tool frames

| Frame | Union box bottom (half-open) | Final box bottom | Treatment | Maximum step |
|---|---:|---:|---|---:|
| 1 | 50 | 50 | No break; no extension needed | 0 |
| 2 | 50 | 50 | No break; no extension needed | 0 |
| 35 | 48 | 48 | No break; no extension needed | 0 |
| 36 | 48 | 48 | No break; no extension needed | 0 |
| 37 | 48 | 48 | No break; no extension needed | 0 |
| 42 | 49 | 49 | No break; no extension needed | 0 |
| 43 | 49 | 49 | No break; no extension needed | 0 |

New manual pixels this pass: 4. Existing classification table in `edits.json` is unchanged.

## Seam repairs and remnants per frame

| Frame | 2a/2b repairs | Iterations | Non-foreground differences | Old head outside box | Original head RGBA outside fixed head | 2b old head subset |
|---|---:|---:|---:|---:|---:|---:|
| 0 | 18/12 | 1 | 0 | 0 | 9 | 6 |
| 1 | 29/12 | 1 | 6 | 0 | 5 | 4 |
| 2 | 28/5 | 1 | 8 | 0 | 2 | 1 |
| 3 | 20/0 | 1 | 13 | 0 | 0 | 0 |
| 4 | 9/29 | 1 | 32 | 0 | 17 | 17 |
| 5 | 22/29 | 2 | 24 | 0 | 13 | 13 |
| 6 | 2/21 | 2 | 27 | 0 | 9 | 9 |
| 7 | 5/19 | 2 | 28 | 0 | 11 | 11 |
| 8 | 3/6 | 1 | 11 | 0 | 4 | 4 |
| 9 | 13/7 | 1 | 6 | 0 | 4 | 3 |
| 10 | 9/7 | 1 | 9 | 0 | 6 | 6 |
| 11 | 1/24 | 2 | 29 | 0 | 12 | 12 |
| 12 | 5/18 | 2 | 16 | 0 | 9 | 7 |
| 13 | 6/4 | 1 | 9 | 0 | 3 | 3 |
| 14 | 8/4 | 1 | 14 | 0 | 7 | 4 |
| 15 | 4/9 | 2 | 22 | 0 | 12 | 9 |
| 16 | 2/4 | 1 | 15 | 0 | 6 | 4 |
| 17 | 2/6 | 1 | 11 | 0 | 7 | 4 |
| 18 | 8/12 | 1 | 12 | 0 | 8 | 7 |
| 19 | 0/12 | 1 | 21 | 0 | 7 | 7 |
| 20 | 10/4 | 1 | 14 | 0 | 7 | 4 |
| 21 | 0/7 | 1 | 17 | 0 | 9 | 7 |
| 22 | 2/7 | 1 | 18 | 0 | 8 | 6 |
| 23 | 2/9 | 2 | 22 | 0 | 12 | 9 |
| 24 | 12/4 | 1 | 19 | 0 | 7 | 4 |
| 25 | 12/4 | 1 | 17 | 0 | 6 | 4 |
| 26 | 28/5 | 1 | 16 | 0 | 8 | 5 |
| 27 | 34/4 | 1 | 15 | 0 | 6 | 4 |
| 28 | 17/0 | 1 | 14 | 0 | 2 | 0 |
| 29 | 22/0 | 1 | 15 | 0 | 2 | 0 |
| 30 | 7/4 | 1 | 8 | 0 | 4 | 3 |
| 31 | 0/0 | 0 | 13 | 0 | 0 | 0 |
| 32 | 8/1 | 1 | 15 | 0 | 1 | 1 |
| 33 | 2/13 | 1 | 24 | 0 | 11 | 10 |
| 34 | 11/1 | 1 | 13 | 0 | 1 | 1 |
| 35 | 13/6 | 1 | 10 | 0 | 6 | 6 |
| 36 | 15/17 | 1 | 15 | 0 | 13 | 13 |
| 37 | 16/13 | 1 | 12 | 0 | 8 | 8 |
| 38 | 1/20 | 1 | 17 | 0 | 10 | 10 |
| 39 | 7/24 | 1 | 18 | 0 | 13 | 13 |
| 40 | 4/29 | 2 | 32 | 0 | 18 | 17 |
| 41 | 4/18 | 1 | 15 | 0 | 10 | 7 |
| 42 | 22/11 | 1 | 6 | 0 | 7 | 4 |
| 43 | 13/17 | 1 | 15 | 0 | 8 | 6 |
| 44 | 16/16 | 1 | 10 | 0 | 8 | 5 |
| 45 | 12/16 | 1 | 11 | 0 | 6 | 4 |
| 46 | 9/14 | 1 | 9 | 0 | 6 | 4 |
| 47 | 14/14 | 2 | 10 | 0 | 10 | 9 |

Failed: cross-frame equality of actual non-foreground within the box after offset removal (including transparent RGBA and repairs); no original head RGBA outside the fixed reference head; no transparent pixel four-connected to both the head and foreground (scarf or arm); visible head x-centroid span ≤0.5 px; independent top 16-row x-centroid span ≤0.5 px.
All affected frame numbers, pixel coordinates and seam endpoints are retained in `verification.json`. `--check` returns nonzero for these failures. Preview generation alone does not establish acceptance.

## Previews and reproduction

- `frames/`: 48 complete RGBA PNGs.
- `run_compare.gif`: fix21 left, fix22 right, nearest neighbor ×4, ticks 1, 3…47 sampled, 24 frames alternating 30/40 ms, 840 ms total without extra hold on the final frame.
- `run_compare_slow4.gif`: same images, duration ×4, 3360 ms total.
- `head_compare.gif`: 48-frame head comparison, nearest neighbor ×6, 100 ms/frame, 4800 ms total.
- `contact.png`: 48 full canvases, nearest neighbor ×3, numbered on gray.
- `seam_check.png`: x98–146, y20–64 inclusive, nearest neighbor ×8 on #FF00FF magenta. Each of 48 frames has fix21 above and fix22 below, both numbered. 4 columns × 12 rows, 1568×9120.
- Historical visual review (before repairs): inspecting all 48 frames row by row found enclosed transparent pixels on frames 4/7/11/40. Integration authorized only these 4 repairs. The lead accepted the remaining preview behavior. See this pass's QA report for post-repair review.
- Reused fix21's loading function and fix16's lossless palette encoding. The original fix16 function adds a fixed 500 ms pause, so this script retains its encoder but sets the task timing explicitly.
- Decoded each GIF frame to check dimensions, RGB, timing and looping. contact and seam_check were checked pixel by pixel.

Run from the repository root:

```powershell
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix22/build_fix22.py
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix22/build_fix22.py --check
```

`--check` is read-only and recalculates the reference, registration, occlusion and full PNG/GIF acceptance checks. Input SHA-256 hashes are fixed in `edits.json`. Old verification results are not used as evidence of passing.

This script generates offline previews only. The Stage A table retains the preceding stage's results. Camera implementation is unchanged. For this pass's rerun tests and game integration see `production/qa/elias-move-2026-11-22.md`.

## 2026-11-22 four-pixel repair before integration

Under `CODEX_TASK_run-head-integration-2026-11-22.md` apply only `pixel_fills` in `edits.json`. Classification, offsets, timing and all other frame pixels remain unchanged.

| Frame | Repair point | Reference-31 coordinate | Four-neighbor head-block color sample | RGBA |
|---|---|---|---|---|
| 4 | [129, 48] | [129, 47] | [130, 48] | [24, 22, 21, 255] |
| 7 | [129, 47] | [129, 47] | [130, 47] | [24, 22, 21, 255] |
| 11 | [129, 46] | [129, 47] | [130, 46] | [24, 22, 21, 255] |
| 40 | [129, 47] | [129, 47] | [130, 47] | [24, 22, 21, 255] |

After offset removal all four points correspond to transparent `[129,47]` in reference 31. Following the rule, they use the opaque outline color `[24,22,21,255]` from the right four-connected head neighbor. Generation asserts that the sample belongs to the head outside the foreground.
Both four- and eight-connected checks must show no new enclosed transparent pixels relative to fix21. Non-foreground differences and old head remnants from restoring seam pixels, the roughly 0.509 px centroid span and strict gap counts are failures the lead accepted after previewing them. Original assertions still return nonzero. No further changes to these issues.
