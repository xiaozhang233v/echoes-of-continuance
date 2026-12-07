# Stage 5: closing known issues and overall acceptance

Based on `CODEX_TASK_slice-review-stage5-2026-11-04.md` and rework ticket `CODEX_TASK_slice-review-stage5-fix-2026-11-04.md`. Only stage 5 was executed, without commit, push or branch switch. The rework uses Bulwark **1.35 / 120 px** and changes only the corresponding trap assertion's wait limit from 120 to 150 frames. **Maximum neutral idle overlap is 2.93 px. The strict 3 px check and all three required suites passed.** Historical evidence from the previous stage 5 pass is retained. Screenshot 10 was recaptured and opened for confirmation. Outstanding non-idle poses and full regression are recorded separately.

2026-11-04 second rework (`CODEX_TASK_slice-review-stage5-fix2-2026-11-04.md`): Changed six enemy setups near landing points in `plunge_pulse_checks.gd`. After spawn they are positioned at the sum of both body half widths plus 2 px clearance, remaining inside the landing hitbox. Assertions and game code are unchanged. Only `plunge_pulse_checks` ran. Before the fix 2/56 failed (exit 1). Afterward **56/56 passed (exit 0)**. Existing log-write, root-certificate read and exit resource diagnostics remain.

## Changes and trade-offs

Production code changes only `body_ratio.x` in `game/enemies/hound/hound.gd:49` and `game/enemies/bulwark/bulwark.gd:47`. This rework retains hound width 108 px and increases Bulwark from the preceding 112 px to 120 px. The only test change is the wait limit for `the open hatch drops it` in `vertical_slice_checks.gd` with an explanatory comment. The assertion itself is unchanged, as are height, Elias, the movement manifest and trap rules. Variant scenes do not override this field.

The previous pass first added a failing test in `enemy_body_checks.gd`: walk to actual body contact, use manifest frame, pivot, scale and facing to find each row's opaque outline at alpha ≥ 0.5 and calculate worst horizontal overlap for every pair of frames in both neutral idle animations, facing both ways. Original red log `.scratch/stage5-red.txt` had **4/47 failed**, without a script error. Rerunning before changing width in this rework gave **2/47 failed, exit 1**, both on 112 px Bulwark with facing overlaps of 6.92/6.93 px. Log: `.scratch/stage5-fix-enemy-body-before.txt`.

| Object | Original ratio.x/body | Final ratio.x/body | Original idle overlap | Final idle overlap |
|---|---|---|---:|---:|
| Hound | 1.05 / 68×51 px | 1.66 / 108×51 px | 22.93 px | 2.93 px |
| Bulwark | 1.15 / 102×82 px | 1.35 / 120×82 px | 11.93 px | 2.93 px |

108 px is the smallest integer hound body width meeting the neutral idle target. One pixel narrower yields 3.43 px overlap. Final 120 px Bulwark has maximum idle overlap of 2.93 px across both directions, rising to 3.43 px at one pixel narrower. In the previous pass 120 px caused **1/74 failure: the open hatch drops it** in `vertical_slice_checks`. Original log `.scratch/stage5-vertical-slice-wide120-failed.txt` is retained as historical evidence of the insufficient wait window.

The previous targeted probe reused the original trap sequence: the hatch opens when the front edge extends 20 px over it, but the wider body's rear is still supported by the right floor and must move farther before falling. At 120 px width it entered `falling` on physics frame 128 versus 119 at 112 px, about 0.15 seconds later and outside the original 0–119 frame window of `until(...,120)`. Evidence: `.scratch/stage5-hatch-probe.txt`. **The final choice retains 120 px and covers the existing fall using a 150-frame wait, superseding the previous rollback to 112 px to fit the wait constant.** `hatch_trap.gd` still keeps the cover open for 3.0 seconds with no R6 override. The full trap check passed within 150 frames (2.5 seconds at 60 Hz), verifying the fall before the earliest closing time. Trap hints, flanking, pit overload and C3 respawn assertions all passed without changing trap behavior.

The strict 3 px check covers neutral idle for hound and Bulwark in both directions. Final suite results are below. Other poses have their own bounds: diagnostics for common non-attacking contact poses at the final physical contact distance gave the following worst geometric limits across both directions.

