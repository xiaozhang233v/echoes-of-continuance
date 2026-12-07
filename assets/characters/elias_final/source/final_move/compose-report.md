# ???????? ? 2026-11-04

???? `CODEX_TASK_move-backtool-2026-11-04.md`???????????????????????????

- `back_tool_pixel.png` ??? `char_elias_idle.png` ? 0 ????????13?18??? 149 ??? RGBA ????????
- ???????? 120 px ???????????????????15 ?????????????????????????
- ?????????????????? 1 ????????? 6?74 px?????? 6?58 px???? `back_track.json` ? `back_tool_validation.json`?
- ??? `move-sheet.png`?`detail-compare.png`??? GIF ???????GIF ??????????`back_tool_gif_check.png` ????? GIF ????????
- `body/frames/`?`normalized/`?????? `game/` ??????? `back_tool.png`?`composed/` ??????????????????`v4/validate_final.py` ???????????
- ?????????? `compose_move.py`?`make_move_previews.py`?`detail_compare.py --final`??? sprite-gen Python?`-B`??

---

# Run start/stop and jump, fourth pass — 2026-11-04

Completed offline composition under `CODEX_TASK_move-compose-v4-2026-11-04.md`, writing only to `final_move/`. No network, generation or redraw of original art, changes to `game/`, commits, pushes or branch switches.

Archived 107 third-pass files in `round3/` first. All per-file SHA256 checks passed; see `round3/archive-sha256.json`. Each of the four active frame directories now holds 15 frames. The old f1–f4 and early residual d4 were removed from active output and retained in historical backups.

## Sources and outputs

| Frame | Source and pose indices |
|---|---|
| rs1–rs3 | body/raw/run_start_body_c1.png, 1–3 |
| st1–st3 | v3/raw/stop_small_body_c2.png, 1–3 |
| j1–j4, j6 | v3/raw/leap_arms_body_c1.png, 1–4, 6 |
| j5 | v4/raw/fall_fix_body_c1.png, 2 |
| d1–d3 | v4/raw/dj_push_body_c2.png, 2–4 |

Updated three normal GIFs, three `_slow4.gif` files, `move-sheet.png` and transition sheets. The pixel canvas is 200×175 with foot line y=158. The common 120 px art scale preserves tucked poses at their own height. Maximum head match error was 1.477%. Grounded head corrections were within 5 art pixels, with no local deformation of airborne poses.

## Detail comparison

Ran four methods: original `pix_rows.py` area sampling, area sampling after mild sharpening, sprite-gen kcentroid and kcentroid detail_bias. The latter two use the local `sprite_gen/frames/extract.py` implementation documented in `output/tools/sprite-gen/docs/pixel-unfake.md`. All use one palette and fixed alpha/cyan masks. Original area sampling reproduced the third pass byte for byte and final alpha matched across all four. See `v4/detail-methods.png` and raw metrics in `v4/detail-metrics.json`.

| Sample | Actual colors | Effective colors, third pass | Sharpening change only | Effective colors, final fourth pass | Final dark outline coverage |
|---|---:|---:|---:|---:|---:|
| idle0 | 31 | 25.64 | 25.64 | 25.64 | 98.01% |
| run5 | 31 | 25.09 | 25.09 | 25.09 | 100.00% |
| rs2 | 31 | 22.62 | 23.09 | 23.09 | 98.79% |
| st1 | 31 | 22.11 | 22.24 | 22.23 | 99.54% |
| j3 | 31 | 23.05 | 23.07 | 23.10 | 98.67% |

Effective color count is `2^Shannon entropy` of the color frequencies, without a subjective quality score. Dark outline coverage is the fraction of four-neighbor inner contour pixels below brightness 55. Cyan and highlights also interrupt the dark line. The final fourth pass includes weapon changes. Only the middle two columns isolate the sampling effect.

All five frames used 31 colors but differ in detail. Outer contours were already continuous. Internal shading differs most. Idle brightness P10/P50/P90 was 22.48/56.74/175.42. Original rs2/st1/j3 medians were 71.21/83.45/81.16. Clothing and shoulder armor in the new originals are brighter and flatter. The comparison JSON records pixel counts for the six bins `[0,45), [45,85), [85,125), [125,165), [165,205), [205,256)`.

Visual check: idle has richer edges and shading on the shoulder armor, belt, knees and boots. Run has fewer source pixels but clear dark internal divisions. New shoulder armor looks like a solid light shape. Fine belt and leg-wrap lines merge more easily. Mild sharpening clarifies the belt, wraps and boot edges slightly. Armor and fabric still lack the depth of idle. Both kcentroid modes reduce the face, scarf and armor to hard color blocks, add dark specks and reduce effective color count to about 19, moving farther from idle. Neither was selected.

| Sample | Original character dimensions or foreground | Intermediate correction scale | Source pixels per output pixel |
|---|---|---:|---:|
| idle | 496×1305 | — | 11.03 |
| run5 | Foreground 216×410, source cell 1000×800 | — | 3.90 |
| rs2 | 288×596 | 1.1130 | 5.39 |
| st1 | 380×620 | 1.0162 | 5.90 |
| j3 | 249×358 | 1.6370 | 3.66 |

