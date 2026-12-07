# move-fix3 offline preview report — 2026-11-05

> 2026-11-05 arc update: this pass changes only `vfx_combo.py`, the effects and attack previews specified in the task, and this document. Alignment, jumping and historical acceptance records follow. Passing arc checks does not resolve existing hip discontinuity.

## Results and acceptance status

Generated the required aligned frames, new j5, effect strips, seven GIFs and check sheets. **Full acceptance failed**: fixed `c6 +26` into unchanged `idle_armed` yields about 8.97 px hip x difference, exceeding 6 px. This remains a failed check. No pose or extra offset was used to work around it.

- Scope is limited to `assets/characters/elias_final/source/final_move/`. Added `build_fix3.py` and `vfx_combo.py`. Added the `--fix3` preview entry point to `compose_move.py` and `make_move_previews.py`.
- This pass did not change `game/`. All 2,833 initial game files and the file inventory match SHA-256 comparisons. All 3,204 protected inputs are unchanged, including original attack/movement pixels, original weapons and composite sources, and register/retime/export scripts. Existing repository changes were retained.
- No network, image generation, commit, push or branch switch. The branch remained `fix/slice-review-2026-11-03`.

## Attack frame alignment

Coordinates below start at the bordered sampling canvas from `pix_rows.down`. Divide high-resolution x by density 5.993983926191674 and add the 1 px sampling border. Old offsets come from the existing PNG alpha bbox minus `combo_meta.crop`. Sampling bounds of original composites were recomputed in memory for all 21 frames and verified pixel by pixel against existing alpha, without regenerating attack pixels.

Task examples give a4 +44 and b2 +1. Verified local values are **a4 +45 and b2 −2**. The correction uses measurements from the current files.

| Frame | x before | x after | Image x translation (excluding canvas extension) | y before → after |
|---|---:|---:|---:|---|
| a1 | +22 | +22 | 0 | -13 → -13 |
| a2 | +28 | +22 | -6 | -13 → -13 |
| a3 | -19 | +22 | +41 | -13 → -13 |
| a4 | +45 | +22 | -23 | -13 → -13 |
| a5 | -25 | +22 | +47 | -13 → -13 |
| a6 | +29 | +22 | -7 | -13 → -13 |
| h1a | +30 | +22 | -8 | -13 → -13 |
| b2 | -2 | +22 | +24 | -13 → -13 |
| b3 | +41 | +22 | -19 | -13 → -13 |
| b4 | +42 | +22 | -20 | -13 → -13 |
| b5 | +30 | +22 | -8 | -13 → -13 |
| b6 | +29 | +22 | -7 | -13 → -13 |
| h2a | +28 | +22 | -6 | -12 → -12 |
| t2 | +25 | +22 | -3 | -13 → -13 |
| t3 | +23 | +22 | -1 | -13 → -13 |
| t4 | +25 | +22 | -3 | -13 → -13 |
| c2 | +36 | +22 | -14 | -13 → -13 |
| c3 | +33 | +22 | -11 | -13 → -13 |
| c4 | +44 | +22 | -22 | -13 → -13 |
| c5 | +20 | +22 | +2 | -13 → -13 |
| c6 | +26 | +26 | 0 | -13 → -13 |

Canvas expands from 210×151 to **304×151**, adding 47px on each side. Pivot `(105,149) → (152,149)`. The extension holds the whole original 210px rectangle including transparent margins. Only integer translations of existing RGBA were used. Per-frame opaque pixel counts, individual RGBA, bottom position and bounds confirmed no cropping, resampling or recoloring.

All hit events, damage, dx, vx and tick/chain/cancel data are unchanged. `attack-clips.json` describes the preview and reads individual frames via `frame_files`. It is not a replacement game export manifest.

### Hip continuity

- Maximum movement across all checks: **70.110 → 8.968 px**. Inside attacks and across the two chain transitions, excluding the idle boundary, the maximum is **5.039 px**. Lunge dx accumulates separately from local hip movement.
- The original 18 frames reuse normalize_combo shoulder/hip landmarks and actual scales/offsets. New b2, h1a, h2a and idle lacked original hip landmarks, so the visible hip center in `pelvis-audit.png` was marked manually, about ±2px. These near-threshold measurements cannot be treated as exact automated locations.
- `position-check.json` lists all adjacent frames in the three attacks, both chain transitions, each c6 recovery and c6→idle. `position-check.png` overlays the corresponding vertical hip line on every frame.
- **Failed: c6→idle about 8.968px**. Even allowing the manual ±2px uncertainty, compliance with 6px cannot be certified. Aligned feet do not imply identical hip positions in the standing and recovery poses. Specified offsets and poses remain.

| Boundary | Movement before (px) | Movement after (px) |
|---|---:|---:|
| h1a → b2 (hit 1 into hit 2) | 27.000 | 5.000 |
| h2a → t2 (hit 2 into hit 3) | 7.968 | 4.968 |
| c6 → idle_armed | 8.968 | 8.968 |

### deflect

