# Stage 2 execution record (2026-11-04)

## Second rework (fix2, latest record)

This section covers the four items in `CODEX_TASK_slice-review-stage2-fix2-2026-11-04.md` on the existing stage 2 worktree. The earlier records below are retained as history. This section gives the current round's results. The branch and HEAD remain `fix/slice-review-2026-11-03` / `98c5274`, with no commit, push or branch switch.

### Four changes and their measurements

1. **Disable reduced apex gravity during hit reactions.** The gravity reduction condition in `game/player/player.gd` now includes `reaction_remaining <= 0`, so projectiles, shocks and other reactions use the original gravity. Hit parameters, jump compensation and other action logic were unchanged. Running `shot_reaction_checks` before the fix reproduced the failed short-hop landing recovery assertion (1/38). The same suite passed after the fix. Failing log: `.scratch/stage2-fix2-shot-red.txt`.
2. **Move the slide test's starting point closer, as designed.** The R1 start in both `vertical_slice_checks.gd` and `slice_route_playthrough.gd` is `CABLE_X - 110`. The original clearance and return-to-standing assertions remain. `motion_feel_checks.gd` adds a sweep against the actual R1 cable, starting stationary 20 to 200 px away in 10 px increments. Each attempt inputs one slide and no walking, retains the game's automatic crawl out from under a low ceiling, and requires the whole body to cross and stand up. Results follow.

| Measurement with the same probe | Legacy 98c5274 | This round |
|---|---:|---:|
| Travel over the full flat-ground slide cycle | 141.676590 px | 104.692276 px |
| Longest passing starting distance on the 10 px grid | 150 px | **110 px** |
| Next farther distance, which failed | 160 px | 120 px |
| Player center x after the farthest successful attempt | 1259.0992 | 1254.4967 |
| Center x required for the whole body to clear | >1252 | >1252 |

The "limit" is a measured lower bound with 10 px steps. Precision to 1 px was not claimed. The legacy flat-ground figure samples the whole dodge cycle, whereas the task cites about 136 px. Both cable sweeps used exactly the same function. The old project at `.scratch/stage2-old/game` was checked against `98c5274` for its `player.gd`, `player_texel1.tscn` and manifest. Only the test script was copied to that temporary project. Legacy log: `.scratch/stage2-fix2-cable-old.txt` (61 passed, exit 0). The new slide parameter remains `dodge_distance_scale=0.745`. The slide duration was not extended to pass the test.

3. **The R6 route script violated its takeoff precondition.** After walking left off the platform to `PLATFORM.x - 70`, `walk_to()` waited only for horizontal deceleration. It returned at `(13196.85, 529.362)` with `vy=693.749`, `is_on_floor=false` and coyote time already at 0. The first jump therefore consumed the only midair jump. The center peaked at only `y=462.358`, short of the roughly `y=426` needed for the platform, reproducing the original failure at `(13283.92, 545.996)`. In `double_jump_while_walking()` the script now waits for `is_on_floor()` before pressing jump for the first time, restoring the ground jump followed by the double jump. The center reached `y=399.943` and landed on the platform at `(13403.52, 425.925)`. The original route assertion and gameplay jump parameters were retained.

All eight grounded takeoffs succeeded. Peak center `y=399.944–399.959`, final center on the platform `y=425.925`:

| Target distance from platform | Actual distance, standing start | Actual distance, running start | Standing / running result |
|---|---:|---:|---|
| 40 px | 40 px | 34.93 px | Both passed |
| 70 px | 70 px | 64.93 px | Both passed |
| 100 px | 100 px | 94.93 px | Both passed |
| 140 px | 140 px | 134.93 px | Both passed |

The run-up began 220 px behind the target and jump was pressed when crossing the threshold at 368.18 px/s. Discrete 60 Hz steps account for the differences in actual distance. Probe: `.scratch/stage2-fix2-r6-probe.gd`. Before and after logs: `.scratch/stage2-fix2-r6-red-engine.txt`, `.scratch/stage2-fix2-r6-green-engine.txt`. The first had 1/20 failures and the second passed 20/20. The terminal wrapper emitted certificate/resource warnings, so its exit was not recorded as a clean pass.

