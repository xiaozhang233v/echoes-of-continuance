# Three-hit attack size and shape consistency check

This pass only split, measured and uniformly scaled whole frames. No drawings were redrawn, weapons scaled independently or files written to `game/`.

**Final review (2026-11-04):** Inspected the final `consistency-sheet.png` (2240×1710) and `consistency-weapon.png` (2240×1190). All 19 frames and the idle comparison are present, with no frame bleed, cropped feet or obvious magenta background remnants. Visible weapons align at the hub, gaps remain where hands occlude the weapon, and O* is approximate in a5/a6/c3. All 19 output PNGs, uniform scalar transformations, geometric distances, perspective exclusions and SHA256 checks for 10 inputs passed. Maximum head-template residual was 1.57%. The a2 scale remains provisional due to low confidence. Every frame still exceeds a nominal size tolerance and has yet to pass final art acceptance.

## Measurement method and reproduction

`output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_combo/normalize_combo.py`

- 19 frames: a1–a6, b2–b6, t2–t4 and c2–c6, all from the specified c2 original artwork. sprite-gen split connected components, sorted by center from left to right and retained small components. Uniform-width slicing was avoided.
- Magenta was removed using the difference between red/blue and green. Pixel comparison before and after keying found no loss of cyan light-strip pixels.
- Reused the key-A `[103:282,400:640]` head template from pix_rows, five rotation angles and the 0.0025 fine search from fixscale_final. Search was restricted to manually checked head ROIs. Existing Pillow/NumPy and sprite-gen were sufficient, without downloads or installation.
- `K=11.136434109` key-A high-resolution pixels/art pixel. In `scale_final_v3.json` stow=0.538231885, giving a common review density D=5.993983926 high-resolution pixels/art pixel. Uncorrected measurements also use D and describe sizes before normalization, not in-game sizes.
- The target is the head-template match scale in game idle_armed frame 0. Pose differences preclude forcing every bounding box to 120px tall. Each frame uses one scalar and bicubic affine resampling, without independent width and height fitting.
- Head-template scale drives the overall correction. Head height and width are measured separately from the alpha bounds of the manual head ROI, crown to chin and rear skull to nose, including hair tips. A polygon excludes the scarf/neck below and behind. The 179×240 template is a matching window, not a head-size measurement. The hand obscures the back of the head in a2, so its width is only a visible lower bound, excluded from deviation checks. Its entire scale is provisional.
- Shoulder-to-hip length is the projected straight-line distance from the visible near shoulder joint to the estimated hip joint. Boot length runs from heel to toe on the clearer boot along its sole, excluding shaft height. Torso rotation changes 2D projection, so excessive deviation flags a review rather than proving a change in 3D bone length.
- Weapon length runs from the center of the end cap to the farthest cutter tip. Hub size is the largest visible diameter of the outer ring. Blade thickness is the distance between the marked inner and outer edges of the solid blade band, excluding the whole-weapon bounds and unobservable 3D plate thickness. Grip length spans the cap to the receiver, including the portion under the hand, and is measured only when both ends are visible.
- b2–b5 show perspective: total length and grip are recorded as projections, with **no total-length deviation judgment**. Compare only the hub and visible blade thickness. The cap/receiver is obscured in a2–a6 and b5, and the hub in a5/a6/c3. Uncertain measurements are N/A. Both ends remain visible in c3, allowing total length to be measured.
- Body and weapon endpoints are manually annotated and available in LANDMARKS and the JSON. Typical endpoint uncertainty is about ±2 preview pixels, shoulder/hip about ±4, and the curved cutter tip about ±2–4. For thin blades and small hubs the uncertainty can exceed tolerance. A ±1 art-pixel head box error is about 5%. Percentages are nominal and borderline items need visual review. The script assumes this fixed set of originals; new art needs its annotations rechecked.
- After correction, reopen each output PNG, repeat head-template matching and scan the silhouette again. Recalculate the remaining distances after mapping the endpoints through the same transform. This remeasures geometry with the existing joint and weapon annotations.

## Baseline

| Item | Primary idle/key-A baseline (art px) | Tolerance |
|---|---:|---:|
| Head height | 19.000 | ±3% |
| Head width | 20.000 | ±3% |
| Shoulder to hip | 29.560 | ±6% |
| Boot length | 19.667 | ±6% |
| Weapon length | 39.693 | ±5% |
| Hub | 6.465 | ±5% |
| Blade thickness | 4.504 | ±8% |
| Grip | 13.489 | Unspecified in task; recorded only |

Game idle_armed frame: 228×135. Head-template correlation: 0.772. Target template scale: 0.574839.
The primary body and weapon baselines use clear key-A endpoints divided by K. Game pixel outlines have a 1px stroke and quantization. Separate idle/stow measurements show the quantization differences without treating them as precise deformations.

### Game pixel baseline check

