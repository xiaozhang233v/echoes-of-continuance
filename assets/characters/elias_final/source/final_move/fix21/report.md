# fix21: knee-pad visibility correction for the old run

Preview only, using task method 1: recolor bright pad pixels with adjacent trouser color from the same leg. Method 2 was unnecessary. No lower-leg translation, resampling or new poses.
Frame numbers follow zero-based filenames: run48_5 is index 5. Allowed indices 4–8 and 25–32. Actual edits: 5, 27, 28, 29.
Also hide frame 27: hiding only 28/29 leaves visible endpoints 27→30 separated by 16.415 px, still 5.472 per tick across 3 ticks. Hiding 27–29 reduces average endpoint displacement from 26→30 to 3.945 px/tick.
Changed RGB on 276 native art pixels. The other 44 frame files are byte-identical. Alpha, contours, leg seams and foot positions match in all 48 frames.

## Pad measurements and limits

Maximum adjacent visible pad-center displacement: **10.235493 → 4.910507 px/tick**. Adjacent pairs above 5 px fell from 4 to 0, including the 47→0 seam.
Positions are centroids of four-connected bright spots of at least 3 pixels, Y>145 and RGB range<75. Both passes use the same thresholds and selected landmarks. Recolor selection uses Y>110 to include beige edges without changing alpha.
The two curves label visually continuous pad branches. Bright spots alone cannot establish anatomical identity after legs overlap. Small but visible left-hand-side pads in fix18 frames 4/5 are included, correcting previous checker labels that marked them occluded.
Hidden-by-recolor and naturally occluded spots each get a null with their distinct labels. Intermediate coordinates are unknown. ≤5 px applies to adjacent visible spots only. Across a hidden interval, check endpoint distance divided by tick count without inferring per-tick motion of hidden knees. Runtime feel remains unverified.

| Branch | First visible frame | Consecutive frames (including loop) |
|---|---:|---:|
| 1 | 6 | 21 |
| 1 | 30 | 23 |
| 2 | 30 | 44 |

Each visible run lasts at least 3 frames: passed.

| Branch | Endpoints around hidden interval | Ticks apart | Endpoint distance/tick |
|---|---|---:|---:|
| 1 | 4→6 | 2 | 3.971524 |
| 1 | 26→30 | 4 | 3.945277 |
| 2 | 25→30 | 5 | 0.845711 |

## Position table for 48 frames (native art px)

| Frame | FIX18 branch 1 | NEW branch 1 | FIX18 branch 2 | NEW branch 2 |
|---:|---|---|---|---|
| 0 | (126.51, 95.55) | (126.51, 95.55) | (114.63, 102.11) | (114.63, 102.11) |
| 1 | (124.65, 96.35) | (124.65, 96.35) | (113.29, 103.79) | (113.29, 103.79) |
| 2 | (123.76, 96.04) | (123.76, 96.04) | (112.89, 104.22) | (112.89, 104.22) |
| 3 | (124.06, 95.65) | (124.06, 95.65) | (113.00, 105.00) | (113.00, 105.00) |
| 4 | (127.94, 94.06) | (127.94, 94.06) | (114.00, 103.90) | (114.00, 103.90) |
| 5 | (128.98, 93.75) | Hidden by recoloring | (116.20, 100.20) | (116.20, 100.20) |
| 6 | (129.85, 86.35) | (129.85, 86.35) | (113.79, 103.26) | (113.79, 103.26) |
| 7 | (129.50, 87.14) | (129.50, 87.14) | (112.75, 103.56) | (112.75, 103.56) |
| 8 | (130.00, 87.92) | (130.00, 87.92) | (112.63, 102.94) | (112.63, 102.94) |
| 9 | (129.63, 88.95) | (129.63, 88.95) | (111.40, 101.10) | (111.40, 101.10) |
| 10 | (131.18, 86.69) | (131.18, 86.69) | (108.46, 101.02) | (108.46, 101.02) |
| 11 | (132.00, 84.30) | (132.00, 84.30) | (105.34, 101.02) | (105.34, 101.02) |
| 12 | (132.04, 82.93) | (132.04, 82.93) | (101.91, 100.79) | (101.91, 100.79) |
| 13 | (131.38, 86.10) | (131.38, 86.10) | (101.34, 100.09) | (101.34, 100.09) |
| 14 | (130.07, 90.83) | (130.07, 90.83) | (100.09, 99.33) | (100.09, 99.33) |
| 15 | (129.27, 91.96) | (129.27, 91.96) | (99.73, 95.51) | (99.73, 95.51) |
| 16 | (127.93, 92.91) | (127.93, 92.91) | (100.34, 97.11) | (100.34, 97.11) |
| 17 | (126.76, 93.26) | (126.76, 93.26) | (101.14, 97.77) | (101.14, 97.77) |
| 18 | (125.84, 94.26) | (125.84, 94.26) | (102.00, 99.54) | (102.00, 99.54) |
| 19 | (125.69, 93.76) | (125.69, 93.76) | (103.61, 97.91) | (103.61, 97.91) |
| 20 | (125.72, 94.46) | (125.72, 94.46) | (104.67, 97.67) | (104.67, 97.67) |
| 21 | (125.84, 94.73) | (125.84, 94.73) | (106.04, 97.33) | (106.04, 97.33) |
| 22 | (125.70, 96.17) | (125.70, 96.17) | (107.92, 97.61) | (107.92, 97.61) |
| 23 | (126.18, 96.78) | (126.18, 96.78) | (110.55, 97.39) | (110.55, 97.39) |
| 24 | (125.00, 97.93) | (125.00, 97.93) | (111.45, 97.78) | (111.45, 97.78) |
| 25 | (124.25, 97.61) | (124.25, 97.61) | (112.93, 96.93) | (112.93, 96.93) |
| 26 | (122.28, 96.82) | (122.28, 96.82) | Occluded | Occluded |
| 27 | (120.62, 96.19) | Hidden by recoloring | Occluded | Occluded |
| 28 | (123.60, 89.80) | Hidden by recoloring | (120.80, 95.84) | Hidden by recoloring |
| 29 | (127.45, 86.62) | Hidden by recoloring | (120.77, 97.26) | Hidden by recoloring |
| 30 | (132.11, 84.48) | (132.11, 84.48) | (111.15, 100.77) | (111.15, 100.77) |
| 31 | (131.98, 85.58) | (131.98, 85.58) | (108.78, 101.04) | (108.78, 101.04) |
| 32 | (132.02, 86.74) | (132.02, 86.74) | (106.77, 101.28) | (106.77, 101.28) |
| 33 | (131.67, 88.31) | (131.67, 88.31) | (104.60, 101.70) | (104.60, 101.70) |
| 34 | (131.65, 86.67) | (131.65, 86.67) | (103.30, 101.51) | (103.30, 101.51) |
| 35 | (130.71, 85.04) | (130.71, 85.04) | (101.02, 101.05) | (101.02, 101.05) |
| 36 | (130.55, 83.45) | (130.55, 83.45) | (99.80, 100.82) | (99.80, 100.82) |
| 37 | (130.42, 86.64) | (130.42, 86.64) | (101.03, 100.05) | (101.03, 100.05) |
| 38 | (129.17, 91.09) | (129.17, 91.09) | (101.55, 100.26) | (101.55, 100.26) |
| 39 | (128.26, 92.86) | (128.26, 92.86) | (102.96, 98.57) | (102.96, 98.57) |
| 40 | (127.26, 92.14) | (127.26, 92.14) | (103.68, 97.23) | (103.68, 97.23) |
| 41 | (126.63, 93.29) | (126.63, 93.29) | (104.88, 98.04) | (104.88, 98.04) |
| 42 | (125.50, 93.65) | (125.50, 93.65) | (105.11, 97.89) | (105.11, 97.89) |
| 43 | (125.48, 93.78) | (125.48, 93.78) | (106.32, 98.68) | (106.32, 98.68) |
| 44 | (126.55, 93.35) | (126.55, 93.35) | (107.93, 98.82) | (107.93, 98.82) |
| 45 | (126.79, 93.81) | (126.79, 93.81) | (108.85, 99.81) | (108.85, 99.81) |
| 46 | (126.55, 94.87) | (126.55, 94.87) | (110.96, 101.24) | (110.96, 101.24) |
| 47 | (126.53, 95.36) | (126.53, 95.36) | (112.58, 101.71) | (112.58, 101.71) |

