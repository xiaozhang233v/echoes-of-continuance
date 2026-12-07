# Final movement integration, round three, second correction (2026-11-15)

Completed both corrections under `CODEX_TASK_move-integration3-fix2-2026-11-15.md`. **All 11 required suites exited 0**. Ten suites ran **4097 assertions**, and the seam audit reported **0 observations / 9 accepted**. No new systems were added. Final player movement, physics and enemy parameters match their values at the start of this pass. Feel was not evaluated.

Changed only two room scripts, two related checks, the level dimension document and this report, and added text logs and measurement JSON. The branch remained `fix/slice-review-2026-11-03` at HEAD `878bdf9c106611082a82567e1aa2b0bca1edb4b3`. No commit, push, branch switch, stash, network access, image generation, computer-use or browser use. Existing worktree changes were retained. The byte baseline is in `.scratch/move-integration3-fix2-baseline/`.

## This pass: room boundaries and gaps

`slice_layout.gd` remains byte-identical. R4 removes the added `x1` and `frame_rect.size.x` expansions. R7 removes the added `x1 = F3_SPAN.y` while retaining HEAD's original three-floor height calculation, restoring the original camera width.

| Item | Start of pass | End of pass |
|---|---|---|
| R4 room bounds | 6400..9532 | **6400..9472**, width 3072 |
| R4 FAULT | 7400..7970 | **7400..7970, 570 px** |
| R7 room bounds | 15104..18236 | **15104..18176**, width 3072 |
| R7 BRIDGE | 16620..17190 | **16560..17130, 570 px** |
| R7 west stairs | 15960..16395 | 15900..16335 |
| R7 F2 west platform | 16395..16620 | 16335..16560 |
| R7 diverter / locking pin | 16470 / 16585 | 16410 / 16525 |
| R7 east stairs / exit door x | 17520..17955 / 18196 | 17460..17895 / 18136 |

R4 retains the 60 px eastward shift from the far side of the break to `FAR_GATE_X=9360`. The final door's right collision edge at 9400 leaves 72 px to the room's east boundary. The R7 near-side route moves 60 px west, taking derived floors, stairs, interactions, checkpoints, lights and the demo route with it. Eastern terrain, lights and Arc return to their original positions, with Arc x=17350. `POWER=15780`, `TERMINAL=15600` and the entrance stay put. The west stairs start at 15900, 30 px beyond the power interaction's right edge at 15870 and 18 px beyond the nearest fixed junction-box art's right edge near 15882. This leaves 272 px to the terminal art's right edge near 15628 and 696 px to the entrance checkpoint trigger's right edge at 15204. Insufficient clearance did not trigger a stop.

The seam audit first reproduced **27 observations / 4 accepted**. For a controlled geometry comparison, `git show HEAD:<path>` temporarily read both room scripts from HEAD while keeping other files constant. After running, `finally` restored the current scripts byte for byte without stash or branch operations. The control gave **0 observations / 9 accepted**.

With only geometry corrected and the old audit coordinates retained, all overlaps and dangling ends at R4/R5 and R7/R8 disappeared. The remaining 5 observations correspond exactly to the approved R4 Memory roof gap widening to 460 px and the four existing breaks at the west end of the R7 bridge slot moving 60 px west. `background_seam_checks.gd` now derives the rectangles of these two existing exceptions from `FAULT` and `BRIDGE`. Their types, layers and approval reasons are unchanged. Final result: **0 observations / 9 accepted**. `frame_rect` for all eight rooms matches the HEAD geometry control exactly. All nine exceptions match individually after coordinate normalization, with no added exception types or hidden boundary issues.

Dimensions are updated in `design/levels/vertical-slice-outer-core.md`. Static coordinates and clearance are in `fix2-measurements.json`, and the raw audit JSON in `fix2-logs/background_seam_checks-{before,head-rooms,geometry-fixed,final}.json`.

## This pass: sliding off the Bulwark's head

The original check reproduced **32 ticks > 30 ticks**. Temporarily changed only `apex_hang_speed` in the actual player scene from 230 to 100, ran a diagnostic copy of the original head-slide case, then restored 230 and reran. All other player and enemy values stayed fixed. Physics-frame observations follow:

| Hover threshold | Sliding on the Bulwark's head | From leaving the head to landing | Total time | Patrol hound total |
|---|---:|---:|---:|---:|
| 100 (temporary control) | 12 tick | 18 tick | **30 tick** | 25 tick |
| 230 (restored) | 12 tick | 20 tick | **32 tick** | 27 tick |