| Frame combination | Maximum overlap px |
|---|---:|
| Elias idle × hound dormant/windup/run/whiff | 4.93/5.93/7.93/10.93 |
| Elias idle × Bulwark walk/tell/turn | 0.00/13.93/8.93 |
| Elias idle_armed × hound idle/Bulwark idle | 16.93/3.93 |

`idle_armed` includes the weapon outline. The upper bound across all frame combinations does not mean each combination occurs simultaneously in combat. Attacks extended outward and intentional pin overlaps also remain. Neutral and non-idle poses are recorded separately. Further pose/collision trade-offs await the lead. Final values come from runtime diagnostics in `.scratch/stage5-fix-enemy_body_checks.txt`. The independent standard-library PNG recalculation script `.scratch/stage5-pose-audit.py` and original output `.scratch/stage5-pose-audit.txt` document the previous 112 px configuration and were not rerun for 120 px.

The old two-hound test and screenshot placed centers 100 px apart, which already overlaps 108 px bodies at frame 0 before pursuit begins. Both setups now use the actual R6 spawn spacing of 120 px (`r6_service.gd:81–84`). All per-frame nonoverlap assertions remain and actual room spawns stayed in place. The screenshot script also applies stage 4's C2 clear prerequisite to wake Bulwark, positioning Elias from the body edges at the end to avoid artificial initial overlap.

## Required checks

Used bundled Godot **4.7.2.stable.official.ed1daf0bf**. This rework reran only `enemy_body_checks`, `vertical_slice_checks` and `room_readability_checks`. Claude handles full regression. The six checks and two old opening diagnostics from the previous stage 5 pass remain historical, without claiming all were rerun at the final 120 px setting.

| Check | Results of this rework |
|---|---|
| `enemy_body_checks` | **47/47 passed, exit 0**; Bulwark neutral idle overlap was 2.93/2.92 px across both directions, passing the strict 3 px assertion. All behavior assertions passed, including jumping over hounds, sliding off heads, stopping a slide while retaining protection, pinning/separation and queuing two hounds |
| `vertical_slice_checks` | **74/74 passed, exit 0**; includes C3 trap drop/overload, flanking and respawn. Only the fall wait limit changed, to 150 frames |
| `room_readability_checks` | **75/75 passed, exit 0**; trap hint and room readability passed |

Logs for the three suites: `.scratch/stage5-fix-enemy_body_checks.txt`, `.scratch/stage5-fix-vertical_slice_checks.txt` and `.scratch/stage5-fix-room_readability_checks.txt`.

Previous 112 px Bulwark results: `enemy_body_checks` 45/47, exit 1. `combat_checks` 45 checks, `hound_interaction_checks` 43, `vertical_slice_checks` 74, `room_readability_checks` 75 and `slice_route_playthrough` 52 all passed with exit 0. The historical route took 97.6 seconds, reaching R8 with health=4 and deaths=0. The full route, combat and hound interaction did not rerun this time. The original six-suite summary `.scratch/stage5-green.txt` is retained unchanged. **green is the filename required by the old ticket and does not mean that historical batch fully passed**. Individual old logs: `.scratch/stage5-<suite>.txt`.

## Window and asset evidence

Previous stage 5 Run result: OBSERVED — inspected body blocking, jumping over, sliding off heads, slide protection, pin/separation, queuing, switch-denial silhouette, close Bulwark contact and C2/C3 boundaries image by image. Ground and airborne cannon hits and bursts were opened for confirmation. This rework only updated Bulwark screenshot 10. Other evidence remains historical.

