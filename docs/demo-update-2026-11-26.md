# Changes from the original version to new-demo

This is the historical note accompanying the November 26–27 upload. For the current version see [the 2026-11-30 update and run instructions](demo-update-2026-11-30.md).

Compiled: 2026-11-26. Foundation revision: 2026-11-27.

## Comparison versions

Here "original" means remote `demo` commit **`66a29c501c49fde4e9ac2c4fb842fce2596320e3`** before upload, titled `chore(demo): rebuild demo as one tidy snapshot`.

`7819e43` on `fix/slice-review-2026-11-03` was an earlier working branch revision. Inspection showed that remote `demo` already contained the November 22 run, start/stop and camera pixel-alignment fixes and their asset production scripts. This branch inherited them and excludes them from the new changes below.

## Player-visible differences

| Item | Original behavior | Change in new-demo |
|---|---|---|
| Returning between adjacent rooms | Turning back immediately after the character straddled a boundary could miss room entry, leaving the camera confined to the neighboring room and the character apparently gone | Room membership now uses the character's body center, correctly updating camera limits on return. Damage, checkpoint and other triggers still use body intersections |
| Blocks beneath the floor | Repeated texture with regularly aligned seams and cracks | Retains the original cracks, flaking, stains and grain. World coordinates drive unequal-width samples, staggered joints, mirroring and slight color differences. Pixel scale is preserved and switching or re-entering does not reshuffle the pattern |
| Black hole at left of R1 | A foreground scrap silhouette 120 px below the floor covered the foundation and resembled a gap | Removed the erroneous occluder and retained an opaque base behind the texture. Ground collision stays the same |
| Ground obstacles | Difficult to distinguish from background decorations, with unclear volume | Added top and side faces and contact shadows based on existing collision shapes. Reduced decoration contrast to highlight actual obstacles |
| Opening cabinet and hanging cables | Existing textures showed little lighting or ground contact | Added natural highlights, dark sides and cast shadows following the original alpha silhouettes. Neither prop has an added rectangular outline. Cabinet jump height and slide clearance are unchanged |
| Background buildings | Repeating walls and static backgrounds made space look flat | Added Present and Memory city panoramas and transparent near-building layers with different horizontal parallax |
| Windows and wall breaches | Window views were baked into the wall. Middle windows and some breaches lacked an exterior | Frame openings reveal a continuous city that moves in parallax with the camera. Frames retain thickness and glass reflections |
| Environmental lighting | Characters, walls and clutter had similar tonal separation | Adjusted wall materials and ambient light to distinguish lit faces, shaded faces, subjects and decoration |
| Power circuits | Mainly a thin cyan polyline | Added physical sheathing, rim light, wall clips, device terminals and rounded bends. Cables remain visible without power and pulses still follow the mechanism state |
| R8 overlook | Old tower and settlement silhouettes were placed separately | Continuous city views and warm window lights match other rooms, removing duplicate old silhouettes that appeared to float in front of the new distance layer |

Characters still move along the original 2D side-scrolling plane. Background depth adds no walkable area toward or away from the camera.

## Before and after

These are actual game window captures from November 25, taken in matching positions and layers. The table's "before" images are from the desktop project before this visual upgrade. Its character and gameplay code matched the upload baseline. Project settings differed only in editor save formatting and omitted defaults. The images show visual differences and cannot establish performance or how controls feel in human play.

| Scene | Before | After |
|---|---|---|
| R1 Present | ![R1 before](../production/qa/evidence/visual-upgrade-2026-11-25/before/r1-present.png) | ![R1 after](../production/qa/evidence/visual-upgrade-2026-11-25/final/r1-present.png) |
| R3 Memory window | ![R3 before](../production/qa/evidence/visual-upgrade-2026-11-25/before/r3-memory.png) | ![R3 after](../production/qa/evidence/visual-upgrade-2026-11-25/final/r3-memory.png) |
| R8 overlook | ![R8 before](../production/qa/evidence/visual-upgrade-2026-11-25/before/r8-present.png) | ![R8 after](../production/qa/evidence/visual-upgrade-2026-11-25/final/r8-present.png) |

