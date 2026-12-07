# R1 shallow cutaway room and solid obstacles · design (2026-12-03)

Branch: `feat/r1-depth`, based on `c1e42a3` on `origin/new-demo` (Thomas Xu's 12-03 commit).
Status: approved by the lead programmer (2026-12-03). Implementation plan: `CODEX_TASK_r1-depth-2026-12-03.md` at the repository root.

## 1. Intent

The walls, ceilings and foundations in every room currently use front-facing tiled pixel art. The result looks like a flat poster. The lead wants cutaway rooms like the base dormitories in Arknights: the rear wall, the floor top and the underside of the ceiling extend into the scene. As the camera moves left or right, they form a continuous corridor divided by partitions with visible sides.

The character can only move left and right. With no front-to-back axis, the depth must be shallow enough to read as a single layer of "thickness."

The second aim is just as important. In the first room it is hard to tell which objects block the way. Use depth to communicate collision: **give solid obstacles volume and place them in front. Keep non-blocking scenery flat against the rear wall.**

## 2. Goals, exclusions and failure conditions

**Goals**
- Give R1 (the treatment ward) shallow depth in both Present and Memory: a rear wall, floor top, ceiling underside and partitions at each end.
- Give R1 obstacles top and side faces so the player can distinguish them from decorative scenery at a glance.
- Once the lead has seen and approved the result in the game, extend the same technique to R2–R8 in a separate task.
- Frame every room independently: the camera stops following near a door, and crossing the threshold wipes the screen to black before revealing the next room (§5.7). Use the same wipe on death and load, returning to the start of the current room and resetting it completely. This applies throughout the level.
- Include two feel adjustments throughout the level: deduct 1 health point for falling into a shallow pit, and shorten the intervals in the three-hit combo (§5.8).

**Outside this pass**
- R2–R8 depth art.
- More random-looking damage in Present. Handle it separately once the depth treatment is settled.
- New gameplay, collision edits or layout changes.
- 3D rendering. This pass uses the 2D pipeline throughout (see section 4).

**Failure conditions even if the feature technically works**
- Any change in collider position or size. Characters, enemies and triggers must behave exactly as before, frame by frame.
- Pixel flicker, crawling or blur during camera motion. Camera pixel locking was fixed for running last month. Do not reintroduce jitter.
- Enough depth to make the corridor look navigable toward the back when the player cannot actually walk there.
- Obstacles become harder to distinguish from the background.

## 3. Constraints

- Godot 4.7.2, GL Compatibility rendering, GDScript. Base image 1280×720, `snap_2d_transforms_to_pixel` enabled, physics at 60 Hz with interpolation. Camera x is already pixel-locked in `_apply_focus` in `game_camera.gd`.
- `SliceBuilder` (`game/slice/slice_builder.gd`) and room scripts such as `game/slice/rooms/r1_ward.gd` construct the scene in code. The `PRESENT` / `MEMORY` node groups control era visibility.
- All collisions are 2D `world.add_solid(Rect2, bits)` calls independent of the art nodes.
- R1 dimensions: `x0 = 0`, `x1 = 1664`, floor `ground = 600`, interior height `ROOM_HEIGHT = 432`, ceiling `ceiling = 168`. The 1280-wide screen allows horizontal scrolling within the room.
- Roles: Claude writes the design and Codex task files, Codex implements, Claude reviews. Commit or push only at the lead programmer's explicit request.
- Codex tends to over-engineer. The task must state an upper limit on scope: build the simplest working version. Add systems, configuration layers or resources only when necessary.

## 4. Approaches compared (the lead selected B)

| Approach | Method | Main cost |
|---|---|---|
| A. Full 3D | Build each room shell and its obstacles as 3D meshes. Render every frame with a 3D camera following the 2D camera, then composite the result (as in Thomas's `office_gallery.gd`). | Extra 3D render pass per frame, blurry pixel textures under perspective scaling, new connections for era switching and 2D lighting. |
| **B. Simulated 3D in 2D (selected)** | A parallax rear wall, perspective shaders on floor and ceiling, and per-frame quadrilaterals for the side and top faces of obstacles and partitions. | Each type of solid needs its own geometry. Obstacle tops and sides need textures and complex shapes must be simplified. |
| C. Hybrid | Use B for the shell and small real-time 3D renders for obstacles. | Obstacles inherit A's blur and the two rendering styles look inconsistent. |

**Reasons for choosing B:**
- At only 19–23 px of depth the aim is to read the solid front row against a flat rear row. Full 3D adds little here.
- B retains the existing pixel textures, camera pixel lock, era switching and lighting, with the lowest performance cost.
- R1 obstacles are cabinets and a cable bundle. Quadrilaterals can represent them.

## 5. Design decisions

### 5.0 Switch to parallel projection on 2026-12-04 (lead programmer's decision, superseding the true perspective in §§5.1–5.3 and §5.6)

In true perspective, side faces widened or narrowed with camera movement and props looked like sheets of paper at screen center. The original prop art was drawn from a fixed oblique angle, so the pieces never lined up. After reviewing mockups, the lead chose parallel projection, direction B.

- **Projection.** Depth is a fixed screen offset, `SliceLayout.DEPTH_OFFSET = Vector2(18, -26)`. A point on the rear wall plane equals its front-edge point plus this offset. This matches the level's existing oblique road (`FoundationFace._draw_road`, rear edge 18 right and 26 up), so extending it to R2–R8 will not require rework.
- **Independent of the camera.** Sides, tops, floor and rear wall are positioned once. The rear wall container stays 18 px to the right, with no parallax.
- **Visible faces.** Looking down toward the upper right exposes each solid's **right side** and **top**. The left side and ceiling underside are hidden. The ceiling plane was removed (on 2026-12-05 a strip was reinstated to distinguish the ceiling from the wall, see "Ceiling underside and wall-top shadow" below).
- **Floor.** Its top is a 26 px high parallelogram strip. Each row shifts to the right, with the rear edge 18 px right of the front edge.
- **Rear wall base.** Position the bottom edge of back-row props at `ground - 26`.
- **Props.** Use existing oblique drawings directly where available. The toppled locker and cabinet in R1 Present use newly baked textures (the lead selected "candidate 1, one shade brighter" on 2026-12-04). Combine generated front, side and top faces into a single image using 18 right and 26 up. Place `env_outerlab_pre_prop_locker_oblique_a.png` (92×65) at `(LOCKER_X, ground)` and `env_outerlab_pre_prop_cabinet_oblique_a.png` (63×57, depth 0.6) at `(LOCKER_X + 18, ground − 49)`. Do not mirror them or generate solid volumes. Collision stays fixed. Mirroring the original image was tried, but its side was too narrow to convey volume. For pieces without an oblique drawing (the Memory counter), extrude a box per texture as in §5.5. Fill sides and tops by darkening or brightening the texture's average color, excluding its outline so the faces do not turn black.
- **Cable bundle.** Show only the right side, using the vertical pipe's side texture. It hangs from the ceiling, so it has no top face.
- **Partitions.** Draw only the right side. The right face of the left end wall is visible inside the room.
- **Ceiling underside and wall-top shadow** (the lead selected "1+2 combined" after reviewing sketches on 2026-12-05). Parallel projection would hide the underside, but the wall and ceiling were hard to tell apart. Deliberately restore an underside strip to mirror the floor strip:
  - Draw a 22 px underside strip below the ceiling line, running from `ceiling` at the front to `ceiling + 22` at the back. Offset the rear edge 18 px to the right (the same as `DEPTH_OFFSET.x`). Compress 53 rows of each era's `ceiling_slab_a` into 22. Multiply brightness by 1.05 at the front and 0.60 at the back. Every 96 px add a joint angled with depth (2 px ×0.35, then 1 px ×1.35 on the right). Multiply the frontmost row by 1.5 for a rim highlight.
  - Below the rear edge cast 70 px of shadow down the wall, grading brightness from ×0.35 to ×1 (`0.35 + 0.65·k^0.7`). Every 240 px add an 18 px wide beam shadow, fading over 45 px below the rear edge, with an additional 0.28 darkening at its deepest. Darken the bottom row of the ceiling cut by ×0.5.
  - Draw hanging lamps in front of the underside and shadow.
- **Floor color** (on 2026-12-05 the lead chose version 3, "mud-brown concrete," for Present only). Multiply the Present floor strip by `(1.516, 1.233, 0.993)` and the foundation (the front of `floor_slab_a` and `floor_fill_a`) by `(0.864, 0.714, 0.593)`. These are the mean ratios between the sketch's per-pixel grade and the current frame. A single color multiplier looked the same as the sketch. Memory stays unchanged. **Revised 2026-12-06:** make the walkway cool gray (floor strip ×`(1.22, 1.22, 1.22)`) with a few brown mud patches, as described below.
- **Rework ceiling and foundation materials** (selected after the lead reviewed several rounds of sketches, 2026-12-05 to 06, for all rooms together). Reference images are in `.scratch/kit-ref/` and will not be committed.
  - Match the walls: flat fills, 2 px dark seams, small bolt plates at the joints, no grain noise. Use large plain panels of irregular width without a fixed 240 px rhythm. Use vents, tubes and cables sparingly.
  - Memory: an off-white and gray lab, close in value to the walls (median ceiling brightness about 165, walls 124–153).
  - Present: match the Memory structure using the value steps of the Present walls. Add the same distinct vertical watermarks as on the walls, dark gray vines without green, torn panels (upturned light edges, exposed structure and hanging cables), cracks, one cutaway panel sagging 4 px and two surviving cream-colored lamps. Omit brown rust patches.
  - Scatter Present ceiling stains randomly, about 5 per 1280 px screen, varying between 4 and 6. Keep neighbors at least 130 px apart. Randomize the size up to about 120 px wide, with fewer large and more small marks. Put half in the plenum and half on the cut face. Some have one or two downward streaks. Seed by room so the distribution stays consistent across visits.
  - Present walkway mud: isolated flat patches spanning only part of the walkway depth, about 3 per screen and well separated.
  - Scope: plenum (`RoofStructure`), ceiling cut (including the underside strip's sampling source), foundation front and underfloor fill, in both eras and every room. Leave the walkway (floor strip), platforms, cliffs and other users of the old texture as they are.
  - Addition on 2026-12-06: the lead found that R2–R8 still had the old floor because only R1 used the depth layer. Extend the R1 walkway (cool gray ×1.22 with Present mud), ceiling underside and wall-top shadow to all rooms. Use one piece per floor run and per ceiling run, removing the old whole-room extension of 400 px. Align textures in world coordinates for continuity across room boundaries. Clip the walkway at R4 breaks along the existing fracture line. Rear wall and volumetric prop treatment still apply only to R1.
- The eye height, `s = 0.90` and vanishing point in §5.1, parallax in §5.2, perspective shader and ceiling plane in §5.3, and the "face the screen center" sides in §5.6 are superseded. Their original descriptions remain below for reference.

### 5.1 Perspective parameters

After reviewing the R2 mockup, the lead selected option B for the visible ceiling depth (about 23 px) and option A for the floor (about 19 px). The same perspective model achieves both:

- **Eye height:** `eye_y = ground - 197`, near the character's waist. In the current framing this corresponds to screen y≈403.
- **Depth scale:** `s = 0.90` represents the rear wall's apparent distance from the camera. Use it to compute floor and ceiling convergence lines and partition sides.
- **Exposed floor:** `(ground - eye_y) × (1 - s) = 197 × 0.1 ≈ 20 px`. The rear edge of the floor top is at `ground - 20`.
- **Exposed ceiling:** `(eye_y - ceiling) × (1 - s) = 235 × 0.1 ≈ 23 px`. The rear edge of the ceiling underside is at `ceiling + 23`.
- **Vanishing point:**
  - Set x to the camera frame center (the integer after pixel locking) and update every frame.
  - Keep y fixed at `eye_y` independently of vertical camera movement.
  - R1 is one story and the camera barely moves vertically. Fixed y keeps the visible floor and ceiling depths constant as the character jumps.
- Keep these three tuning values (197, 0.90 and the derived 20/23) together in one constant or data definition for the room.

### 5.2 Rear wall: parallax without scaling (my decision, see §7)

- Put the room's wall strips, wall decorations, lamps, window views and the "back row" decorations in §5.5 into one **rear wall container**.
- **Translate the rear wall horizontally at its native scale.** It moves across the screen at `s = 0.9` times the foreground speed. Round the offset to a whole pixel every frame.
  - Each point along the wall base then moves at the same speed as the corresponding point on the rear edge of the floor, preventing relative sliding.
- **Why retain the scale?** Nearest-neighbor downscaling to 0.9 drops one column out of every 10. As the camera moves the dropped column changes, creating visible pixel crawl across the wall and violating a failure condition. A wall 10% larger than its "theoretical" size looks the same to the eye.
- **Alignment:**
  - Anchor parallax at the room center. When the camera is centered, the rear wall coincides exactly with its current position.
  - R1 constrains the camera center to x 640–1024 (`SliceLayout.frame("r1")`), so the rear wall shifts at most about 19 px left or right from its present location.
  - Partition sides hide rear wall content near the ends, such as the cart at x 1560. Extend the wall strip far enough at the left to cover any gap. See §5.7 for the right end.
- **Vertical axis.** Leave the rear wall's vertical position and crop unchanged. The floor plane covers its bottom 20 px or so (the current pale "floor strip"), and the ceiling plane covers about 23 px at the top.
- Retain the era groups (`PRESENT` / `MEMORY`) and z order within the container so existing era switching continues to work.

### 5.3 Floor top and ceiling underside

- Give each era one floor plane and one ceiling plane, wide enough for the entire room plus margins at both ends.
- Use a `canvas_item` shader to map the texture in perspective one row at a time:
  - Each screen row has depth `k` (1 at the front, `s` at the rear edge). Its floor x coordinate is `cam_x + (screen_x - cam_x) / k`.
  - Use this x and depth to sample a tileable pixel texture with nearest-neighbor filtering.
  - The floor is only 20 rows deep and the ceiling 23. Row mapping should produce no noticeable crawl.
- **Shading:**
  - The floor is brightest on its front edge and darkens toward the rear.
  - The ceiling is darker overall than the rear wall.
  - Add 2–3 px of contact shadow where the floor meets the rear wall.
- **Texture sources.** Start by deriving them from existing assets. Get the floor color and texture from the current "floor strip" (cracked and stained in Present, clean in Memory). Derive the ceiling from `ceiling_slab`. Consider making new images if the lead is dissatisfied after review.
- Keep the foundation face below the floor line (`floor_run`) and the ceiling face above the room top in place. They are the exposed faces of the cutaway.
- **Replace the existing oblique floor.** `FoundationFace._draw_road()` (`game/slice/props/foundation_face.gd`) already adds an oblique strip to every floor run with the rear edge 18 px right and 26 px up. That fixed direction is shared across the level and produces the current pale "floor strip." Replace it with the perspective floor in R1 by disabling `_draw_road` for R1 floor runs only. Retain the foundation face itself and its drawing order behind the character.
- **Make it reusable.** Implement the perspective floor, ceiling, rear wall parallax and partition sides as reusable components enabled per room. Enable them in R1 this time so R2–R8 can later use them directly. Thomas's offices, maintenance hatches and floor seams use the fixed oblique direction. R1 has none of these, so leave them alone until rollout.

### 5.4 Partitions

- Place one at each end of R1: a closed end wall at the left (`x0`) and a partition to R2 on the right (`partition(x1, ...)`, with a 200 px high doorway and a blast door).
- Draw a **side** quadrilateral for each partition every frame. It joins the front edge (partition face) to the rear wall plane, with the rear edge calculated using §5.1.
  - A partition right of screen center shows its left side, and one on the left shows its right side. Width varies with distance from the centerline.
- At doorways, draw the partition side only above the opening. Render the thickness of the jambs on either side in perspective too.
- Keep the existing `pillar` appearance for the front cut face. Derive the side from the rear wall texture in a darker shade, with a few panel lines converging along the depth axis.
- Keep partition collision unchanged.

### 5.5 Placing objects according to collision

- **Objects with collision** (obstacles, pushable crates, gates and standable platforms): keep them in front, with the same front texture position and collision. Add top and side faces for volume (§5.6).
  - **Span the full floor depth** from the front edge to the rear wall. This makes visual sense: an object blocking a corridor leaves no way around its side.
  - **Split the volume by texture shape** (lead, 2026-12-04). Extrude a separate box from the bounds of the opaque pixels in each front texture instead of extruding the entire collision box. For example, give the fallen locker and narrower cabinet on top one box apiece. Each top and side belongs only to its own piece. Use the average edge color as a flat fill with a 1 px edge, replacing the earlier stretched edge pixels. Keep the collider fixed.
- **Decoration without collision:** move it into the rear wall container, align its base to the rear floor edge (`ground - 20`), darken it by about 15–20% and move it in parallax with the rear wall.
- **R1 inventory:**

| Object | Current location | Classification | Treatment |
|---|---|---|---|
| Fallen locker and cabinet on top (`LOCKER_X = 760`, 94×93 collider) | Foreground, `natural_prop` | Obstacle (jump lesson) | Front-row volume with top and side |
| Hanging cable bundle, vertical pipe and air duct (`CABLE_X = 1180`, collision from ceiling to 92 px above ground) | Foreground, `natural_prop` | Obstacle (slide lesson) | Front-row volume with side thickness only. It is above eye level and the underside is out of view. |
| Intact Memory counter at the locker position (`memory_block`) | Foreground | Obstacle | Front-row volume like the locker |
| Treatment pod (open/closed states, emission and pod lamp, `POD_X = 160`) | Foreground | Decoration (no collision) | Move to rear wall layer. Keep the label-reading interaction point in place. |
| 3 hospital beds, ceiling beams, stools, cart, weeds, wall terminals and hazard signs | Background | Decoration | Move to rear wall layer |
| Floor hazard decal under the cables | Foreground | Floor decal | Draw on the floor plane in perspective |
| Pendant lamps (`LAMPS`, extinguish one by one in the opening) | Foreground | Decoration | Move to rear wall layer and retain the lighting sequence |
| Right-hand blast door | Foreground, z 3 | Part of partition | Keep on front face of partition |

- Keep all interaction points and triggers (reading labels, cable sparks) at their existing positions.
- **Evaluate each era separately.** Place objects according to whether they have collision in that era.
  - The cable bundle has collision only in Present (`add_solid(..., 1)`). Give the Present vertical pipe and duct front-row volume and place their Memory counterparts on the rear wall. Each era has its own copy. Their position and brightness change with the rest of the artwork when the player switches.
  - The locker position has collision in both eras (bitmask 3). Use the fallen locker and cabinet as the Present front face. In Memory show only the intact `memory_block` counter. The ward is intact in Memory, so toppled furniture would be out of place.
- **Brightness exceptions:** light sources and tutorial cues retain their original brightness on the rear wall layer, moving only with its parallax:
  - Pod emission and `pod_light`.
  - Pendant lamps and wall light strips.
  - Wall terminal screens.
  - Hazard sign (slide hint).
  - Preserve the opening impression that "the treatment pod is the only key light." Move `pod_light` with the pod at the same energy.

### 5.6 Solid obstacles

- **Front:** use the existing texture at its current position.
- **Top:** a quadrilateral from the top of the front face to the corresponding points on the rear wall plane. The top is visible only when it lies below eye level (screen `y > eye_y`).
  - The locker top is at `ground - 93`, below eye level, exposing a top about 10 px high.
- **Side:** a quadrilateral from the front vertical edge facing camera center to the rear wall.
  - Its width is roughly `0.1 × |x - cam_x|`, about 60 px at 600 px from screen center and close to 0 near the center.
- **Textures:** initially derive them from the front texture without making new images. For the top, stretch the uppermost rows along the depth and brighten them. For the side, stretch and darken the outermost columns on the center-facing edge. Use nearest-neighbor sampling.
- **Additional readability cues:** geometry gets very thin near screen center, so give each obstacle three more cues:
  1. A 1 px highlight on its top front edge.
  2. A contact shadow spanning the full depth of the floor.
  3. Overall brightness one step above rear wall decoration.
- Reuse or replace the existing `natural_prop` shader, silhouette shadows and `prop_contact_shadow`, whichever is simpler.
- **Draw order (back to front):** rear wall container (wall and back-row decoration) → floor and ceiling planes → obstacle sides and tops → obstacle fronts → characters, enemies and effects → foreground cut faces (foundation and ceiling).

### 5.7 Independent room framing and a black wipe at the door (entire level)

The lead decided that adjacent rooms must never share a frame. The transition resembles Katana ZERO: as the player enters a door, a quick black wipe moves from left to right and reveals the next room.

- **Change the camera and presentation only.** The world keeps one continuous coordinate system. Collision, enemies, triggers and checkpoints continue to simulate without loading or unloading scenes.
- **Stop following as the player approaches the door.** Always constrain the camera to the current room's `frame_rect`. R1 already does this, stopping the camera center at x 1024. The character continues walking to the door while the camera stays still.
- **Door trigger.** Start the transition when the center of the character's body crosses the room boundary, the point at which `SliceRoom._on_entered` currently changes rooms.
  1. **Cover:** wipe black from the left edge across to the right, covering the entire image in about 0.12 s.
  2. **Switch:** at full black, set camera `bounds` to the new room and call `snap_to_target()` immediately, without panning.
  3. **Reveal:** move the black cover off to the right over about 0.12 s, revealing the new room.
  4. Total duration is about 0.25–0.3 s. Freeze gameplay logic throughout, reusing hit-stop's `SliceWorld._freeze_gameplay_callbacks`. Characters, enemies and platforms hold position until the reveal is complete.
- **Wipe direction** (lead decision): always left to right, including travel back to a previous room.
- **Accessibility** (lead decision): use the same wipe with `reduced_motion` enabled. No special treatment.
- **Enemies stay in their room** (lead decision): on player entry, enemies in the old room give up pursuit and return to patrol or idle (my decision: reuse the existing lost-target logic and leave defeated enemies down). They do not appear in the new room.
- **Death and loading** (lead decision): play the same wipe. At full black, return the character to the current room's start (the `<room>_entry` position), reset the room, then reveal.
  - Here "loading" means `begin_at(room)`, starting at a room entrance. The project currently has no save system and this task adds none.
  - Midroom checkpoints such as `r3_anchor`, `r4_fault`, `r5_power`, `r6_c3` and `r7_f2` no longer serve as respawn positions.
  - **Reset everything** (lead decision): restore the state on entering this room, including its puzzle progress. Revive its enemies in their original positions, restore breakables, mechanisms, doors and platforms, and undo progress generated here. For example, dying after taking the Anchor in R3 returns it and sets `anchor_acquired` to false. Dying after restoring R5 power requires restoring it again. Keep progress from previous rooms: death in R4 leaves the R3 Anchor with Elias. After death the state must match `begin_at(current_room)`.
  - **Shallow falls** (lead decision): `soft_respawn` deducts 1 health point (full health is 5), returns the character to the near bank and leaves the room intact without a wipe. If that point brings health to 0, treat it as death: wipe, return to the room start and reset everything (my decision). Each pit needs its own bank position independent of midroom checkpoints. The implementer decides how to store it.
- **Cases without a wipe:**
  - Doors within a room: R3 `EXIT_X` and R5 `DOOR_X` are not room boundaries.
  - The `hint_camera` distant reveal temporarily releases camera limits. Leave it alone this time and revisit when extending depth to other rooms.
- **Effect on depth:** because adjacent rooms never appear together, the right partition in R1 only needs the side facing R1. The doorway cannot expose a seam between a flat room and one with depth. The right-side rear wall margin in §5.2 only needs to cover R1's own camera range.
- **Tests:** room ownership, player visibility and pursuit recovery suites (including `room_return_visibility_checks`, `room_return_input_checks` and `pursuit_recovery_checks`) must still pass. Only assertions specific to "camera slides across the door" may change to "black wipe with an immediate camera snap." Document those changes in the report.

### 5.8 Feel adjustment in the same pass: shorter combo intervals (the lead requested the reduction, I proposed the numbers)

In the three-hit ground combo the first two strikes hold their attack poses (`combo_h1a` for 14 ticks, `combo_h2a` for 13 ticks). Currently the next strike must wait until the end of the hold (`chain_from`). Advance the chain point to shorten that hold. Change only the two `chain_from` values in `manifest.json`. Retain the art, hit detection, damage, input buffer (still starts on tick 6) and `cancel_from`.

| Clip | `chain_from`, old → new | Attack pose actually held |
|---|---|---|
| attack_1 | 34 → 22 (0.57 s → 0.37 s) | 14 → 2 ticks |
| attack_2 | 27 → 18 (0.45 s → 0.30 s) | 13 → 4 ticks |

The three hits move from 0.15 / 0.65 / 1.33 s to 0.15 / 0.45 / 0.95 s. The full combo shortens from 1.70 s to 1.35 s. Without another attack input, a single strike plays its full recovery and retains its original duration.

- The new values still fall after the respective hit windows (ticks 13 and 9), so the next strike cannot begin before the previous one connects.
- Change the `three_hit_checks` expectations for `chain_from` to 22 and 18, retaining the other assertions.
- If the lead still finds the combo slow after playtesting, tune it further in the same place.

### 5.9 Both eras

- Present and Memory each have their own rear wall, floor and ceiling textures with identical perspective parameters.
- Memory is cleaner, with uncracked floors and an intact ceiling.
- Switch eras using existing group visibility. The perspective geometry needs no recalculation.

## 6. Acceptance

**Automated checks (headless geometry assertions)**
- Add `game/tests/r1_depth_checks.gd` to cover the following:
  - Every R1 collider matches its `c1e42a3` counterpart in position, size and bitmask.
  - With the camera at the left end, middle and right end of the room:
    - 20±1 px of floor and 23±1 px of ceiling are visible.
    - The rear wall container has an integer pixel offset.
    - Each partition's visible side corresponds to the side facing the camera.
  - Every decorative item in §5.5 belongs to the rear wall container and every obstacle is outside it.
- The existing new-demo test suite should continue to pass.
  - `slice_collision_checks` already fails on `c1e42a3` (R7 gate count 8→5). This is a known issue predating this task.
  - `fractured_road_checks` needs a window.
- **Permitted test edits:** assertions that pin down only old R1 art details may be updated to the new appearance. Keep behavioral assertions at full strength.
  - `r1_natural_prop_checks.gd` requires exactly 10 sprites with the `natural_prop_depth` shader and a `SilhouetteShadow` offset by (4,3) on each. These may be replaced by checks for top and side faces, contact shadows and brightness greater than the back-row decoration.
  - `layer_state_checks.gd` reads `r1.pod_closed` / `r1.pod_open` directly. Keep both fields pointing to the pod after the move into the rear wall layer, with this test unchanged.
  - Itemize every changed test and the reason in the report.

**Visual evidence (real window screenshots saved to `production/qa/evidence/r1-depth-2026-12/`)**
- Capture Present and Memory with the camera at left, center and right, six images in all.
- Record a horizontal pan as a GIF, one frame every 2 ticks with alternating 30/40 ms durations. Inspect for pixel crawl.
- Compare before and after using the same camera position as `c1e42a3`.

**Performance**
- R1 frame time must increase by no more than 1 ms relative to `c1e42a3`, using the same measurement as `capture_visual_upgrade.gd --perf`.

**Door transitions**
- Automated checks: cross once from R1→R2 and once from R2→R1, and verify the following:
  - Before switching, the camera has never shown any area outside the current room.
  - On the full black frame the camera has already moved to the new room.
  - Enemies in the old room abandon pursuit after the crossing.
  - Death wipes back to the current room's start and its state matches `begin_at(current_room)`. Test after taking the R3 Anchor and after powering R5.
  - A shallow fall costs 1 health point and resets the player nearby without a wipe. A fall with 1 point left counts as death.
  - The ground combo chains at ticks 22 and 18, retaining its hit detection, damage and input buffer.
  - After the reveal, the player is visible near the new room's entrance.
  - Gameplay logic remains frozen throughout the wipe.
- Visual evidence: frame-by-frame screenshots or a GIF of the full transition in each direction.

**Lead programmer playtest**
- The lead plays through both eras of R1 and approves the treatment before it is extended to the remaining rooms.

## 7. Claude's decisions for the lead programmer to check

1. **Rear wall parallax at native scale** (§5.2) to avoid pixel crawl, at the cost of a rear wall 10% larger than "true perspective."
2. **Fix the vanishing point's y at eye height** independently of vertical camera travel (§5.1).
3. **Extend obstacles through the full floor depth** (§5.5) and add the three readability cues (§5.6).
4. **Derive initial floor, ceiling and obstacle side textures from existing assets** without generating new images (§§5.3, 5.6).
5. **Classify the treatment pod as decoration and move it to the rear wall** (§5.5). Keep the label interaction in place.
6. **Replace the old R1 oblique floor with the new perspective floor** (§5.3). Enable the new components per room for reuse in later rollout.
7. **Apply the rules separately for each era** (§5.5). Move the Memory vertical pipe and duct to the rear wall. At the locker position, draw only the intact counter in Memory and omit the fallen cabinets.
8. **Retain the brightness of light sources and tutorial cues** (§5.5).
9. **Allow test edits specific to old art details** (§6), retaining all behavioral thresholds.
10. **Door wipe details** (§5.7): about 0.25–0.3 s with gameplay frozen. Internal doors and distant camera reveals do not trigger it. Enemies return to patrol or idle after abandoning pursuit. Defeated enemies stay down.
11. **Pit return point and lethal fall damage** (§5.7): store each pit's near-bank position separately from midroom checkpoints. A fall that brings health to 0 causes death.
12. **Specific combo intervals** (§5.8): attack_1 chains at 34→22 ticks, attack_2 at 27→18 ticks.

## 8. Implementation choices left open

- Rear wall container node structure and how to assign nodes made by `SliceBuilder` to it (`_grouped` / `_one` already have a `parent` argument).
- Shader implementation and generation of derived textures, choosing the simpler of runtime generation and offline export.
- How to draw the sides around the partition doorway.

## 9. Risks

- **Thomas is actively updating new-demo.** This branch will touch `r1_ward.gd`, `slice_builder.gd` and `slice_room.gd`, so merging may produce conflicts. Coordinate with him before the merge.
- **Volume is weak near screen center.** With shallow depth, obstacles directly in front of the camera show almost no side. Readability depends largely on the three cues in §5.6. If playtesters still cannot distinguish the obstacles, consider giving them greater depth.
- **Derived textures may look unconvincing.** If the tops and sides look artificial, they need new pixel texture artwork through the image generation workflow.
- **Death reset changes gameplay across the level.** Midroom checkpoints no longer serve as respawns. Death sends the player back to the start even in long rooms (R7 is about 3000 px and has two layers), increasing difficulty. Existing assertions for "respawn at a midroom checkpoint" or "reset only the current encounter" must be updated to the new rules. Itemize these changes in the report and avoid weakening other assertions.