4. **Reuse the world and time the reachability checks.** `reachability_checks.gd` reuses one world for both R7 layers, the R4 sweep and the forward route, reducing world creation from 4 to 2. Each attempt resets position, velocity, input, coyote time, midair jump and apex state directly. Repeated `respawn()` and full-room layer traversals were removed. Only actual switches trigger a refresh. All 11 takeoff positions and 16 second-jump timings were retained (including 32, 34, 36, 38, 40, 42, 44, 46), with all combinations in Memory as well: 528 double jumps + 33 single jumps = **561 attempts and 2818 assertions**. Each of the three sweeps included 80 coyote double jumps. Every second jump actually executed and the far-bank assertion was unchanged.

The standalone command below removes real-time waiting. Physics still runs at 60 Hz with 1/60 second per step and `Engine.time_scale=1`. No input or observation ticks are skipped:

```powershell
& 'output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe' --headless --fixed-fps 60 --path game -s res://tests/reachability_checks.gd
```

First exclusive run: **25.670 s** internal, **26.571 s** including startup. Final sequential verification: **23.405 s** internal, **24.162 s** total. Both exited 0 and met the standalone command's <120 s target. A normal run without `--fixed-fps 60` advances in real time and was not claimed to finish within 120 s. Claude should use the parameters above for this suite during full regression.

| Sweep | Farthest center x within platform height | Start x of far bank |
|---|---:|---:|
| R7 Present, bridge down | 17097.60 | 17130 |
| R7 Memory | 16828.93 | 17130 |
| R4 Present | 7877.55 | 7910 |

These figures match the previous complete passing run. The R4 forward layer-switch route landed at `(8049.163, 545.924)` in Present. Both gaps remain 510 px. Exclusive timing log: `.scratch/stage2-fix2-reachability-green.txt`.

### Sequential checks this round

The five suites ran in task order. Full output and exit codes are at `.scratch/stage2-fix2-green.txt`. Only reachability used the accelerated fixed-step command above. The others used normal headless commands.

| Suite | Result | Time including startup |
|---|---|---:|
| `shot_reaction_checks` | 38 passed, exit 0 | 7.635 s |
| `vertical_slice_checks` | 71 passed, exit 0 | 89.089 s |
| `motion_feel_checks` | 426 passed, exit 0 | 21.863 s |
| `reachability_checks` | 2818 assertions / 561 attempts passed, exit 0 | 24.162 s |
| `slice_route_playthrough` | 44 passed, exit 0. Reached R8, health=5, deaths=0. | 100.126 s |

Motion recheck: braking took 5 ticks / 12.0453 px, a light landing in motion took 3 ticks, a full jump took 41 ticks (formerly 37) and peaked at 113.915573 px (formerly 114.035706), and a slide took 20 ticks / 104.692276 px. The agreed `run_decel=4500` parameters, apex factor 0.5 and threshold 100 were retained.

The full route completed normally in real-time headless mode without a timeout or early exit. `git diff --check` passed. Protected files and manifest SHA256 values matched at the start and end. Branch and HEAD were unchanged. Other pre-existing worktree changes were preserved.

Logs retain the sandbox's inability to write `user://` logs, root certificate store read errors, and RID / ObjectDB / resource warnings on exit from some suites. "Passed" describes assertions and exit status. Claude will rerun the full regression. **The lead programmer still needs to playtest the subjective feel.** This round changed no art assets. The screenshots and GIFs below are from earlier rounds.

---

## Records of the two previous rounds (historical)

Followed `CODEX_TASK_slice-review-stage2-2026-11-04.md` and the current `CODEX_TASK_slice-review-stage2-fix-2026-11-04.md` for rework on the existing stage 2 worktree. Kept the `fix/slice-review-2026-11-03` branch and stage 1 HEAD `98c5274`, without a commit, push or branch switch. The manifest and sprites were unchanged, art was not re-exported, and stages 3/4 were not started.