| Asset | Head height | Head width | Shoulder to hip | Boot length | Weapon length | Hub | Blade thickness | Grip |
|---|---:|---:|---:|---:|---:|---:|---:|---|
| idle_armed | 19.00 | 20.00 | 32.25 | 20.00 | 38.68 | 7.00 | 4.92 | Occluded |
| stow_0 | 17.00 | 20.00 | 29.43 | 21.00 | 40.87 | 8.00 | 4.92 | Occluded |

Units are art px. The head uses an independent silhouette scan. Other measurements use manual endpoints on enlarged game frames, with roughly ±1px uncertainty for head/boot/weapon endpoints and ±2px for joints. Frame 2 of stow (zero-based) is stow_0; the first two are transitions. A 7–8px hub cannot resolve a 5% error, so pixel edges provide no precise hub threshold for the high-resolution art.

### S2 design shape differences

The separate S2 weapon art has no character scale. Match its 184px outer ring to the 72px key-A hub. S2 length is about 1300px → 45.68 art px, compared with about 39.69 for key-A (S2 about +15.1%). The upper S2 blade branch is about 90.4px → 3.18 art px, versus about 4.50 for key-A (about −29.5%). These reference shapes differ. Combining individual dimensions would create a nonexistent standard. The report uses key-A, the actual game source, as its primary reference and S2 as a design cross-check.

## Normalization results

| Frame | Factor | Template correlation before → after | Corrected template scale error | Status |
|---|---:|---:|---:|---|
| a1 | 1.538772 | 0.674 → 0.671 | +0.70% | Side / oblique view |
| a2 | 1.383380 | 0.532 → 0.533 | -0.17% | Occluded head, low confidence, provisional |
| a3 | 1.535129 | 0.682 → 0.686 | +0.70% | Occluded  |
| a4 | 1.522775 | 0.779 → 0.786 | +0.70% | Occluded  |
| a5 | 1.594418 | 0.741 → 0.741 | +0.70% | Occluded  |
| a6 | 1.514634 | 0.738 → 0.739 | -1.04% | Occluded  |
| b2 | 1.750526 | 0.781 → 0.770 | -0.17% | Perspective  |
| b3 | 1.673257 | 0.754 → 0.743 | -0.17% | Perspective  |
| b4 | 1.724761 | 0.764 → 0.766 | -0.17% | Perspective  |
| b5 | 1.788970 | 0.720 → 0.710 | +1.57% | Perspective and occlusion  |
| b6 | 1.788443 | 0.769 → 0.765 | +1.57% | Side / oblique view |
| t2 | 1.168630 | 0.895 → 0.903 | -1.04% | Side / oblique view |
| t3 | 1.200685 | 0.780 → 0.791 | +0.70% | Side / oblique view |
| t4 | 1.182166 | 0.751 → 0.760 | -0.17% | Side / oblique view |
| c2 | 1.581507 | 0.639 → 0.633 | -0.17% | Side / oblique view |
| c3 | 1.622181 | 0.750 → 0.745 | -0.17% | Occluded  |
| c4 | 1.607967 | 0.740 → 0.736 | -1.04% | Side / oblique view |
| c5 | 1.557774 | 0.807 → 0.804 | +0.70% | Side / oblique view |
| c6 | 1.551388 | 0.848 → 0.857 | +0.70% | Side / oblique view |

Each cell gives **before: high-res px / art px (deviation) → after: high-res px / art px (deviation)**. Red 🔴 indicates nominal tolerance exceeded. There is no task threshold for grip length.

## Head and body

