# Demo upload verification · 2026-11-30

2026-12-03 follow-up snapshot: the [update notes](../../docs/demo-update-2026-11-30.md#final-cleanup-2026-12-03) cover the latest local textures, offices and seam cleanup. [Results and raw logs for 19 new suites](evidence/demo-final-2026-12-03/results.json) are stored separately. This report retains the historical failures.

Subsequent fix: this report preserves the original upload snapshot failures. See the [moving-bridge hitstop fix](hitstop-fix-2026-11-30.md) for the diagnosis, fix and new regression results. The statement below that the root cause had not been identified describes the status at upload time.

The target was the existing new-demo branch. Before upload, the remote head was 9df58380c55e2b6aa8aba243ebd8272eeba3d1e0, matching the local parent commit. A normal appended commit preserved the full existing history.

Open game/project.godot. Verification used Godot 4.7.2 / GL Compatibility. The functional source matches the desktop demo. Configuration differences are limited to editor formatting and explicit retention of defaults. The latest R1 check confirms exactly one central wall-mounted TV in each world.

## Checks for this upload

25 logic and scene suites passed using --headless --fixed-fps 60. Route and chase regressions made the player invincible and disabled unrelated enemies as needed to verify triggers and traversability. They do not establish human difficulty or performance.

| Check | Actual output |
| --- | --- |
| office_model_checks | OFFICE MODEL CHECKS PASSED (56), failures=0 |
| independent_world_checks | INDEPENDENT WORLD CHECKS PASSED (24), failures=0 |
| memory_machine_route | MEMORY MACHINE ROUTE PASSED (12), failures=0 |
| bulwark_hatch_chase_checks | BULWARK HATCH CHASE CHECKS PASSED (9), failures=0 |
| refuse_hatch_checks | REFUSE HATCH CHECKS PASSED (24), failures=0 |
| encounter_activation_checks | ENCOUNTER ACTIVATION CHECKS PASSED (10), failures=0 |
| pursuit_recovery_checks | PURSUIT RECOVERY CHECKS PASSED (7), failures=0 |
| stair_walk_layer_checks | STAIR WALK LAYER CHECKS PASSED (12), failures=0 |
| layer_state_checks | LAYER STATE CHECKS PASSED (2956) |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (38), failures=0 |
| puzzle_feedback_checks | PUZZLE FEEDBACK CHECKS PASSED (74) |
| room_readability_checks | ROOM READABILITY CHECKS PASSED (76) |
| slice_route_playthrough | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| vertical_slice_checks | VERTICAL SLICE CHECKS PASSED (74) |
| enemy_body_checks | ENEMY BODY CHECKS PASSED (47) |
| hound_interaction_checks | HOUND INTERACTION CHECKS PASSED (108) |
| variant_and_feel_checks | VARIANT AND FEEL CHECKS PASSED (55) |
| combat_checks | COMBAT CHECKS PASSED (45) |
| defense_checks | DEFENSE CHECKS PASSED (51) |
| material_registration_checks | REGISTRATION AUDIT pairs=88 shared_chassis=35; MATERIAL REGISTRATION CHECKS PASSED (1487), failures=0 |
| foundation_texture_checks | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| visual_environment_checks | VISUAL ENVIRONMENT CHECKS PASSED (137), failures=0 |
| scene_revision_checks | SCENE REVISION CHECKS PASSED (54), failures=0 |
| r1_natural_prop_checks | R1 NATURAL PROP CHECKS PASSED (49), failures=0 |
| room_return_visibility_checks | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |

## Known real-time moving-bridge issue

This check used --headless --max-fps 60, separately from fixed-frame checks. Current result:

- FAIL: impact 18 has no teleport
- FAIL: impact 18 resumes without a jump
- FAIL: impact 19 resumes without a jump
- MOVING BRIDGE HITSTOP CHECKS FAILED 3/427

The game baseline exported exactly from the previous upload commit gave the following comparison result:

- MOVING BRIDGE HITSTOP CHECKS PASSED (423; 20 impacts)

Historical local runs had already shown intermittent hitstop recovery displacement failures. This report retains the failure and baseline comparison. The full batch did not pass and the root cause had yet to be identified. See the [previous repeated baseline and modified-version comparisons](demo-upload-2026-11-27.md).

## Commit scope

- Current game scripts, shaders, translations, 6 editable 3D office rooms and their generation entry point.
- New regression checks, latest update notes and visual comparisons and verification records from each pass.
- Screenshots follow the existing Git LFS rules. The commit excludes the .godot cache, engine executable, local backups and archives.
- This upload pushed only new-demo and did not merge into other branches.

[Current changes and how to run](../../docs/demo-update-2026-11-30.md) · [Raw results](evidence/demo-upload-2026-11-30/results.json)