The low-speed half-gravity branch in `player.gd` takes effect after the player leaves the head and vertical speed starts increasing from 0. Increasing the threshold extended that fall while time on the head stayed constant. This matched the task's expected cause, so only the Bulwark assertion limit changed to **32 + 2 = 34 ticks**. The patrol hound limit remains 30. A comment records the lead's acceptance of longer hover on 2026-11-15. Sliding behavior is unchanged. `player.gd` and `player_texel1.tscn` match the start of this pass byte for byte, and the final threshold is **230**.

Per-frame logs: `fix2-logs/enemy_head_probe-apex100.log` and `enemy_head_probe-apex230.log`. Full-suite reproduction and fix logs: `enemy_body_checks-before.log` and `enemy_body_checks-final.log`. The diagnostic copy is in `.scratch/enemy_head_fix2_probe.gd` outside the formal test entry points.

## Acceptance for this pass

Verified Godot version `4.7.2.stable.official.ed1daf0bf`. All 11 suites ran with `--headless --fixed-fps 60 --path game --log-file <absolute-workspace-path> -s res://tests/<name>.gd`, waiting for each process to exit. The full 34-suite regression outside this list was not run.

| Check | Result |
|---|---:|
| background_seam_checks | 0 observations / 9 accepted |
| reachability_checks | 2818 checks, 561 attempts |
| vertical_slice_checks | 74 checks |
| slice_route_playthrough | 52 checks; health=4, deaths=0 |
| room_scale_checks | 17 checks |
| room_readability_checks | 75 checks |
| structure_checks | 7 checks |
| enemy_body_checks | 47 checks |
| motion_feel_checks | 572 checks |
| three_hit_checks | 333 checks |
| hound_interaction_checks | 102 checks |

Results: `production/qa/evidence/elias-move-2026-11-15/fix2-test-results.json`. All commands, exit codes, diagnostics and final logs: `fix2-logs/` in the same directory. Scope verification in `fix2-scope-verification.json` shows only five expected changes among 7135 tracked baseline hashes. This report was already untracked and was compared separately. Movement assets, player code/scene, enemy implementation and parameters, and global room layout were unchanged. Scope `git diff --check` passed. Independent read-only review found no issues.

Logs retain existing system root-certificate errors and some RID, ObjectDB and resource-release diagnostics on suite exit. No script errors or failed assertions occurred. Every final process exited 0. No images were captured for this pass per the request. Old screenshots/GIFs are historical evidence and do not show the new coordinates. Work stopped at completion.

<details>
<summary>Historical record of the previous five corrections (the current results above supersede its east-boundary expansion and overlap conclusions)</summary>

The original report follows for traceability. References below to "this pass" mean `CODEX_TASK_move-integration3-fix-2026-11-15.md`, before the current fix2.

## Previous pass

Completed five corrections under `CODEX_TASK_move-integration3-fix-2026-11-15.md`. **All 11 required suites passed, totaling 4155 assertions**. An actual-window capture of the patrol hound three-hit sequence was repeated, and running-jump screenshots were added for the widened R4 and R7 gaps. **Feel was not confirmed.**

Branch remained `fix/slice-review-2026-11-03` and HEAD `878bdf9c106611082a82567e1aa2b0bca1edb4b3`. No commit, push, branch switch, network access, art generation, computer-use or browser use. Many uncommitted changes already existed. The comparison baseline is `.scratch/move-integration3-fix-baseline/` and includes the pre-correction report. The following are the final results of that pass. Failures from the previous pass do not represent its final state.

## 1. Jump height compensation

`game/player/player.gd` adds exported variable `apex_compensation_scale := 1.0` as a multiplier only on the existing apex compensation term. Its default preserves the old formula. `player_texel1.tscn` sets it to **0.78**. `apex_hang_speed=230`, `apex_gravity_scale=0.5` and visual thresholds -100/100 stay unchanged.

Actual player scene on a 60 Hz flat-ground fixture. Each mode was repeated three times at the final parameters with identical results. The old control used `apex_hang_speed=100` with compensation multiplier 1. With art_scale=1, displacement values equal art px.

| Item | Old parameters | After correction | Comparison |
|---|---:|---:|---|
| Standing single-jump apex height | 113.915573 | 113.830978 px | 0.084595 px below the specified 113.915573 |
| Full-speed running-jump apex height | 113.900421 | 113.815109 px | 0.100464 px below the specified 113.915573 |
| Single/running jump airtime | 41 | 45 tick | Recorded only; no target constraint |
| Full-speed running-jump horizontal distance | 251.619747 | 276.165585 px | +9.755132% |
| Extra double-jump height (standing and running) | 67.004074 | 66.535187 px | Difference 0.468887 px, within ≤0.5 |
| Total double-jump airtime | 64 | 70 tick | Recorded only; no target constraint |

