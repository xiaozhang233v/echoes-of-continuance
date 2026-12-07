# fix18 fall and run preview — 2026-11-15

Offline preview only. No game changes or confirmation of game feel.

## Falling

Remove F1/F2. jump_fall / jump_fall_long and the double jump after R1–R8 and D5 all use fix17 ja1 with unchanged PNG bytes. jump_fall retains 14 ticks, jump_fall_long 6. Both use hold_last without looping.
- pose_origin raw lift=25.751525943, final pose cap=12 px, landing_cap_applied=true.
- L3 registered hip is 90.4032323794. Applying the cap directly puts the ja1 hip at 104.1547583223, a 13.7515 px change exceeding 1.5 and triggering a six-tick baked ramp.
- Under the fix15 seven-interval method, the first six tick lifts are 23.787022, 21.822519, 19.858015, 17.893511, 15.929007, 13.964504, then hold 12. The hip changes 1.964504 px per ramp tick, reducing the jump but still exceeding 1.5 px. Rounded baked pixel steps are 2 px.

| Landing sole drop (art px) | fix17 | fix18 |
|---|---:|---:|
| Single jump | 23 | 23 |
| Double jump | 13 | 13 |

Measure the lowest opaque pixel from the last airborne frame to the first grounded frame, including physical height, pivot and lift rounding. Original ja1/F2 soles both sit at y157 with final lift 12, so the drop does not decrease further.
Single jump uses the fix17 timeline and physics. Since fix17 has no double-jump timeline, use fix16 60Hz Euler with current physics, entering double jump on the tick after the first apex. R1–R8 take 18 ticks, then D5 until vy>=100. The FIX17 column uses the fix17 fall sequence on the same trajectory as NEW, without substituting old fix15 physics for the current game.

## Run

Sources: final_run/derived/run48/frame-0.png through frame-47.png (1000×800). Use original pix_rows.down / pixel sampling and final_air/pal_v6.png via detail_compare._area. This run pipeline has no tone_correct step and received no additional color changes. Resampling all 48 original frames matches current game RGBA pixel for pixel.
- Source pixel density 3.897751937984. Use original sampled-frame to game-canvas offsets without recalculating anchor/lift.
- Crown y is the first alpha row. x is the centroid of all opaque pixels in the first 16 rows starting there, exactly reproducing the specified original range.
- Smoothing amplitude: fit original y with a constant and first/second periodic Fourier components. Take half of the smoothed half peak-to-peak amplitude, capped at 1.5.
- Target y(t)=26.854167+1.138754 cos(4πt/48), x=120.441583. Footsteps 0/24 coincide with maximum downward displacement.
- For y use warp_body in final_combo/head_path.py. For x reuse compose_combo.affine to shear the same leg segment horizontally while shifting the upper body by integer pixels. Source hip line 510, fixed line 565. Protect hanging arms through the existing upper_body_polygons mechanism. Source RGBA is identical at and below 565. No shifting finished pixels or new sampling/deformation algorithm.
- Acceptance: maximum y target error 0.440565 ≤0.5 px; x range 0.664256 ≤1 px; adjacent y 1.000000 and x 0.657710 ≤1 px including the loop seam.
- Original soles and fixed lower regions match pixel for pixel at source resolution and on the final 228×135 canvas.

## Files and validation

- jump_compare / dj_compare / run_compare pair NOW current game strips and NEW at normal speed and _slow4. Run stays in place for 96 ticks (two loops), with a fixed line at mean crown height. NOW single jump uses the saved fix17 current-game timeline; double-jump columns share one current-physics input scenario.
- Sample GIFs every 2 ticks with alternating 30/40ms durations and an extra 500ms on the final frame. slow4 multiplies all durations by 4. The specified 35ms average is not exact 60Hz playback. Decode every GIF frame to validate RGB hashes and timing.
- frames/ contains all 10 original fix17 PNGs, 48 NEW run frames and baked ja1 variants. source/ holds 48 corrected originals and review/ covers all ticks. run-head-path.png and run-head.json retain curves and per-frame measurements.
- Inventories and SHA256 match for 2837 game/ files and 7440 existing game+source files. All 10 fix17 frames retain their bytes. Outside falling, clip timing is unchanged. Run remains 48 frames at 1 tick each with events 0/24. Branch and HEAD are unchanged.
- This pass leaves fix17 brightness as recorded. The six frames outside ±4 remain unresolved.

Recheck from repository root:

```powershell
& output/tools/sprite-gen/.venv/Scripts/python.exe -B assets/characters/elias_final/source/final_move/fix18/build_fix18.py --check
```

## Frame inspection

Opened and inspected every cell on all 37 final offline pages with local `view_image`. No browser or computer-use.

- Run: the primary reviewer checked `run-001, 009, 017, 025, 033, 041, 049, 057, 065, 073, 081, 089.png`, covering 96 ticks and two loops. Crown height oscillates regularly around the fixed red line; the abrupt 28→29 dip is gone. Legs, gloves, shoulder/waist attachment and rear weapon stay continuous. Dark trouser seams from the common protection rectangle on frames 17/19 are gone. Feet keep their original contact points, also verified pixel by pixel. Some original in-betweens retain softened details; none was redrawn.
- Single jump: a read-only reviewer checked `jump-001, 009, 017, 025, 033, 041, 049, 057, 065, 073.png`, ticks 1–74. NEW uses the six-tick ja1 transition on 40–45 and holds ja1 on 46–56. j6 starts at 57, jl is 59–60, jl2 is 61–62 and idle returns at 63. Hair, scarf, back weapon, hands, knees and boots remain intact. ja1→j6 and jl2→idle still change poses discretely, with no new disconnected limbs or layer misalignment observed.
- Double jump: a second read-only reviewer checked `dj-001, 009, 017, 025, 033, 041, 049, 057, 065, 073, 081, 089, 097, 105, 113.png`, ticks 1–119. After running takeoff R1–R8 occupy 57–74, D5 75–78 and NEW ja1 79–101. Landing is 102–107 and standing starts at 108. Rolling head, scarf, hands and feet stay unclipped. The arms-out F1/F2 did not return and no new stitching errors were seen.
- The primary reviewer also opened source art, key fall/roll pages and `run-head-path.png` to verify image scale and curve labels.

The observations above come from offline frame inspection. Game feel remains unverified. Landing sole drops are still 23px for single and 13px for double jump, matching fix17 on the same trajectories.


Offline numerical, pixel, preview and visual checks only. No interactive playtest or confirmation of feel.
