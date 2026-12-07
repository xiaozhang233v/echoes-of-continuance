# Echoes of Continuance — vertical slice play guide

The [2026-11-30 demo update](../docs/demo-update-2026-11-30.md) covers the changes in that upload, the project entry point and how to run it on a classmate's computer. The [upload verification record](../production/qa/demo-upload-2026-11-30.md) lists the checks that were run. There is now one wall-mounted TV in the opening in each world.

## 2026-12-01 Hound pack spacing and overlap recovery

Rear hounds were repeatedly vaulting over a shooting hound, landing in occupied space and shoving the pack. A vault now requires a supported, empty landing and only one hound can cross at a time. When following a slower packmate, each hound limits its speed to the available space. Hounds already overlapping at the same height separate horizontally at a controlled speed. Only the overlapping pair temporarily ignores mutual collisions, which resume after separation and physics synchronization. The player, floor and walls stay solid. Once the blocker moves, pursuit, pounces and attacks can resume. The 18 new reproduction checks cover boundaries, resets, layer isolation and the return to attack. See [hound pack fix and verification](../production/qa/pack-stability-2026-12-01.html).

## 2026-12-01 Fractures in the original surface material

Removed the pale shoulders and large concrete overlays from the previous fracture pass, restoring the original road and foundation materials. Film effects combining large broken masses, small chips and branching cracks informed the angular notches, local collapses, narrow fracture shadows and occasional embedded reinforcing bar that bends downward. Each break retains its own stable profile. The GPU suite grew to 48 checks covering color continuity, removal of the old straight top edge, differences between silhouettes and support under the surface. See [fracture shapes and film references](../production/qa/fracture-shapes-2026-12-01.html).

## 2026-12-01 Distinct fracture faces and asphalt removal at the edges

Replaced the repeated, mirrored full-face textures in R4. Each bank now uses world coordinates to select a fixed, distinct broken profile, concrete samples, debris and bent rebar. The asphalt ends in a torn edge before the break, exposing a grainy, cracked concrete shoulder. The straight thin top edge from the original texture has also been removed from this exposed section. The GPU suite grew to 41 checks for visible profile differences, stability on returning, exposed faces and their supports. See [fracture comparisons](../production/qa/distinct-breaks-2026-12-01.html).

## 2026-12-01 Trimming the road at fractures

At all four broken banks in the Present version of R4, a shared fracture profile clips the road, its original thin upper edge and the underlying concrete. This removes asphalt projecting over missing support and past the angled back edge. Intact road sections retain their original perspective and texture. A new GPU alpha check verifies that all road pixels on the broken side have concrete support close beneath the top. See [road fracture comparison](../production/qa/road-fracture-2026-12-01.html).

## 2026-11-30 Opening cabinet, unlit ending lamps and guide display

Removed the vertical drawer cabinet by the road in the opening. The R8 Present wall lamps keep their unpowered housings with emission disabled. The wall guide now has a recessed landscape screen displaying the same four illustrated steps as the enlarged guide. Metal edges, mounting screws, vents and wear complete the casing. The damaged Present display cannot be enlarged. See [before and after](../production/qa/panel-polish-2026-11-30.html).

## 2026-11-30 Moving bridge hit-stop fix

If a hit landed after the mechanism updated, a queued bridge movement could execute after the player froze. The bridge and gate positions are now held as soon as hit-stop begins, before gameplay callbacks pause. Checks sample every physics frame during ascent, descent, arrival and reading pauses in both worlds. Real-time tests cover different rendering frame rates. See [moving bridge reproductions, comparisons and results](../production/qa/hitstop-fix-2026-11-30.md).

## 2026-11-30 Office surface details and locking pin diagram

The 3D furniture and walls gained brushed metal, paint grain, fabric texture, roughness variation, scratches and wasteland grime drawn at physical scale. Chair backs gained ribs, ventilation slots, fasteners and nameplates. Notices, corner guards and floor joints were added to the rooms. Geometry, side-view composition and slab positions stayed in place. The LOCK guide now shows the same socket in two stacked views: the upper one shows the pin outside, with an arrow pointing to the socket, and the lower one shows the pin inserted with a check mark. This replaces the hard-to-read figure pushing a rod. The instruction now reads "Slide the pin into the socket at the top." See [surface comparisons](../production/qa/office-surface-2026-11-30.html).

