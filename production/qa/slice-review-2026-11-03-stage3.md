# Vertical slice changes: stage 3 (2026-11-04)

Work followed `CODEX_TASK_slice-review-stage3-2026-11-04.md` at the repository root and covered stage 3 only. Implementation, the seven specified suites and windowed evidence are complete.

The working branch remains `fix/slice-review-2026-11-03`. There was no commit, push or branch switch. Configuration, log and export changes present at the start were preserved. SHA-256 comparisons found no changes to protected files.

## Changes

- Shared code: the only new class, `PowerLine` (with its Godot UID), draws a 3-pixel-wide non-antialiased line in bright `#3fe0f5`. It supports a light traveling along a polyline, a completion signal and cancellation. `SliceBuilder.power_line()` creates wiring in the owning layer without adding collision.
- `SliceRoom.hint_camera()` temporarily changes the camera target and sets the movement multiplier to 0, then restores the target, multiplier and room framing limits when it ends or on respawn. It skips the move during testing or with reduced motion. Captures showed that the normal room limits cropped exits at the edge. After a failing regression reproduced this, the camera limits were temporarily lifted for the reveal.
- R5: the demonstration starts from the beginning on room entry or the first switch to Memory in the room. The terminal replays it. A and C switch sprites and spark at the contact on the input frame, lighting the matching wire segment. The lever drops immediately, but power and the door wait for the light to travel for about 1 second. The error prompt names the breaker, sparks appear at the wrong contact and closed contacts release in reverse order at 0.18-second intervals. Input is ignored during power-up and reset. Respawn cancels unfinished sequences.
- R7: replaced the valve and pump sequence with three states for power, bridge/gate distribution and the locking pin. An unpinned bridge prevents switching supply to the gate. The pin cannot be inserted before the bridge arrives. Power cuts have anti-crush protection, a pinned bridge stays up, and the gate closes on loss of power and reopens when supply returns. Respawn retains all three states.
- R7 feedback: power and distributor lever state sprites, steady lamps, upper and lower signs, identical wiring paths in both layers, a 0.2-second pin insertion, a slight dip and rebound of the bridge sprite alone, Present sparks and a small shake. The engineer's approximately 20.6-second loop synchronizes the non-colliding demonstration bridge, wiring and pin. The terminal can replay it.
- Arc: existing class `HoundVariant` lacked a dormancy interface, so `DORMANT`, `sleep()` and `wake()` were added to it without changing enemy stats. While dormant, Arc is visible but cannot attack, take a hit or be shoved. It wakes and enters C4 only when the gate is powered and Elias reaches F2 east in Present. Respawning before defeating it restores dormancy.
- Text: added 40 keys to `game/data/text.csv`. R5/R7 use `tr()`. Godot re-imported `text.en.translation`.
- Updated the new `puzzle_feedback_checks.gd` test, existing `vertical_slice_checks`, `slice_route_playthrough`, `moving_bridge_hitstop_checks`, `layer_state_checks`, `reachability_checks` and `capture_vertical_slice.gd`, plus `game/README.md` and the R7 and P4 sections of the level document.

No new image/audio assets or mechanism collision were added. Elias's actions, enemy stats, the v0.28 opening, `pressure_checks.gd` and R4 art were unchanged.

## Final layout and route

| Mechanism | Location | Behavior |
|---|---|---|
| R5 panel / main lever / service door | Original locations | A → C → lever → traveling light → door opens |
| R7 demonstration terminal | F1, x=15600 | Replay interaction in Memory only |
| R7 power | F1, x=15780 | Switch power on/off |
| R7 distributor | F2 west, x=16470, radius 60 | Up supplies the bridge, down the gate. Insert the pin before switching from bridge to gate. |
| R7 locking pin | F2 west bridgehead, x=16585, radius 60 | Insert at the upper stop. Cannot be withdrawn. |
| R7 checkpoint | F2 west, `r7_f2` | Recorded on first arrival. Losing to Arc no longer requires climbing the west stairs again. |
| Arc | F2 east, `F2_EAST.x + 220` | Combat begins after the mechanism is completed and the player reaches the east platform. |
| R7 exit | F3, original GATE | Opens with gate power and closes without it, retaining anti-crush protection. |