| Frame | Head height | Head width | Shoulder to hip | Boot length |
|---|---|---|---|---|
| a1 | <span style="color:#d1242f">🔴 86.0 / 14.35 (-24.5%)</span> → <span style="color:#d1242f">🔴 132.0 / 22.02 (+15.9%)</span> | <span style="color:#d1242f">🔴 82.0 / 13.68 (-31.6%)</span> → <span style="color:#d1242f">🔴 127.0 / 21.19 (+5.9%)</span> | <span style="color:#d1242f">🔴 140.6 / 23.46 (-20.6%)</span> → <span style="color:#d1242f">🔴 216.4 / 36.10 (+22.1%)</span> | <span style="color:#d1242f">🔴 74.3 / 12.40 (-37.0%)</span> → 114.3 / 19.08 (-3.0%) |
| a2 | <span style="color:#d1242f">🔴 81.0 / 13.51 (-28.9%)</span> → 111.0 / 18.52 (-2.5%) | 76.0 / 12.68 (occluded, visible lower bound) → 106.0 / 17.68 (occluded, visible lower bound) | <span style="color:#d1242f">🔴 139.3 / 23.25 (-21.4%)</span> → <span style="color:#d1242f">🔴 192.8 / 32.16 (+8.8%)</span> | <span style="color:#d1242f">🔴 69.0 / 11.51 (-41.5%)</span> → <span style="color:#d1242f">🔴 95.4 / 15.92 (-19.1%)</span> |
| a3 | <span style="color:#d1242f">🔴 79.0 / 13.18 (-30.6%)</span> → <span style="color:#d1242f">🔴 121.0 / 20.19 (+6.2%)</span> | <span style="color:#d1242f">🔴 87.0 / 14.51 (-27.4%)</span> → <span style="color:#d1242f">🔴 134.0 / 22.36 (+11.8%)</span> | <span style="color:#d1242f">🔴 135.8 / 22.65 (-23.4%)</span> → <span style="color:#d1242f">🔴 208.4 / 34.77 (+17.6%)</span> | <span style="color:#d1242f">🔴 85.9 / 14.33 (-27.1%)</span> → <span style="color:#d1242f">🔴 131.9 / 22.00 (+11.9%)</span> |
| a4 | <span style="color:#d1242f">🔴 80.0 / 13.35 (-29.8%)</span> → <span style="color:#d1242f">🔴 122.0 / 20.35 (+7.1%)</span> | <span style="color:#d1242f">🔴 87.0 / 14.51 (-27.4%)</span> → <span style="color:#d1242f">🔴 133.0 / 22.19 (+10.9%)</span> | <span style="color:#d1242f">🔴 138.3 / 23.07 (-22.0%)</span> → <span style="color:#d1242f">🔴 210.6 / 35.13 (+18.8%)</span> | <span style="color:#d1242f">🔴 82.7 / 13.81 (-29.8%)</span> → <span style="color:#d1242f">🔴 126.0 / 21.02 (+6.9%)</span> |
| a5 | <span style="color:#d1242f">🔴 82.0 / 13.68 (-28.0%)</span> → <span style="color:#d1242f">🔴 130.0 / 21.69 (+14.1%)</span> | <span style="color:#d1242f">🔴 89.0 / 14.85 (-25.8%)</span> → <span style="color:#d1242f">🔴 142.0 / 23.69 (+18.5%)</span> | <span style="color:#d1242f">🔴 151.0 / 25.18 (-14.8%)</span> → <span style="color:#d1242f">🔴 240.7 / 40.15 (+35.8%)</span> | <span style="color:#d1242f">🔴 81.7 / 13.63 (-30.7%)</span> → <span style="color:#d1242f">🔴 130.2 / 21.72 (+10.5%)</span> |
| a6 | <span style="color:#d1242f">🔴 82.0 / 13.68 (-28.0%)</span> → <span style="color:#d1242f">🔴 125.0 / 20.85 (+9.8%)</span> | <span style="color:#d1242f">🔴 92.0 / 15.35 (-23.3%)</span> → <span style="color:#d1242f">🔴 140.0 / 23.36 (+16.8%)</span> | <span style="color:#d1242f">🔴 142.5 / 23.77 (-19.6%)</span> → <span style="color:#d1242f">🔴 215.8 / 36.00 (+21.8%)</span> | <span style="color:#d1242f">🔴 84.9 / 14.16 (-28.0%)</span> → <span style="color:#d1242f">🔴 128.5 / 21.44 (+9.0%)</span> |
| b2 | <span style="color:#d1242f">🔴 72.0 / 12.01 (-36.8%)</span> → <span style="color:#d1242f">🔴 126.0 / 21.02 (+10.6%)</span> | <span style="color:#d1242f">🔴 71.0 / 11.85 (-40.8%)</span> → 123.0 / 20.52 (+2.6%) | <span style="color:#d1242f">🔴 116.9 / 19.50 (-34.0%)</span> → <span style="color:#d1242f">🔴 204.6 / 34.14 (+15.5%)</span> | <span style="color:#d1242f">🔴 79.6 / 13.27 (-32.5%)</span> → <span style="color:#d1242f">🔴 139.3 / 23.24 (+18.2%)</span> |
| b3 | <span style="color:#d1242f">🔴 69.0 / 11.51 (-39.4%)</span> → 115.0 / 19.19 (+1.0%) | <span style="color:#d1242f">🔴 70.0 / 11.68 (-41.6%)</span> → 117.0 / 19.52 (-2.4%) | <span style="color:#d1242f">🔴 110.9 / 18.50 (-37.4%)</span> → 185.6 / 30.96 (+4.7%) | <span style="color:#d1242f">🔴 76.5 / 12.76 (-35.1%)</span> → <span style="color:#d1242f">🔴 128.0 / 21.35 (+8.6%)</span> |
| b4 | <span style="color:#d1242f">🔴 67.0 / 11.18 (-41.2%)</span> → 116.0 / 19.35 (+1.9%) | <span style="color:#d1242f">🔴 69.0 / 11.51 (-42.4%)</span> → 119.0 / 19.85 (-0.7%) | <span style="color:#d1242f">🔴 115.8 / 19.31 (-34.7%)</span> → <span style="color:#d1242f">🔴 199.6 / 33.31 (+12.7%)</span> | <span style="color:#d1242f">🔴 78.5 / 13.09 (-33.4%)</span> → <span style="color:#d1242f">🔴 135.4 / 22.58 (+14.8%)</span> |
| b5 | <span style="color:#d1242f">🔴 68.0 / 11.34 (-40.3%)</span> → <span style="color:#d1242f">🔴 122.0 / 20.35 (+7.1%)</span> | <span style="color:#d1242f">🔴 67.0 / 11.18 (-44.1%)</span> → 120.0 / 20.02 (+0.1%) | <span style="color:#d1242f">🔴 111.4 / 18.58 (-37.2%)</span> → <span style="color:#d1242f">🔴 199.2 / 33.24 (+12.4%)</span> | <span style="color:#d1242f">🔴 74.2 / 12.39 (-37.0%)</span> → <span style="color:#d1242f">🔴 132.8 / 22.16 (+12.7%)</span> |
| b6 | <span style="color:#d1242f">🔴 70.0 / 11.68 (-38.5%)</span> → <span style="color:#d1242f">🔴 125.0 / 20.85 (+9.8%)</span> | <span style="color:#d1242f">🔴 69.0 / 11.51 (-42.4%)</span> → <span style="color:#d1242f">🔴 127.0 / 21.19 (+5.9%)</span> | <span style="color:#d1242f">🔴 115.2 / 19.23 (-35.0%)</span> → <span style="color:#d1242f">🔴 206.1 / 34.39 (+16.3%)</span> | <span style="color:#d1242f">🔴 73.2 / 12.21 (-37.9%)</span> → <span style="color:#d1242f">🔴 130.9 / 21.83 (+11.0%)</span> |
| t2 | <span style="color:#d1242f">🔴 101.0 / 16.85 (-11.3%)</span> → 117.0 / 19.52 (+2.7%) | <span style="color:#d1242f">🔴 105.0 / 17.52 (-12.4%)</span> → 123.0 / 20.52 (+2.6%) | <span style="color:#d1242f">🔴 165.4 / 27.59 (-6.7%)</span> → <span style="color:#d1242f">🔴 193.3 / 32.24 (+9.1%)</span> | <span style="color:#d1242f">🔴 125.2 / 20.89 (+6.2%)</span> → <span style="color:#d1242f">🔴 146.3 / 24.41 (+24.1%)</span> |
| t3 | <span style="color:#d1242f">🔴 96.0 / 16.02 (-15.7%)</span> → 115.0 / 19.19 (+1.0%) | <span style="color:#d1242f">🔴 105.0 / 17.52 (-12.4%)</span> → <span style="color:#d1242f">🔴 127.0 / 21.19 (+5.9%)</span> | <span style="color:#d1242f">🔴 158.4 / 26.42 (-10.6%)</span> → <span style="color:#d1242f">🔴 190.2 / 31.73 (+7.3%)</span> | <span style="color:#d1242f">🔴 100.8 / 16.82 (-14.5%)</span> → 121.0 / 20.19 (+2.7%) |
| t4 | <span style="color:#d1242f">🔴 98.0 / 16.35 (-13.9%)</span> → 117.0 / 19.52 (+2.7%) | <span style="color:#d1242f">🔴 102.0 / 17.02 (-14.9%)</span> → 121.0 / 20.19 (+0.9%) | 181.5 / 30.27 (+2.4%) → <span style="color:#d1242f">🔴 214.5 / 35.79 (+21.1%)</span> | <span style="color:#d1242f">🔴 104.0 / 17.34 (-11.8%)</span> → 122.9 / 20.50 (+4.2%) |
| c2 | <span style="color:#d1242f">🔴 78.0 / 13.01 (-31.5%)</span> → <span style="color:#d1242f">🔴 124.0 / 20.69 (+8.9%)</span> | <span style="color:#d1242f">🔴 91.0 / 15.18 (-24.1%)</span> → <span style="color:#d1242f">🔴 144.0 / 24.02 (+20.1%)</span> | <span style="color:#d1242f">🔴 149.6 / 24.96 (-15.6%)</span> → <span style="color:#d1242f">🔴 236.6 / 39.47 (+33.5%)</span> | <span style="color:#d1242f">🔴 69.0 / 11.51 (-41.5%)</span> → <span style="color:#d1242f">🔴 109.1 / 18.21 (-7.4%)</span> |
| c3 | <span style="color:#d1242f">🔴 75.0 / 12.51 (-34.1%)</span> → <span style="color:#d1242f">🔴 122.0 / 20.35 (+7.1%)</span> | <span style="color:#d1242f">🔴 87.0 / 14.51 (-27.4%)</span> → <span style="color:#d1242f">🔴 141.0 / 23.52 (+17.6%)</span> | <span style="color:#d1242f">🔴 100.6 / 16.78 (-43.2%)</span> → <span style="color:#d1242f">🔴 163.1 / 27.22 (-7.9%)</span> | <span style="color:#d1242f">🔴 76.4 / 12.74 (-35.2%)</span> → 123.9 / 20.67 (+5.1%) |
| c4 | <span style="color:#d1242f">🔴 78.0 / 13.01 (-31.5%)</span> → <span style="color:#d1242f">🔴 126.0 / 21.02 (+10.6%)</span> | <span style="color:#d1242f">🔴 84.0 / 14.01 (-29.9%)</span> → <span style="color:#d1242f">🔴 136.0 / 22.69 (+13.4%)</span> | <span style="color:#d1242f">🔴 107.1 / 17.86 (-39.6%)</span> → 172.2 / 28.72 (-2.8%) | <span style="color:#d1242f">🔴 75.3 / 12.56 (-36.1%)</span> → 121.1 / 20.20 (+2.7%) |
| c5 | <span style="color:#d1242f">🔴 74.0 / 12.35 (-35.0%)</span> → 115.0 / 19.19 (+1.0%) | <span style="color:#d1242f">🔴 83.0 / 13.85 (-30.8%)</span> → <span style="color:#d1242f">🔴 129.0 / 21.52 (+7.6%)</span> | <span style="color:#d1242f">🔴 117.4 / 19.59 (-33.7%)</span> → 182.9 / 30.51 (+3.2%) | <span style="color:#d1242f">🔴 78.5 / 13.09 (-33.4%)</span> → 122.3 / 20.40 (+3.7%) |
| c6 | <span style="color:#d1242f">🔴 81.0 / 13.51 (-28.9%)</span> → <span style="color:#d1242f">🔴 126.0 / 21.02 (+10.6%)</span> | <span style="color:#d1242f">🔴 80.0 / 13.35 (-33.3%)</span> → <span style="color:#d1242f">🔴 124.0 / 20.69 (+3.4%)</span> | <span style="color:#d1242f">🔴 129.5 / 21.60 (-26.9%)</span> → <span style="color:#d1242f">🔴 200.8 / 33.51 (+13.4%)</span> | <span style="color:#d1242f">🔴 79.6 / 13.27 (-32.5%)</span> → 123.4 / 20.59 (+4.7%) |