## 2026-11-30 Side-on cutaway rooms, rear lockers and simplified guide

The offices were rebuilt as side-view cutaways. The separate angled display bases were removed. A level 3D camera faces the room straight on, with mild perspective conveying the thickness of the walls, ceiling, floor and furniture. The three rooms share a floor elevation and have rear wall panels, seams, baseboards, fasteners, pipes, vents and recessed ceiling lights. Memory has working indoor lights. Present is unlit and worn. The models remain editable in `assets/environment/cyber_offices/`. The three R5 lockers now stand 22 px from the rear road edge at lower contrast as background decoration. The enlarged guide drops the MAIN POWER flow fine print, four E / INTERACT labels and the footer. It retains its title, four diagrams and action descriptions. E / Esc still closes it. See [visual comparison and verification](../production/qa/cutaway-offices-2026-11-30.html).

## 2026-11-30 Bulwark trap pursuit and cyberpunk 3D offices

Bulwark now pursues the player throughout the R6 corridor beyond its former 360 px limit from spawn. After the hatch timer expires, the cover waits for an enemy at the opening to pass before closing. Body tests cover crossing the old boundary with the cover shut and falling naturally from either side with it open. The offices now use actual BoxMesh / CylinderMesh desks, chairs, monitors, filing cabinets and partitions, with orthographic projection, physical thickness, 3D lighting and shadows. Characters still move on the original 2D plane. Six editable model scenes cover three spaces in both eras in `assets/environment/cyber_offices/` and can be opened in Godot's 3D editor. The generator source is `slice/props/cyber_office_model.gd` and the rebuild entry point is `tools/build_cyber_offices.gd`. Static furniture viewports render once and reuse their results across layer changes. The white "water stain" in the screenshot was traced to an old R8 dust decal and replaced with a dry branching crack. The electrified R6 crack from the previous pass remains. See [reproduction and visual comparison](../production/qa/cyber-office-2026-11-30.html).

## 2026-11-30 Scene integration and refuse shafts in both worlds

Vent frames gained dust, chipped paint and Present rust. The electronic guide moved down 54 px and received wear appropriate to each world. The three R5 lockers now share floor height, depth and brightness. Upper office furniture sits directly on the continuous native walls and slab. Three separate surrounds, inset walls and window bands that intersected the furniture were removed. The R6 trap now has a black-and-yellow warning cover. Each world independently opens its cover with a switch at the same location. The refuse shaft, rails, hopper and collection bin below remain in place throughout, and operating the cover no longer toggles an entire brick wall. Falling into the shaft extends the camera's downward range. Returning to the road restores the original framing. A road crack replaced the puddle decal, with the electrical fault's damage and stun behavior preserved. See [visual comparison and verification](../production/qa/hatch-integration-2026-11-30.html).

## 2026-11-30 Enemy triggers, offices and electronic instructions

Bulwark wakes when the player enters the R6 corridor, regardless of whether the previous enemies have been cleared. In R7, Arc attacks when the player comes near on the Present east platform, independently of exit power in that world. Bulwark's shield bash also holds its attack slot correctly. The three upper rooms depict a two-person workstation, six-seat conference room and records office. Each has intact and damaged versions. The guide moved to a 60×70 electronic display on the wall to the right of the main lever, clear of the window, lever and stairs. In Memory, press E to read it. The Present unit is broken and unpowered. The enlarged guide has a thin metal frame and four original illustrations showing both arms or hands performing each action. See [reproductions and visual comparisons](../production/qa/encounter-office-2026-11-30.html).

## 2026-11-30 Perspective, pursuit and independent mechanisms

The road gained an angled parallelogram top with grain and cracks. The maintenance cover and side panel of the equipment case follow the same projection. The decorative cabinet on the right moved farther back. The dark block in the vent was replaced by the duct interior, and distant window lights were extinguished in Present. An office with file compartments was added above the service passage. Its Present counterpart has a damaged desktop and scattered papers. The R7 engineer demonstration and replay computers in both layers were replaced by a board beside the main lever. It can be enlarged in Memory with E and put down with E / Esc. In this revision each world could independently start, raise and pin its bridge and power its exit by hand. Entering the room no longer automatically reset its state. Memory stairs became thin one-way slopes that can be reached from below, and the layer-switch collision query was updated accordingly. Patrol hounds share sightings, climb low platforms and vault over a stationary shooting hound. Run animation follows actual travel and invalid attack slots are released. See [changes, reproductions and comparisons](../production/qa/independent-worlds-2026-11-30.md).