`motion_feel_checks` removes the old 42-tick target. Single-jump, running-jump and extra double-jump heights are all checked within half a pixel. Raw measurements and 16 records: `fix-logs/jump-fix-final.log`, `fix-physics-measurements.json`. Reproduction script: `.scratch/measure_jump_fix.gd`.

## 2. Deflect retreats 11 px

Deflect in `game/assets/characters/elias/manifest.json` now uses constant speed per frame and removes `dx_per_tick` and `vx_per_tick`. Manifest vx uses **art px/s ×2** and is divided by 2 at runtime, so conversion uses `sum(dx_per_tick) * 120 / ticks` instead of simply multiplying by 60.

| Frame | ticks | Manifest vx (same at start and end) | Target displacement |
|---|---:|---:|---:|
| d1 | 2 | -120 | -2 px |
| dm1 | 2 | -120 | -2 px |
| d2 | 4 | -120 | -4 px |
| d3 | 4 | -72 | -2.4 px |
| dm2 | 3 | -24 | -0.6 px |
| d4 | 4 | 0 | 0 |
| d5 | 7 | 0 | 0 |

With only the manifest change, measured retreat was still 10 px. The player decrements the reaction timer first, sampling tick 1 at the first physics step and missing 1 px from tick 0. `player.gd` therefore subtracts the current delta only when sampling deflect root motion. Total duration remains 26 ticks, cancel_from=16 and other reactions and attack timings are unchanged.

Measured retreat was **10.999939 px** in both directions. Actual per-frame displacements were `[-2,-2,-4,-2.399902,-0.600037,0,0]`. Assertions check per-frame metadata, actual per-frame motion both ways, the 11 px total, original duration and cancel lock. Evidence: `fix-logs/combat-fix-final.log`.

Updated the existing deflect conversion in `retime_final.py` and the independent expectations in `check_move_pixels.py` to prevent later exports restoring old data. Replayed `apply_move` for 9 target clips using the pre-correction manifest. All matched official outputs. No PNGs were rewritten.

## 3. Patrol hound whiff extends only existing columns

Patrol hound whiff is back to its original 7 columns, with frame ticks **[4,6,6,6,11,11,12]**, total 56. weak_point still starts on tick 4 and lasts 52. Strip bytes are unchanged. The cannon hound's entire reload manifest is unchanged.

The last three frame names in the task differ from the original data. The actual original columns were `whiff_sputter / whiff / whiff_sputter` in order. The original columns and drawing names were preserved, extending just these three from 6/6/6 to 11/11/12 without reordering frames. `slice_foundation_checks` checks all seven columns' timing. Footage sheets confirmed that the brief disappearance on ticks 40–55 is gone.

## 4. First two hits inside the window, third hit kills

`hound_interaction_checks` uses actual AI to open patrol whiff and cannon reload windows. It verifies the window is open, state does not enter hurt and there is no horizontal knockback on the first two hits. Hit three kills immediately. Patrol hound health goes 4→3→2→0 and cannon hound 3→2→1→0. Hit steps are [1,2,3] for both. The first two window ticks are 13 and 43, and weakpoint states are [true,true,false].

Attack starts remain 0/34/61 and hit starts 9/39/79. The 70 ticks between first and third hits place hit 3 outside the 52-tick window as before. Attack damage, hit positions, hit ticks, cancel and chain parameters are unchanged. The existing 333 checks in `three_hit_checks` passed again unchanged.

`design/gdd/enemies.md`, `design/levels/vertical-slice-outer-core.md` and capture/packaging checks now use the interpretation above.

## 5. Widen R4 and R7 gaps

Reran the old geometry with final physics parameter 0.78: 94/2818 failed (92 in the previous uncompensated pass). For each failing case, add player half-width 16 px to the farthest landing center and subtract the previous far edge to obtain the minimum increase. Add 20 px margin and round up to 10 px.

| Gap | Farthest center x in failing cases | Minimum increase | Rounded up after adding 20 | Old width → new width | Near edge → new far edge |
|---|---:|---:|---:|---:|---|
| R4 FAULT | 7932.77 | 38.77 px | 60 px | 510→570 px | 7400→7970 |
| R7 BRIDGE | 17152.83 | 38.83 px | 60 px | 510→570 px | 16620→17190 |

Only `r4_transfer.gd` and `r7_hydraulics.gd` gained eastward shift constants and updated directly derived values. Far edges and eastern floors, ceilings, shafts, doors, platforms, enemies, lights, triggers, room east boundaries and camera bounds moved with them. Near and western sides stayed put. R4 buried blockage 8960–9040, final door 9360. R7 east stairs 17520–17955, exit door 18196. The design document reflects the dimensions.