## Weapon

| Frame | Weapon length | Hub | Blade thickness | Grip |
|---|---|---|---|---|
| a1 | <span style="color:#d1242f">🔴 173.4 / 28.92 (-27.1%)</span> → <span style="color:#d1242f">🔴 266.8 / 44.51 (+12.1%)</span> | <span style="color:#d1242f">🔴 28.9 / 4.83 (-25.3%)</span> → <span style="color:#d1242f">🔴 44.5 / 7.43 (+14.9%)</span> | <span style="color:#d1242f">🔴 21.9 / 3.65 (-19.0%)</span> → <span style="color:#d1242f">🔴 33.6 / 5.61 (+24.6%)</span> | 82.1 / 13.70 (+1.6%) → 126.3 / 21.08 (+56.3%) |
| a2 | N/A (occluded) → N/A (occluded) | <span style="color:#d1242f">🔴 21.2 / 3.54 (-45.2%)</span> → <span style="color:#d1242f">🔴 29.4 / 4.90 (-24.2%)</span> | <span style="color:#d1242f">🔴 18.2 / 3.04 (-32.4%)</span> → 25.2 / 4.21 (-6.5%) | N/A (occluded) → N/A (occluded) |
| a3 | N/A (occluded) → N/A (occluded) | <span style="color:#d1242f">🔴 28.6 / 4.78 (-26.1%)</span> → <span style="color:#d1242f">🔴 44.0 / 7.33 (+13.4%)</span> | <span style="color:#d1242f">🔴 19.5 / 3.25 (-27.9%)</span> → <span style="color:#d1242f">🔴 29.9 / 4.99 (+10.7%)</span> | N/A (occluded) → N/A (occluded) |
| a4 | N/A (occluded) → N/A (occluded) | <span style="color:#d1242f">🔴 28.6 / 4.78 (-26.1%)</span> → <span style="color:#d1242f">🔴 43.6 / 7.27 (+12.5%)</span> | <span style="color:#d1242f">🔴 21.5 / 3.58 (-20.5%)</span> → <span style="color:#d1242f">🔴 32.7 / 5.46 (+21.1%)</span> | N/A (occluded) → N/A (occluded) |
| a5 | N/A (occluded) → N/A (occluded) | N/A (occluded) → N/A (occluded) | <span style="color:#d1242f">🔴 17.8 / 2.97 (-34.1%)</span> → 28.3 / 4.73 (+5.0%) | N/A (occluded) → N/A (occluded) |
| a6 | N/A (occluded) → N/A (occluded) | N/A (occluded) → N/A (occluded) | 25.5 / 4.25 (-5.7%) → <span style="color:#d1242f">🔴 38.6 / 6.43 (+42.8%)</span> | N/A (occluded) → N/A (occluded) |
| b2 | 147.0 / 24.52 (perspective, deviation excluded) → 257.3 / 42.93 (perspective, deviation excluded) | <span style="color:#d1242f">🔴 24.4 / 4.07 (-37.1%)</span> → <span style="color:#d1242f">🔴 42.7 / 7.12 (+10.2%)</span> | <span style="color:#d1242f">🔴 19.5 / 3.25 (-27.8%)</span> → <span style="color:#d1242f">🔴 34.1 / 5.69 (+26.4%)</span> | 50.0 / 8.34 (perspective, deviation excluded) → 87.5 / 14.60 (perspective, deviation excluded) |
| b3 | 161.0 / 26.86 (perspective, deviation excluded) → 269.4 / 44.95 (perspective, deviation excluded) | <span style="color:#d1242f">🔴 25.5 / 4.25 (-34.2%)</span> → <span style="color:#d1242f">🔴 42.7 / 7.12 (+10.1%)</span> | <span style="color:#d1242f">🔴 14.1 / 2.36 (-47.6%)</span> → <span style="color:#d1242f">🔴 23.7 / 3.95 (-12.3%)</span> | 53.6 / 8.95 (perspective, deviation excluded) → 89.7 / 14.97 (perspective, deviation excluded) |
| b4 | 163.4 / 27.26 (perspective, deviation excluded) → 281.8 / 47.02 (perspective, deviation excluded) | <span style="color:#d1242f">🔴 23.3 / 3.89 (-39.8%)</span> → 40.2 / 6.71 (+3.8%) | <span style="color:#d1242f">🔴 19.1 / 3.18 (-29.3%)</span> → <span style="color:#d1242f">🔴 32.9 / 5.49 (+22.0%)</span> | 44.6 / 7.43 (perspective, deviation excluded) → 76.8 / 12.82 (perspective, deviation excluded) |
| b5 | N/A (occluded) → N/A (occluded) | <span style="color:#d1242f">🔴 28.0 / 4.67 (-27.7%)</span> → <span style="color:#d1242f">🔴 50.1 / 8.36 (+29.3%)</span> | <span style="color:#d1242f">🔴 14.8 / 2.48 (-45.0%)</span> → 26.6 / 4.43 (-1.6%) | N/A (occluded) → N/A (occluded) |
| b6 | <span style="color:#d1242f">🔴 131.7 / 21.97 (-44.7%)</span> → 235.5 / 39.28 (-1.0%) | <span style="color:#d1242f">🔴 21.2 / 3.54 (-45.3%)</span> → 37.9 / 6.33 (-2.1%) | <span style="color:#d1242f">🔴 17.3 / 2.88 (-36.1%)</span> → <span style="color:#d1242f">🔴 30.9 / 5.15 (+14.4%)</span> | 40.4 / 6.74 (-50.0%) → 72.3 / 12.06 (-10.6%) |
| t2 | <span style="color:#d1242f">🔴 181.7 / 30.31 (-23.6%)</span> → <span style="color:#d1242f">🔴 212.3 / 35.42 (-10.8%)</span> | <span style="color:#d1242f">🔴 28.6 / 4.78 (-26.1%)</span> → <span style="color:#d1242f">🔴 33.5 / 5.58 (-13.6%)</span> | <span style="color:#d1242f">🔴 24.0 / 4.01 (-10.9%)</span> → 28.1 / 4.69 (+4.1%) | 56.0 / 9.35 (-30.7%) → 65.5 / 10.93 (-19.0%) |
| t3 | <span style="color:#d1242f">🔴 253.8 / 42.34 (+6.7%)</span> → <span style="color:#d1242f">🔴 304.7 / 50.83 (+28.1%)</span> | <span style="color:#d1242f">🔴 29.7 / 4.95 (-23.4%)</span> → <span style="color:#d1242f">🔴 35.7 / 5.95 (-8.0%)</span> | <span style="color:#d1242f">🔴 22.9 / 3.82 (-15.2%)</span> → 27.5 / 4.59 (+1.8%) | 100.9 / 16.83 (+24.8%) → 121.1 / 20.21 (+49.8%) |
| t4 | <span style="color:#d1242f">🔴 260.8 / 43.51 (+9.6%)</span> → <span style="color:#d1242f">🔴 308.3 / 51.44 (+29.6%)</span> | <span style="color:#d1242f">🔴 29.7 / 4.95 (-23.4%)</span> → <span style="color:#d1242f">🔴 35.1 / 5.86 (-9.4%)</span> | 26.2 / 4.37 (-3.0%) → <span style="color:#d1242f">🔴 31.0 / 5.17 (+14.7%)</span> | 103.8 / 17.32 (+28.4%) → 122.7 / 20.47 (+51.8%) |
| c2 | <span style="color:#d1242f">🔴 173.0 / 28.86 (-27.3%)</span> → <span style="color:#d1242f">🔴 273.5 / 45.63 (+15.0%)</span> | <span style="color:#d1242f">🔴 28.6 / 4.78 (-26.1%)</span> → <span style="color:#d1242f">🔴 45.3 / 7.56 (+16.9%)</span> | <span style="color:#d1242f">🔴 20.4 / 3.40 (-24.4%)</span> → <span style="color:#d1242f">🔴 32.3 / 5.38 (+19.5%)</span> | 70.9 / 11.83 (-12.3%) → 112.1 / 18.71 (+38.7%) |
| c3 | <span style="color:#d1242f">🔴 196.5 / 32.79 (-17.4%)</span> → <span style="color:#d1242f">🔴 318.8 / 53.19 (+34.0%)</span> | N/A (occluded) → N/A (occluded) | <span style="color:#d1242f">🔴 21.1 / 3.53 (-21.7%)</span> → <span style="color:#d1242f">🔴 34.3 / 5.72 (+27.0%)</span> | N/A (occluded) → N/A (occluded) |
| c4 | <span style="color:#d1242f">🔴 202.8 / 33.84 (-14.8%)</span> → <span style="color:#d1242f">🔴 326.1 / 54.41 (+37.1%)</span> | <span style="color:#d1242f">🔴 29.7 / 4.95 (-23.4%)</span> → <span style="color:#d1242f">🔴 47.7 / 7.97 (+23.2%)</span> | <span style="color:#d1242f">🔴 21.5 / 3.58 (-20.5%)</span> → <span style="color:#d1242f">🔴 34.5 / 5.76 (+27.9%)</span> | 70.8 / 11.81 (-12.4%) → 113.8 / 18.99 (+40.8%) |
| c5 | <span style="color:#d1242f">🔴 209.8 / 35.00 (-11.8%)</span> → <span style="color:#d1242f">🔴 326.8 / 54.52 (+37.4%)</span> | <span style="color:#d1242f">🔴 29.7 / 4.95 (-23.4%)</span> → <span style="color:#d1242f">🔴 46.3 / 7.72 (+19.4%)</span> | <span style="color:#d1242f">🔴 23.8 / 3.98 (-11.7%)</span> → <span style="color:#d1242f">🔴 37.1 / 6.19 (+37.5%)</span> | 75.5 / 12.59 (-6.6%) → 117.6 / 19.62 (+45.4%) |
| c6 | <span style="color:#d1242f">🔴 187.8 / 31.33 (-21.1%)</span> → <span style="color:#d1242f">🔴 291.4 / 48.61 (+22.5%)</span> | <span style="color:#d1242f">🔴 28.6 / 4.78 (-26.1%)</span> → <span style="color:#d1242f">🔴 44.4 / 7.41 (+14.6%)</span> | <span style="color:#d1242f">🔴 22.8 / 3.81 (-15.4%)</span> → <span style="color:#d1242f">🔴 35.4 / 5.91 (+31.3%)</span> | 59.1 / 9.86 (-26.9%) → 91.7 / 15.29 (+13.4%) |

