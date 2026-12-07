# Back-mounted weapon placement, second pass — 2026-11-04

All 15/15 frames passed the required checks in this pass. Only st1, st2 and st3 needed small adjustments to the task table. The other 12 retain their specified coordinates. Every frame uses the original 13×18 `back_tool_pixel.png` with 149 opaque pixels, angle 0°, scale 1, behind the body.

## Fixed positions and adjustments

The top-level `back_tool_positions` in `back_track.json` gives top-left weapon coordinates on the 200×175 frame canvas at the 120 px character scale. Edit the table directly. Regeneration preserves it without a placement formula or search.

| Frame | Requested position | Final position | Adjustment Δ(x,y) | Body overlap | Lower-half overlap | Visible/149 | Visible fraction |
|---|---|---|---|---:|---:|---:|---:|
| rs1 | (88,49) | (88,49) | None | 46 | 39 | 103/149 | 69.1% |
| rs2 | (88,53) | (88,53) | None | 54 | 47 | 95/149 | 63.8% |
| rs3 | (90,57) | (90,57) | None | 66 | 56 | 83/149 | 55.7% |
| st1 | (76,58) | (78,58) | (+2,0) | 39 | 26 | 110/149 | 73.8% |
| st2 | (79,54) | (80,55) | (+1,+1) | 37 | 30 | 112/149 | 75.2% |
| st3 | (82,55) | (83,56) | (+1,+1) | 44 | 31 | 105/149 | 70.5% |
| j1 | (101,69) | (101,69) | None | 37 | 37 | 112/149 | 75.2% |
| j2 | (94,51) | (94,51) | None | 28 | 28 | 121/149 | 81.2% |
| j3 | (94,63) | (94,63) | None | 38 | 37 | 111/149 | 74.5% |
| j4 | (84,70) | (84,70) | None | 40 | 40 | 109/149 | 73.2% |
| j5 | (86,56) | (86,56) | None | 49 | 40 | 100/149 | 67.1% |
| j6 | (102,72) | (102,72) | None | 38 | 38 | 111/149 | 74.5% |
| d1 | (98,80) | (98,80) | None | 128 | 58 | 21/149 | 14.1% |
| d2 | (94,46) | (94,46) | None | 48 | 42 | 101/149 | 67.8% |
| d3 | (94,63) | (94,63) | None | 37 | 35 | 112/149 | 75.2% |

At the original positions, st1/st2/st3 exposed 3/2/2 pixels of the cut end. Only these three frames were searched within ±2 px per axis. The shortest Euclidean displacements satisfying the retained assertions were st1 (+2,0), st2 (+1,+1) and st3 (+1,+1). Each final position exposes 0 cut-end pixels. The fixed table includes these adjustments.

## Assertion results

| Check | Result |
|---|---|
| Original tool, visible tool and whole composite each form one component | 15/15 passed. Each forms one 8-connected component |
| Body covers cut end | 15/15 passed. The 6 end pixels in the last two source rows are hidden |
| Body overlap at least 6 px | 15/15 passed. Minimum 28 px |
| Lower-half overlap at least 6 px | 15/15 passed. Minimum 26 px |
| Tool unclipped and original pixels unchanged | 15/15 passed. Every frame uses the same 149-pixel tool and all exposed RGBA pixels match |
| Body pixels, pose, tone and alpha unchanged | 15/15 body SHA256 hashes match the start of this pass. The tool covers no body pixels |
| Original body sampling, head calibration, landing and airborne pose checks | All passed during normal generation |
| Original tone_correct.py acceptance checks | Passed. Across 15 frames and five material classes, 0 P10/median deviations >4 |
| Saved frames reproducible | --check-back exited 0. All 15/15 PNGs, position metadata, visibility records and body hashes matched |
| Six GIFs decoded and timed | All passed per-tick RGB checks. Timing, trajectories and motion parameters match the previous version. Slow playback lasts exactly 4 times as long |

As requested, "at least half visible" is now a reported measurement rather than a failure or assertion. Only d1 falls to 21/149 (14.1%) due to the raised scarf. Its visible pixels remain connected and its cut end fully hidden. j1 shows 112/149 (75.2%). All other mandatory assertions retain their thresholds.

## Image inspection and outputs

Inspected the five acceptance PNGs: `back-tool-compare.png`, `jump-backtool-strip.png`, `move-sheet.png`, `detail-compare.png` and `hair-compare.png`. The overview includes all 15 new frames. The first two align by existing head-window centers, replacing shoulder-armor alignment. Neither shows a FAIL marker.

Visual check: the tool bottoms in st1–3 now disappear behind the back, closing the previous gap. The body also covers the lower ends in j2/d2. The visible part in j5 forms one piece. Only a short portion shows on d1, within the scarf occlusion explicitly allowed this pass. No silhouette change from rotated resampling was observed.

Decoded all six GIFs and inspected a 12-sample contact sheet for each. The existing validation function checked pixels and duration on every tick. These are decoded-frame observations. Real-time playback smoothness was not assessed from stills.

| GIF | Decoded frames | Ticks checked | Total duration |
|---|---:|---:|---:|
| run_stop_preview.gif | 59 | 88 | 1470 ms |
| run_stop_preview_slow4.gif | 59 | 88 | 5880 ms |
| jump_preview.gif | 41 | 71 | 1180 ms |
| jump_preview_slow4.gif | 41 | 71 | 4720 ms |
| double_jump_preview.gif | 57 | 88 | 1470 ms |
| double_jump_preview_slow4.gif | 57 | 88 | 5880 ms |

Updated all `pixel/*.png` (15 frames) and the images/GIFs above. The original preview script also updated four auxiliary motion check images and `preview-timing.json`. The original detail script updated `v4/detail-final.json`. `hair_sheets()` rebuilt the hair comparison. The hair mask check image retained its content.

## Implementation scope and verification

Only `compose_move.py` changed. Removed shoulder-armor centroid placement, the grip formula, weapon rotation and 8× rotation sampling, old `manual_override`, old attachment snapshot/derived grip fields, and the previous diagnostic output bypass. The original body pipeline still uses its head-template calibration and sampling. No new rules, framework or scripts.

`tone_correct.py` and other tone scripts were unchanged. Only the existing standard tone check and `hair_sheets()` were called. The original tone report and acceptance data were preserved.

Reproduce generation and core checks from the repository root:

```powershell
$py = 'output/tools/sprite-gen/.venv/Scripts/python.exe'
$move = 'assets/characters/elias_final/source/final_move'
& $py -B "$move/compose_move.py"
& $py -B "$move/compose_move.py" --check-back
& $py -B "$move/detail_compare.py" --final
& $py -B -c "import sys; sys.path.insert(0,'$move'); import tone_correct; tone_correct.hair_sheets()"
& $py -B "$move/make_move_previews.py"
& $py -B "$move/tone_correct.py"
& $py -B -c "import sys; sys.path.insert(0,'$move'); import tone_report; print(tone_report.verify_previews())"
```

Scope check: froze SHA256 for 9,510 files at startup. Changes were confined to code, configuration and generated outputs for this pass in `final_move/`. Both contents and file sets in `game/`, `out_final_bh120/`, `final_combo/` and `tone-attacks/` stayed fixed.

Branch remained `fix/slice-review-2026-11-03` at HEAD `878bdf9c106611082a82567e1aa2b0bca1edb4b3`. No commit, push or branch switch. All work was offline with no image generation service.
