# Perspective, pursuit and independent mechanisms in both worlds · 2026-11-30

The baseline is the source snapshot at the start of the pass, including the material and alignment work already completed that day. The entry point remains game/project.godot. Prepared 40 runtime and test files for synchronization.

## Changes for the screenshots

| Feedback | Final change |
| --- | --- |
| Black rectangle in the small window looks out of place | This vent spawns a patrol hound. Retained the empty frame and single falling cover. Added metal duct walls, recess and wear inside to replace the flat black fill. |
| Rightmost decorative box too far forward | Moved the single R5 locker farther back, reduced contrast and placed it behind the player and colliding obstacles. Its base still aligns between worlds. |
| Road lacks convincing depth | The top surface uses an oblique parallelogram, projecting its rear edge 18 pixels right and 26 up. Memory uses fine-grained concrete and the wasteland coarse dark paving, with cracks and low-contrast joints. Original stone foundation remains. The player still moves only on the horizontal plane. |
| Case lid and service hatch perspective look wrong | The case's hinged side panel now has roughly parallel sloping edges and thickness. The service hatch shares the ground projection with added handle, rivets and texture. When closed, the intact foundation covers the black tunnel cutaway. Opening it reveals the trap. |
| Hound runs in place after crossing | Walk/run playback follows actual movement. Patrol hounds climb 120px platforms, descend after checking for a landing surface and physically jump over stationary shooting hounds. Enemy body collision remains active and hounds cannot pass through walls. |
| Rear hound stops when the front hound is hit | The same encounter shares its detected target. Hits, leaving attack state and timed-out misses release stale attack slots. Pursuit extends into the second half of the service corridor. The armored hound still wakes after the previous encounter is cleared. |
| Cannot return after falling in Memory | Replaced two solid triangular stairs with 6px-thick one-way slopes. The player can walk both ways on top or return underneath. World-switch overlap queries honor the same one-way underside rules. Removed two old central Memory gates. |
| R7 stick-figure demo and window-side computer | Removed the R7 engineer's automatic replay and the replay computers in both worlds, replacing them with a noticeboard by the main lever. R5's separate observation puzzle remains. |
| Chalk diagram noticeboard | Original chalk lines, arrows, stick figures and a four-step diagram: power→raise bridge→insert pin→reroute to exit. In Memory only, approach and press E to enlarge. Reading pauses gameplay and E / Esc puts it down. The wasteland board is damaged and unreadable. |
| Independent world mechanisms | Each layer has its own manual power supply, diverter, physical bridge platform, locking pin and physical exit gate. The Memory mechanism is no longer started automatically by an NPC and entering/switching rooms does not reset machinery. Neither world's mechanism can power or pin the other's. |
| Vegetation and wasteland building lights | Verified that vegetation is no longer placed at either side of the viewing area. Addressed warm wasteland windows and light points in both interior window parallax and the exterior panorama, retaining buildings, sky depth and Memory lights. Puzzle indicators and current-room functional lighting remain. |
| Upper office furnishings | Added three paired offices above the service corridor. Memory has textured desks, multicolored folders with dividers and sticky notes. The wasteland has wear, broken desks and scattered paper. All are background, adding no movement dimension or invisible obstacles. |

## Actual before/after reproduction

Same actual scene, inputs and initial position:

| Scenario | Before | After |
| --- | --- | --- |
| Keep walking left after falling on the right of the Memory stairs | Blocked at x=16351.0, cannot pass | Returns underneath, x=15313.1 after 180 frames |
| Does another hound continue pursuit after the front hound spots the player? | No follow-up | Pursuit continues |
| Can it cross a high platform and a stationary shooting hound? | No | Yes |
| Animation at actual horizontal velocity 0 | run | idle |

Additional traversal using E/movement input: the original R1→R8 route passed 52 checks. The R7 route operating entirely in Memory passed 12, with the wasteland machinery inactive throughout. Actual interaction input and the real pause/resume path verified the reading UI. Route tests used invincibility to check solvability independently of difficulty.

## Expected collision changes

Terrain shapes changed from 66 to 65. Five old shapes were replaced or removed and four new ones added, all in R7 Memory: two solid ramps became thin one-way slopes, two central gates were removed, a fixed exit gate became driven, and an independent bridge platform was added that supports the player. Other fixed terrain is unchanged. New furnishings and road projections add no collision.

## Verification record

All 21 related suites passed, including 20 real-time moving-bridge hitstop checks with --max-fps 60. This check passed once before and once after the changes. That does not establish a permanent fix for the historical intermittent recovery displacement. Final import and actual screenshots had no script/shader compile errors. Raw logs retain old exit cleanup and sandbox shader-cache diagnostics.

| Suite | Result |
| --- | --- |
| independent_world_checks | INDEPENDENT WORLD CHECKS PASSED (28), failures=0 |
| pursuit_recovery_checks | PURSUIT RECOVERY CHECKS PASSED (7), failures=0 |
| stair_walk_layer_checks | STAIR WALK LAYER CHECKS PASSED (12), failures=0 |
| puzzle_feedback_checks | PUZZLE FEEDBACK CHECKS PASSED (74) |
| material_registration_checks | REGISTRATION AUDIT pairs=90 shared_chassis=37; MATERIAL REGISTRATION CHECKS PASSED (1494), failures=0 |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (38), failures=0 |
| layer_state_checks | LAYER STATE CHECKS PASSED (2836) |
| scene_revision_checks | SCENE REVISION CHECKS PASSED (52), failures=0 |
| visual_environment_checks | VISUAL ENVIRONMENT CHECKS PASSED (138), failures=0 |
| foundation_texture_checks | FOUNDATION TEXTURE CHECKS PASSED (2298), failures=0 |
| vertical_slice_checks | VERTICAL SLICE CHECKS PASSED (74) |
| slice_route_playthrough | SLICE ROUTE PLAYTHROUGH PASSED (52) |
| enemy_body_checks | ENEMY BODY CHECKS PASSED (47) |
| hound_interaction_checks | HOUND INTERACTION CHECKS PASSED (108) |
| variant_and_feel_checks | VARIANT AND FEEL CHECKS PASSED (55) |
| combat_checks | COMBAT CHECKS PASSED (45) |
| defense_checks | DEFENSE CHECKS PASSED (51) |
| r1_natural_prop_checks | R1 NATURAL PROP CHECKS PASSED (49), failures=0 |
| room_return_visibility_checks | ROOM RETURN VISIBILITY CHECKS PASSED (10084), failures=0 |
| memory_machine_route | MEMORY MACHINE ROUTE PASSED (12), failures=0 |
| moving_bridge_hitstop_checks | MOVING BRIDGE HITSTOP CHECKS PASSED (415; 20 impacts) |

See [20 before/after comparisons and 5 new state images](independent-worlds-2026-11-30.html) and the [machine-readable record](evidence/independent-worlds-2026-11-30/results.json). Screenshots fix the character and stop enemies. The independent mechanisms were also operated using actual controls. The noticeboard close-up uses the actual paused reading interface.

Only the local copy and desktop demo were updated. Existing files were checked against the baseline before backup and copying. No Git commit, push or merge.
