# Falling materials and sinking preview — fix15

**Acceptance passed.**

Offline preview only. No game execution, integration or confirmation of feel. No network, new original art, browser, computer-use, commits, pushes or branch switches. This pass writes only to fix15/.

## Scope and method

Starting from fix14/build_fix14.py, correct only the F1/F2 material masks, restore the original fix13 idle reference and continue sinking interpolation through F2. Reuse saved body-pixel inputs, tone_correct.correct, weapon composition and per-tick/GIF outputs without resampling, redrawing poses or introducing a new pipeline.

First find the HSV saturation boundary from L4/L5 dark clothing/leather colors after removing the visible weapon: maximum for dark clothing 0.236559140, minimum for leather 0.258064516, midpoint 0.247311828. Low-saturation gray-brown/olive counts as dark clothing, more saturated orange-brown as leather. Use source and pixel-coordinate views to correct sleeves, jacket, trousers, belt/cross-body strap/leg-wrap polygons frame by frame. Freeze the masks before recoloring. material-masks.json stores polygons, color distributions and thresholds.

Some workwear highlights were classified as light fabric, skin neighborhood or unclassified. The corresponding polygons restore them to dark clothing. Exclude transparency, outline, cyan and hair from polygon edits. Keep existing proxy classes elsewhere: light shoulder/knee armor can still appear as light fabric, skin or unclassified. No new armor material was introduced. material-overlay.png shows L4, F1 and F2 materials at 6× nearest-neighbor, with the legend below.

L4/L5 determine only classification thresholds and acceptance ratios. The color target remains tone.idle_reference(). Temporary materials/head_box overrides affect only F1/F2. Idle uses the original functions. tone-reference.json and source/reference-idle*.png store the actual references and statistics.

## Material pixel counts (masks frozen before recoloring)

| Material / overlay color | L4 | F1 before | F1 after | F2 before | F2 after |
|---|---:|---:|---:|---:|---:|
| Dark clothing / Blue | 620 | 86 | 622 | 109 | 635 |
| Brown belt and leg wraps / Orange | 739 | 854 | 607 | 847 | 598 |
| Boots / Purple | 201 | 117 | 110 | 137 | 116 |
| Light scarf fabric / Yellow | 307 | 406 | 233 | 404 | 237 |
| Skin / Pink | 360 | 297 | 261 | 285 | 256 |
| Warm brown hair / Brown | 151 | 149 | 149 | 125 | 125 |
| Neutral gray hair strands / Gray | 10 | 3 | 3 | 1 | 1 |

| Frame | Dark clothing/leather | Difference from L4 | Requirement |
|---|---:|---:|---|
| F1 | 1.024711697 | +22.139% | ±30% |
| F2 | 1.061872910 | +26.568% | ±30% |

L4 dark clothing/leather=620/739=0.838971583. Compare the ratio of the two pixel counts.

## Brightness table

| Frame | Mean before | Mean after | Before <90 | After <90 |
|---|---:|---:|---:|---:|
| L3 | 87.540801 | 87.540801 | 0.653074 | 0.653074 |
| L4 | 89.251585 | 89.251585 | 0.640343 | 0.640343 |
| L5 | 90.009126 | 90.009126 | 0.640936 | 0.640936 |
| F1 | 99.486946 | 87.818577 | 0.554766 | 0.644112 |
| F2 | 98.315646 | 87.351986 | 0.558446 | 0.643288 |
| j6 | 82.180680 | 82.180680 | 0.699322 | 0.699322 |

Measure all visible alpha>0 pixels, including the back weapon, with Y=0.299R+0.587G+0.114B. Target mean 85–92 and Y<90 fraction 0.61–0.67. The color function and palette are unchanged, without global darkening.

| Material | Original idle mean | F1 after | F2 after |
|---|---:|---:|---:|
| Dark clothing | 55.142 | 55.071 | 55.100 |
| Brown belt and leg wraps | 65.241 | 63.729 | 65.613 |
| Boots | 63.599 | 61.806 | 61.548 |
| Light scarf fabric | 172.255 | 172.148 | 172.123 |
| Skin | 164.607 | 174.195 | 169.909 |
| Warm brown hair | 48.866 | 48.303 | 47.712 |
| Neutral gray hair strands | 71.735 | 67.755 | 71.213 |

Original discrete palette mapping errors remain. tone-reference.json stores full P10/median/P90/mean errors; whole-frame brightness is checked separately.

## Per-tick lift and hip offset

d=F2 raw lift−12=9.216804461. F1 tick i has lift=20.964129856−d×i/7 (i=1…6), and F2 holds at 12. From final L3/D5 tick to first F2 tick there are seven intervals, each lowering the continuous hip position by 1.316686352 px. Single and double jumps share this table. F1 remains 6 ticks and jump_fall 12 total. Physical height, speed and timing are unchanged.

Continuous offset=hip_art_y−lift−90.40323237942081, positive downward. Retain the pre-sampling hip definition. Raster offset uses original round(height+lift) and is reported only, without a failure test.