Reused the same rear-toe landmark `[396,946]` from `deflect/compose-report.json`, calculated with actual sampling and export offsets. Rear-foot x for d1–d5 is 115.066, 114.066, 119.066, 120.066, 117.066 px. Maximum adjacent change is **5px**, within 8px. Deflect pixels, offsets and timing all stay unchanged.

## Attack effects and hit-point deviations

- `vfx_combo.py` computes blade tip, hub and blade midpoint from real tool_track output_grip, angle, length/width scale and master grip. The matrix matches each source entry. Between frames only actual grip, rotation, scale and existing dx are interpolated, with no hand-authored arc parameters. The master blade tip is the median point of the rightmost opaque column `(213,41)`, hub `(88,46)` and grip `(43,48)`.
- Removed crescent bands, fine smooth outer lines and warm flying sparks. The primary electrical arc follows the blade-tip path and the secondary the blade midpoint. Each uses 3–5 anchors and 4 levels of midpoint displacement with lateral amplitude 0.28 of local segment length. Endpoints snap to the path. Maximum measured integer-pixel centerline deviation was **6.720px**, below 7px. `tool_points` and `segment` code is unchanged.
- The primary arc uses a 1px white core `#EBFAFF`, a 1px cyan expansion `#78ECFF` and another 1px dark cyan expansion `#287A8C`. Secondary arcs and branches are thinner with no white core. Each primary/secondary arc has 1–2 branches with rounded endpoint distances of 8–16px. Hit frames a4, b4, b5 and c4 also have an arc along the blade from hub to tip. Existing head calibration plus 2px occlusion margin clears only effects in the head area, preserving character pixels.
- New arcs appear only on a3/a4/a5, b3/b4/b5 and c3/c4. Each segment is complete on frame 1. Frame 2 randomly retains about half the segments without a white core. Frame 3 retains about a quarter in dark cyan only, then disappears. a6/h1a, b6/h2a and c5/c6 only dissipate. a1/a2/b2/t2/t3/t4/c2 and end-of-attack c6 in hits 1 and 2 are fully transparent. Redrawing uses a SHA-256 seed from clip name, current drawing frame and birth frame. Shapes vary each frame but repeat runs are byte-identical.
- No particles, new layers, partial transparency, blur or postprocessing. Original front/back structure and each clip's frame_ticks/ticks/tail_frames are preserved. The front uses only the three colors above with alpha 0/255. The back uses only three dust shades.
- Maximum distance from mapped blade tip to the existing pixel contour is **1.213px**, recorded in `vfx/hit-deviations.json`. This confirms geometric proximity and does not replace frame-by-frame visual review.
- c4 sends an arc from blade tip to ground across the existing **21.786px** gap. c4/c5 each redraw 4 short ground arcs extending about 40px to either side, with centerline height 2–10px. Removed horizontal bright lines and retained the two original short cracks. Two stepped dust clouds replace the white spheres, using the same drawing method as takeoff/landing dust.
- jump_takeoff/jump_land retain the shapes, positions and timing of all 4 original clouds. All pixels are transparent from effect frame 5 onward. Only third color `#FFFFFF` becomes `#7C7466`, with `#EAE3D2` and `#B0A694` unchanged. Pixel comparison confirms there are no other differences. As scoped, only the dust effect strips were updated and existing jump GIFs were not rebuilt.
- Recheck: specified outputs from two separate processes had identical SHA-256 hashes. All 22 files in `fix3/frames/`, 2,833 in `game/` and other out-of-scope inventories/hashes are unchanged. Three attack GIFs were decoded to verify pixels and durations. Per-tick drawings and dx match original `preview-check.json`. Opened `vfx-sheet.png` and new `arc-closeup.png` to inspect jagged shapes, blade tracking, clear face and third-hit ground connection. The close-ups scale native a4/b4/c4 pixels by 4× nearest neighbor.

The table uses 1× art pixels relative to the character pivot, +x right, +y down. Each vector is "new blade tip minus original hit point". Hit points did not move with the visual translation.

| Attack/frame | New blade tip (x,y) | Original hit point (x,y) | Deviation (dx,dy) | Distance px |
|---|---|---|---|---:|
| attack_1/a4 | (76.048,-31.052) | (101.100,-38.000) | (-25.052,+6.948) | 25.997 |
| attack_2/b4 | (81.178,-76.287) | (101.100,-72.500) | (-19.922,-3.787) | 20.278 |
| attack_2/b5 | (58.058,-64.896) | (101.100,-72.500) | (-43.042,+7.604) | 43.708 |
| attack_3/c4 | (76.670,-21.786) | (98.100,-24.500) | (-21.430,+2.714) | 21.601 |

## Jump legs and j5