## Four items in this rework

1. **Prevent running in place against a wall.** First added checks on real walls for 30 consecutive ticks on both sides plus full-speed impacts. Then changed the movement condition in `_grounded()` to `p.move_input != 0.0 and not p.is_on_wall()`. A stationary player pushing against the wall stays in `idle` / `idle_armed`. A full-speed impact displays `run_stop` ticks 8–13, then returns to idle. Holding the key does not restart the run.
2. **Ground the R4 landmark pillar.** Changed 7830 in `COLUMNS` to 7956, 46 px from the east edge of `FAULT.y = 7910`. Added assertions that all pillar centers lie outside the `CRACK` and `FAULT` intervals. Before the pillar fix, only this assertion failed in the full sweep (1/2818).
3. **Complete the reachability timings.** `DOUBLE_AT` now uses the specified 16 timings including ticks 36–40. Fixed the test's early-out on a fall so that the second jumps on ticks 48/50 can actually execute. The existing crossing test includes half the body width and landing height at the far bank. It was retained and documented. None of the 561 attempts crossed, so both 510 px gaps and the existing 510 px P2 record remain. The condition for extending to 550 px was not met.
4. **Map captures.** A minimal extension to `capture_stage1.gd`'s `--stage2-maps-only` mode saved 5 window-rendered PNGs: both R4 layers, R7 Present with the bridge down/up, and R7 Memory. Each was opened and checked. Observations follow below.

## Changes

| File | Changes |
|---|---|
| `game/player/player.gd` | Exported ground braking, reduced apex gravity and slide distance parameters. Only ground input release/reversal uses the new deceleration. Both jumps compensate takeoff speed using the task formula. The slide scales only its own root motion and keeps its duration and invulnerability window. |
| `game/player/elias_visual.gd` | Fixed run-start playback rate. Braking plays its last 6 ticks starting at tick 8. Turns follow input immediately and restart from tick 3. Moving light landings show 3 ticks, heavy landings enter a run on tick 7, and stationary landings play the full action. |
| `game/player/player_texel1.tscn` | Enabled new values only for the slice player. The visuals use existing `motion_from_manifest` to distinguish the slice from v0.28, preserving the old opening's run start, turns and landings. The old turn state survives only as `_opening_turn_to`. |
| `game/slice/rooms/r4_transfer.gd` | Gap at `(7400, 7910)`, gate at 8100 and shaft width derived from the gap. Moved the floating pillar to 7956 this round. |
| `game/slice/rooms/r7_hydraulics.gd` | Changed the bridge opening to `(16620, 17130)` and aligned both platform ends. Reused the existing bridge texture to span the widened deck, cropping the last piece. Mechanism rules were retained. |
| `game/tests/motion_feel_checks.gd` | Real `player_texel1` behavior checks tick by tick. Added stationary wall contact from both directions and braking after a full-speed wall impact. Retained checks for attacking during turns, complete stationary landings, the R1 cable and the opening. |
| `game/tests/reachability_checks.gd` | Sweeps run-ups, coyote time and single/double jumps in three room/layer combinations. Expanded to 561 attempts and fixed early exit before late second jumps. Verifies the R4 forward layer-switch route and the landmark pillar's support. |
| `game/tests/background_seam_checks.gd` | Updated the R7 bridge opening rectangle coordinates. This suite was not run under the task instructions. |
| `game/tests/slice_route_playthrough.gd` | Moved the R1 slide start from 170 px in advance to a body-width-based position close to the cable, retaining the real-input route assertion. |
| `design/levels/vertical-slice-outer-core.md` | Updated the normal P2 gap to 4.25 EH / 510 px and documented the double jump including coyote time and the approximately 190 px window to switch back. |
| `game/tests/capture_motion_compare.gd` | The same script captured six sequences of actual window-rendered frames and per-frame data from the old and new projects. |
| `game/tests/capture_stage1.gd` | Reused the capture tool for 5 new stage 2 map screenshots. Framing is calculated from room constants. In R7 the actual mechanism and platform physics raise the bridge. |