| Action | tick | Frame | lift / px | Continuous hip offset / px | Continuous per-tick change / px | Raster offset / px | Raster per-tick change / px |
|---|---:|---|---:|---:|---:|---:|---:|
| Single jump | 28 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | -0.151479654 | 0.000000000 |
| Single jump | 29 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | 0.160787707 | 0.312267361 |
| Single jump | 30 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | 0.122676596 | -0.038111111 |
| Single jump | 31 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | -0.265812987 | -0.388489583 |
| Single jump | 32 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | -0.004681043 | 0.261131944 |
| Single jump | 33 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | -0.093927571 | -0.089246528 |
| Single jump | 34 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | 0.466447429 | 0.560375000 |
| Single jump | 35 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | -0.323556043 | -0.790003472 |
| Single jump | 36 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | -0.463937987 | -0.140381944 |
| Single jump | 37 | L3 | 30.155353679 | 0.000000000 | 0.000000000 | 0.045301596 | 0.509239583 |
| Single jump | 38 | F1 | 19.647443505 | 1.316686352 | 1.316686352 | 1.012938884 | 0.967637288 |
| Single jump | 39 | F1 | 18.330757153 | 2.633372703 | 1.316686352 | 2.471043051 | 1.458104167 |
| Single jump | 40 | F1 | 17.014070802 | 3.950059055 | 1.316686352 | 4.228390273 | 1.757347222 |
| Single jump | 41 | F1 | 15.697384450 | 5.266745406 | 1.316686352 | 5.284980551 | 1.056590278 |
| Single jump | 42 | F1 | 14.380698099 | 6.583431758 | 1.316686352 | 6.640813884 | 1.355833333 |
| Single jump | 43 | F1 | 13.064011747 | 7.900118109 | 1.316686352 | 8.295890273 | 1.655076389 |
| Single jump | 44 | F2 | 12.000000000 | 9.216804461 | 1.316686352 | 9.502884322 | 1.206994049 |
| Single jump | 45 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 8.756446822 | -0.746437500 |
| Single jump | 46 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.309252377 | 0.552805556 |
| Single jump | 47 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.161300988 | -0.147951389 |
| Single jump | 48 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.312592655 | 0.151291667 |
| Single jump | 49 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 8.763127377 | -0.549465278 |
| Single jump | 50 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.512905155 | 0.749777778 |
| Single jump | 51 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.561925988 | 0.049020833 |
| Single jump | 52 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 8.910189877 | -0.651736111 |
| Double jump | 52 | D5 | 30.582468334 | 0.000000000 | 0.000000000 | -0.421868471 | 0.000000000 |
| Double jump | 53 | D5 | 30.582468334 | 0.000000000 | 0.000000000 | 0.291187084 | 0.713055556 |
| Double jump | 54 | D5 | 30.582468334 | 0.000000000 | 0.000000000 | -0.346135832 | -0.637322917 |
| Double jump | 55 | F1 | 19.647443505 | 1.316686352 | 1.316686352 | 1.047824301 | 1.393960133 |
| Double jump | 56 | F1 | 18.330757153 | 2.633372703 | 1.316686352 | 2.359365968 | 1.311541667 |
| Double jump | 57 | F1 | 17.014070802 | 3.950059055 | 1.316686352 | 3.970150690 | 1.610784722 |
| Double jump | 58 | F1 | 15.697384450 | 5.266745406 | 1.316686352 | 4.880178468 | 0.910027778 |
| Double jump | 59 | F1 | 14.380698099 | 6.583431758 | 1.316686352 | 6.089449301 | 1.209270833 |
| Double jump | 60 | F1 | 13.064011747 | 7.900118109 | 1.316686352 | 7.597963190 | 1.508513889 |
| Double jump | 61 | F2 | 12.000000000 | 9.216804461 | 1.316686352 | 9.658394738 | 2.060431549 |
| Double jump | 62 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 8.765394738 | -0.893000000 |
| Double jump | 63 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.171637794 | 0.406243056 |
| Double jump | 64 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 8.877123905 | -0.294513889 |
| Double jump | 65 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 8.881853072 | 0.004729167 |
| Double jump | 66 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.185825294 | 0.303972222 |
| Double jump | 67 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 8.789040572 | -0.396784722 |
| Double jump | 68 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.691498905 | 0.902458333 |
| Double jump | 69 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 8.893200294 | -0.798298611 |
| Double jump | 70 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.394144738 | 0.500944444 |
| Double jump | 71 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.194332238 | -0.199812500 |
| Double jump | 72 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.293762794 | 0.099430556 |
| Double jump | 73 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.692436405 | 0.398673611 |
| Double jump | 74 | F2 | 12.000000000 | 9.216804461 | 0.000000000 | 9.390353072 | -0.302083333 |

Single jump: maximum continuous step 1.316686352 px; maximum raster step 1.757347222 px.


