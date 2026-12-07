# Inbetween, falling and running corrections integration record (2026-11-15)

Integrated the specified moves under `CODEX_TASK_move-integration4-2026-11-15.md`. All 13 required suites exited 0 with **4264 assertions**. Source pixel checks passed for 81 cells. Actual-window capture recorded 1120 frames and produced 24 GIFs showing both directions. The evidence directory is below 40,000,000 bytes. **Game feel was not confirmed.**

Branch remained `fix/slice-review-2026-11-03` at HEAD `878bdf9c106611082a82567e1aa2b0bca1edb4b3`. No commit, push, branch switch, network access, art generation, computer-use or browser use. The comparison baseline was the actual starting worktree with existing uncommitted changes: `.scratch/move-integration4-baseline/`.

## Changed files and scope

Of 10,562 baseline files only these **16 files** changed, with no deletions or out-of-scope changes. This report and verification records/evidence in `production/qa/evidence/elias-move-2026-11-15b/` were added.

- `assets/characters/elias_final/source/export_godot.py`: Extended the existing `--clips` partial export to read the specified sources. Already-offset falling frames are assembled directly to avoid translating twice. The existing manifest value replacement method is retained.
- `assets/characters/elias_final/source/retime_final.py`: Updated existing `MOVE_CLIPS`, `MOVE_TIMING` and `MOVE_UP`, retaining game phase/y_ref and removing preview fields.
- `assets/characters/elias_final/source/check_move_pixels.py`: Updated targets and independent timing expectations. Checks source frames, translations, mirroring and out-of-scope bytes cell by cell.
- `game/assets/characters/elias/manifest.json` and `sprites/char_elias_{jump_rise,jump_fall,jump_fall_long,jump_land,deflect,run_start,run_stop,run}.png`, 9 files in total.
- `game/tests/motion_feel_checks.gd`, `game/tests/hound_interaction_checks.gd`: Updated old timing assertions and added held-frame and entry-time checks without relaxing behavioral constraints.
- `game/tests/capture_move.gd`, `game/tests/make_move_evidence.py`: Reused the existing capture/packaging scripts, adding mode `--movement-only` and retaining the original mode. Added sheets for startup through braking, deflect and the seven falling cells.

`player.gd`, `player_texel1.tscn`, `elias_visual.gd`, physics, attacks, enemy parameters and levels match the baseline byte for byte. **None of the 3421 final_move files changed or were deleted**. A separate hash check covers the 668 fix3/fix8/fix15/fix17/fix18/fix21 files directly used by export.

## Clip timing and sources

Each tick is 1/60 s. jr2's 1 tick is the minimum duration on entering the held frame.

| Clip | Final frame sequence and ticks | Total duration and ending |
|---|---|---|
| jump_takeoff | Original j1 2, jt 1, L1 2, unchanged | 5, then rise |
| jump_rise | fix17 jr1 3, original L2 5, fix17 jr2 1 | 9, nonlooping, hold_last |
| jump_apex | Original L3, unchanged | 9, original velocity transition |
| jump_fall | Seven fix18 ja1 cells, 1/1/1/1/1/1/8 | 14, hold_last |
| jump_fall_long | Last fix18 ja1 cell | 6, nonlooping, hold_last |
| jump_land | Original j6 2, original jl 2, fix17 jl2 2 | 6, then idle |
| deflect | d1 2, dm1 2, dm1b 2, d2 3, d3 3, dm2 2, dm2b 2, d4 3, d5 7 | 26, then idle_armed |
| run_start | rs1 2, rsA 2, rs2 2, rsB 2, rs3 1 | 9, then run |
| run_stop | st1 2, stA 2, st2 2, st3 1, stB 1 | 8, then idle |
| run | fix21 run48_0 through run48_47, 1 tick each | 48, original loop |

New inbetweens come from fix17. Retained frames come from the original registered sources: L2 from fix8, old startup/stop frames from `final_move/pixel/` matching the original cache exactly, old landing and deflect frames from fix15. The three rise cells only shift y=-5/-18/-24 from the original canvas. Falling offsets y=-24/-22/-20/-18/-16/-14/-12 are baked into fix18 and are not applied again during export. RGBA of the whole jump_fall strip matches `fix18/jump_fall.png`. Each cell matches its ja1 source with the approved offset.

The run manifest is **entirely unchanged**, including vx, dx, events and dust effects. Original reference displacement for startup/braking is redistributed over the new frame intervals, still totaling 32.14/12.26 art px. The added last braking tick has zero reference displacement. Original player physics still governs actual movement.

Deflect per-frame dx/vx follows fix17 using the existing per-frame mean speed representation. Per-tick preview fields unused by runtime were not restored. Total retreat remains 11 px. Both directions measured **10.999817 px**, approximately `[-2,-2,-2,-2.599915,-1.799927,-0.599976,0,0,0]` per frame.

The original 18-tick double-jump roll and D5 rise/apex hold are unchanged, followed by ja1 fall at the existing velocity threshold. F1/F2 references dropped from 13 to 0 in the manifest. Original files are retained. There was no separate deprecated strip index to delete.

## State transitions and byte checks

`elias_visual.gd` needed no changes. When rise holds jr2 without looping, `_airborne` still switches to apex/fall at vertical velocities -100/100. New checks cover holding jr2 beyond 9 ticks and then switching to apex by velocity. Single and double jumps both check the ja1 fall.

`moving_land_from_tick=2`, landing `cancel_from=4`, the 3-tick moving landing hold, `run_stop_from_tick=0` and braking `cancel_from=0` are unchanged. Measured braking remains 5 ticks/12.0453 px, single jump 45 ticks/113.830978 px apex and running jump 45 ticks/276.165585 px distance.