The attack direction check passed, so no new attack logic was needed. Airborne horizontal acceleration, coyote time, input buffering, attack lunges and combo windows were unchanged.

## Final values and measurements

| Item | Final value / result |
|---|---|
| `run_decel` | 4500, default 1900. Releasing input at full speed reaches zero in 5 ticks over 12.0453 px. The old version took 12 ticks / 32.6663 px. |
| `apex_gravity_scale` / `apex_hang_speed` | 0.5 / 100, default factor 1. A full jump lasts 41 ticks, up 4 from 37. |
| Full jump peak | New 113.915573 px, old 114.035706 px, difference -0.120133 px. The old value came from 98c5274 and was recorded in the test constants. |
| `dodge_distance_scale` | 0.745, default 1. The initial value of about 0.77 yielded 108.247375 px. Reducing it to 0.745 produced 104.692276 px. |
| Slide duration | Same manifest cancel duration. The test loop covers 20 ticks including the finishing tick. Invulnerability start and end were unchanged. |
| R1 cable | After one slide the center reached x=1261.1921, cleared the full-body threshold of x>1252 and returned to standing. |
| Visual transitions | Run start rate=1. Braking shows ticks 8–13. A turn lasts at most 5 ticks and restarts on reversed input. A moving light landing shows 3 ticks. A heavy landing shows ticks 0–6 and enters the run on tick 7. |
| Map distances | R4 and R7 both have 510 px gaps. Neither required an increase to 550 px. |

## Check

This round used the repository's Godot 4.7.2 and ran only `motion_feel_checks` and `reachability_checks`. The failing baseline came from the stage 2 worktree before this fix, not 98c5274. Legacy comparison logs from the previous stage 2 work remain at `.scratch/stage2-motion-red.txt` and `.scratch/stage2-reach-red.txt`.

| Suite | Failing / passing results |
|---|---|
| `motion_feel_checks` | This round 122/379 failed before the fix, then 367 passed with exit 0. The count depends on the branch after wall impact: the failing version kept running, while the fixed one showed braking for 6 ticks, followed by a separate check of the complete braking sequence. Existing turn and light landing checks passed. |
| `reachability_checks` | After expanding the sweep and fixing early exit, only the pillar position failed (1/2818). With the pillar fixed, 2818 passed over 561 attempts, exit 0. |
| `action_checks` | Not run this round. The previous stage 2 record had 38 passes. |
| `traversal_checks` | Not run this round. The previous stage 2 record had 50 passes. |
| `combat_checks` | Not run this round. The previous stage 2 record had 45 passes. |
| `slice_route_playthrough` | Run by Claude outside the sandbox. |

For each room/layer, reachability sweeps 11 takeoff positions × 16 second-jump timings. This gives 176 actual double jumps (80 using coyote time) plus 11 single jumps. Timings: `[5, 10, 15, 20, 25, 30, 32, 34, 36, 38, 40, 42, 44, 46, 48, 50]`. Across the three groups, 528 double jumps + 33 single jumps = 561 attempts, with no bypasses. The R4 route taking off in Present, switching to Memory midair and returning to Present before the gate succeeded and ended at `(8049.163, 545.924)`.

Crossing is judged jointly by `is_on_floor()`, center `x >= far_edge - body_size.x / 2` and foot height `<= floor_y + 2`. Body width is 32 px. The center thresholds for crossing in R7 / R4 are 17114 / 7894 respectively.

| Location | Farthest center x within platform height | Start x of far bank |
|---|---:|---:|
| R7 Present, bridge down | 17097.60 | 17130 |
| R7 Memory | 16828.93 | 17130 |
| R4 Present | 7877.55 | 7910 |