Route: turn on F1 power in Present → climb the west Memory stairs → raise the bridge, insert the pin and divert power to the gate on F2 west in Present → cross the bridge → fight Arc → take the east Memory stairs → pass the F3 gate in Present. Both stair flights and the Memory gates retain their original collisions.

## Check results

Godot: the repository's portable `4.7.2.stable.official.ed1daf0bf`. Only the seven suites in the task were run, along with the required resource import and windowed captures.

| Check | Result |
|---|---|
| `puzzle_feedback_checks` | 78 passed, exit 0 |
| `layer_state_checks` | 2,836 passed, exit 0 |
| `moving_bridge_hitstop_checks` | 435 passed, 20 hit-stops, exit 0 |
| `slice_collision_checks` | 35 passed, exit 0 |
| `vertical_slice_checks` | 74 passed, exit 0 |
| `slice_route_playthrough` | 52 passed, zero deaths, exit 0 |
| `reachability_checks` | 2,818 passed, 561 attempts, exit 0 |

Initial failing output is in `.scratch/stage3-red.txt`: the old code failed 45 of 60 checks, with no script parse errors. Adding checks for crush protection, respawn callback cancellation, spark position and camera behavior brought the new suite to 78. The new camera framing assertion first failed 1/78, recorded in `.scratch/stage3-camera-red.txt`.

Final output for the seven suites is combined in `.scratch/stage3-green.txt`, with individual raw outputs in `.scratch/stage3-<suite>.txt`. Two test-driver corrections were necessary:

1. The new test advances the moving bridge on actual physics frames and waits for `AnimatableBody2D` to commit its coordinates. All behavioral assertions remain.
2. The new R7 checkpoint changes the spawn reused by the old reachability sweep. Each attempt now uses the original fixed run-up coordinates and standing height. All 2,818 assertions and 561 attempts remain at their original thresholds. The corresponding failing log is `.scratch/stage3-reachability-checkpoint-red.txt`.

| Sweep | Farthest landing x before changes | Farthest landing x after changes |
|---|---:|---:|
| R7 Present | 17097.60 | 17097.60 |
| R7 Memory | 16828.93 | 16828.93 |
| R4 Present | 7877.55 | 7877.55 |

Reachability did not regress. The previous results are in `.scratch/stage3-reachability-before.txt`. `git diff --check` passed. The protected-file comparison is in `.scratch/stage3-protected-before.json`.

## Windowed evidence

Capture command:

```powershell
output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64_console.exe --path game --windowed -s res://tests/capture_vertical_slice.gd -- --stage3 --window=1280x720
```

Run result: OBSERVED — Each of the final 18 window-rendered 1280×720 captures was opened. They show the R5 traveling light and power state, R7 pin travel, wiring branches, the bridge held after gate closure and demonstrations in the two layers. The entire exit door is visible in the camera reveal.

Evidence directory: [stage-3/](evidence/slice-review-2026-11-03/stage-3/). Capture exited 0. Log: `.scratch/stage3-capture.txt`.

| File | Checked content |
|---|---|
| `01-r5-initial.png` | Initial breakers and dark wiring |
| `02-r5-a-closed.png` | A closed, first segment lit |
| `03-r5-a-c-closed.png` | A+C closed, second segment lit |
| `04-r5-power-pulse-halfway.png` | Light in transit, service door still closed |
| `05-r5-power-restored.png` | Entire line steadily lit, service door open |
| `06-r5-breaker-b-tripped.png` | B trip prompt and sparks at the corresponding contact |
| `07-r5-memory-demonstration.png` | Memory staff member demonstrating the panel |
| `08-r7-initial.png` | Power off, bus dark |
| `09-r7-power-on.png` | Power lever down, bus lit, gate still interlocked |
| `10-r7-bridge-raised.png` | Distributor set to bridge, bridge raised to F2, Arc still dormant |
| `11-r7-reroute-refused.png` | Attempt to supply the gate without inserting the pin refused |
| `12-r7-pin-inserted.png` | Pin slides into bridge frame, contact sparks |
| `13-r7-gate-camera-hint.png` | Exit as seen in the actual camera reveal |
| `14-r7-gate-open.png` | Gate raised, passage open |
| `15-r7-supplied-lines-overview.png` | Gate branch lit and bridge branch dark, overview of Present wiring |
| `16-r7-power-off-bridge-held-gate-closed.png` | Wiring dark with power off, bridge held, gate closed |
| `17-r7-memory-bridge-demonstration.png` | Engineer, demonstration bridge and inserted pin |
| `18-r7-memory-lines-overview.png` | Matching Memory wiring and demonstration bridge |

