# Current demo revision · 2026-11-30

For subsequent finished-asset changes, see [2026-12-03 texture and seam cleanup](#final-cleanup-2026-12-03) at the end. The November 30 notes below remain as a historical record.

This update builds on the last `new-demo` upload, `9df58380c55e2b6aa8aba243ebd8272eeba3d1e0`, and collects the November 29–30 playtest fixes. See [upload checks](../production/qa/demo-upload-2026-11-30.md) for the latest verification record. Older reports show visuals and rules from their respective versions. The following describes the implementation for this update.

## Scenes and art

- The foundation retains source texture detail with stable variation, and the opening's black obstruction is fixed. Road surfaces, access covers and cabinet side covers use oblique projection to show thickness. The broken bridge now has fractured edges.
- Added missing ceilings and window views. Fixed structures such as columns and cabinets align in both worlds. Lights inside distant wasteland buildings are off.
- R5 and R7 puzzle cables became status lights near their equipment, preserving power delays and interlocks. Removed surplus barrels, floor cables, unused switches and the specified plants.
- The upper service passage has full side-on cutaway rooms: a two-person workspace, meeting room and archive in both past and wasteland versions. Furniture, dividers, walls and ceilings are actual 3D meshes with metal, fabric and painted finishes, small parts, lighting and shadows. The character moves on the original 2D plane. The static furniture viewport renders only once.
- All three R5 cabinets sit at the rear of the road with reduced contrast as background furnishings. A dry crack replaces the old R8 dust decal that resembled a water stain.
- Of three wall-mounted televisions at the opening, the left and right sets were removed. Only the center set remains in each world.

## Puzzles and interactions

- Each world in R7 has its own power supply, diverter, lift, pin and exit gate. Switching layers or leaving and returning preserves their independent states.
- An electronic guide beside the lever replaces the R7 engineer's automatic demonstration and the window-side replay computer. Press E in the past world to enlarge it and E / Esc to close it. The damaged wasteland guide is unreadable.
- The guide retains four illustrated steps and action descriptions, with duplicate small-print controls removed. LOCK now compares "before insertion / after locking" at the same pinhole. An arrow shows insertion direction and a green check indicates completion.
- The R7 past stairs use thin one-way slopes that support walking up, down or back underneath. World switch collision checks follow the same rules.
- In R6 each world has a switch to open its own black-and-yellow warning cover. The refuse shaft below always exists. Opening the cover no longer toggles an entire brick wall. The cover resets after about 3 seconds, delaying closure while a character or dog occupies the opening.

## Enemies and effects

- Patrol hounds share detected targets, climb low platforms and pass the stationary shooter dog. Fixed rear hounds dropping pursuit when the front dog took a hit, stale attack slots and running animations playing in place.
- The heavy hound can wake when the player enters the corridor. Its chase is no longer confined to 360px of its spawn. It proceeds over a closed cover and can fall naturally into the open shaft from either side.
- The R7 arc hound attacks on detecting the player on the east wasteland platform, without first requiring power at the wasteland exit.
- Dust, explosions, smoke, flashes, arcs and their effects belong to the world that produced them. Switching hides effects belonging to the other world.
- The vent retains a fixed open frame and a single falling cover. Removed the duplicate cover.

## Running on a classmate's computer

Verified with Godot 4.7.2 and GL Compatibility. After updating or checking out `new-demo`, run `git lfs pull`, import **`game/project.godot`** in Godot, wait for resource import and press F5. The older entry point at the project root does not launch the current demo.

Editable 3D rooms are in `game/assets/environment/cyber_offices/`. Batch generation source is `game/slice/props/cyber_office_model.gd`, with the generator entry point at `game/tools/build_cyber_offices.gd`.

## Latest visual comparisons

- [Office material details and new LOCK diagram](../production/qa/office-surface-2026-11-30.html)
- [Side-on cutaway rooms, rear cabinets and simplified guide](../production/qa/cutaway-offices-2026-11-30.html)
- [Hound trap pursuit and 3D offices](../production/qa/cyber-office-2026-11-30.html)
- [Refuse shafts in both worlds, aging and scene integration](../production/qa/hatch-integration-2026-11-30.html)

The upload snapshot retains a failed moving-bridge hitstop check. Subsequent work identified and fixed queued motion persisting on hit, and corrected a false positive where the old check measured physics motion by render frame. See [subsequent moving-bridge verification](../production/qa/hitstop-fix-2026-11-30.md). Historical results are preserved in the [upload verification](../production/qa/demo-upload-2026-11-30.md) and [November 27 comparison](../production/qa/demo-upload-2026-11-27.md).

<a id="final-cleanup-2026-12-03"></a>

## 2026-12-03 Finished texture and seam cleanup

Relative to `new-demo` at `b0d59979758f1c435df45281bcf881cdfb25c57c`, this pass brings together finished local revisions that had yet to be uploaded and completes the final cleanup. The project entry point remains `game/project.godot` and movement stays on the original 2D plane.

- **Overdraw and seams:** A single seamless wall core replaces overlapping floor/wall surfaces behind recesses. The office's hidden 190px back panel became a 4px top joining strip. Pixel comparisons against the old panel at six left, middle and right viewpoints in both worlds produced 0 changes. Removing the entire strip exposed an actual gap, so the necessary trim remains. The refuse shaft retains its fixed frame and no longer shows bare seams on either side when open.
- **Offices:** The three areas share a 3D floor and camera. Solid partitions separate desks, meeting room and archive. Back, sides, floor and slab use the corridor's wall panels directly for matching texture scale and era variants. The slab's lower edge meets the visible wall top. At integer and fractional camera positions, it neither overlaps cables, fixtures or the upper edge downstairs nor leaves an empty row. Edges have a soft matte finish.
- **Cliff:** Retained the original background and approved broken outline. Removed asphalt from the bottom of the shallow left pit while keeping safe respawn collision. Original materials and shadows separate the back wall from the broken face.
- **Black patches:** Turning off distant wasteland window lights no longer mistakes large neutral exterior wall areas for lights. Removed the hanging line that made a black vertical block in front of the R2 wall column.
- **Project cleanup:** Removed withdrawn 3D recess experiments and their audit references. Kept the final office models and cliff background.

The [19 targeted suites and raw logs](../production/qa/evidence/demo-final-2026-12-03/results.json) cover textures/seams, GPU office samples, floor joins, two-world effects, hounds, the complete controlled route and moving-bridge hitstop under an actual 60 FPS cap (5082 checks, 64 hits). The seam audit recorded **0 unresolved observations / 11 existing design differences** with no new exemptions.

59 captures cover both worlds in R1–R8, room boundaries and three layer transitions. The full overview and selected native-size details were inspected. [Past offices](../production/qa/evidence/demo-final-2026-12-03/office-memory.png), [wasteland offices](../production/qa/evidence/demo-final-2026-12-03/office-present.png), [cliff](../production/qa/evidence/demo-final-2026-12-03/r4-west-bank.png), [R2 breach](../production/qa/evidence/demo-final-2026-12-03/r2-breach.png).

The source and desktop demo were compared across 1757 game files. Raw differences were limited to line endings/whitespace and three editor-omitted defaults. The engine read identical values and the current functional scripts and assets matched. Upload followed local reimport, execution and three desktop rechecks. The controlled route establishes neither human difficulty nor acceptance across all hardware. Some sandbox logs still report user-directory/cache and exit resource-cleanup diagnostics, recorded separately from passing assertions.