Combined failing and passing output from this round is at `.scratch/stage2-fix-red.txt` and `.scratch/stage2-fix-green.txt`. Individual reachability sweeps and exit codes are also at `.scratch/stage2-fix-reachability-red.txt` and `.scratch/stage2-fix-reachability-green.txt`. After the motion checks passed in normal mode, `--fixed-fps 60` produced the same 367 passes and all the same measurements. Reachability used this option to disable real-time waiting, with physics still at 60 Hz and 1/60 second per frame and `Engine.time_scale` unchanged. The expanded sweep initially exposed the early exit before the second jump at ticks 48/50. The failing log retains that result. After the fix all 176 second jumps executed in every group.

Claude handles the full regression and `slice_route_playthrough` outside the sandbox. Logs retain sandbox write failures for `user://` and certificate store read errors. The user directory and sandbox were unchanged.

## Evidence

Directory: `production/qa/evidence/slice-review-2026-11-03/stage-2/`.

All 5 new captures are real Godot window renders at 1280×720. Each was opened and contained a complete scene with no empty frames. Command: `Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/capture_stage1.gd -- --stage2-maps-only`.

| Screenshot | What was visible |
|---|---|
| `01-r4-fault-present.png` | The entire gap and both banks fit in the same frame. The east landmark pillar base rests on the platform, clear of the pit. Layer rules hide the Memory gate in Present, but its corresponding position and the pillar are visible. |
| `02-r4-fault-memory.png` | Continuous floor spans the corresponding gap. The pillar aligns with its Present counterpart, and the divider ahead and east gate are visible. |
| `03-r7-bridge-present-lowered.png` | The full F2 bridge opening is visible, with the deck on the bottom level. The deck texture covers the entire width. The distributor is on the left and the exit gate is visible in the upper right. |
| `04-r7-bridge-present-raised.png` | The raised deck meets both F2 platforms, with a continuous texture across the widened span and no exposed tail. The distributor and upper-right gate remain in frame. |
| `05-r7-bridge-memory.png` | The Memory bridge opening, both stacked gates on the left, distributor and upper-right gate are visible, with the complete stair flight to the upper level. |

Capture exited 0. Log: `.scratch/stage2-fix-map-capture.txt`. It retains shader cache write failures and exit warnings about RID / ObjectDB / remaining resources, so the run was not warning-free.

The following evidence comes from the previous stage 2 run and was not recaptured: six `old | new` GIFs (`run-start-old-new.gif`, `run-stop-old-new.gif`, `turn-old-new.gif`, `light-land-old-new.gif`, `heavy-land-old-new.gif` and `jump-old-new.gif`), with 296 frames on each side. Each has a side-by-side PNG preview. There are also complete old/new window PNGs, `samples-old.csv` and `samples-new.csv`. The previous review inspected multiple final images. In the heavy landing preview, at tick 44 the new version had entered run while the old version was still in heavy_land.

Both sides of the previous motion capture used a real player, the same flat-floor ruler and a fixed camera. Rendered frames remain at `.scratch/stage2-capture-old/` and `.scratch/stage2-capture-new/`. SHA256 for the capture script was `521DCF2FE3F6BC054992C7DEFFF0C19AB317C3A02941D8D3822FF2AC2042686A`, identical in both projects. Writes to the old project were confined to `.scratch`. The contact sheet script `.scratch/stage2_motion_gifs.py` used the existing Anaconda/Pillow, adding no dependency.

## Scope and pending review

Pre-existing changes to `CLAUDE.md`, `project.yaml`, `.gitignore`, `exports/` and `production/session-logs/` were preserved. Protected-file SHA256 values matched the pre-run snapshot. The root `project.godot`, manifest and sprites were unchanged.

Work stopped after the code, automated checks and comparison evidence were complete. The lead programmer still needs to playtest the feel. Animation polish, the three R7 mechanisms and R4 collapse art were deferred to later stages as directed. Playtest acceptance was not claimed.