Captures used room entry positions and direct calls to the actual interactions to establish state. Some overviews adjusted camera center/zoom. The reveal image used the actual `hint_camera()`. The demonstration images waited for the real staff/engineer loops to reach their steps. These are staged captures, not results of a first-time blind playtest. The long horizontal R7 wires run above standing height and vertical wires follow fixtures and walls. Inspection found no wire crossing Elias's standing body and no Present state sprite leaking into the Memory demonstration.

## Log limits and outstanding verification

- The sandbox could not write `user://` logs or editor settings/caches. It also reported root certificate store read errors and windowed shader cache write errors. The raw logs retain these as environment errors, separate from gameplay logic results.
- Some existing scripts reported 1 CanvasItem RID, 7 ObjectDB objects and 4 resources still in use at exit. Stage 2 `.scratch/stage2-regression2/vertical_slice_checks.gd.txt` already showed these messages. Exit cleanup was outside this pass. "Passed" describes assertions and process exit status, and warnings remain in the logs.
- Independent read-only review found no mandatory implementation fixes. Two follow-up automation suggestions remain: cover all cross-layer state combinations for R7 control sprites and wiring, and fully assert restored output for the demonstration bridge, wiring and pin. Current automated checks cover the rules and replay timing, and the window captures cover representative display states.
- This stage's required implementation and windowed evidence are complete. Claude will run the full regression outside the sandbox, and the lead programmer will arrange a playtest with 5 first-time players. **Feel and first-time readability await confirmation.** Stage 4 has not begun.

## Missing sounds

The task excluded new audio systems and sound files for this stage. The following sounds are still missing:

- R5 breaker contacts closing, main lever movement and power coming on. Immediate sprite changes, contact sparks and the traveling light provide feedback.
- R5 trip and individual breaker reset sounds. The named prompt, sparks at the wrong contact and visible reverse-order reset provide feedback.
- R7 motor start/stop and distributor position changes. Lever direction, steady lamps and the active branch indicate the state.
- R7 pin insertion, mechanical locking and settling under load. Pin travel, a small dip and rebound of the bridge sprite, sparks and a slight screen shake convey these events.
- R7 mechanical sounds for bridge travel and gate drive/opening/closing. Actual motion, wiring state and the first door-opening camera reveal provide feedback.

## Stage 3 rework (2026-11-04)

Only three visuals in `r7_hydraulics.gd` were adjusted. The pin shared by both layers moved down to the height of the bridge-end structure and retracts inside the base. It is metallic gray with a 1 px highlight, and its contact sparks moved down to match. The end of the gate wire now runs to the top of the left jamb, with the stray segment below the gate removed. `_build_deck()` gained a layer argument. The Memory bridge passes KitCatalog's `&"memory"`, and the existing BOTH calls in `tower_pin_a` were confirmed to use the separate layer textures. Mechanism states, interlocks, collisions and animation durations were unchanged. A lowered or moving bridge still refuses the pin.

Run result: OBSERVED — Recaptured and opened images **12, 13, 15 and 17** in `stage-3/` at 1280×720 in a real window. The pin bears on the bridge end, no crossed segment remains below the gate, and the Memory bridge has no Present vines or damage. The other 14 file hashes matched. Targeted capture reused the original R7 flow with temporary entry point `.scratch/stage3-fix/capture_selected.gd`. Only `puzzle_feedback_checks` (78 passed) and `layer_state_checks` (2836 passed) ran. Both suites and the capture exited 0. `git diff --check` passed. Logs in `.scratch/stage3-fix/` retain the sandbox log/certificate/cache and exit-resource warnings above. Full regression remains with Claude. No commit, push or branch switch.
