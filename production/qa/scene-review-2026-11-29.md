# Scene corrections and puzzle feedback notes

Date: 2026-11-29. Comparison baseline: `9df58380c55e2b6aa8aba243ebd8272eeba3d1e0`.

## Changes by screenshot

| Image | Change |
|---|---|
| 1, 2 | Replaced the flat upper fill with a continuous concrete ceiling, beams and pipes using corresponding original assets in both layers. The roadway gains a 32 px visible top, dark front edge and oblique perspective joints for 2.5D thickness. The character still moves on the original horizontal plane |
| 3 | Retained the R3 blockage that teaches switching. Added an always-on service light and collapse warning. The upper level reads as an enclosed service void without adding a route that bypasses the tutorial |
| 4 | Completed structures on both sides of the broken roof while keeping the central opening truly outdoors. Removed four yellow/highlighted landing strips. Added jagged cross sections, exposed aggregate and bent rebar to the four actual banks of the crack and large break |
| 5, 6 | Treated Present as the later wasteland and Memory as the earlier intact facility. Removed the main central wall column behind the gantry, retaining the top mounting plate and foot. Memory keeps the intact column. The gantry and other landmarks still line up |
| 7 and the last panel image | Hid all three visible R5 power cables and replaced them with physical status lamps below breakers and the main lever. Dark gray means disconnected, dim amber connecting, cyan connected and orange trip/reset. Correct operation order is not pre-lit |

Image 8 duplicates image 6. Lever feedback follows the R5 panels in image 7 and the final image for both layers. This pass changes only R5 wiring visuals; the R7 pressure bridge retains its wiring feedback.

R5 still requires watching staff operate the controls in Memory and reproducing A → C → main lever in Present. Original power-up delay, wrong-order reset, door collision and checkpoint remain. Internal completion/cancel timers are retained, so hiding cables cannot open the door early or leave it stuck.

## Third image blockage: actionable suggestions

1. Keep Present buried and Memory passable. Players switch before entering the rubble and switch back beyond it where Present is clear.
2. Light the rubble and doorframe locally with a service lamp and add a collapse sign to explain the blockage visually. Both changes are in place.
3. Show the sealed upper service void with beams, pipes and panels. Avoid bright edges resembling platforms. A future walkable upper level would require a separate route change for collision, jump distances and teaching beyond simply adding a light.

## Integrating the two time layers

- Use shared gantries, window frames, mounting holes and column feet as visual references. Missing parts in the later world leave stubs and attachment marks at their original positions. This pass's middle column uses that approach.
- Rubble should collect below the destruction source, respecting the original load direction. For future art, prioritize damaged versions of the same fixtures over new fixtures at different positions.
- Retain the same major lighting direction and material palette across layers. Dust, rust, peeling paint, power loss and ambient brightness distinguish eras and reduce a pasted-on appearance.
- Use contact shadows and depth occlusion to integrate foreground, gantry and background. The player's walking plane stays unchanged.

## Actual runtime comparison

[Open the layer-switchable comparison](scene-review-2026-11-29.html). The 19 pairs are actual Godot window captures at identical positions. Memory power-on images call the existing demo controls directly without altering the player's puzzle state.

| Position | Before | After |
|---|---|---|
| Opening and roadway | ![Before](evidence/scene-review-2026-11-29/before/r1-present.png) | ![After](evidence/scene-review-2026-11-29/after/r1-present.png) |
| Memory ceiling | ![Before](evidence/scene-review-2026-11-29/before/r3-memory.png) | ![After](evidence/scene-review-2026-11-29/after/r3-memory.png) |
| Fracture | ![Before](evidence/scene-review-2026-11-29/before/r4-fault-present.png) | ![After](evidence/scene-review-2026-11-29/after/r4-fault-present.png) |
| Wasteland middle column | ![Before](evidence/scene-review-2026-11-29/before/r4-platform-present.png) | ![After](evidence/scene-review-2026-11-29/after/r4-platform-present.png) |
| Lever powered | ![Before](evidence/scene-review-2026-11-29/before/r5-powered.png) | ![After](evidence/scene-review-2026-11-29/after/r5-powered.png) |

## Verification

11 final suites passed:

| Suite | Actual output |
|---|---|
| `scene_revision_checks` | SCENE REVISION CHECKS PASSED (52), failures=0 |
| `puzzle_feedback_checks` | PUZZLE FEEDBACK CHECKS PASSED (78) |
| `layer_state_checks` | LAYER STATE CHECKS PASSED (2836) |
| `foundation_texture_checks` | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| `visual_environment_checks` | VISUAL ENVIRONMENT CHECKS PASSED (156), failures=0 |
| `vertical_slice_checks` | VERTICAL SLICE CHECKS PASSED (74) |
| `slice_route_playthrough` | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| `room_return_visibility_checks` | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| `r1_natural_prop_checks` | R1 NATURAL PROP CHECKS PASSED (79), failures=0 |
| `room_readability_checks` | ROOM READABILITY CHECKS PASSED (75) |
| `background_seam_checks` | BACKGROUND SEAM AUDIT: 0 observations {  }, 11 accepted |

- All 65 static collider rectangle and layer snapshots matched individually before/after. Player, enemies, camera, animation and project configuration did not change.
- The seam audit initially reported two era differences correctly after the middle column was removed. At the user's explicit request, only this x=8736 column gained narrowly bounded bays/footprint exceptions with reasons. Other checks remain. Final result: 0 new observations and 11 documented exceptions. Raw outputs are retained.
- Actual window captures had no script or shader compilation errors. Existing shader-cache user-directory diagnostics and some exit cleanup messages remain in logs.
- Performance records contain short 120-frame samples for R1, R4 and R7 on the same Iris Xe. They support comparisons in that environment without establishing stable 60 FPS.
- See the November 27 upload report for the existing timing-sensitive moving-bridge check. This pass changed neither its implementation nor assertions. Passing related suites does not imply full-project regression passed.

[Results and evidence](evidence/scene-review-2026-11-29/) include before/after images, raw logs, geometry snapshots and test results.