`reachability_checks` retained its scan range and behavioral assertions. **All 561 attempts / 2818 checks passed**, including the R4 switch-to-Memory route and far-bank landing back in Present. `slice_route_playthrough` completed R1→R8 with health=4 and deaths=0. No required-route jump triggered the unreachable-route stop condition.

The existing Present break-art exception in `vertical_slice_checks` was tied to old x coordinates and failed after the shift. It now reads the same break positions from the two rooms' constants, preserving west stair positions and all other art checks. Derivation, old-width scan and final results: `fix-gap-measurements.json`, `fix-logs/gap-final-physics-before.log`.

## Regression and scope verification

Godot `4.7.2.stable.official.ed1daf0bf`. All suites used `--headless --fixed-fps 60 --path game -s res://tests/<name>.gd` and logged to absolute workspace paths. Each ran to process exit with exit 0.

| Check | Passing assertions |
|---|---:|
| motion_feel_checks | 572 |
| reachability_checks | 2818 (561 attempts) |
| foreground_freight_checks | 9 |
| three_hit_checks | 333 |
| combat_checks | 45 |
| defense_checks | 51 |
| hound_interaction_checks | 102 |
| variant_and_feel_checks | 55 |
| slice_foundation_checks | 44 |
| vertical_slice_checks | 74 |
| slice_route_playthrough | 52 |
| **Total** | **4155, 0 failed** |

Final summary: `fix-test-results.json`. Logs: `fix-logs/`. This pass did not rerun `air_moves_off_checks` outside the current list or perform full regression outside the sandbox.

Of the 641 game assets present at the start, only the Elias and patrol hound manifests changed. **All 603 PNGs are byte-identical**. Elias outside deflect, the patrol hound outside whiff and the entire cannon hound manifest were preserved. All three-hit manifest data remains unchanged. The existing 64-cell pixel check passed and approved source hashes are intact. Full file listing, assets and export replay: `fix-scope-verification.json`. Scope `git diff --check` passed.

## Actual-window evidence

Directory `production/qa/evidence/elias-move-2026-11-15/` includes retained earlier evidence and totals under 40,000,000 bytes. Latest size and SHA-256: `evidence-inventory.json`.

- Recaptured 300 consecutive patrol hound physics frames. Original PNGs remain in `.scratch/elias-move3-fix-capture/frames/duel-right/`. Positions/velocities before and after the two `capture_move.gd -- --duel-only` hits are saved with `fix-samples.csv`.
- New footage replaces `duel-right-1x.gif`, `duel-right-4x-slow.gif` and three `duel-hit-*.png` images. Hits occurred at frames 72/104/146. The weakpoint was open and velocity 0 for the first two. The third killed. Capture exit 0, failures=[].
- The GIF samples every 2 ticks for 150 normal-speed frames alternating strictly between 30/40 ms. At 4× slow motion this becomes 120/160 ms. All frames were fully decoded and compared to the shared-palette source RGB individually. Specified GIF timing quantization gives 5.25 seconds total, about 5% longer than the 5 seconds for 300 ticks.
- One actual running-jump screenshot each for R4 and R7: `fix-r4-run-jump.png`, `fix-r7-run-jump.png`. Both are Present at running-jump tick 24, airborne, 1280×720. Data: `fix-gap-capture.json`.
- Reviewed both gap screenshots and all 12 updated patrol hound sheets including the end of whiff, three hits and death. Both figures fit fully, and the hound no longer disappears at the end of the miss. The images show Godot's window viewport without Windows borders. No dynamic playback in a browser or desktop player.

Capture verification: `fix-capture-verification.json`. `capture-verification.json` states that only the patrol footage was recaptured. Other jump/dodge/miss GIFs are from the previous pass and do not document the compensation parameters. Old patrol files are in `.scratch/move-fix-prior-evidence/`. Old logs and historical measurements with no fix prefix remain. This report and the fix files govern current acceptance.

## Outstanding issues and verification limits

1. Lead playtest approval was neither sought nor claimed here. Screenshots, automation and GIF encoding checks do not replace the lead's hands-on assessment.
2. As required by the two-room scope, adjacent rooms and global SliceLayout did not move east. Each local east boundary extends 60 px and overlaps the adjacent nominal room bounds by 60 px. The full route passed. No global coordinate adjustment was made.
3. Existing system root-certificate read errors, one GL cache write diagnostic and RID/ObjectDB/resource-release warnings on some exits remain. No network access or sandbox permission changes occurred. These did not prevent assertions or actual rendering from completing.
4. The existing approximately 8.97 px hip difference from c6 to armed idle and clipped text labels in previous evidence are unchanged. Pixel and movement pose rework were outside this task.

All five corrections and the requested evidence/tests were completed. Work stopped here.

</details>