## Frames still outside tolerance and suggested follow-up

Ranked by the maximum "absolute deviation / tolerance for that metric". This measures deviation and carries no aesthetic score. Thin-blade results are particularly sensitive to annotation error and viewing angle.

| Frame | Metrics still outside tolerance | Recommendation |
|---|---|---|
| c5 | Head width +7.6%; Weapon length +37.4%; Hub +19.4%; Blade thickness +37.5% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| c4 | Head height +10.6%; Head width +13.4%; Weapon length +37.1%; Hub +23.2%; Blade thickness +27.9% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| c3 | Head height +7.1%; Head width +17.6%; Shoulder to hip -7.9%; Weapon length +34.0%; Blade thickness +27.0% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| c2 | Head height +8.9%; Head width +20.1%; Shoulder to hip +33.5%; Boot length -7.4%; Weapon length +15.0%; Hub +16.9%; Blade thickness +19.5% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| a5 | Head height +14.1%; Head width +18.5%; Shoulder to hip +35.8%; Boot length +10.5% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| t4 | Shoulder to hip +21.1%; Weapon length +29.6%; Hub -9.4%; Blade thickness +14.7% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| b5 | Head height +7.1%; Shoulder to hip +12.4%; Boot length +12.7%; Hub +29.3% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| t3 | Head width +5.9%; Shoulder to hip +7.3%; Weapon length +28.1%; Hub -8.0% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| a6 | Head height +9.8%; Head width +16.8%; Shoulder to hip +21.8%; Boot length +9.0%; Blade thickness +42.8% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| a1 | Head height +15.9%; Head width +5.9%; Shoulder to hip +22.1%; Weapon length +12.1%; Hub +14.9%; Blade thickness +24.6% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| a2 | Shoulder to hip +8.8%; Boot length -19.1%; Hub -24.2% | The hand obscures the head and the scale is provisional. Check against an unobscured head or adjacent pose before deciding whether to regenerate the character and weapon. |
| c6 | Head height +10.6%; Head width +3.4%; Shoulder to hip +13.4%; Weapon length +22.5%; Hub +14.6%; Blade thickness +31.3% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| t2 | Shoulder to hip +9.1%; Boot length +24.1%; Weapon length -10.8%; Hub -13.6% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| a3 | Head height +6.2%; Head width +11.8%; Shoulder to hip +17.6%; Boot length +11.9%; Hub +13.4%; Blade thickness +10.7% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| a4 | Head height +7.1%; Head width +10.9%; Shoulder to hip +18.8%; Boot length +6.9%; Hub +12.5%; Blade thickness +21.1% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| b2 | Head height +10.6%; Shoulder to hip +15.5%; Boot length +18.2%; Hub +10.2%; Blade thickness +26.4% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| b6 | Head height +9.8%; Head width +5.9%; Shoulder to hip +16.3%; Boot length +11.0%; Blade thickness +14.4% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| b4 | Shoulder to hip +12.7%; Boot length +14.8%; Blade thickness +22.0% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |
| b3 | Boot length +8.6%; Hub +10.1%; Blade thickness -12.3% | The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them. |