Pixel checks passed for **81 cells**. Exactly 8 target PNGs changed and **58 other Elias PNG hashes are unchanged**. The export file set is unchanged. After masking only permitted field values, raw UTF-8 manifest comparison showed unlisted fields, the complete run entry, three hits and all effects byte-identical. After copying final outputs and repeating the same `--clips` export, manifest and all PNGs remained byte-identical.

Records: `move-pixel-checks.json`, `export-verification.json`, `export-replay.log`, `scope-verification.json`. Independent read-only review found nothing requiring correction. Diff whitespace checks passed for this pass's code.

## Test results

Verified Godot version `4.7.2.stable.official.ed1daf0bf`. All required checks ran with `--headless --fixed-fps 60 --path game --log-file <absolute-workspace-path> -s res://tests/<name>.gd` to actual process exit, including the complete route.

| Check | Passing assertions |
|---|---:|
| motion_feel_checks | 575 |
| reachability_checks | 2818 (561 attempts) |
| foreground_freight_checks | 9 |
| three_hit_checks | 333 |
| air_moves_off_checks | 53 |
| combat_checks | 45 |
| defense_checks | 51 |
| hound_interaction_checks | 108 |
| enemy_body_checks | 47 |
| variant_and_feel_checks | 55 |
| slice_foundation_checks | 44 |
| vertical_slice_checks | 74 |
| slice_route_playthrough | 52; health=4, deaths=0 |
| **Total** | **4264; all exited 0** |

Before changes the previous patrol hound assertion reproduced **5/65 failures and an out-of-bounds access in the old seven-element array** because it still expected seven deflect cells. After reporting, it was updated for fix17's nine cells and matching displacement. Total 11 px retreat, 26 ticks, cancel at tick 16, damage/vulnerability and defense contracts remain intact. Old failure log: `logs/hound-old-assertions.*`. Final success: `logs/hound-updated-assertions.*`. Final 13-suite results and commands: `test-results.json`. Detailed logs: `logs/`. Full regression outside the list was assigned to Claude outside the sandbox and was not run here.

## Actual-window evidence and review scope

Directory: `production/qa/evidence/elias-move-2026-11-15b/`. Final bytes, inventory and SHA-256: `evidence-inventory.json`. Limit: 40,000,000 bytes. Original 1280×720 PNGs remain in `.scratch/elias-move4-capture/frames/` outside the evidence directory.

Reused `capture_move.gd -- --movement-only` in an actual non-headless Godot window, capturing 1120 consecutive physics frames with exit 0 and failures=[]. Standing jumps, running jumps, double jumps, dodges and startup through braking were captured in both directions. Deflect was added in both directions so slide footage would not be used as evidence of the new deflect frames. The actual player's `recoil_from_block()` triggered deflect to check reaction animation and retreat. This segment does not document an enemy collision.

Each movement/direction has `*-1x.gif` and `*-4x-slow.gif`, **24 in total**. Normal speed samples every 2 ticks with strictly alternating 30/40 ms. Slow motion uses 120/160 ms. All GIFs were opened and decoded. Frame count, duration per cell and shared-palette RGB match capture sources frame by frame. The specified 30/40 ms quantization averages 35 ms, about 5% slower than two physics ticks at 33.33 ms. The requested cadence was retained.

Sampling every 2 ticks can skip a one-tick pose such as braking stB on original frame 85. Raw 60 Hz frames and the check sheet retain that pose. Both GIF speeds use the same sampled sequence without changing timing to show it.

29 movement sheets and 6 additional falling sheets per direction, **70 sheets** total, were opened individually in a local image tool. Also reviewed 24 decoded images from `gif-overview.webp` and `jump-pivot.png`. Coverage included all 48 running poses, jr1/jr2, jl2, dm1b/dm2b, stA/stB, the double-jump roll and seven ja1 fall cells. Character and weapon showed no canvas clipping, disappearance or back-mounted weapon separation. Startup/stop footage returned to stationary idle in both directions. The double-jump cloud still appeared on tick 2.

Evidence records actual game-window viewport pixels without Windows borders. Review used decoded images and frame sheets without dynamic playback in a desktop player or browser. Feel remains unconfirmed. Numeric checks: `capture-verification.json`. Human review record: `visual-review.md`. Per-tick data: `samples.csv`.

## Remaining issues and environmental limits

- Approved frame shading, poses and transitions were retained. This pass verifies their integration without reworking art or assessing subjective feel. Long titles are cropped on some narrow sheets. Full drawing/tick data remains in CSV and JSON, and the character images are complete.
- Local Python lacks scipy/skimage imported by the old full image workflow. `.scratch/run_selected_export4.py` provided temporary placeholders that raise when called and entered the existing `export_godot.py --clips` directly. The partial export invoked none of these functions. No dependencies were installed online and no export pipeline was added. Reproduce this partial export with `output/tools/sprite-gen/.venv/Scripts/python.exe -B .scratch/run_selected_export4.py`.
- The first export stopped when the old fix17 table lacked jump_fall_long during metadata lookup. Using the existing clip metadata allowed export and idempotence checks to complete. This intermediate failure did not write the manifest or affect out-of-scope files.
- Godot logs retain root-certificate-store read errors, cache/editor-settings save diagnostics and some resource-release warnings at exit. All final required checks and window captures exited 0 without final script errors or failed assertions. Permissions and system configuration were unchanged.

The specified work was completed and stopped here.