- New j5 takes connected pose 1 from `v4/raw/fall_fix_body_c1.png`, previously pose 2. Both knees are tucked with no straight trailing leg.
- Reused compose_move.py's complete connected-component cropping, proportional head calibration, area_sharp sampling and tone_correct.correct pipeline. Tone, hair, scarf and dark clothing cap algorithms are unchanged.
- New j5 character scale factor **1.123307320250449**, head proportion error **+0.610%**, canvas 200×175, pivot `(100,158)`, sole row 157.
- The back-mounted weapon uses original back_tool_pixel.png pixels, top left `[90,72]`, angle 0, scale 1, behind the character. 85/149 pixels visible, 64 overlapping, 54 overlapping in the lower half. Original attachment assertions passed.
- New record: `fix3/back_track.json` in this preview. Old back_track.json still corresponds to unchanged pixel/ to keep previous preview metadata consistent.
- Recalculating with the original hip reference formula gives j5 pose_origin upward offset **9.072857 → 20.547013px**. Old j2 hip coordinates remain the numeric reference. j2 itself never plays. Over the final 24px before landing the original algorithm tapers the offset to 0.

| Clip | Frames and ticks | Loop |
|---|---|---|
| jump_takeoff | j1 3, j3 2 | No |
| jump_rise | j3 6 | Yes |
| jump_apex | j4 9 | No |
| jump_fall, jump_fall_long | j5 6 | Yes |
| jump_land | j6 5 | No |
| double_jump | d1 6 | No |
| double_jump_rise | d3 6 | Yes |
| double_jump_apex | j4 6 | No |

Single jump loops rise twice and fall three times. Double jump interrupts first-stage j4 at air tick 20 and continues with d1×6, d3×6, j4×6, j5×6 looped 3 times, j6×5. Both ends have idle×12. Retained the original 41-tick/114px analytical single-jump parabola, 56-tick double-jump flight and constant gravity. Game physics is unchanged. All clip definitions are in jump-check.json. Neither sequence uses j2/d2. Individual hashes of 15 old movement pixel files are unchanged.

Reviewed new j5, all used poses and transition sheets. The tucked fall matches the requested pose and the back weapon stays attached. The original knee opening/closing in j3, j4, d1 and d3 was not redrawn.

## Previews and checks

- The three attacks chain at actual chain_from ticks 26/19. Hit 3 plays all 41 ticks, with 12 ticks of armed idle at each end, totaling 110 ticks. Original per-frame dx advances tick by tick for a total 36px. Ground line stays at native y172 and the camera is fixed. The separate 8× first-hit preview retains all 31 ticks and labels frame names.
- All seven GIFs were opened. The image tool only displayed the first frame, so separate visual review used full attack sheets, hip guides, all jump poses and transition sheets. All GIFs were fully decoded to verify pixels and cumulative duration. Slow motion retains the same pixels.
- The former lateral misalignment of tens of pixels was no longer seen. The recovery pose shift above remains. Attack previews now use jagged cyan-white electrical arcs without warm sparks. The third-hit arc connects the blade tip to the ground.
- **Real-time playback unverified:** When computer-use tried to open a local preview, automatic approval denied launching Microsoft Edge. The tool returned only "Microsoft Edge use was not approved" without a specific reason. The denial was not bypassed and static inspection was not presented as real-time verification. Local `review.html` lets the lead open all outputs.

| File | tick | Duration ms |
|---|---:|---:|
| combo_fixed.gif | 110 | 1830 |
| combo_fixed_slow4.gif | 110 | 7320 |
| attack_1_slow8.gif | 31 | 4160 |
| jump_preview.gif | 73 | 1220 |
| jump_preview_slow4.gif | 73 | 4880 |
| double_jump_preview.gif | 88 | 1470 |
| double_jump_preview_slow4.gif | 88 | 5880 |

Additional outputs: `frames/` (21 attack frames + new j5), `vfx/` (6 effects plus manifest/trajectories/checks), `position-check.png`, `vfx-sheet.png`, `arc-closeup.png`, `back_track.json`, `jump-check.json`, `alignment.json`, `position-check.json`, `preview-check.json`, `validation.json`.

## Reproduction

**Rebuild only the current arcs and specified attack previews:** From the repository root run `output/tools/sprite-gen/.venv/Scripts/python.exe -X utf8 -B assets/characters/elias_final/source/final_move/vfx_combo.py`. The script reads existing alignment, character frames and timing. The old workflow below need not rerun. Checks are in `vfx/checks.json`.

The previous full fix3 workflow follows for reference. Use `output/tools/sprite-gen/.venv/Scripts/python.exe -X utf8 -B` to run these in order:

1. `assets/characters/elias_final/source/final_move/compose_move.py --fix3`
2. `assets/characters/elias_final/source/final_move/make_move_previews.py --fix3`
3. `assets/characters/elias_final/source/final_move/build_fix3.py --align`
4. `assets/characters/elias_final/source/final_move/vfx_combo.py`
5. `assets/characters/elias_final/source/final_move/build_fix3.py --previews`
6. `assets/characters/elias_final/source/final_move/build_fix3.py --check`

The first five steps passed generation/pixel/duration checks. Step six verified protected inputs then failed explicitly with exit code 1 for the 8.968px hip difference. Full acceptance did not pass. alignment-audit.json stores this pass's landmarks and source verification. Replacing original poses later requires recalibration.

Work stopped here without game integration.