A second pass removed the frames around the two opening obstacles. The final result is below. The R1 "after" image above predates that pass.

![Final opening obstacle detail](../production/qa/evidence/r1-props-polish-2026-11-25/after/present-detail.png)

Motion previews: [window parallax](../production/qa/evidence/visual-upgrade-2026-11-25/motion/window-parallax.png), [power cable](../production/qa/evidence/visual-upgrade-2026-11-25/motion/power-cable.png). Both are reduced-size APNGs for observing motion across depth layers. Their frame rate does not represent game performance.

## Main code and asset locations

Following playtest feedback on November 27, the programmatically drawn flat foundation from the previous version was replaced with variations of the original texture. The final foundation below supersedes the simplified blocks in the November 25 work-in-progress images above:

![Final foundation detail](../production/qa/evidence/foundation-polish-2026-11-27/after/present-floor.png)

For the comparison and verification, see the [foundation revision report](../production/qa/foundation-polish-2026-11-27.md).

- Room return fix: `game/slice/props/slice_trigger.gd`, `game/slice/rooms/slice_room.gd`.
- Walls and window views: `game/slice/environment_surface.gd`, `game/core/shaders/environment_surface.gdshader`.
- Near/far parallax: `game/slice/props/kit_backdrop.gd`, `game/core/shaders/city_panorama.gdshader`.
- Stable blocks and obstacle volume: `game/slice/props/foundation_face.gd`, `obstacle_volume.gd` and corresponding shaders.
- Opening obstacle polish: `game/slice/rooms/r1_ward.gd`, `game/core/shaders/natural_prop_depth.gdshader`.
- Physical power cable: `game/slice/props/power_line.gd`.
- Environment integration: `game/slice/slice_builder.gd`, `props/kit_strip.gd`, `props/flicker_sprite.gd`, `vertical_slice.gd`, `rooms/r8_overlook.gd`.
- New scenery assets and provenance: `game/assets/environment/visual_v2/`. Three PNGs, generation prompts and `ART_CREDITS.txt` are retained.

The new environmental art was generated/edited with OpenAI image_gen. The spatial organization and lighting reference Arknights' base-building scenes, without using screenshots from that game as textures.

## Retained gameplay and configuration

- Player/enemy code, combat values, character textures and the animation manifest carry over from remote `demo` before upload.
- Camera pixel alignment, run starts/hard stops and the fixed-head running animation were already on `demo` and were not redone here.
- Compared static collision rectangles, collision layers and level dimensions using before/after snapshots. The new cable has no collision body.
- Main scene remains `game/slice/vertical_slice.tscn`, renderer GL Compatibility.
- Kept explicit baseline settings in `game/project.godot`, including 60 Hz physics and English fallback. Desktop editor formatting and omission of defaults were excluded.
- Kept baseline cache exclusions and LFS rules. Local backups and the `.godot` cache are excluded from commits.

## Verification and known limitations

Historical verification records from November 25:

- [Room return and character visibility fix](../production/qa/room-return-visibility-2026-11-25.txt).
- [Scene visual upgrade](../production/qa/visual-upgrade-2026-11-25.txt).
- [Opening obstacle frame removal and polish](../production/qa/r1-props-polish-2026-11-25.txt).

Reverification of this upload copy is recorded in the [upload verification report](../production/qa/demo-upload-2026-11-27.md). Full replacement backups mentioned in historical reports were kept on the local machine without another upload. Before/after screenshots, results and necessary logs remain with the branch.

Items still requiring attention:

- Sound effects, persistent saves and a full settings menu remain future work.
- Historical short samples include isolated long frames. The new environment has yet to pass full validation of a sustained 60 FPS.
- The inherited fixed-head running assets still have strict pixel-consistency failures. The lead programmer reviewed and accepted the preview. See the [fix22 report](../assets/characters/elias_final/source/final_move/fix22/report.md). These findings are recorded separately from game logic tests.
- Automated tests and screenshots cannot replace a first-time blind playtest and human confirmation of control feel.