- `production/qa/evidence/enemy-body-blocking/`: All **11 images** were covered and opened individually in the previous pass at 1920×1080. The last historical capture of image 10 used 112 px Bulwark and the others used the final hound width. Old logs `.scratch/stage5-body-capture.txt` and `.scratch/stage5-body-capture-final.txt` both exited 0 without a capture timeout. In this pass `--only=10` targeted **image 10** at final 120 px. Opened the actual 1920×1080 PNG and confirmed frontal contact between Elias and Bulwark and shift-0px in the filename. Capture finished naturally without timeout. Logs `.scratch/stage5-fix-body-capture.txt` and `.scratch/stage5-fix-body-capture-errors.txt`. `11 shots saved` in the log counts workflow steps and does not mean 11 images were saved this time. Image 08 is still a layer transition. One image cannot demonstrate the full chase, which the body suite verifies separately.
- `production/qa/evidence/elias-shot-reaction/`: The actual 1280×720 window produced **11 images** and capture exited 0. Opened 02 ground hit and 07 air hit to confirm the player's hit flash and burst. The script ran directly without changes to cannon shots or capture code. Log: `.scratch/stage5-shot-capture.txt`.
- `assets/environment/kit_v1/previews/pre_kit_sheet.png`, `mem_kit_sheet.png`: Both regenerated and opened with the current floor hatch in the floor group. The original `compose_frame.py` import lacked NumPy/Pillow. Windows PowerShell file execution policy also blocked the first fallback script. The policy was unchanged. The final `source/scripts/refresh_kit_sheets.gd` uses Godot's Image API and reads only existing PNGs, following the original grouping, 2400 px width, native part sizes and background scaling. Final sizes are 2400×4984 and 2400×4137. Hash comparison shows only the two target previews changed. Parts, manifest and other previews are unchanged. The only added source file is the authorized fallback sheet script.

Command for this targeted recapture of image 10:

```powershell
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64.exe --path game --windowed -s res://tests/capture_enemy_bodies.gd -- --window=1920x1080 --only=10
```

Previous full capture/asset overview commands (not rerun):

```powershell
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/capture_enemy_bodies.gd -- --window=1920x1080
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/capture_shot_reaction.gd -- --window=1280x720
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --headless --path game --script ../assets/environment/kit_v1/source/scripts/refresh_kit_sheets.gd
```

## Two legacy opening tests: diagnosis only

This section records diagnostics from the previous stage 5 pass. Neither check nor its probes was rerun in this rework.

**Freight check: mismatched timing assumptions.** Normal headless reproduced 2/9 failures. `game/tests/foreground_freight_checks.gd:31–43` waits for `process_frame` but asserts `SPEED/60` at every step and assumes 720 process frames give at least 3 wraps. The actual `game/opening/foreground_freight.gd:22–30` moves according to `delta` and `:73–77` clips by viewport.

The 720-frame probe advanced only 5.606459 simulated seconds and 1121.291800 px. Actual steps ranged from −4.556641 to −0.727783 px with max error of only 0.000241 px against the real travel increment. Only 1 wrap occurred and `hidden_reset=true`. The second failure came from `resets >= 3`, showing no evidence of an on-screen reset. Running the original unchanged test with `--fixed-fps 60` gave **9/9 passed, exit 0**. Logs: `.scratch/stage5-foreground_freight_checks.txt`, `stage5-foreground-freight-probe.txt`, `stage5-foreground-freight-fixed.txt`.

Suggested retaining assertions and first documenting fixed 60 FPS invocation (about 15–30 minutes). Supporting variable frame rates would require changing the test's time accumulation/wrap boundary checks (about 1–2 hours). There is no evidence of an opening logic regression in this pass.

**Foreground motion: headless never receives the draw signal.** Original test timed out after 15 seconds. An 8-second diagnostic probe confirmed a wait in `game/tests/foreground_motion_checks.gd:26` at loop `i=0`'s first `await RenderingServer.frame_post_draw`. The world was ready. Process frames advanced 71→579 and physics frames 42→282, with `post_draw=0` and `display=headless`. Loading and physics remained responsive. Logs: `.scratch/stage5-foreground_motion_checks.txt`, `stage5-foreground-motion-probe.txt`.

Suggested retaining this test in an actual-window render batch and adding an explicit mode check/timeout error (about 0.5–1 hour). This pass did not modify, remove or skip either test or claim the foreground motion window assertions passed.

## Performance and input measurements

This section and the CSV retain window measurements from the previous stage 5 pass at 112 px Bulwark. Performance and input latency were not remeasured in this rework.

Added `game/tests/measure_slice_perf.gd` using the existing collector in an actual Windows/OpenGL window at 1280×720, NVIDIA GeForce RTX 4070 Laptop GPU, VSync=1, 60 Hz physics, without headless or `--fixed-fps`. Each room was warmed up, then observed standing/walking back and forth for roughly 5 seconds. Actual R4 collapse, R6 combat and R7 discharge each received about 5 extra seconds of sampling. No parallel Godot tests ran during final sampling.

```powershell
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/measure_slice_perf.gd
```