## Five worst frames

- **c5**: Head width +7.6%; Weapon length +37.4%; Hub +19.4%; Blade thickness +37.5%. The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them.
- **c4**: Head height +10.6%; Head width +13.4%; Weapon length +37.1%; Hub +23.2%; Blade thickness +27.9%. The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them.
- **c3**: Head height +7.1%; Head width +17.6%; Shoulder to hip -7.9%; Weapon length +34.0%; Blade thickness +27.0%. The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them.
- **c2**: Head height +8.9%; Head width +20.1%; Shoulder to hip +33.5%; Boot length -7.4%; Weapon length +15.0%; Hub +16.9%; Blade thickness +19.5%. The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them.
- **a5**: Head height +14.1%; Head width +18.5%; Shoulder to hip +35.8%; Boot length +10.5%. The projected body/silhouette exceeds nominal tolerance. Check the pose and landmarks first. If the proportions are distorted, regenerate this frame. Uniform whole-frame scaling cannot correct them.

## Overall results and validation

- Across 19 frames, maximum residual after head-template normalization was 1.57%, meeting the ±2% numerical target. Occlusion makes a2 provisional. Template agreement does not verify its hidden head. Independent head height and width still differ, so actual head sizes are not all confirmed within ±2%.
- 19/19 frames still exceed at least one measured tolerance. Uniform whole-frame scaling corrects overall size, leaving internal body and weapon proportions unchanged. The weapon received no independent reshaping.
- Self-checks covered NCC at a known position, connected components with overlapping x ranges, selection of 19 frames, cyan retention, single-scalar affine transforms and reopened output. Input SHA256 hashes matched before and after.
- `consistency-sheet.png` groups actions in four rows, with idle first in each row. All frames use the same 120px density. Overlays mark the 120px standing line, crown, soles and template box.
- `consistency-weapon.png` uses manual masks to isolate visible weapons and exclude hands, without rotating or filling the art. Visible hubs align by center. For a5/a6/c3, O* marks approximate receiver-based positions unsuitable for precise center comparisons. Normal exports omit these diagnostic masks.
- Visual check: open both PNGs after generating them. Append review notes to the end of this report if needed. Rerunning overwrites the notes.