## 2026-11-30 Materials, alignment and vents

Fixed columns, hangers, lockers, pipes and lifts share their main silhouette across layers. Materials convey the wasteland wear so the fixtures stay aligned during switches. Segmented native pipes form the overhead runs. The road and platforms use the original textures in compressed projection, and the shaft walls use the adjacent wall material. Fixed solid-color blocks caused by releasing draw texture references too early. Background furniture moved back and lost contrast, while solid obstacles retain ground contact and volume cues. Removed the remaining service passage buckets, floor fiber cable and extra box to the right of the R7 main switch. The working trap lever remains. The locking pin is a textured steel rod with machining details. The R2 ambush now leaves a fixed empty vent and a single fallen grille. See [comparisons and verification](../production/qa/material-alignment-2026-11-30.md).

## 2026-11-29 Scenery and lever feedback

Both layers now have complete ceilings. The R4 breaks lost their yellow strips and gained damage, and the later Present center column retains only its connection plate and base. A continuous shallow top replaced the low-wall appearance behind the road. Recessed walls fill the pit bottom. Large outlines drawn around collision bounds were removed, along with the Memory buckets and Present maintenance-hatch textures in Memory. Dust, explosions, flashes, smoke and possession arcs are isolated to their source world. R5 and R7 use local status lamps in both layers and retain the puzzle sequence and mechanical interlocks. See [fixes and verification](../production/qa/layer-depth-fix-2026-11-29.md) and the [previous comparison](../production/qa/scene-review-2026-11-29.md).

## 2026-11-25 Scene art upgrade

November 27 revision: the foundation now uses stable segment variation while preserving the original texture details. The foreground silhouette that produced a "black hole" at the left of the opening was fixed. See [before, after and verification](../production/qa/foundation-polish-2026-11-27.md).

Both layers of R1–R8 now have stable irregular foundations, edge cues on actual collision objects, two depths of city parallax behind windows and breaches, and power cables with sheathing, clips and terminals.
Characters still move on the original side-scrolling plane. The fix that keeps the camera from staying in the adjacent room when backtracking is still in place.
Stop the running demo in Godot and press F5 again. The new city assets import on first open.
Comparisons, motion demos and verification notes are in `../production/qa/visual-upgrade-2026-11-25.html`.
The new assets and complete generation prompts are in `assets/environment/visual_v2/`.

Godot 4.7.2 / GDScript. The title screen (`ui/main_menu/main_menu.tscn`) opens the eight-room outer research facility slice (`slice/vertical_slice.tscn`). See the [level design](../design/levels/vertical-slice-outer-core.md).

The [update notes](../docs/demo-update-2026-11-26.md) list the changes in `new-demo` from the original version, with comparison screenshots and checks. This branch inherits the character and camera fixes from `demo` and adds scene depth, window parallax, physical cables, obstacle polish and the fix for visibility on room re-entry.

## Start playing

- **From the opening:** double-click `play-demo.cmd` at the repository root.
- **From a specific room:** run `play-demo.cmd r3` at a command prompt. Use `r1` through `r8` to skip the opening.
- **In the editor:** open `game/project.godot` with Godot 4.7.2 and press F5.

The launcher looks for Godot in this order:

1. The executable specified by the `GODOT` environment variable.
2. The portable build at `output/tools/godot-4.7.2/Godot_v4.7.2-stable_win64.exe` in the checkout.
3. `godot` on PATH.