j3 has the fewest pixels in the six-pose row. Enlarging cannot restore its detail. Run also has a sampling density of only 3.90, so resolution explains only part of the difference. Direct BOX reduction of the original body was compared with BICUBIC correction followed by BOX. Mean absolute RGB differences for rs2/st1/j3 were 2.93/4.01/3.85 (0–255), with alpha threshold differences at 26/40/23 pixels. Rounding dimensions and grid phase also affect this experiment, so the difference cannot all be attributed to blur. This pass keeps the head, foot line and attachment grids, improving detail through color treatment without changing shapes.

All 15 frames use **area_sharp**:

- RGB UnsharpMask: radius 1.2 source pixels, strength 65%, threshold=3.
- Local contrast: GaussianBlur radius 8 source pixels, `RGB + 0.12 × (RGB − local_mean)`.
- Original BOX area sampling and `final_air/pal_v6.png`, no dithering, fixed outline `(24,22,21)` and cyan glow `(120,236,255)`.
- Sample alpha/cyan separately from the unenhanced input, with coverage thresholds alpha>0.5 or cyan>0.2. The body uses a one-pixel outer stroke; the weapon keeps its inner stroke. Per-frame assertions confirm identical alpha before and after sharpening.

`detail-compare.png` shows idle, run, rs2, st1 and j3 side by side at exact 6× nearest-neighbor scale. Final metrics and SHA256 are in `v4/detail-final.json`. Improvement is limited. The process cannot recover detail absent from the originals.

## Weapon

All use the original `back_tool.png` with the third-pass SHA256, without redrawing or pose-specific scaling. The shared density conversion goes from 11.0251 to 5.9940 with art scale 1 in every frame. The rear-layer weapon undergoes only rigid translation and rotation. Final angles range from −26.00° to +35.00°, within ±35°.

Removed the hide fallback and the hidden field in active tracks. Attachment search uses the torso angle. The scarf and arm obscure the mount in j3/d3, requiring larger relative angle adjustments. Their visual attachment is still imperfect.

The idle baseline uses the visible weapon mask extracted from the original S1 art. On the source canvas it converts to 164 pixels under the same area rule, excluding added outline. Rounding the 60% threshold up gives 99. Across 15 frames the visible area is 100–111 pixels, **60.98%–67.68%**, with d1 lowest. Assertions on the original, pixel coverage and final exposed silhouette check for exactly one 8-connected component, contact with the body and the area threshold.

`v4/weapon-visibility-check.png` marks exposed areas in red. `back_track.json` records source, attachment point, angle and area. Contact includes body parts such as the scarf; in j3 the direct visual connection to the back is still weak.

## Previews and checks

Run start/stop matches pass three. Each start frame lasts 3 ticks, followed by one complete run loop and st1/st2/st3 at 3/2/2 ticks with 12 px of braking slide. Single jump: `j1 3, j2 2, j3 16, j4 9, j5 12, j6 5`.

Double jump: `j1 3, j2 2, j3 16, j4 2, d1 3, d2 3, d3 10, j4 6, j5 14, j6 5` with 12 idle ticks at each end. The task left the pre-double-jump j4 duration open. This version uses 2 ticks, applying the second impulse on tick 20 of the first flight, before the apex at tick 20.5.

| Preview | tick | Normal duration | 4× slow motion | Stored GIF frames |
|---|---:|---:|---:|---:|
| run_stop | 88 | 1470 ms | 5880 ms | 59 |
| jump | 71 | 1180 ms | 4720 ms | 41 |
| double_jump | 88 | 1470 ms | 5880 ms | 57 |

GIF encoding merges consecutive identical images, so stored frame count differs from tick count. Decoding by cumulative time confirmed every frame and exactly 4× slow motion. The single jump retains its 41-tick, 114 px parabola. The double jump has continuous height and the same gravity, with a second apex near 154.08 px. Required holds and landing time put the apex within d3, with descent already in progress for about the last 4 ticks. Specified durations were preserved.

Inspected the 6× comparison, motion overview, transition sheet, red weapon overlay and decoded keyframes from all six GIFs in `v4/gif-frame-check.png`. Continuous playback was not inspected: browser host access was unavailable and automatic approval rejected opening the GIF in Explorer with `Computer Use was not approved to use explorer`. Visual findings come from images and decoded frames.

## Three least natural frames

1. **d2:** tightly tucked d1 extends abruptly into a long diagonal. The rear leg kicks out far, leaving a sharp silhouette transition across 3 ticks.
2. **j6:** shoulders and center of mass drop noticeably from j5 into the low landing crouch. Pelvis translation and ground correction prevent floating but the original poses still differ.
3. **j3:** the cutter head shows in one piece but emerges mostly behind the scarf and looks weakly attached to the back. An alternative closer to the torso angle placed the head above the crown and looked worse, so it was rejected.

## Reproduction and verification

```powershell
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/compose_move.py'
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/make_move_previews.py'
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/detail_compare.py' --final
& 'output/tools/sprite-gen/.venv/Scripts/python.exe' -B 'assets/characters/elias_final/source/final_move/v4/validate_final.py'
```

For the full sampling experiment run `detail_compare.py` without `--final`. Validation reconstructs 15 frames from the body, original weapon and tracks, compares saved composites and pixel art byte for byte, and checks 107 archived files, the original weapon, source hashes, six GIFs, the active frame set and 2830 files in `game/`. See `v4/validation.json`. The current branch and HEAD match the start of this pass.
