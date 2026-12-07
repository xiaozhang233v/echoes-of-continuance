# Materials, object alignment and vent corrections · 2026-11-30

Baseline: desktop source snapshot at the start of the pass, including November 29 fixes. The old Git HEAD was not used as a comparison. The entry point remains game/project.godot.

## Actions for the screenshots

| User feedback | Completed change |
| --- | --- |
| Image 1: long ceiling lines look wrong | Removed two horizontal lines stretching across the room and densely repeated crossbeams. Replaced them with a single tier of original-texture structural beams and spaced pipe fittings. |
| Image 2: obstacles and decorations hard to distinguish | Moved pass-through lockers, gurneys and similar objects back 7 pixels and reduced contrast. Solid obstacles retain brighter surfaces, contact shadows at the outline and a few old paint marks. No rectangular borders were added and collision is unchanged. |
| Images 3, 9: blocks of color on roads and platforms | Compressed original cracks and grain into a shallow projected top surface, attenuating thick dark seams and bright edges. The foundation front retains original detail and fixed randomized segmentation. |
| Images 4–7: columns, hangers and cabinets shift on switching | Audited 90 actual object pairs. 38 fixed body pairs share identical silhouettes and bases in both layers, distinguished by rust and stain materials. Other paired textures share a horizontal center and corresponding ground anchors. Intentionally collapsed or missing fixtures retain their differences between eras. |
| Image 8: wasteland bucket | Removed the remaining service corridor bucket so neither world shows it. |
| Image 9: floor cables | Removed abandoned floor wiring in the service corridor from both layers. |
| Image 10: unused box right of main switch | Removed two decorative junction-box state images right of the R7 main switch. The main switch and local indicators connected to the puzzle remain. |
| Image 11: locking pin is a flat strip | Used original steel texture on a pushrod with cylindrical shading, machined grooves and chamfered ends. Retained the 52-pixel travel, locked state and power interlock. |
| Images 12–13: lift area background stands out | Shaft walls and bridge slots now use native wall art and textured bases from adjacent rooms. The lift shares a fixed structure instead of overlaying an entire dark blue/black background block. Memory's intact stairs and the wasteland's broken stairs remain different for gameplay. |
| Image 14: two covers after the hound appears | Replaced the damaged vent image with built-in dangling lid with an empty frame in the same spot. Only one independent lid spawns and lands after 0.6 seconds. Repeat triggers do not add another, and switching still hides it by layer. |

## Cause of the flat colors

Some custom-drawn objects loaded textures only temporarily during draw, retaining no reference afterward and potentially leaving only fill colors in draw commands. Actual Sprite2D nodes now hold the shaft textures. Ceiling and locking pin also retain their respective drawing textures. Regression ensures textures remain valid after temporary references expire. Actual screenshots were checked again after continuous running.

## Lever scope

This pass interpreted the "unused lever on the right" as the redundant R7 box in image 10. The R6 wall lever in image 9 actually controls the access-hatch trap, so its functionality and appearance were retained. Optional clarification was offered without deleting a working puzzle control.

## Verification

- 17 related regression suites passed. Logs are in the table below. The full R1→R8 route passed 52 checks with invincibility during combat to verify solvability independently of difficulty.
- Audited 90 object-position pairs and the silhouettes of 38 fixed body pairs. Each fixed object shares its actual body across both layers, beyond simply aligning canvas edges.
- All 65 registered terrain/collision snapshot entries match before and after. Player movement, jumps and switching input are unchanged.
- 21 before/after pairs from native Godot windows. Captures used fixed player positions with damage and enemy behavior disabled. Falling cover and locking pin actions were also triggered through actual entry points.
- The previous pass already documented intermittent displacement during pressure-bridge hitstop recovery. This pass left hitstop unchanged and did not declare that issue fixed. Logs retain old exit cleanup diagnostics. No script or shader compilation errors appeared in final import or captures.

| Regression suite | Result |
| --- | --- |
| material_registration_checks | REGISTRATION AUDIT pairs=90 shared_chassis=38; MATERIAL REGISTRATION CHECKS PASSED (1508), failures=0 |
| r1_natural_prop_checks | R1 NATURAL PROP CHECKS PASSED (49), failures=0 |
| layer_fx_depth_checks | LAYER FX DEPTH CHECKS PASSED (40), failures=0 |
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

See [before/after and world overlay checks](material-alignment-2026-11-30.html) and [machine-readable results](evidence/material-alignment-2026-11-30/results.json). Work was saved locally, backed up by hash and synchronized to the desktop demo without a Git commit or push.
