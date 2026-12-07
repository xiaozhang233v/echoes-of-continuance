# Verification of the new-demo upload copy

Date: 2026-11-27. Baseline: `66a29c501c49fde4e9ac2c4fb842fce2596320e3` on remote `demo`. Godot 4.7.2 / GL Compatibility.

## Automated checks

Of the first 17 suites, 16 passed and 1 had the same timing-sensitive failure as the baseline. Logic checks used `--headless --fixed-fps 60`. The moving-bridge hitstop check depends on the real clock and ran separately with `--headless --max-fps 60`.

| Suite | Result | Actual output |
|---|---|---|
| `room_return_visibility_checks` | Passed | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| `room_return_input_checks` | Passed | ROOM RETURN INPUT CHECKS PASSED (302), failures=0 |
| `r1_natural_prop_checks` | Passed | R1 NATURAL PROP CHECKS PASSED (79), failures=0 |
| `visual_environment_checks` | Passed | VISUAL ENVIRONMENT CHECKS PASSED (156), failures=0 |
| `camera_pixel_checks` | Passed | CAMERA PIXEL CHECKS PASSED (4) |
| `motion_feel_checks` | Passed | MOTION FEEL CHECKS PASSED (575) |
| `vertical_slice_checks` | Passed | VERTICAL SLICE CHECKS PASSED (74) |
| `slice_route_playthrough` | Passed | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| `layer_state_checks` | Passed | LAYER STATE CHECKS PASSED (2836) |
| `puzzle_feedback_checks` | Passed | PUZZLE FEEDBACK CHECKS PASSED (78) |
| `room_readability_checks` | Passed | ROOM READABILITY CHECKS PASSED (75) |
| `reachability_checks` | Passed | REACHABILITY CHECKS PASSED (2818; 561 attempts) |
| `enemy_body_checks` | Passed | ENEMY BODY CHECKS PASSED (47) |
| `combat_checks` | Passed | COMBAT CHECKS PASSED (45) |
| `variant_and_feel_checks` | Passed | VARIANT AND FEEL CHECKS PASSED (55) |
| `background_seam_checks` | Passed | BACKGROUND SEAM AUDIT: 0 observations {  }, 9 accepted |
| `moving_bridge_hitstop_checks` | Intermittent local failure, see below | FAIL: impact 20 resumes without a jump; MOVING BRIDGE HITSTOP CHECKS FAILED 1/415 |

All 6 suites rerun after the November 27 foundation correction passed:

| Suite | Result | Actual output |
|---|---|---|
| `foundation_texture_checks` | Passed | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| `visual_environment_checks` | Passed | VISUAL ENVIRONMENT CHECKS PASSED (156), failures=0 |
| `r1_natural_prop_checks` | Passed | R1 NATURAL PROP CHECKS PASSED (79), failures=0 |
| `vertical_slice_checks` | Passed | VERTICAL SLICE CHECKS PASSED (74) |
| `room_return_visibility_checks` | Passed | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| `slice_route_playthrough` | Passed | SLICE ROUTE PLAYTHROUGH PASSED (52) |

## Moving-bridge check against the original

The initial run failed the `resumes without a jump` assertion on impact 20. The first failure was retained, then the baseline and upload copy were each run independently three times without changing the test or impact logic:

| Comparison | Run | Result |
|---|---|---|
| Original demo | 1 | FAIL: impact 20 resumes without a jump; MOVING BRIDGE HITSTOP CHECKS FAILED 1/417 |
| Upload copy | 1 | FAIL: impact 18 resumes without a jump; MOVING BRIDGE HITSTOP CHECKS FAILED 1/415 |
| Original demo | 2 | MOVING BRIDGE HITSTOP CHECKS PASSED (419; 20 impacts) |
| Upload copy | 2 | MOVING BRIDGE HITSTOP CHECKS PASSED (415; 20 impacts) |
| Original demo | 3 | FAIL: impact 19 resumes without a jump; MOVING BRIDGE HITSTOP CHECKS FAILED 1/423 |
| Upload copy | 3 | FAIL: impact 19 resumes without a jump; MOVING BRIDGE HITSTOP CHECKS FAILED 1/427 |

Both versions passed once and failed twice in the same way, so this remains a known intermittent local check failure. The batch did not pass in full and the reruns do not replace the first failure. This pass made no changes to physics, hitstop or tolerances. The root cause had yet to be identified.

## Visuals, layout and scope

- All **65 static colliders** match the baseline after the final foundation correction, rectangle by rectangle and collision layer by collision layer.
- The upload copy produced **19 actual window captures** of both layers in R1–R8, the window views and the cables, without script or shader compilation errors. The repository retains 4 representative final shots and the full capture set is stored locally.
- [Final R1](evidence/demo-upload-2026-11-27/final/r1-present.png), [R3 Memory](evidence/demo-upload-2026-11-27/final/r3-memory.png), [R7](evidence/demo-upload-2026-11-27/final/r7-present.png), [R8](evidence/demo-upload-2026-11-27/final/r8-present.png).
- The [foundation correction](foundation-polish-2026-11-27.md) includes before/after shots at the location the user identified. They confirm that the black silhouette on the left is gone and the original image detail has returned. The 2298 added checks also passed in the actual desktop project.
- The player, enemies, camera, character textures and manifest come from the remote demo. The project configuration explicitly retains 60 Hz and the English fallback.
- The local window log contains a shader-cache user-directory write diagnostic. Some existing checks log resource-cleanup diagnostics on exit. The raw logs retain these separately from script/shader compilation errors.
- The capture script positions the character and disables enemies for visual comparison. These captures do not establish a human playthrough, input latency or stable 60 FPS.

[Raw results and logs](evidence/demo-upload-2026-11-27/) · [Changes from the original](../../docs/demo-update-2026-11-26.md).