### Component extraction

| Row | Main components | Cyan pixels kept | Cyan pixels lost to keying |
|---|---:|---:|---:|
| a | 6 | 1931 | 0 |
| b | 6 | 1399 | 0 |
| t | 4 | 2109 | 0 |
| c | 6 | 2477 | 0 |

### Input verification

- `assets/characters/elias_final/source/final_combo/rows/raw/combo_a_c2.png`: `48d70944b6cf750229a80379bf8807d13e6cf829369138c120e90492ebaa6cf6`
- `assets/characters/elias_final/source/final_combo/rows/raw/combo_b_c2.png`: `d48e8c43109a7277a60b9d1d9b85de15946ce7ebb5a05ef1356f85d88efcbabd`
- `assets/characters/elias_final/source/final_combo/rows/raw/combo_t_c2.png`: `a3bd7e260224ccff1d6a12f127893bd14bfebf39f36262a81b8b29888fc89ab7`
- `assets/characters/elias_final/source/final_combo/rows/raw/combo_c_c2.png`: `15792091ac25e9239b93c6480baab8f6cc7b7967d9196659f244e8ca6cb85bc9`
- `assets/characters/elias_final/design/identity/key_A_cut.png`: `6a335db1de72024a737b09ab67b5fdded41c94b3bb7a3d320301509444993f0e`
- `assets/characters/elias_final/design/keys/S2_arc_cutter.png`: `71840d0bb7d4b53441a04a2bb711a008ed868b96de45d4b842dc9edc3df1c9eb`
- `assets/characters/elias_final/source/scale_final_v3.json`: `bae50b0ea133f5af3c11ce18b723b80997094fdb76c6913b18cc6834ec46010c`
- `game/assets/characters/elias/manifest.json`: `26837a19086a14c78092f367961d0f673ad5a707c5a1efc935bcfb1e337621dd`
- `game/assets/characters/elias/sprites/char_elias_idle_armed.png`: `d5d457e0ed39b909607f06874b8911225364146ca302946b411d8e6a7a4a1550`
- `game/assets/characters/elias/sprites/char_elias_stow.png`: `aa97f1b7542ec45a72667bdedd1574c82e27c7c21423d7041857060530d97f9b`
