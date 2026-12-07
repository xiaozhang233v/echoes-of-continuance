Stage 1 execution record (2026-11-03)

Work covered task items 1-A, 1-B, 1-C and 1-D only. The current `fix/slice-review-2026-11-03` branch was retained without a commit, push or branch switch. Existing worktree changes to CLAUDE.md, project.yaml, .gitignore, exports/, production/session-logs/ and the root project.godot were left intact. R7 respawn, power persistence and rearrangement of its three mechanisms are scheduled for stage 3.

Game files changed in this pass:

| File | Changes |
|---|---|
| `game/slice/slice_builder.gd` | Added a small `state_piece()` helper that assigns layer groups to the parent, letting individual state sprites retain their own visibility. Limited the Memory gate's collision height to that of the existing sprite. |
| `game/slice/rooms/r2_corridor.gd` | Applied the state sprite helper to the vent. The localized English pounce hint teaches sliding back or jumping clear and waiting for a miss. K is prompted only after a pin. |
| `game/slice/rooms/r5_staff.gd` | Isolated the Present and Memory panels. State sprites, the main lever, service door collision and interaction prompts all refresh from progress/is_powered on a wrong sequence, respawn or direct power restoration. |
| `game/core/feel/feel_fx.gd` | Hit-stop signals a freeze while keeping a positive physics step. FX resume at the original real-time deadline. Rework restored the original assignment to `slow_motion`. |
| `game/slice/slice_world.gd` | Tracks the freeze flag, suspends gameplay physics callbacks and restores those previously enabled. Preserves collision, FX, camera, HUD and reading-card pause ownership. |
| `game/slice/rooms/r7_hydraulics.gd` | Cropped the last artwork on each stair flight to the remaining 87 px. Preserved the original 435×300 slopes, Memory restriction, layout and existing mechanism rules. The mid-bridge barrier now has two 304 px gates: the lower one remains at y=296..600 and the upper one covers y=-8..296. Each collision shape matches its sprite. |
| `game/data/text.csv`, `game/data/text.en.translation` | Added `R2_POUNCE_HINT` and imported it with Godot. |

Added `game/tests/layer_state_checks.gd`, `moving_bridge_hitstop_checks.gd`, `slice_collision_checks.gd` and `capture_stage1.gd` with their Godot UIDs. Rework added `reachability_checks.gd` for the actual R7 only, and a `--r7-barrier-only` argument for the existing capture script. This record and the evidence in the designated directory were added. No gameplay system, framework, dependency or game asset was introduced. Item 1-B used the preferred gameplay freeze and avoided using a time_scale floor for hit-stop. Rework removed the positive-value guard from the slow-motion parameter, restoring `slow_motion` to `_slow_scale = time_scale`.

Used the specified `output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe` (actual version 4.7.2.stable.official.ed1daf0bf). **The task's 27/29 legacy baseline holds.** Claude ran it outside the Codex sandbox: the legacy non-rendering `*_checks.gd`, `slice_route_playthrough.gd` and `playthrough.gd` totaled 29 suites, of which 27 passed. Only `foreground_freight_checks` failed 2/9 checks and `foreground_motion_checks` timed out.

The previous run missed `tests/playthrough.gd` and incorrectly counted 26 `*_render_checks.gd` rendering suites that wait for a draw frame in headless mode. They are outside the 29-suite baseline. The 5/82 failures in `run_checks` and the save assertion failures, null FileAccess errors and timeout in `pressure_checks` all arose because the sandbox could not write to the user directory. Claude verified that both suites pass outside the sandbox. The previous raw records remain at `.scratch/stage1-baseline.txt`, `.scratch/stage1-baseline-logs/` and `.scratch/stage1-regression.txt`. This paragraph supersedes their baseline and full-regression conclusions.

The previous round's new tests failed against the old code before fixes began. Their combined output is in `.scratch/stage1-red.txt`. The initial failures for the first three suites below come from that round. The latest collision pass and both R7 reachability results are from this round:

| New test | Before fix | After fix |
|---|---|---|
| `layer_state_checks.gd` | 1371/2834 failed | 2834 passed. Switched layers 20 times in each of four R5 phases and 20 times both before and after the R2 ambush. Rechecked the existing safe visibility hierarchy in R1/R3/R6/R7. |
| `moving_bridge_hitstop_checks.gd` | 5/17 failed. Position/velocity became non-finite on the actual R7 bridge. | Passed 20 consecutive hit-stops with finite position and velocity and no teleportation. Passed freeze/resume, animation, FX/HUD/camera, late-joining projectiles, overlapping card pauses and restoration of previously disabled enemies. The sample assertion count varies with the actual frame count. |
| `slice_collision_checks.gd` | 9/33 failed | Before rework, all 33 passed with seven Memory gates, and both R7 stair flights ended at the original slope endpoints. After rework, all 35 passed with eight gates. |
| `reachability_checks.gd` (new this round) | 9/36 failed before this rework. All nine attempts landed on F2 east in Memory. | With the upper gate, all 36 passed. All nine attempts stopped at x≈16853.92 short of F2 east. |

Pre-rework passing output is in `.scratch/stage1-layer-green.txt`, `.scratch/stage1-bridge-green.txt` and `.scratch/stage1-collision-green.txt`. New test output from the previous full run is combined in `.scratch/stage1-green.txt`. The previous sandbox regression records are in `.scratch/stage1-regression.txt` and `.scratch/stage1-regression-logs/`. Each rendering/foreground motion suite had a 60-second limit and the others had 180 seconds each.