## Edits and preservation checks

| Frame | Branch | Method | Translation | Recolored pixels | Same-leg donor coordinates |
|---:|---:|---|---|---:|---|
| 5 | 1 | Visibility recoloring | (0,0) | 61 | [125, 87] |
| 27 | 1 | Visibility recoloring | (0,0) | 58 | [118, 88] |
| 28 | 1 | Visibility recoloring | (0,0) | 15 | [122, 90] |
| 28 | 2 | Visibility recoloring | (0,0) | 44 | [116, 104] |
| 29 | 1 | Visibility recoloring | (0,0) | 46 | [123, 81] |
| 29 | 2 | Visibility recoloring | (0,0) | 52 | [115, 106] |

edits.json records all manual polygons, individual pixel coordinates and donor RGBA. Overlapping selections are counted in order without double-counting.
- Compare unchanged frames file by file and edited frames by RGBA. Differences must lie inside the recorded pad polygons.
- All alpha is unchanged, without new holes, contour changes or broken legs. Head, torso, arms, weapon and support foot match fix18.
- All 2837 game/ files retain their starting inventory and SHA-256. All 5228 source/ files outside fix21 are likewise unchanged.
- Branch and HEAD match the start. No commits, pushes, branch switches, network, AI image generation, computer-use or browser.

## Outputs and reproduction

- run_compare.gif / run_compare_slow4.gif: NOW uses actual current game strips and NEW uses fix21. The 48-frame cycle repeats twice (96 ticks), sampling every 2 ticks with alternating 30/40 ms and an extra 500 ms on the final frame before looping. slow4 multiplies all durations by 4.
- run_ground.gif and additional run_ground_slow4.gif: identical columns. Ground scrolls left at 6.14 art px/tick, rounded to integers during rendering, without resetting between loops.
- run-knees.png: FIX18/NEW indices 2–9 and 24–33 at 4× nearest-neighbor. knee-track.png: FIX18/NEW x/y curves for both pads.
- frames/ contains 48 native-resolution PNGs. review/ has 48 full-character comparisons at 4×. GIFs were decoded frame by frame to verify RGB hashes, counts and timing.
- tracks.json stores positions, adjacent distances, visible runs and endpoints across hidden intervals. timing.json retains unchanged run timing and ground offsets.
- See visual-review.md for the visual checks recorded after opening this pass.

Run from assets/characters/elias_final/source/:
```powershell
& ../../../../output/tools/sprite-gen/.venv/Scripts/python.exe -B final_move/fix21/build_fix21.py
& ../../../../output/tools/sprite-gen/.venv/Scripts/python.exe -B final_move/fix21/build_fix21.py --check
```
