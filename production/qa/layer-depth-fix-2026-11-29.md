# World isolation and scene depth fixes · 2026-11-29

Baseline: local source snapshot at the start of the pass, including previous scene cleanup, separate from old Git HEAD. Open game/project.godot. This pass prepared changes to 23 runtime/test files. All 65 collision snapshot entries match.

## Changes in this pass

| Issue reported by the user | Final change |
| --- | --- |
| Black block under cliff and flat-colored blocks under bridge | Replaced them with recessed shaft walls using original concrete textures, supports and darkening. Walls extend to damaged edges on both sides so transparent gaps no longer expose black vertical borders. The deep pit remains clear. |
| Blocky objects and low-wall appearance behind player | Retired vertical wall panels used as road surfaces. Continuous shallow tops with fine grain and low-contrast expansion joints retain original foundation cracks and stone detail. |
| Prominent large boxes around obstacles and stairs | Removed automatic decorative rectangles drawn from collision bounding boxes. R6 platforms use their original structural material, and R7 keeps actual steps and handrails. |
| Collapse dust and hound explosions persist across worlds | Particles, flashes, explosion animations, smoke and attached arcs track their source world. They hide immediately on switch and continue expiring while hidden. Delayed wasteland events no longer apply shake, pauses or new damage in Memory. Switching does not undo damage already taken. |
| White bucket in Memory | Removed only that world's bucket. The wasteland bucket remains. |
| Wasteland trap graphic appears in Memory | Removed the duplicated Memory access hatch, restoring a continuous floor. The wasteland mechanism still opens and closes, with collisions independent between worlds. |
| Replace R7 cables with indicators | Six glowing lines are no longer drawn. Lever, diverter and locking pin now show off, waiting, powered and locked indicator states. Hidden lines retain only their existing timing callbacks and the puzzle interlock is unchanged. |
| Stairs cannot be crossed | Both flights were walked in both directions. The former large rectangle was a visual bounding box rather than a physical wall. No puzzle gate was removed. The top platform now prompts Q to return to Present. The full route verifies R8 remains reachable. |

Using the user's Arknights screenshot as reference, continuous floors, foreground/background occlusion, reduced background contrast and contact shadows distinguish depth while preserving this project's horizontal 2D movement. Existing near/far city parallax outside windows remains. No claim to that game's internal implementation or use of its assets.

## Reproduction evidence

In the same scene, switch to Memory then trigger the wasteland collapse and explosion: visible foreign-world effects fell from 6 to 0, shake intensity from 1.0 to 0, automatic rectangular frames from 15 to 0 and Memory bucket/hatch textures each from 1 to 0. Regression also covers the broken bridge falling after the player switches worlds.

## Verification

15 related regression suites passed. The complete R1→R8 route passed 52 checks (invincible in combat to verify solvability independently of difficulty). Both stairs walked both ways and the safe top switch passed 12 checks. All 65 original static and registered moving terrain snapshot entries match.

| Tests | Result |
| --- | --- |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (41), failures=0 |
| stair_walk_layer_checks | STAIR WALK LAYER CHECKS PASSED (12), failures=0 |
| scene_revision_checks | SCENE REVISION CHECKS PASSED (52), failures=0 |
| visual_environment_checks | VISUAL ENVIRONMENT CHECKS PASSED (138), failures=0 |
| foundation_texture_checks | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| layer_state_checks | LAYER STATE CHECKS PASSED (2836) |
| puzzle_feedback_checks | PUZZLE FEEDBACK CHECKS PASSED (78) |
| vertical_slice_checks | VERTICAL SLICE CHECKS PASSED (74) |
| slice_route_playthrough | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| hound_interaction_checks | HOUND INTERACTION CHECKS PASSED (108) |
| variant_and_feel_checks | VARIANT AND FEEL CHECKS PASSED (55) |
| combat_checks | COMBAT CHECKS PASSED (45) |
| defense_checks | DEFENSE CHECKS PASSED (51) |
| enemy_body_checks | ENEMY BODY CHECKS PASSED (47) |
| room_return_visibility_checks | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |

The old pressure-bridge hitstop test still has intermittent recovery displacement failures: 2/431 before this pass (impacts 13 and 14) and 1/435 after (impact 17). Both runs used real-time --headless --max-fps 60 with unchanged assertions and tolerances. The full batch did not pass. Raw logs retain separate exit cleanup and sandbox shader-cache write diagnostics. No script or shader compilation errors were found.

23 visual comparison pairs use the native Godot window with fixed character positions and disabled enemy AI for scene comparison. Explosions and collapse also use their actual trigger APIs. Separate downward framing exposes the bottom of the shallow pit without changing game camera parameters. See [side-by-side comparisons](layer-depth-fix-2026-11-29.html) and the [machine-readable record](evidence/layer-depth-fix-2026-11-29/results.json).

Changes were saved locally and installed into the desktop project after file hash verification. No Git commit or push.