Double jump: maximum continuous step 1.316686352 px; maximum raster step 2.060431549 px.

jump_fall.png bakes −round(lift) into each of 12 transparent strip cells per the original export rule. Its rounding order can differ by 1 px from GIF round(height+lift).

## Landing and frame review

| Action | tick | fix14 sole drop / px | fix15 sole drop / px |
|---|---|---:|---:|
| Single jump | [52, 53] | 21 | 21 |
| Double jump | [74, 75] | 15 | 15 |

The drop uses the original world sole position and includes physical descent. F2/landing timing is unchanged.

Opened all 6 single-jump per-tick sheets locally (001–012, 013–024, 025–036, 037–048, 049–060, 061–069), covering ticks 1–69. Also opened each original F1/F2 crop, both pixel-coordinate grids, the pre-correction material image and final fall-sheet.png, material-overlay.png and 12-cell jump_fall.png. An independent reviewer compared the material polygons with the originals.

- **Materials:** jacket and trousers are dark gray again. The curved chest strap, belt and leg wraps remain brown. F1/F2 no longer look like the all-brown workwear in fix14. Their tones match each other more closely, and the dark clothing reads more consistently beside L3/j6. Exposed arms, pale scarf, shoulder and knee armor remain visibly bright, and boot highlights still stand out. The whole image is not an exact match.
- **Mask boundaries:** initial checks found that part of the diagonal strap below the near knee armor fell into the trousers. Restored narrow leather polygons per frame from both originals. Final blue cloth and orange belt/wrap regions read separately. The original classes still label some light armor and boot highlights as skin or unclassified. Armor and skin masks were not extended to force the ratio.
- **Silhouette and weapon:** both arms, legs and fists are visible on F1/F2; the dark far fist still lacks detail. The back weapon stays by the rear head/scarf. No duplicate weapon, floating parts, new edge fragments, missing character frames or canvas/bottom clipping appeared in the single jump.
- **Single jump 37→38, L3→F1:** the tucked pose extends with lowered arms. The silhouette and scarf angle still change visibly. This pass did not change the poses.
- **Single jump 38–44, F1→F2:** six F1 ticks descend gradually before F2, spreading displacement across seven intervals. The near forearm and hand still switch discretely. Static sheets verify displacement and pose changes only; real-time appearance and control feel remain untested.
- **Single jump 52→53, F2→j6:** final F2 still has airborne feet before the next grounded crouch. The body contracts while the soles drop, so landing still looks abrupt. Sole drop remains 21 art px. j6→jl on 55→56 and jl→idle on 57→58 are also discernible pose changes.

An independent reviewer opened all 8 double-jump per-tick sheets (001–012, 013–024, 025–036, 037–048, 049–060, 061–072, 073–084, 085–091), covering ticks 1–91, plus final fall-sheet.png and material-overlay.png.

- **Double-jump descent:** F1 (55–60) lowers continuously into F2 (61), without a single-frame bounce in the static sequence. F2 (61–74) continues groundward. No missing character, detached limbs or clipping was observed.
- **Remaining double-jump issues:** R8 (49–51) → D5 (52–54) → F1 (55–60) still visibly switches from tucked to extended to legs down. F2 (74) → j6 (75, IDs per timing.json) still contracts sharply at landing. Sole drop remains 15 art px. Poses and timings were unchanged.
- **Texture differences:** dark thigh shapes on F1/F2 are flatter and less textured than L3. Brightness and material ratios pass, but local rendering still differs. Small pink skin patches on scarf/boots remain from the original classifier and also exist on L4. Individual mask pixels do not all correspond to the correct anatomical part.

All four GIFs were independently decoded frame by frame: normal and slow4 pixels matched, duration scaled by four and rendered positions matched timing.json. This was an offline static per-tick and data review without real-time playback, game execution or confirmation of feel.


## Integrity and reproduction

All 2837 game/ files and the set and SHA-256 of 5046 protected files match this pass in baseline.json, including all fix14 output. F1/F2 alpha, contours, pixel positions and visible weapon RGBA/placement are unchanged. The other 52 frames and all VFX are byte-identical copies. Branch and HEAD match initial-branch.txt / initial-head.txt and existing changes were preserved.

Per-frame GIF decoding confirmed unchanged NOW panels and RGB outside F1/F2 ticks, with all frame durations preserved. Normal/slow4 images match frame by frame and slow4 lasts four times as long. Rendered positions also match timing lift.

| File | Frame count | Duration / ms |
|---|---:|---:|
| jump_compare.gif | 69 | 1150 |
| jump_compare_slow4.gif | 69 | 4600 |
| dj_final.gif | 91 | 1520 |
| dj_final_slow4.gif | 91 | 6080 |

```powershell
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix15/build_fix15.py
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix15/build_fix15.py --check
```

acceptance-before.json records six fix14 failures; acceptance.json is the current result. --check verifies preservation, brightness, material ratios and continuous hip steps. baseline.json is not reset automatically. --report refreshes only the report.
