# v0.10 Scene structure and freight platform review

This pass addresses three underlying v0.9 issues: slopes were placed independently in the two layers, mismatched pits forced switching and needed explanatory text, and the platform drew directly at the 60 Hz physics step while moving only 52 px/s.

## Intact and damaged states of the same building

| Component | Memory | Present |
|---|---|---|
| R-01 loading ramp | Intact ramp from 1090–1250 | Same position and slope, worn surface |
| CL-04 ceiling slab | Original slab and fasteners from 740–900 | Thin slab fallen directly below, with edge thickness, rebar and supporting debris. The ceiling gap remains at its original position |
| CL-05 ceiling beam | Beam from 900–1130, length 230, thickness 70 | Tilted beam of corresponding length and thickness, lower end embedded in the ground. Removed rectangular obstacle skin. Drawing matches convex polygon collision |
| TR-02 freight carrier | Track, wheels, hangers and carrier form a moving assembly | Gap in the same track with the fallen carrier below |
| R-02 west maintenance ramp | Approximately 300 px slab from 3720,610 to 3960,430 | Lower anchor remains. Slab collapsed toward 4016,566. Original upper bolts and broken bracket remain visible |
| S-03 east stairs | Original three flights | Original mounting points and fallen treads. Debris cannot substitute for the complete way up |
| F-02 transfer floor | Intact floor from 1450–1720 | Same slab fractured and collapsed, exposing broken faces at both ends and shaft-wall pipes |
| H-01 inspection opening | Double covers with a central seam from 2420–2610 | Covers folded into the shaft on the original hinges |

Removed the extra pit at 2600–2780 in the old Present. Before H-01, enter Memory, cross its intact covers and switch back to Present beyond the shaft. The route difference follows from structural damage without inventing offset holes in different eras. The opening medical room remains fully enclosed and exterior buildings appear only through the final observation window.

## Platform animation

- Maximum speed increased from 52 → 160 px/s, about 3.1 times the original. Acceleration and braking are both 480 px/s², with 0.9-second stops at either end.
- The carrier, hangers and wheels are children of the actual moving collision body. The bottom of each wheel meets the top of the rail.
- Native physics interpolation is enabled. Character, carrier and camera use the same physics timing. Separate bridge and door drawings interpolate to the same physical positions and clear previous interpolation on reset.
- At 144 FPS, native image pixel checks found stationary frames during constant-speed movement dropped from 374/585 (63.9%) to 2/338 (0.6%), with maximum displacement of 2 px per frame. This describes the fixed test machine and scripted sample, without promising a frame rate on other devices.
- Carrier and character pixels were identical through 24 consecutive render frames while paused. Resuming preserves the docking or travel phase.

Native interpolation follows the [Godot physics interpolation documentation](https://docs.godotengine.org/en/stable/tutorials/physics/interpolation/using_physics_interpolation.html).

## Follow-up review and fixes

After the initial fix, the main collapse obstacle still resembled an intact vertical wall and a foreground post obscured the loading ramp sign. Replaced the obstacle with a tilted broken beam matching its source and added the original overhead beam. Enlarged the foreground fade area around the sign. The west ramp screenshots now use the same viewpoint in both eras for direct comparison.

Independent review used source and fresh screenshots to check slab/beam lengths, positions, anchors, collision outlines, foreground support, switching and the main puzzle route. Both findings above were closed. The old dodge regression hard-coded the original block boundary. A separate straight-wall fixture now continues testing real physical blockage. The platform pause test checks both timer recovery and departure after docking, so a normal stop cannot be mistaken for a stall.

## Verification material

The release's VERIFICATION.txt contains final totals, the native export's full input-driven playthrough result and SHA256. previews contains 26 scene/state screenshots, 3 layer images and a ten-second carrier-motion.gif. The recording enters at an isolated camera position and boards with real input. The full playthrough walks from opening to exit without teleporting the character or granting objective progress.

This pass added no sound effects or final character animation. This remains a short opening prototype. Automated checks and visual review cannot establish the pacing of a first-time human playthrough.