Output directory: [stage-5/](evidence/slice-review-2026-11-03/stage-5/). `frame-times.csv` stores per-frame data, `frame-summary.csv` gives the table below, and `input-latency.csv` retains each keypress result. Window logs: `.scratch/stage5-perf-console.txt`, `.scratch/stage5-perf-godot.log`. Final result: **11/11 valid scene events, 12/12 successful inputs, exit 0**.

| Room/scene | Frames | Mean ms | P95 ms | Worst ms | Frames >16.7 ms | Frames >33.3 ms |
|---|---:|---:|---:|---:|---:|---:|
| R1 standing/walking | 896 | 5.586 | 5.686 | 34.912 | 1 | 1 |
| R2 standing/walking | 883 | 5.669 | 5.685 | 22.367 | 5 | 0 |
| R3 standing/walking | 900 | 5.562 | 5.670 | 15.633 | 0 | 0 |
| R4 standing/walking | 872 | 5.740 | 5.684 | 43.024 | 5 | 4 |
| R5 standing/walking | 877 | 5.707 | 5.697 | 40.434 | 5 | 2 |
| R6 standing/walking | 880 | 5.688 | 5.685 | 39.263 | 4 | 3 |
| R7 standing/walking | 883 | 5.669 | 5.670 | 40.521 | 4 | 2 |
| R8 standing/walking | 896 | 5.586 | 5.662 | 17.099 | 1 | 0 |
| R4 collapse/dust | 860 | 5.820 | 5.696 | 60.430 | 9 | 4 |
| R6 combat | 889 | 5.630 | 5.670 | 33.829 | 3 | 1 |
| R7 combat/discharge | 867 | 5.773 | 5.666 | 133.001 | 4 | 1 |

Each row covers about 5.005 seconds, totaling 55.060060 seconds and 9703 frames. 41 exceeded 16.7 ms and 18 exceeded 33.3 ms. Independent recalculation of per-frame CSV matched the summary, recorded in `.scratch/stage5-perf-verification.txt`. R4 confirmed `collapsed` with effect nodes. In R6, 184 presentation frames detected enemy attacks and 73 recorded gameplay hit freeze. R7 had 216 attack frames. Arc was alive and `attack` at the end, the gate supply was active and the encounter was C4. R7's longest frame occurred at sample time 0.927511 seconds during an enemy attack, `gameplay_frozen=0`, `time_scale=1`, outside designed hit freeze. The first script's proactive combo interrupted Arc, producing R7 `event=false` and exit 1 overall. Only measurement inputs were adjusted so Arc could discharge, then all scenes were rerun. The failed log is `.scratch/stage5-perf-initial-*.txt/log` and is excluded from valid combat samples.

Inputs injected Space, J, Shift and Q via `InputEventKey`. Measured completed physics frames until the first actual state change. All 3 trials per action took **1 physics frame**.

| Input | First state change detected | Physics frames (3 trials) | Boundary observation time range ms |
|---|---|---|---:|
| Jump | Vertical speed changes from grounded to upward | 1/1/1 | 16.630–26.902 |
| Attack | combo_step 0→1 | 1/1/1 | 16.679–16.899 |
| Slide | dodge_remaining goes from zero to positive | 1/1/1 | 16.587–16.733 |
| Switch layer | current_layer 0→1 | 1/1/1 | 16.647–35.668 |

**Stutter classification: isolated dropped frames were observed, with no extra queued physics frame on idle inputs.** Averages and P95 should not hide the 133.001 ms worst frame. The first Q boundary observation also took 35.668 ms, but state still changed on the first simulation step. R6 hit freeze is intentional feedback. Not every visual pause is a dropped frame. The lead still needs to assess animation timing/weight with the stage 2 GIFs and hands-on play. The evidence does not establish that all remaining problems are animation. No optimization this pass.

Limits: these are `frame_post_draw` wall-clock intervals including script and OS scheduling, excluding scene loading/warmup. They do not measure GPU time or screen scanout. Input results sample idle actions from programmatic injection to simulation change, without hardware key-to-photon timing or combat buffer/cancel coverage. Shader-cache write errors remain in logs and the cause of long frames remains unknown. Short local samples do not replace other hardware or extended runs.

## Documentation and overall acceptance