The portable build is distributed separately. On a fresh clone, download `Godot_v4.7.2-stable_win64.exe.zip` from the [Godot 4.7.2 release page](https://github.com/godotengine/godot/releases/tag/4.7.2-stable) and extract it to `output/tools/godot-4.7.2/`. The first run imports assets in the background and takes about a minute or two.

The screenshot evidence is stored with Git LFS. Install [Git LFS](https://git-lfs.com/) before cloning.

## Controls

| Key | Action |
|---|---|
| A / D or ← / → | Run |
| Space | Jump. Press again in the air for a double jump. |
| J | Three-hit ground combo. J and ↓ / S + J do nothing in the air, and the attack is not queued on landing. |
| L | Auto-aimed pulse. Three shots recharge gradually. |
| Shift | Slide with a window of invulnerability. The slide stops in front of an enemy. |
| K | Push. Press K to escape when a hound has knocked Elias down and pinned him. |
| Q | Switch between Present and Memory. |
| E | Interact. |
| Esc | Open or close the pause menu. Close a reading card when one is open. |
| F9 | Toggle pixel display mode. |

## Rooms

| Room | Contents |
|---|---|
| R1 | Waking pod |
| R2 | Defeat Scout and the ambush hound (C1) to open the exit. |
| R3 | First layer switch |
| R4 | Collapsed transfer area |
| R5 | Shift-change puzzle |
| R6 | Defeat the powered-up hounds (C2, including Gun) and Bulwark (C3) to open the exit. |
| R7 | Pressure bridge, including Arc |
| R8 | Observation deck |

## Rules

- Enemies have solid bodies. Jump over them to pass. Elias cannot stand on an enemy's head or slide through its body.
- An undefeated enemy continues pursuing in its room. When Elias enters Memory, it guards the spot where he disappeared.
- Bulwark is immune from the front. Aim for the rear vent by jumping over it, circling behind on platforms or using the other layer.

## Puzzle walkthroughs

- **R4 fracture.** Cross the small crack in Memory. For the 510 px gap, jump in Present. Once past the west Memory divider, switch in midair, land on the intact floor and return to Present before the east gate. The final platform collapses about 2 seconds after you step onto it. Switch to Memory in time to catch yourself, continue in Memory past the blockage that fills the Present corridor, then switch back before the gate at the end of Memory. A full room respawn restores the collapsed platform. A shallow fall costs one health point and returns Elias to the near bank if he survives.
- **R5 shift panel.** Enter Memory to watch the staff member operate A, C and the main lever in order. Use the terminal to replay. Return to Present and operate A → C → main lever. Wait for the power pulse to reach the service door. The earlier build showed a light traveling along the cable. In the current slice, local status lamps show the supply. The camera pans to the service door, then the door slides up into the lintel. A wrong input identifies the tripped breaker and releases the closed switches one by one. Wait for the reset to finish.
- **R7 pressure bridge.** Turn on the power on F1 in Present. Switch to Memory and take the west stairs to F2 west, then switch back. Divert power to the bridge, wait for it to reach the top, insert the bridgehead pin, then divert power to the gate. The camera shows the Present gate sliding up into the lintel. Arc wakes when you cross the bridge and reach F2 east. After the fight, take the east stairs to F3 in Memory and switch back to Present to leave. This route requires no backtracking.
- **R7 interlocks and retries.** Insert the pin before diverting power from the bridge to the gate. A pinned bridge stays up without power. The gate closes when power is lost and opens when power returns. The earlier build preserved power, distributor and pin progress at the F2 west checkpoint. In the current slice, death returns Elias to the room entrance and resets the hydraulics. The original F1 Memory terminal replayed the engineer's sequence. The current Memory wall display shows the four steps, and the bridge and gate operate only in Present.
- **R8 ending.** Walk right along the observation deck. After the fade, choose `Replay`, `Return to title`, or `Quit`. Replay is selected by default. Use Up / Down and Enter, or click with the mouse. Replay reloads the slice.

## Known issues

The [known-issues register](../production/qa/known-issues-2026-11-04.md) lists current status and follow-up work.

## Tests

Logic suites can run in the background without a window. For example:

```bash
godot --headless --path game -s res://tests/vertical_slice_checks.gd
```

`reachability_checks` requires `--fixed-fps 60`. The legacy opening's `foreground_freight_checks` also checks displacement at a fixed 60 FPS. `foreground_motion_checks` waits for a rendering completion signal and requires a real window. It waits indefinitely in headless mode. Stage 5 diagnosed both legacy suites and left the tests and opening code intact.

The `tests/capture_*.gd` screenshot scripts open a window and close it automatically after capture. Screenshots go to `production/qa/evidence/`.

## Earlier version

The v0.28 opening prototype (treatment area, corridor, laboratory, stairs and pressure bridge) remains in `opening/`. Its suites in `tests/` use names without `slice`.