This round first added the R7 test and saved the failing output to `.scratch/stage1-fix-red.txt`. After adding the upper gate, the passing output was saved to `.scratch/stage1-fix-green.txt`. Each attempt first removed `room.arc`, set the world layer, player layer and `player.collision_mask = world.body_mask(1)`, then called `apply_layer()`. The run-up began at x=16480 on F2 west. Three takeoff thresholds (16704/16708/16712) and three initial hold durations (34/38/42 frames) gave nine attempts, holding right throughout. Release jump for 2 frames and press again for 14. Logged physical takeoff coordinates at discrete physics steps were about 16705.07/16711.21/16717.34. After both presses, wait for landing or y≥700. Old code could land on the lower gate first, so ending the test there would miss the second press.

This round ran only the five checks specified by the user. Claude handles the full regression outside the Codex sandbox:

| Check | This round | Output |
|---|---|---|
| `reachability_checks` | 36 passed. None of the nine attempts cleared the Memory gate. | `.scratch/stage1-fix-green.txt` |
| `slice_collision_checks` | 35 passed, covering eight Memory gates. | `.scratch/stage1-fix-collision.txt` |
| `moving_bridge_hitstop_checks` | 437 passed, with 20 consecutive hit-stops. | `.scratch/stage1-fix-bridge.txt` |
| `layer_state_checks` | 2834 passed. | `.scratch/stage1-fix-layer.txt` |
| `slice_route_playthrough` | 44 passed in 102.4 seconds, health=5, deaths=0. | `.scratch/stage1-fix-route.txt` |

Screenshots are in `production/qa/evidence/slice-review-2026-11-03/stage-1/`. The previous round recorded 61 live captures and 7 check summary sheets. This round used the existing `capture_stage1.gd -- --r7-barrier-only` to recapture only the mid-bridge gate in R7 Memory, adding `01-r7-memory-bridge-gates.png`. The other rooms were not recaptured. Original images remain as historical evidence.

| File range | Contents |
|---|---|
| `01-r5-…` through `08-r5-…` | R5 panel and service door in both layers before and after power restoration. |
| `09-collision-…` through `50-collision-…` | 42 sectional collision views of both layers in R1–R8. |
| `01-hitstop-old-…` through `05-hitstop-old-…` | Five frames before the fix. The old hit-stop actually moved Elias to x≈6271. |
| `51-hitstop-new-…` through `55-hitstop-new-…` | Five frames after the fix. Elias stays on the bridge at x=16900 while FX continue. The bridge and player then resume moving. |
| `56-r2-pounce-hint.png` | Complete new English hint with no premature K prompt. |
| `qa-contact-r1.png` through `qa-contact-r7.png` | Check summary sheets generated from the original screenshots and inspected. |
| `01-r7-memory-bridge-gates.png` (this round) | Upper and lower mid-bridge gates in R7 Memory with collision debugging. One image covers y=-8..600. |

Run result: OBSERVED — Opened this round's `01-r7-memory-bridge-gates.png`. Both gates are fully visible and meet at y=296. The F2 bridge opening and gate position are clear. The windowed run saved one screenshot. Log: `.scratch/stage1-fix-capture.txt`. The lead programmer can assess the subjective feel during review.

Collision checklist (retains the previous room-by-room review, with R7 updated from this round's test and capture):

| Room | Result and outstanding items |
|---|---|
| R1 | Floor top, stacked lockers and cable lower edge broadly match collision. Pod door state is retained across switches. |
| R2 | No new obvious floor or ceiling misalignment. Vent state follows the layer switch. |
| R3 | Collapsed debris corresponds to the roughly 304 px passage structure. The Memory gate has no hidden collision above it. Workbench state is retained. |
| R4 | Four Memory gate colliders shrank from 432 px to the sprite height of 304 px. The two layers retain their distinct fracture layouts. An existing invisible collision extends about 127 px above the FAR_BURIED blockage: world x=8900–8980, y=168–295, approximately screen x=708–788, y=168–295 in `23-collision-r4-present-3.png`. Recorded for a later layout/art stage. |
| R5 | The unpowered service door blocks both layers and releases when powered. Door art, breakers, lever and prompts match the logic. |
| R6 | Platforms, floor, low-ceiling corridor and hatch surface line up. The hatch's existing parent group is correct and its open/close collision regression passed. Puddle readability remains for a later stage. |
| R7 | Both stair flights end with the original slopes and are walkable only in Memory. Two 304 px gates form the central barrier: lower y=296..600 as before, upper y=-8..296, each with matching collision. Bridge and exit gate retain their original rules. The collapsed Present ramp is still nonwalkable decoration with a readability issue. No Present stair collision was added. |
| R8 | No new obvious misalignment along either layer's continuous floor or ceiling. Observation window and ending logic were outside this stage. |

Godot's collision debug draw shows both layers simultaneously. A blue box in a capture does not by itself show that the active layer blocks passage. The previous round verified collision_layer. No Memory stairs or floors were added to Present on the basis of these images.

Present has another existing issue: a double jump can clear the gap while the bridge is down. Claude succeeded in 6 of 77 attempts outside the sandbox. The window is frame-sensitive and predates this stage. The fix is deferred to stage 2/3.

The sandbox could not write `user://logs`, and legacy save suites also encountered failures writing to the user directory. The save path and sandbox were left intact. Raw logs for the checks and windowed capture retain the user log, certificate store and render cache errors. The screenshot was saved and inspected. Stages 2–5 were not started. R7 respawn is explicitly deferred to stage 3.