The previous pass created `known-issues-2026-11-04.md` following all seven November 2 issues. It retains Elias moves requiring `sprite-gen`, the audio system/stage 3 sound list, first-time playtest, four missing art items and fixed-frame-rate requirements. The README adds R4 fracture traversal and R8 replay/quit. Level documentation reflects P2, the R7 510 px bridge slot and current R8. The three P4 mechanisms, interlocks, power loss and respawn rules were checked. This rework updates only this report and the Bulwark conclusion in the new known-issues list.

Compared each item with section 7 of the original task. This rework updates only the three requested checks and screenshot 10. All other items retain historical evidence:

| Original acceptance item | Status | Evidence |
|---|---|---|
| Full headless suite no worse than 27/29 baseline; all new tests pass | **Three suites passed this time; full run awaits Claude** | All new strict 3 px neutral-idle assertions passed. This rework passed enemy body 47, vertical 74 and readability 75 with exit 0. Claude handles full regression outside the sandbox. Historical suites were not reruns in this pass |
| Switch layers 20 times at each R5 phase with consistent state | Passed (historical automated checks) | Stage 3 `layer_state_checks` passed 2836 checks with window evidence; this mechanism was unchanged |
| Repeated moving-bridge hitstop without teleport/NaN | Passed (historical automated checks) | Stage 3 moving-bridge 435 checks and 20 hitstops passed. Stage 1/3 reports and screenshots remain |
| Consistent facing on reverse input and no lingering landing pose | Awaiting lead | Latest stage 2 fix2 `motion_feel_checks` passed 426 checks, with six old/new GIF pairs retained. Movement art and subjective feel still await confirmation; current input response cannot substitute for them |
| New jump preserves R4/R7 layer-switch requirement | Passed (historical scan/route plus rework vertical) | Stage 4 `reachability_checks --fixed-fps 60`: 2818 checks / 561 attempts. The full route passed in the previous 112 px setup. This pass reran 74 vertical checks, without rerunning the route |
| Main walkable/blocking structures match collision | Passed (historical structure checks plus rework readability); art awaits lead | Stage 4 retains two-layer panoramas, normal-camera fracture evidence and collision checks. Rework readability passed 75 checks. Non-idle sprite overlap and four art items are listed separately. Final art signoff remains pending |
| All stage screenshots and GIFs present | Passed (historical files and observations plus rework observation of image 10) | Previous inventory: stage-1 had 69 PNGs, stage-2 had 13 PNGs + 6 GIFs, stage-3 had 18 PNGs, stage-4 had 60 PNGs, and the two stage 5 directories each had 11 PNGs plus two overviews and CSV records. Historical totals include rework/comparisons. Only image 10 was recaptured and opened this pass |
| README, P4 level document and known issues synchronized | Passed | Both current-state documents checked and new known-issues list established |
| Record frame times/input latency and classify stutter | Passed (historical measurements); subjective feel awaits lead | The previous pass recorded 11 actual-window scenarios and 12 inputs. Isolated long frames occurred, with no extra queued physics frame on idle input. Animation pacing cannot be judged from these measurements alone. This rework did not remeasure or optimize |

## Scope and environment

No new game systems, classes, configurations or asset components. Previous worktree changes in `CLAUDE.md`, `project.yaml`, `.gitignore`, `exports/` and `production/session-logs/` were retained, and root `project.godot` was unchanged. Previous SHA256 comparison with `.scratch/stage5-protected-before.json` found no differences. Rework covered only Bulwark width, one trap assertion's wait limit and comment, two QA documents and screenshot 10. No commit, push or branch switch.

Raw engine logs retain user-directory writes, system root-certificate reads, window GLES shader-cache writes and some pre-existing resource diagnostics at exit, recorded separately from assertions. Previous text-file `git diff --check` passed. The earlier full-scope check including PNGs failed because Git LFS could not write `.git/lfs/tmp`. The sandbox and LFS configuration were unchanged. Text path checks and asset hash verification were used instead. First-time playtesting, final feel/art signoff and full regression remain outside the completed results.

Hash comparison before and after this rework covered 6885 tracked and non-ignored untracked files. Only the five specified files changed with no additions or deletions. The other 10 body screenshots remained unchanged. Before/after diff checks on four text files had no whitespace errors, and tracked-code `git diff --check` passed. `vertical_slice_checks.gd` showed only the existing CRLF normalization diagnostic. No Godot processes remained and the branch was still `fix/slice-review-2026-11-03`.
