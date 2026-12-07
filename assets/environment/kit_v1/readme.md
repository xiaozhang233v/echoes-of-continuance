# Environment kit v1: ruins of the outer core research facility

Environment art for the opening of the vertical slice (R1–R8, see `design/levels/vertical-slice-outer-core.md`). Present assets are in `present/` and Memory assets in `memory/`. The kit follows target frame a, approved by the lead programmer on 2026-10-26.

> `source/scripts/build_kit.py` generates this file. Make edits in `source/readme_template.md`.

## Scale

- **1 EH = 120 px**, the height of Elias (119 occupied rows in idle).
- The world canvas is 1280×720. One art pixel covers one canvas pixel. Use the images at their original scale and orientation in the engine.
- Each generated image included Elias on the left as a ruler. Snapping the artwork back to its native pixel grid against that ruler gives every piece the same pixel scale as Elias, without enlargement.
- Door openings need at least 1.5 EH and corridors need at least 2.5 EH of headroom. The opening in `wall_bay_door_a` is about 1.5 EH, the `prop_blast_door_*_a` opening is about 1.6 EH, and `collapse_block_*` is 304 px high.
- The `prop_lockers_*` and `prop_locker_open_*` lockers are 124 px tall in both layers (about 1.8 m, slightly taller than Elias). Repeating several rows in the middle of the doors added height at the original pixel scale.

## Directory

| Path | Contents |
|---|---|
| `present/` | Present PNGs ready to import into Godot. `manifest.json` records each piece's size, plane and anchor. |
| `memory/` | Memory assets. A piece with the same name as a Present piece is its twin, with matching coordinates and dimensions. |
| `previews/` | Target frames, layer comparisons, seam checks and contact sheets. Excluded from import by `.gdignore`. |
| `source/` | Prompts, original Codex images, references, scripts and pick lists. Excluded from import by `.gdignore`. |

## Assembly (joining rules)

Build the scene from the bottom up:

1. **Floor.** The 256 px wide `floor_slab_*` pieces tile seamlessly across the room. Their top row is the `#181615` outline and standing surface, `surface_y = 0`. Fill below the floor with `floor_fill_a`, a 16×16 color tile. A `floor_hatch_*` is the same height as `floor_slab_a` and can replace a floor segment.
2. **Wall bays.** Every `wall_bay_*` is 240 px tall and a multiple of 16 px wide. Set its bottom 4 px below the floor line so the top edge of the floor covers it. Place the bays side by side and center a `wall_joint_a` over each seam. In P2 a `wall_column_a` can take its place as a landmark.
3. **Upper wall.** The `wall_upper_band_*` pieces are 200 px tall and 384 px wide and tile horizontally. Set the bottom edge 8 px below the tops of the wall bays to overlap them. A `wall_upper_breach_*` replaces one band: leave its opening clear and cover each side joint with a `wall_column_upper_a`. Repeat for the next row up, one shade darker using modulate in the engine.
4. **Ceiling.** Tile `ceiling_slab_*` horizontally. Its bottom outline is also the collision surface. Girders and ducts hang below on the background plane.
5. **Props.** Set the bottom edge on the floor line, then sink it 2 px.
6. **Foreground silhouettes.** Place `fg_*` in the lower and upper corners. These are the darkest pieces in the frame.

**Gap check.** When `compose_frame.py` assembles the target, it counts pixels left uncovered by the structural layers (ceiling, upper wall, wall bays, joints, floor and fill). Intentional breaches and window openings are excluded. A single uncovered pixel fails the build. Both target frames currently have 0.

## Correspondence between layers

- Memory simulates the last stable period of everyday life before the disaster at the same coordinates. It is not time travel.
- **Matching names identify the same landmark.** Each Memory piece used its Present counterpart as the generation reference and was cropped to exactly the same pixel dimensions. Its `twin_of` entry in `manifest.json` names the corresponding file. The pair aligns at the same coordinates and can share a collision shape.
- **Change the shape only where necessary.**
  - A Present breach has an intact Memory window of the same size in the same place.
  - Value, condition and light distinguish the layers independently of color temperature. Present is dark, gray and broken, with unstable lighting. Memory is bright and clean in neutral gray and off-white, with steady lighting.
  - Collapsed debris, rubble, weeds, puddles and hanging cables have no Memory twins, leaving the passage open. P1 and P2 depend on this.
- **Each room's landmarks appear in both layers.**
  - R1: treatment pod.
  - R3: prototype workbench.
  - R4: transfer gantry and landmark column.
  - R5: distribution panel.
  - R6: maintenance hatch.
  - R7: pressure bridge tower.
  - R8: observation window.
- **Memory-only pieces** (no `twin_of`):
  - `prop_security_gate_*`: the closed R4 security gate, a passive boundary.
  - `platform_side_a`: the R7 side platform that supports the player only in Memory.
  - `platform_balcony_a`: a small maintenance platform.
- **Memory art direction.** The lead programmer set the direction on 2026-10-26 and chose concept B, "working laboratory (neutral gray and off-white)," on 2026-10-27.
  - Use the same semi-realistic pixel art as Present and Elias. Change the condition of the object and keep the style.
  - Each twin used three generation references: the Elias scale figure, the corresponding Present piece and a crop of the chosen B concept (`source/refs/style_memb_board.png`). The concepts in `source/concept/` were painted over engine screenshots of the same locations in Present.
  - Use realistic materials: off-white and light gray painted concrete panels, galvanized steel, dark charcoal floors and glass with a slight cool cyan tint. Add contact shadows under worktop edges, in recesses, behind pipes and at the base of walls.
  - Keep each pair's inventory consistent. For example, add a fire cabinet only if the Present piece has one.
  - Keep doors, columns and walls free of circles and insignia.
  - The circle, triangle, square and diamond on the distribution panel breakers carry puzzle information for P3. Keep them in both layers and use plain gray in Memory.
- `previews/pre_mem_wipe.png` compares the same coordinates either side of a wipe: Present on the left, Memory on the right.

## Lighting

The `light_*` pieces use additive blending (`CanvasItemMaterial` in Godot, blend mode Add). Draw the light in discrete bands of color with hard steps between them.

- **Present.** On 2026-10-27 the lead programmer called for a cold, stark, desolate scene without the "sense of hope" that warm colors give.
  - **Failing lamps.** Lights are weak, pale and intermittent.
    - Each working lamp and each wall bay with a tube has three images:
      - Base image: lit.
      - `_off`: unlit.
      - `_emit`: emissive pixels alone on a transparent background.
    - In `manifest.json`, `states` lists the two additional files. The lamp's `flicker` cycle consists of `[state, duration in physics frames]` pairs at 60 fps. States are `on`, `dim` and `off`.
    - The engine can switch between the base and `_off` images, or draw `_off` and overlay `_emit` with opacity set by the cycle (`on` 1.0, `dim` about 0.45, `off` 0).
    - Apply the same opacity cycle to the matching `light_lamp_pool_*` and `light_floor_glint_a`. See `previews/pre_lamp_flicker.gif`.
    - Use only one or two wall or pendant lamps per screen.
  - **Daylight.** The main Present light is cold gray skylight, `light_shaft_a`, falling diagonally through the upper breach. Dust particles drift in the shaft. Daylight also shows through the broken wall bays.
  - **Treatment pod.** The cool white `light_pod_a` is the only key light in the opening.
- **Memory.** All lights work steadily. The lit patch on the wall directly under each tube is painted into the bay image. There is no separate light layer, diagonal shaft, dust or fog. Omit full-frame bloom and color washes. The lead programmer requested a sharply visible background on 2026-10-27, including the city outside the windows. Reserve cyan for operable equipment (door controls, junction boxes, terminals and the treatment pod indicator). Elias casts a faint reflection on the polished floor.

## Palette rules enforced by the scripts

- **Present**
  - **After generation:**
    - Surface saturation: at most 45% HSL saturation.
    - Hue: desaturate cyan, blue, purple, magenta and pink to gray. Shift red to rust.
    - Value: cap surfaces at V 80%. Reserve bone white for Elias.
  - **Cool grade** (`grade` in `picks/present.json`, option B, "cold and desolate"):
    - Transform each color individually. Reduce warm saturation to 16% of its original value and greens to 45%.
    - Pull every surface color 42% toward a cool blue-gray of the same brightness (hue 205°) and darken the midtones.
    - Turn lamp light into a faint residual white glow.
    - Keep silhouettes and dimensions fixed during grading. Reserve amber for hazard stripes and the dashed outline shown when a layer exit is refused.
  - **Sparse vegetation.** On wall bays, upper walls, columns and ceilings, keep 1/4 of the vines and moss high on the wall and 1/2 at its base. Fill cleared spaces with intact pixel patches from a clean area of the same wall.
  - **Emission.** Retain cyan only on pieces marked as interactive.
- **Memory** (option B, `rule: memory_b` in `picks/memory.json`):
  - Keep surfaces nearly neutral. Convert warm colors to slightly cool neutral grays (saturation at most 5%), greens to at most 8% and purples to at most 6%. Only the R4 landmark column has a gray-violet band. Higher saturation makes the light tubes look pink.
  - Glass and sky retain a cool cyan tint, hue 180–215°, saturation at most 30%. For saturation above 15%, cap brightness at V 70%.
  - Maximum brightness is V 88%, reserved for the wall directly below a light tube.
  - Reserve cyan emission for operable hardware. Omit amber.
  - Pull the background plane 12% toward neutral charcoal (34, 36, 40), avoiding a blue cast.
- **Outlines**
  - Use Elias's outline color `#181615` for walkable, collidable and interactive pieces.
  - Leave the background plane unoutlined and pull it 12% toward dark haze.

## Rebuild

```bash
cd assets/environment/kit_v1/source
C:/Users/<user>/.claude/skills/sprite-gen/.venv/Scripts/python scripts/build_kit.py
```

- The `present/`, `memory/` and `previews/` outputs and this readme are generated from `raw/` and `picks/*.json`. The same inputs produce byte-identical output.
- `scripts/check_rebuild.sh` rebuilds in a temporary directory and compares each file's hash with the repository version.
- To regenerate a single piece:
  1. Add it to `picks/jobs_*.txt`.
  2. Delete the corresponding `raw/<name>.png`.
  3. Run `scripts/gen.sh picks/jobs_*.txt`. This uses Codex and the lead programmer's ChatGPT quota.
- Inspect candidates with `scripts/inspect_raws.py`.

## Piece list

### Present `present/` (229 files)

| File | Size | Plane | Use |
|---|---|---|---|
| `env_outerlab_pre_wall_bay_plain_a.png` | 208×240 | background, with `_off` / `_emit` flicker states | Back wall bay: plain concrete |
| `env_outerlab_pre_wall_bay_plain_b.png` | 208×240 | background, with `_off` / `_emit` flicker states | Back wall bay: plain concrete (variant) |
| `env_outerlab_pre_wall_bay_window_a.png` | 304×240 | background, with `_off` / `_emit` flicker states | Back wall bay: broken observation window with a dark laboratory beyond |
| `env_outerlab_pre_wall_bay_window_b.png` | 240×240 | background, with `_off` / `_emit` flicker states | Back wall bay: broken observation window (variant) |
| `env_outerlab_pre_wall_bay_door_a.png` | 256×240 | background, with `_off` / `_emit` flicker states | Back wall bay: jammed sliding door, opening about 1.5 EH high (decorative, no passage) |
| `env_outerlab_pre_wall_bay_door_b.png` | 256×240 | background, with `_off` / `_emit` flicker states | Back wall bay: partly open door (variant) |
| `env_outerlab_pre_wall_bay_breach_a.png` | 272×240 | background, transparent opening, with `_off` / `_emit` flicker states | Back wall bay: collapsed section with a transparent opening onto the distant scenery |
| `env_outerlab_pre_wall_bay_breach_b.png` | 240×240 | background, transparent opening, with `_off` / `_emit` flicker states | Back wall bay: breach (variant) |
| `env_outerlab_pre_wall_joint_a.png` | 38×240 | background | Seam pilaster centered over the joint between adjacent wall bays |
| `env_outerlab_pre_wall_upper_band_a.png` | 384×200 | background, tiles horizontally | Upper wall band with high windows and ductwork, tiles horizontally and overlaps the top of the wall bays by 8 px |
| `env_outerlab_pre_wall_upper_band_b.png` | 384×200 | background, tiles horizontally | Upper wall band (variant), tiles horizontally |
| `env_outerlab_pre_wall_upper_breach_a.png` | 400×200 | background, transparent opening, with `_off` / `_emit` flicker states | Upper wall breach: large opening onto the sky and ruined city (slanting daylight enters here) |
| `env_outerlab_pre_wall_upper_breach_b.png` | 432×200 | background, transparent opening, with `_off` / `_emit` flicker states | Upper wall breach (variant) |
| `env_outerlab_pre_wall_column_a.png` | 60×240 | background | Structural column the height of a wall bay, can cover its seam (landmark column) |
| `env_outerlab_pre_wall_column_broken_a.png` | 59×131 | background | Half-height broken column with exposed rebar |
| `env_outerlab_pre_wall_column_b.png` | 44×240 | background | Structural column (slender variant) |
| `env_outerlab_pre_wall_column_broken_b.png` | 43×114 | background | Broken column (variant) |
| `env_outerlab_pre_wall_column_upper_a.png` | 60×200 | background | Upper column covering the seam between the upper wall band and the breach |
| `env_outerlab_pre_ceiling_slab_a.png` | 240×53 | walkable/collidable/interactive, tiles horizontally | Ceiling, tiles horizontally. The bottom edge is the outline and collision surface |
| `env_outerlab_pre_ceiling_slab_b.png` | 304×47 | walkable/collidable/interactive, tiles horizontally, with `_off` / `_emit` flicker states | Ceiling with one light tube (variant), tiles horizontally |
| `env_outerlab_pre_girder_beam_a.png` | 167×96 | background | Steel I-beam (background) |
| `env_outerlab_pre_girder_broken_a.png` | 101×103 | background | Broken beam hanging at an angle (background) |
| `env_outerlab_pre_girder_truss_a.png` | 111×90 | background | Truss section (background) |
| `env_outerlab_pre_duct_a.png` | 64×92 | background | Duct section (background) |
| `env_outerlab_pre_fixture_dead_a.png` | 86×94 | background | Broken light fixture hanging from a chain (background) |
| `env_outerlab_pre_girder_broken_b.png` | 92×122 | background | Broken beam (variant) |
| `env_outerlab_pre_girder_truss_b.png` | 103×104 | background | Truss section (variant) |
| `env_outerlab_pre_duct_b.png` | 91×110 | background | Duct section (variant) |
| `env_outerlab_pre_fixture_amber_b.png` | 82×125 | background, with `_off` / `_emit` flicker states | Hanging fixture with one tube still glowing amber (background light source) |
| `env_outerlab_pre_floor_slab_a.png` | 256×73 | walkable/collidable/interactive, tiles horizontally | Walkable floor, tiles horizontally. The top row is the outline and the standing surface is at y=0 |
| `env_outerlab_pre_floor_slab_b.png` | 256×46 | walkable/collidable/interactive, tiles horizontally | Walkable floor (thin slab variant), tiles horizontally |
| `env_outerlab_pre_floor_end_a.png` | 360×108 | walkable/collidable/interactive | Broken floor edge (collapsed on the right, joins the floor strip on the left. Mirror for a left-hand break) |
| `env_outerlab_pre_floor_end_b.png` | 407×84 | walkable/collidable/interactive | Broken floor edge (variant) |
| `env_outerlab_pre_floor_fill_a.png` | 16×16 | walkable/collidable/interactive, tiles on both axes | Underfloor fill tile, repeats horizontally and vertically |
| `env_outerlab_pre_platform_chain_a.png` | 193×162 | walkable/collidable/interactive | Chain-hung concrete platform with a standable top |
| `env_outerlab_pre_platform_catwalk_a.png` | 182×58 | walkable/collidable/interactive | Steel walkway platform with a standable top |
| `env_outerlab_pre_platform_ledge_a.png` | 84×112 | walkable/collidable/interactive | Short ledge projecting from the wall, with a standable top |
| `env_outerlab_pre_platform_chain_b.png` | 205×160 | walkable/collidable/interactive | Chain-hung platform (variant) |
| `env_outerlab_pre_platform_catwalk_b.png` | 191×63 | walkable/collidable/interactive | Steel walkway platform (variant) |
| `env_outerlab_pre_platform_ledge_b.png` | 88×72 | walkable/collidable/interactive | Short ledge (variant) |
| `env_outerlab_pre_oneway_grating_a.png` | 259×62 | walkable/collidable/interactive | One-way platform: steel grating that can be jumped through from below |
| `env_outerlab_pre_oneway_scaffold_a.png` | 174×80 | walkable/collidable/interactive | One-way platform: scaffold planks |
| `env_outerlab_pre_oneway_grating_b.png` | 211×42 | walkable/collidable/interactive | One-way platform: steel grating (variant) |
| `env_outerlab_pre_oneway_scaffold_b.png` | 173×56 | walkable/collidable/interactive | One-way platform: scaffolding (variant) |
| `env_outerlab_pre_stairs_concrete_a.png` | 174×144 | walkable/collidable/interactive | Concrete stairs with a rise of 1 EH |
| `env_outerlab_pre_stairs_steel_a.png` | 167×145 | walkable/collidable/interactive | Steel maintenance stairs with a rise of 1 EH |
| `env_outerlab_pre_ramp_slab_a.png` | 180×106 | walkable/collidable/interactive | Collapsed slab ramp, about 25 degrees, with a walkable top |
| `env_outerlab_pre_stairs_concrete_b.png` | 170×126 | walkable/collidable/interactive | Concrete stairs (variant) |
| `env_outerlab_pre_stairs_steel_b.png` | 155×127 | walkable/collidable/interactive | Steel maintenance stairs (variant) |
| `env_outerlab_pre_ramp_slab_b.png` | 204×75 | walkable/collidable/interactive | Collapsed slab ramp (variant) |
| `env_outerlab_pre_prop_pod_open_a.png` | 182×126 | walkable/collidable/interactive | R1 landmark: treatment pod with the lid open (after waking), with a cyan indicator |
| `env_outerlab_pre_prop_pod_closed_a.png` | 181×92 | walkable/collidable/interactive | R1 landmark: treatment pod with the lid closed (before waking) |
| `env_outerlab_pre_prop_anchor_bench_a.png` | 138×87 | walkable/collidable/interactive | R3 landmark: prototype bench holding the Echo Anchor, with a faint cyan standby light |
| `env_outerlab_pre_prop_anchor_device_a.png` | 35×17 | walkable/collidable/interactive | Echo Anchor prototype (pickup) |
| `env_outerlab_pre_prop_anchor_bench_empty_a.png` | 136×87 | walkable/collidable/interactive | Prototype workbench with the prototype removed |
| `env_outerlab_pre_prop_stool_a.png` | 64×44 | walkable/collidable/interactive | Fallen lab stool |
| `env_outerlab_pre_prop_anchor_bench_b.png` | 105×78 | walkable/collidable/interactive | Prototype workbench (variant) |
| `env_outerlab_pre_prop_anchor_device_b.png` | 37×16 | walkable/collidable/interactive | Echo Anchor prototype (variant) |
| `env_outerlab_pre_prop_anchor_bench_empty_b.png` | 104×75 | walkable/collidable/interactive | Prototype workbench with the prototype removed (variant) |
| `env_outerlab_pre_prop_stool_b.png` | 60×42 | walkable/collidable/interactive | Fallen lab stool (variant) |
| `env_outerlab_pre_prop_console_a.png` | 67×97 | walkable/collidable/interactive | Broken freestanding console |
| `env_outerlab_pre_prop_terminal_wall_a.png` | 52×78 | walkable/collidable/interactive | Broken wall terminal |
| `env_outerlab_pre_prop_junction_off_a.png` | 39×92 | walkable/collidable/interactive | Unpowered local circuit junction box |
| `env_outerlab_pre_prop_junction_on_a.png` | 41×92 | walkable/collidable/interactive | Local circuit junction box after pulling the lever |
| `env_outerlab_pre_prop_junction_broken_a.png` | 56×92 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Junction box with its door torn open and fuses missing |
| `env_outerlab_pre_prop_console_b.png` | 61×94 | walkable/collidable/interactive | Freestanding console (variant) |
| `env_outerlab_pre_prop_terminal_wall_b.png` | 55×86 | walkable/collidable/interactive | Wall terminal (variant) |
| `env_outerlab_pre_prop_junction_off_b.png` | 39×93 | walkable/collidable/interactive | Unpowered junction box (variant) |
| `env_outerlab_pre_prop_junction_on_b.png` | 43×93 | walkable/collidable/interactive | Junction box after pulling the lever (variant) |
| `env_outerlab_pre_prop_junction_broken_b.png` | 48×93 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Damaged junction box (variant) |
| `env_outerlab_pre_prop_lamp_cage_a.png` | 42×65 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Wall-mounted caged emergency lamp, amber |
| `env_outerlab_pre_prop_lamp_hanging_a.png` | 49×96 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Chain-hung industrial lamp, amber |
| `env_outerlab_pre_prop_lamp_broken_a.png` | 42×124 | walkable/collidable/interactive | Broken lamp hanging askew |
| `env_outerlab_pre_prop_beacon_a.png` | 41×65 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Broken warning light |
| `env_outerlab_pre_prop_lamp_tube_a.png` | 87×53 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Fluorescent fixture with one tube glowing dim amber |
| `env_outerlab_pre_prop_lamp_cage_b.png` | 44×74 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Wall-mounted emergency lamp (variant) |
| `env_outerlab_pre_prop_lamp_hanging_b.png` | 55×89 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Chain-hung lamp (variant) |
| `env_outerlab_pre_prop_lamp_broken_b.png` | 43×106 | walkable/collidable/interactive | Broken hanging lamp (variant) |
| `env_outerlab_pre_prop_beacon_b.png` | 39×57 | walkable/collidable/interactive | Warning light (variant) |
| `env_outerlab_pre_prop_lamp_tube_b.png` | 100×73 | walkable/collidable/interactive, with `_off` / `_emit` flicker states | Fluorescent fixture (variant) |
| `env_outerlab_pre_prop_locker_open_a.png` | 60×124 | walkable/collidable/interactive | Locker with a partly open door (suitable for the R1 medical records cabinet), 124 px tall, about 1.8 m |
| `env_outerlab_pre_prop_lockers_a.png` | 68×124 | walkable/collidable/interactive | Two closed lockers, 124 px tall (about 1.8 m) |
| `env_outerlab_pre_prop_cart_a.png` | 85×55 | walkable/collidable/interactive | Overturned medical cart |
| `env_outerlab_pre_prop_gurney_a.png` | 104×58 | walkable/collidable/interactive | Hospital gurney |
| `env_outerlab_pre_prop_cabinet_a.png` | 48×83 | walkable/collidable/interactive | Filing cabinet with drawers open |
| `env_outerlab_pre_prop_locker_open_b.png` | 68×124 | walkable/collidable/interactive | Partly open locker (variant), 124 px tall |
| `env_outerlab_pre_prop_lockers_b.png` | 81×124 | walkable/collidable/interactive | Pair of lockers (variant), 124 px tall |
| `env_outerlab_pre_prop_cart_b.png` | 95×60 | walkable/collidable/interactive | Overturned cart (variant) |
| `env_outerlab_pre_prop_gurney_b.png` | 134×71 | walkable/collidable/interactive | Hospital gurney (variant) |
| `env_outerlab_pre_prop_cabinet_b.png` | 67×102 | walkable/collidable/interactive | Filing cabinet (variant) |
| `env_outerlab_pre_prop_pipe_vertical_a.png` | 58×167 | walkable/collidable/interactive | Vertical pipe with a valve |
| `env_outerlab_pre_prop_pipe_horizontal_a.png` | 109×57 | walkable/collidable/interactive | Horizontal pipe on supports |
| `env_outerlab_pre_prop_cables_hanging_a.png` | 35×135 | walkable/collidable/interactive | Bundle of severed hanging cables (suitable for the R1 crouching hazard) |
| `env_outerlab_pre_prop_cables_floor_a.png` | 111×33 | walkable/collidable/interactive | Cable bundle on the floor |
| `env_outerlab_pre_prop_drum_a.png` | 44×71 | walkable/collidable/interactive | Rusty metal drum |
| `env_outerlab_pre_prop_pipe_vertical_b.png` | 57×167 | walkable/collidable/interactive | Vertical pipe (variant) |
| `env_outerlab_pre_prop_pipe_horizontal_b.png` | 111×57 | walkable/collidable/interactive | Horizontal pipe (variant) |
| `env_outerlab_pre_prop_cables_hanging_b.png` | 31×155 | walkable/collidable/interactive | Hanging cable bundle (variant) |
| `env_outerlab_pre_prop_cables_floor_b.png` | 112×34 | walkable/collidable/interactive | Floor cable bundle (variant) |
| `env_outerlab_pre_prop_drum_b.png` | 42×67 | walkable/collidable/interactive | Metal drum (variant) |
| `env_outerlab_pre_prop_vines_a.png` | 70×150 | walkable/collidable/interactive | Hanging curtain of vines |
| `env_outerlab_pre_prop_moss_mound_a.png` | 123×70 | walkable/collidable/interactive | Moss-covered rubble pile |
| `env_outerlab_pre_prop_weeds_a.png` | 75×86 | walkable/collidable/interactive | Weeds and ferns growing through a floor crack |
| `env_outerlab_pre_prop_tree_dead_a.png` | 73×103 | walkable/collidable/interactive | Dead tree growing through a cracked slab |
| `env_outerlab_pre_prop_roots_a.png` | 96×78 | walkable/collidable/interactive | Tree roots splitting a concrete block |
| `env_outerlab_pre_prop_vines_b.png` | 92×156 | walkable/collidable/interactive | Vine curtain (variant) |
| `env_outerlab_pre_prop_moss_mound_b.png` | 139×82 | walkable/collidable/interactive | Mossy rubble pile (variant) |
| `env_outerlab_pre_prop_weeds_b.png` | 67×102 | walkable/collidable/interactive | Weeds (variant) |
| `env_outerlab_pre_prop_tree_dead_b.png` | 84×122 | walkable/collidable/interactive | Dead tree (variant) |
| `env_outerlab_pre_prop_roots_b.png` | 97×95 | walkable/collidable/interactive | Tree roots (variant) |
| `env_outerlab_pre_prop_rubble_a.png` | 96×42 | walkable/collidable/interactive | Low rubble pile |
| `env_outerlab_pre_prop_panel_fallen_a.png` | 81×83 | walkable/collidable/interactive | Fallen ceiling slab leaning at an angle, with exposed rebar |
| `env_outerlab_pre_prop_chair_a.png` | 66×45 | walkable/collidable/interactive | Fallen lab chair |
| `env_outerlab_pre_prop_grille_a.png` | 85×40 | walkable/collidable/interactive | Fallen vent grille and bricks |
| `env_outerlab_pre_prop_crate_a.png` | 100×53 | walkable/collidable/interactive | Broken wooden crate and scattered empty supply boxes |
| `env_outerlab_pre_prop_rubble_b.png` | 97×38 | walkable/collidable/interactive | Rubble pile (variant) |
| `env_outerlab_pre_prop_panel_fallen_b.png` | 85×77 | walkable/collidable/interactive | Fallen ceiling panel (variant) |
| `env_outerlab_pre_prop_chair_b.png` | 70×43 | walkable/collidable/interactive | Overturned chair (variant) |
| `env_outerlab_pre_prop_grille_b.png` | 92×32 | walkable/collidable/interactive | Grille and bricks (variant) |
| `env_outerlab_pre_prop_crate_b.png` | 94×56 | walkable/collidable/interactive | Broken wooden crate (variant) |
| `env_outerlab_pre_decal_puddle_long_a.png` | 152×19 | floor decal | Long puddle decal along the top edge of the floor. The engine adds the reflection |
| `env_outerlab_pre_decal_puddle_small_a.png` | 52×12 | floor decal | Small puddle decal |
| `env_outerlab_pre_decal_stain_a.png` | 75×15 | floor decal | Damp patch decal |
| `env_outerlab_pre_fx_drip_a.png` | 33×72 | floor decal | Drip trail and small splashes |
| `env_outerlab_pre_decal_puddle_long_b.png` | 156×21 | floor decal | Long puddle (variant) |
| `env_outerlab_pre_decal_puddle_small_b.png` | 51×13 | floor decal | Small puddle (variant) |
| `env_outerlab_pre_decal_stain_b.png` | 64×18 | floor decal | Damp patch (variant) |
| `env_outerlab_pre_fx_drip_b.png` | 34×27 | floor decal | Drip (variant) |
| `env_outerlab_pre_prop_blast_door_closed_a.png` | 143×228 | walkable/collidable/interactive | Blast door, closed, with the opening raised to about 1.6 EH (for level exits) |
| `env_outerlab_pre_prop_blast_door_open_a.png` | 143×228 | walkable/collidable/interactive | Blast door, open, with an opening about 1.6 EH high |
| `env_outerlab_pre_prop_door_panel_a.png` | 48×102 | walkable/collidable/interactive | Powered door control panel (cyan) |
| `env_outerlab_pre_collapse_heap_a.png` | 210×226 | walkable/collidable/interactive | Collapsed debris pile, 1.9 EH tall (partial corridor blockage that can be jumped onto) |
| `env_outerlab_pre_prop_blast_door_closed_b.png` | 121×190 | walkable/collidable/interactive | Blast door, closed (variant, opening about 1.35 EH high) |
| `env_outerlab_pre_prop_blast_door_open_b.png` | 120×190 | walkable/collidable/interactive | Blast door, open (variant) |
| `env_outerlab_pre_prop_door_panel_b.png` | 25×102 | walkable/collidable/interactive | Powered door control panel (variant) |
| `env_outerlab_pre_collapse_heap_b.png` | 186×176 | walkable/collidable/interactive | Collapsed debris pile (variant) |
| `env_outerlab_pre_collapse_block_a.png` | 274×304 | walkable/collidable/interactive | Collapsed obstruction from floor to ceiling, 304 px tall (corridor clearance 2.5 EH), completely impassable (R3, P1) |
| `env_outerlab_pre_collapse_doorway_a.png` | 177×304 | walkable/collidable/interactive | Doorway blocked by a collapsed slab, 304 px tall |
| `env_outerlab_pre_collapse_block_b.png` | 243×305 | walkable/collidable/interactive | Collapsed obstruction (variant) |
| `env_outerlab_pre_collapse_doorway_b.png` | 164×304 | walkable/collidable/interactive | Blocked doorway (variant) |
| `env_outerlab_pre_prop_blast_door_closed_c.png` | 109×200 | walkable/collidable/interactive | Blast door, closed (third version, opening about 1.4 EH high) |
| `env_outerlab_pre_prop_blast_door_open_c.png` | 109×200 | walkable/collidable/interactive | Blast door, open (third version) |
| `env_outerlab_pre_prop_locker_toppled_a.png` | 94×49 | walkable/collidable/interactive | Locker on its side, about 0.4 EH tall (R1 jump obstacle) |
| `env_outerlab_pre_prop_cabinet_toppled_a.png` | 82×44 | walkable/collidable/interactive | Medical cabinet toppled onto its back |
| `env_outerlab_pre_far_tower_01.png` | 57×113 | background |  |
| `env_outerlab_pre_far_tower_02.png` | 58×160 | background |  |
| `env_outerlab_pre_far_tower_03.png` | 60×81 | background |  |
| `env_outerlab_pre_far_tower_04.png` | 58×128 | background |  |
| `env_outerlab_pre_far_tower_05.png` | 77×102 | background |  |
| `env_outerlab_pre_far_tower_06.png` | 51×126 | background |  |
| `env_outerlab_pre_far_tower_07.png` | 88×176 | background |  |
| `env_outerlab_pre_far_tower_08.png` | 83×130 | background |  |
| `env_outerlab_pre_far_tower_09.png` | 83×219 | background |  |
| `env_outerlab_pre_far_tower_10.png` | 86×166 | background |  |
| `env_outerlab_pre_far_tower_11.png` | 54×163 | background |  |
| `env_outerlab_pre_far_tower_12.png` | 111×166 | background |  |
| `env_outerlab_pre_far_overpass_a.png` | 301×142 | background | Distant scenery: elevated railway with one collapsed span |
| `env_outerlab_pre_far_settlement_a.png` | 154×125 | background | Distant scenery: settlement on a cliff of ruins with a few warm lights (R8) |
| `env_outerlab_pre_far_crane_a.png` | 97×166 | background | Distant scenery: leaning tower crane |
| `env_outerlab_pre_far_rubble_a.png` | 181×59 | background | Distant scenery: low line of ruins |
| `env_outerlab_pre_far_overpass_b.png` | 330×143 | background | Distant elevated railway (variant) |
| `env_outerlab_pre_far_settlement_b.png` | 164×133 | background | Distant settlement (variant) |
| `env_outerlab_pre_far_crane_b.png` | 159×151 | background | Distant tower crane (variant) |
| `env_outerlab_pre_far_rubble_b.png` | 247×99 | background | Distant skyline of ruins (variant) |
| `env_outerlab_pre_mid_block_a.png` | 275×304 | background | Midground: gutted office building |
| `env_outerlab_pre_mid_works_a.png` | 267×243 | background | Midground: partially collapsed factory |
| `env_outerlab_pre_mid_watertower_a.png` | 200×224 | background | Midground: leaning water tower |
| `env_outerlab_pre_mid_block_b.png` | 339×338 | background | Midground office building (variant) |
| `env_outerlab_pre_mid_works_b.png` | 279×265 | background | Midground factory (variant) |
| `env_outerlab_pre_mid_watertower_b.png` | 213×233 | background | Midground water tower (variant) |
| `env_outerlab_pre_wall_bay_overlook_a.png` | 288×240 | background, transparent opening, with `_off` / `_emit` flicker states | R8 landmark: observation window wall bay with transparent openings looking onto the ruined city |
| `env_outerlab_pre_wall_bay_overlook_b.png` | 304×240 | background, transparent opening, with `_off` / `_emit` flicker states | R8 observation window wall bay (variant) |
| `env_outerlab_pre_prop_power_panel_a.png` | 129×126 | walkable/collidable/interactive | R5 landmark: distribution panel with a different shape on each of four breakers (circle, triangle, square, diamond) and handwritten labels below |
| `env_outerlab_pre_prop_breaker_off_a.png` | 32×80 | walkable/collidable/interactive | Single breaker raised (off) |
| `env_outerlab_pre_prop_breaker_on_a.png` | 32×80 | walkable/collidable/interactive | Single breaker pressed down (on) |
| `env_outerlab_pre_prop_lever_up_a.png` | 34×92 | walkable/collidable/interactive | Wall lever, unpulled |
| `env_outerlab_pre_prop_lever_down_a.png` | 34×80 | walkable/collidable/interactive | Wall lever, pulled down |
| `env_outerlab_pre_prop_power_panel_b.png` | 146×119 | walkable/collidable/interactive | Distribution panel (variant) |
| `env_outerlab_pre_prop_breaker_off_b.png` | 29×83 | walkable/collidable/interactive | Breaker, off (variant) |
| `env_outerlab_pre_prop_breaker_on_b.png` | 30×87 | walkable/collidable/interactive | Breaker, on (variant) |
| `env_outerlab_pre_prop_lever_up_b.png` | 42×105 | walkable/collidable/interactive | Lever, unpulled (variant) |
| `env_outerlab_pre_prop_lever_down_b.png` | 43×104 | walkable/collidable/interactive | Lever, pulled down (variant) |
| `env_outerlab_pre_floor_hatch_closed_a.png` | 226×73 | walkable/collidable/interactive | R6 landmark: closed H-01 maintenance hatch, the same height as floor_slab_a, set into the floor strip |
| `env_outerlab_pre_floor_hatch_open_a.png` | 226×73 | walkable/collidable/interactive | R6 maintenance hatch, open (trap), with the shaft joining the fill color below |
| `env_outerlab_pre_floor_hatch_closed_b.png` | 247×73 | walkable/collidable/interactive | Maintenance hatch, closed (variant) |
| `env_outerlab_pre_floor_hatch_open_b.png` | 248×73 | walkable/collidable/interactive | Maintenance hatch, open (variant) |
| `env_outerlab_pre_gantry_frame_a.png` | 406×341 | background | R4 landmark: transfer gantry (background) |
| `env_outerlab_pre_gantry_platform_a.png` | 299×144 | walkable/collidable/interactive | R4 transfer platform with a standable top (the whole section collapses at the end) |
| `env_outerlab_pre_landmark_column_a.png` | 88×343 | background | R4 landmark column with one colored band, at the same coordinates in both layers (P2) |
| `env_outerlab_pre_gantry_frame_b.png` | 430×306 | background | Transfer gantry (variant) |
| `env_outerlab_pre_gantry_platform_b.png` | 204×112 | walkable/collidable/interactive | Transfer platform (variant) |
| `env_outerlab_pre_landmark_column_b.png` | 92×306 | background | Landmark column (variant) |
| `env_outerlab_pre_tower_floor_a.png` | 132×181 | background | R7 landmark: one pressure bridge tower level with straight top and bottom edges, stackable three high |
| `env_outerlab_pre_bridge_deck_a.png` | 247×71 | walkable/collidable/interactive | R7 hydraulic bridge deck with hydraulic arm and standable top |
| `env_outerlab_pre_tower_winch_a.png` | 184×88 | background | Winch at the top of the pressure bridge tower |
| `env_outerlab_pre_tower_pin_a.png` | 66×88 | walkable/collidable/interactive | Locking pin mechanism (P4 control) |
| `env_outerlab_pre_tower_floor_b.png` | 147×218 | background | One level of the pressure bridge tower (variant) |
| `env_outerlab_pre_tower_winch_b.png` | 200×121 | background | Tower-top winch (variant) |
| `env_outerlab_pre_bridge_deck_b.png` | 327×94 | walkable/collidable/interactive | Hydraulic bridge deck (variant) |
| `env_outerlab_pre_tower_pin_b.png` | 83×92 | walkable/collidable/interactive | Locking pin mechanism (variant) |
| `env_outerlab_pre_prop_argus_cam_side_a.png` | 65×47 | walkable/collidable/interactive | ARGUS wall camera in profile, lens dark (turns toward Elias at the end of R8) |
| `env_outerlab_pre_prop_argus_cam_turned_a.png` | 55×47 | walkable/collidable/interactive | ARGUS camera turned toward a point off screen |
| `env_outerlab_pre_prop_vent_a.png` | 55×66 | walkable/collidable/interactive | Intact wall vent grille |
| `env_outerlab_pre_prop_vent_burst_a.png` | 65×91 | walkable/collidable/interactive | Vent broken open by impact (R2 patrol hound ambush) |
| `env_outerlab_pre_prop_vent_ceiling_a.png` | 79×56 | walkable/collidable/interactive | Overhead vent cover hanging open |
| `env_outerlab_pre_prop_argus_cam_side_b.png` | 57×42 | walkable/collidable/interactive | ARGUS camera in profile (variant) |
| `env_outerlab_pre_prop_argus_cam_turned_b.png` | 49×41 | walkable/collidable/interactive | ARGUS camera turning (variant) |
| `env_outerlab_pre_prop_vent_b.png` | 55×62 | walkable/collidable/interactive | Vent grille (variant) |
| `env_outerlab_pre_prop_vent_burst_b.png` | 63×84 | walkable/collidable/interactive | Vent broken open by impact (variant) |
| `env_outerlab_pre_prop_vent_ceiling_b.png` | 68×71 | walkable/collidable/interactive | Overhead vent cover (variant) |
| `env_outerlab_pre_decal_dust_steps_a.png` | 182×11 | floor decal | R8 floor dust with a single trail of footprints |
| `env_outerlab_pre_decal_hazard_floor_a.png` | 102×10 | floor decal | Diagonal floor hazard stripes (amber plus diagonal hatching denotes danger) |
| `env_outerlab_pre_prop_hazard_plate_a.png` | 33×22 | walkable/collidable/interactive | Wall-mounted warning sign with diagonal hazard stripes |
| `env_outerlab_pre_decal_dust_steps_b.png` | 201×16 | floor decal | Footprints in dust (variant) |
| `env_outerlab_pre_decal_hazard_floor_b.png` | 122×17 | floor decal | Diagonal floor stripes (variant) |
| `env_outerlab_pre_prop_hazard_plate_b.png` | 35×30 | walkable/collidable/interactive | Warning sign (variant) |
| `env_outerlab_pre_sky_a.png` | 1280×720 | background, tiles horizontally | Sky: cold gray overcast with no sun, tiles horizontally in the farthest layer |
| `env_outerlab_pre_far_strip_a.png` | 1792×360 | background, tiles horizontally | Distant skyline strip: ruined city and settlement in fog, tiles horizontally (assembled from distant scenery pieces) |
| `env_outerlab_pre_mid_strip_a.png` | 2304×420 | background, tiles horizontally | Midground strip: nearer ruined buildings, tiles horizontally |
| `env_outerlab_pre_light_lamp_pool_a.png` | 302×302 | light (additive) | Light: amber emergency light pool, additive blending, centered on the lamp |
| `env_outerlab_pre_light_lamp_pool_small_a.png` | 162×162 | light (additive) | Light: small amber pool (hanging lamp or tube) |
| `env_outerlab_pre_light_floor_glint_a.png` | 242×45 | light (additive) | Light: flat patch of reflected light on the floor and puddles under a lamp |
| `env_outerlab_pre_light_shaft_a.png` | 790×440 | light (additive) | Light: slanting cool gray daylight through a breach, additive blending |
| `env_outerlab_pre_light_pod_a.png` | 222×222 | light (additive) | Light: cool white treatment pod light (the only key light in the opening) |
| `env_outerlab_pre_fg_rubble_a.png` | 139×82 | foreground silhouette | Foreground silhouette: rubble pile (darkest shade) |
| `env_outerlab_pre_fg_cables_a.png` | 31×155 | foreground silhouette | Foreground silhouette: hanging cable |
| `env_outerlab_pre_fg_vines_a.png` | 92×156 | foreground silhouette | Foreground silhouette: vines |
| `env_outerlab_pre_fg_girder_a.png` | 101×103 | foreground silhouette | Foreground silhouette: broken beam |
| `env_outerlab_pre_fg_heap_a.png` | 123×70 | foreground silhouette | Foreground silhouette: dirt and rubble mound for a lower corner of the frame |

### Memory `memory/` (181 files)

| File | Size | Plane | Use |
|---|---|---|---|
| `env_outerlab_mem_wall_bay_plain_a.png` | 208×240 | background | Memory: plain wall bay (matches the pre piece of the same name) |
| `env_outerlab_mem_wall_bay_plain_b.png` | 208×240 | background | Memory: plain wall bay (variant) |
| `env_outerlab_mem_wall_bay_window_a.png` | 304×240 | background | Memory: wall bay with an intact observation window looking into a lit laboratory |
| `env_outerlab_mem_wall_bay_door_a.png` | 256×240 | background | Memory: wall bay with an intact sliding door and a cyan line on the door control panel |
| `env_outerlab_mem_wall_bay_breach_a.png` | 272×240 | background, transparent opening | Memory: wall bay with an intact window the size of the Present breach, with transparent panes |
| `env_outerlab_mem_wall_joint_a.png` | 38×240 | background | Memory: seam pilaster |
| `env_outerlab_mem_wall_upper_band_a.png` | 384×200 | background, tiles horizontally | Memory: upper wall band with clean high windows, tiles horizontally |
| `env_outerlab_mem_wall_upper_band_b.png` | 384×200 | background, tiles horizontally | Memory: upper wall band (variant) |
| `env_outerlab_mem_wall_upper_breach_a.png` | 400×200 | background, transparent opening | Memory: a full-sized intact window with transparent panes replaces the large Present breach |
| `env_outerlab_mem_wall_upper_breach_b.png` | 432×200 | background, transparent opening | Memory: large window (variant) |
| `env_outerlab_mem_wall_column_a.png` | 60×240 | background | Memory: structural column in painted concrete with corner guards |
| `env_outerlab_mem_wall_column_upper_a.png` | 60×200 | background | Memory: upper column |
| `env_outerlab_mem_ceiling_slab_a.png` | 240×53 | walkable/collidable/interactive, tiles horizontally | Memory: ceiling with recessed light panels, tiles horizontally |
| `env_outerlab_mem_girder_broken_a.png` | 118×44 | background | Memory: intact crossbeam where the Present beam is broken |
| `env_outerlab_mem_girder_beam_a.png` | 140×44 | background | Memory: steel I-beam |
| `env_outerlab_mem_girder_truss_a.png` | 116×46 | background | Memory: truss |
| `env_outerlab_mem_duct_a.png` | 64×42 | background | Memory: air duct |
| `env_outerlab_mem_floor_slab_a.png` | 256×73 | walkable/collidable/interactive, tiles horizontally | Memory: polished dark floor that tiles horizontally, with the standing surface at y=0, the same height as pre |
| `env_outerlab_mem_floor_fill_a.png` | 16×16 | walkable/collidable/interactive, tiles on both axes | Memory: underfloor fill tile |
| `env_outerlab_mem_prop_pod_open_a.png` | 194×131 | walkable/collidable/interactive | R1 landmark (Memory): clean, working treatment pod with a cyan indicator |
| `env_outerlab_mem_prop_console_a.png` | 65×97 | walkable/collidable/interactive | Memory: working console with a cyan line on the screen (interactive) |
| `env_outerlab_mem_prop_locker_open_a.png` | 51×124 | walkable/collidable/interactive | Memory: clean, securely closed locker |
| `env_outerlab_mem_prop_anchor_bench_a.png` | 141×91 | walkable/collidable/interactive | R3 landmark (Memory): tidy workbench with an empty test stand (Elias has the prototype) |
| `env_outerlab_mem_prop_lamp_cage_a.png` | 45×64 | walkable/collidable/interactive | Memory: intact, unlit wall lamp (no emergency lighting in Memory) |
| `env_outerlab_mem_prop_junction_off_a.png` | 40×93 | walkable/collidable/interactive | Memory: junction box with a cyan indicator line (interactive) |
| `env_outerlab_mem_prop_terminal_wall_a.png` | 53×76 | walkable/collidable/interactive | Memory: working wall terminal with a cyan line |
| `env_outerlab_mem_prop_lamp_hanging_a.png` | 50×92 | walkable/collidable/interactive | Memory: intact, unlit hanging lamp |
| `env_outerlab_mem_far_tower_01.png` | 57×113 | background |  |
| `env_outerlab_mem_far_tower_02.png` | 58×160 | background |  |
| `env_outerlab_mem_far_tower_03.png` | 60×81 | background |  |
| `env_outerlab_mem_far_tower_04.png` | 58×128 | background |  |
| `env_outerlab_mem_far_tower_05.png` | 77×102 | background |  |
| `env_outerlab_mem_far_tower_06.png` | 51×126 | background |  |
| `env_outerlab_mem_far_tower_07.png` | 88×176 | background |  |
| `env_outerlab_mem_far_tower_08.png` | 83×130 | background |  |
| `env_outerlab_mem_far_tower_09.png` | 83×219 | background |  |
| `env_outerlab_mem_far_tower_10.png` | 86×166 | background |  |
| `env_outerlab_mem_far_tower_11.png` | 54×163 | background |  |
| `env_outerlab_mem_far_tower_12.png` | 111×166 | background |  |
| `env_outerlab_mem_far_overpass_a.png` | 301×142 | background | Memory: distant scenery: intact elevated railway with an automated train |
| `env_outerlab_mem_far_settlement_a.png` | 154×125 | background | Memory: distant scenery: a tidy low building where the Present has the settlement |
| `env_outerlab_mem_far_crane_a.png` | 97×166 | background | Memory: distant scenery: upright tower crane |
| `env_outerlab_mem_far_rubble_a.png` | 181×59 | background | Memory: distant scenery: row of intact low buildings |
| `env_outerlab_mem_mid_block_a.png` | 275×304 | background | Memory: midground: intact office building |
| `env_outerlab_mem_mid_works_a.png` | 267×243 | background | Memory: midground: intact factory |
| `env_outerlab_mem_mid_watertower_a.png` | 200×224 | background | Memory: midground: upright water tower |
| `env_outerlab_mem_mid_block_b.png` | 339×338 | background | Memory: midground office building (variant) |
| `env_outerlab_mem_mid_works_b.png` | 279×265 | background | Memory: midground factory (variant) |
| `env_outerlab_mem_mid_watertower_b.png` | 213×233 | background | Memory: midground water tower (variant) |
| `env_outerlab_mem_wall_bay_window_b.png` | 240×240 | background | Memory: wall bay with an intact observation window (variant) |
| `env_outerlab_mem_wall_bay_door_b.png` | 256×240 | background | Memory: wall bay with an intact sliding door (variant) |
| `env_outerlab_mem_wall_bay_breach_b.png` | 240×240 | background, transparent opening | Memory: wall bay with an intact window where the Present has a breach (variant) |
| `env_outerlab_mem_wall_bay_overlook_a.png` | 288×240 | background, transparent opening | R8 landmark (Memory): intact observation window with transparent panes |
| `env_outerlab_mem_wall_bay_overlook_b.png` | 304×240 | background, transparent opening | R8 observation window (Memory, variant) |
| `env_outerlab_mem_wall_column_b.png` | 44×240 | background | Memory: column (slender variant) |
| `env_outerlab_mem_wall_column_broken_a.png` | 60×240 | background | Memory: full-height intact column where the Present column is broken (240 tall, taller than the broken column) |
| `env_outerlab_mem_wall_column_broken_b.png` | 44×240 | background | Memory: intact column where the broken column stands (variant) |
| `env_outerlab_mem_ceiling_slab_b.png` | 304×47 | walkable/collidable/interactive, tiles horizontally | Memory: ceiling (variant), tiles horizontally |
| `env_outerlab_mem_girder_broken_b.png` | 107×42 | background | Memory: intact crossbeam where the broken beam hangs |
| `env_outerlab_mem_girder_truss_b.png` | 106×41 | background | Memory: truss (variant) |
| `env_outerlab_mem_duct_b.png` | 90×44 | background | Memory: air duct (variant) |
| `env_outerlab_mem_fixture_amber_b.png` | 82×73 | background | Memory: hanging fixture with a tube emitting even white light |
| `env_outerlab_mem_fixture_dead_a.png` | 87×65 | background | Memory: intact, unlit hanging light fixture |
| `env_outerlab_mem_floor_slab_b.png` | 256×46 | walkable/collidable/interactive, tiles horizontally | Memory: floor (thin slab variant), tiles horizontally |
| `env_outerlab_mem_floor_end_a.png` | 416×98 | walkable/collidable/interactive | Memory: intact floor at the break in the Present floor (P2) |
| `env_outerlab_mem_floor_end_b.png` | 486×88 | walkable/collidable/interactive | Memory: intact floor (variant) |
| `env_outerlab_mem_platform_chain_a.png` | 193×162 | walkable/collidable/interactive | Memory: precast concrete platform suspended on steel cables |
| `env_outerlab_mem_platform_catwalk_a.png` | 182×58 | walkable/collidable/interactive | Memory: steel walkway platform |
| `env_outerlab_mem_platform_ledge_a.png` | 84×112 | walkable/collidable/interactive | Memory: short ledge |
| `env_outerlab_mem_platform_chain_b.png` | 205×160 | walkable/collidable/interactive | Memory: suspended platform (variant) |
| `env_outerlab_mem_platform_catwalk_b.png` | 191×63 | walkable/collidable/interactive | Memory: steel walkway (variant) |
| `env_outerlab_mem_platform_ledge_b.png` | 88×72 | walkable/collidable/interactive | Memory: short ledge (variant) |
| `env_outerlab_mem_oneway_grating_a.png` | 259×62 | walkable/collidable/interactive | Memory: one-way steel grating platform |
| `env_outerlab_mem_oneway_scaffold_a.png` | 174×80 | walkable/collidable/interactive | Memory: one-way aluminum maintenance walkway |
| `env_outerlab_mem_oneway_grating_b.png` | 211×42 | walkable/collidable/interactive | Memory: one-way steel grating platform (variant) |
| `env_outerlab_mem_oneway_scaffold_b.png` | 173×56 | walkable/collidable/interactive | Memory: one-way maintenance walkway (variant) |
| `env_outerlab_mem_stairs_concrete_a.png` | 174×144 | walkable/collidable/interactive | Memory: concrete stairs |
| `env_outerlab_mem_stairs_steel_a.png` | 167×145 | walkable/collidable/interactive | Memory: steel maintenance stairs |
| `env_outerlab_mem_ramp_slab_a.png` | 180×106 | walkable/collidable/interactive | Memory: intact ramp with the same slope as the collapsed slab |
| `env_outerlab_mem_stairs_concrete_b.png` | 170×126 | walkable/collidable/interactive | Memory: stairs (variant) |
| `env_outerlab_mem_stairs_steel_b.png` | 155×127 | walkable/collidable/interactive | Memory: steel stairs (variant) |
| `env_outerlab_mem_ramp_slab_b.png` | 204×75 | walkable/collidable/interactive | Memory: ramp (variant) |
| `env_outerlab_mem_prop_pod_closed_a.png` | 185×94 | walkable/collidable/interactive | R1 landmark (Memory): clean, closed treatment pod with a cyan indicator |
| `env_outerlab_mem_prop_anchor_bench_empty_a.png` | 149×87 | walkable/collidable/interactive | Memory: tidy workbench with an empty test stand |
| `env_outerlab_mem_prop_stool_a.png` | 56×52 | walkable/collidable/interactive | Memory: upright lab stool |
| `env_outerlab_mem_prop_anchor_bench_b.png` | 125×85 | walkable/collidable/interactive | R3 landmark (Memory, variant): workbench with an empty test stand |
| `env_outerlab_mem_prop_anchor_bench_empty_b.png` | 117×82 | walkable/collidable/interactive | Memory: workbench (variant) |
| `env_outerlab_mem_prop_stool_b.png` | 49×50 | walkable/collidable/interactive | Memory: lab stool (variant) |
| `env_outerlab_mem_prop_junction_on_a.png` | 41×92 | walkable/collidable/interactive | Memory: junction box with lever down and a cyan line |
| `env_outerlab_mem_prop_junction_broken_a.png` | 57×92 | walkable/collidable/interactive | Memory: intact junction box where the damaged one stands |
| `env_outerlab_mem_prop_console_b.png` | 59×91 | walkable/collidable/interactive | Memory: console (variant) |
| `env_outerlab_mem_prop_terminal_wall_b.png` | 53×82 | walkable/collidable/interactive | Memory: wall terminal (variant) |
| `env_outerlab_mem_prop_junction_off_b.png` | 39×90 | walkable/collidable/interactive | Memory: junction box (variant) |
| `env_outerlab_mem_prop_junction_on_b.png` | 44×90 | walkable/collidable/interactive | Memory: junction box with lever down (variant) |
| `env_outerlab_mem_prop_junction_broken_b.png` | 43×90 | walkable/collidable/interactive | Memory: intact junction box (variant) |
| `env_outerlab_mem_prop_lamp_broken_a.png` | 46×100 | walkable/collidable/interactive | Memory: intact, unlit pendant light where the broken one hangs |
| `env_outerlab_mem_prop_beacon_a.png` | 42×55 | walkable/collidable/interactive | Memory: unlit warning light |
| `env_outerlab_mem_prop_lamp_tube_a.png` | 93×42 | walkable/collidable/interactive | Memory: tube light fixture giving off even white light |
| `env_outerlab_mem_prop_lamp_cage_b.png` | 42×71 | walkable/collidable/interactive | Memory: wall lamp (variant) |
| `env_outerlab_mem_prop_lamp_hanging_b.png` | 53×82 | walkable/collidable/interactive | Memory: hanging lamp (variant) |
| `env_outerlab_mem_prop_lamp_broken_b.png` | 45×96 | walkable/collidable/interactive | Memory: intact hanging lamp (variant) |
| `env_outerlab_mem_prop_beacon_b.png` | 35×52 | walkable/collidable/interactive | Memory: warning light (variant) |
| `env_outerlab_mem_prop_lamp_tube_b.png` | 94×57 | walkable/collidable/interactive | Memory: tube light fixture (variant) |
| `env_outerlab_mem_prop_lockers_a.png` | 66×124 | walkable/collidable/interactive | Memory: pair of lockers |
| `env_outerlab_mem_prop_cart_a.png` | 81×54 | walkable/collidable/interactive | Memory: upright cart where the overturned cart lies |
| `env_outerlab_mem_prop_gurney_a.png` | 110×60 | walkable/collidable/interactive | Memory: hospital gurney with clean sheets |
| `env_outerlab_mem_prop_cabinet_a.png` | 40×78 | walkable/collidable/interactive | Memory: filing cabinet with all drawers closed |
| `env_outerlab_mem_prop_locker_open_b.png` | 41×124 | walkable/collidable/interactive | Memory: closed lockers (variant) |
| `env_outerlab_mem_prop_lockers_b.png` | 69×124 | walkable/collidable/interactive | Memory: lockers (variant) |
| `env_outerlab_mem_prop_cart_b.png` | 88×58 | walkable/collidable/interactive | Memory: cart (variant) |
| `env_outerlab_mem_prop_gurney_b.png` | 129×66 | walkable/collidable/interactive | Memory: hospital bed (variant) |
| `env_outerlab_mem_prop_cabinet_b.png` | 46×91 | walkable/collidable/interactive | Memory: filing cabinet (variant) |
| `env_outerlab_mem_prop_pipe_vertical_a.png` | 59×166 | walkable/collidable/interactive | Memory: vertical pipe |
| `env_outerlab_mem_prop_pipe_horizontal_a.png` | 115×59 | walkable/collidable/interactive | Memory: horizontal pipe |
| `env_outerlab_mem_prop_cables_floor_a.png` | 130×16 | walkable/collidable/interactive | Memory: cable duct cover where cables lie on the floor |
| `env_outerlab_mem_prop_drum_a.png` | 45×71 | walkable/collidable/interactive | Memory: metal drum |
| `env_outerlab_mem_prop_pipe_vertical_b.png` | 59×153 | walkable/collidable/interactive | Memory: vertical pipe (variant) |
| `env_outerlab_mem_prop_pipe_horizontal_b.png` | 115×57 | walkable/collidable/interactive | Memory: horizontal pipe (variant) |
| `env_outerlab_mem_prop_cables_floor_b.png` | 104×19 | walkable/collidable/interactive | Memory: cable duct (variant) |
| `env_outerlab_mem_prop_drum_b.png` | 41×67 | walkable/collidable/interactive | Memory: metal drum (variant) |
| `env_outerlab_mem_prop_chair_a.png` | 49×68 | walkable/collidable/interactive | Memory: upright lab chair |
| `env_outerlab_mem_prop_chair_b.png` | 50×74 | walkable/collidable/interactive | Memory: chair (variant) |
| `env_outerlab_mem_prop_locker_toppled_a.png` | 97×51 | walkable/collidable/interactive | Memory: low storage bench where the locker lies on its side |
| `env_outerlab_mem_prop_cabinet_toppled_a.png` | 87×56 | walkable/collidable/interactive | Memory: low cart where the medical cabinet lies on its back |
| `env_outerlab_mem_prop_blast_door_closed_a.png` | 143×228 | walkable/collidable/interactive | Memory: blast door, closed |
| `env_outerlab_mem_prop_blast_door_open_a.png` | 143×228 | walkable/collidable/interactive | Memory: blast door, open |
| `env_outerlab_mem_prop_door_panel_a.png` | 48×102 | walkable/collidable/interactive | Memory: door control panel with a cyan line |
| `env_outerlab_mem_prop_blast_door_closed_b.png` | 121×190 | walkable/collidable/interactive | Memory: blast door, closed (variant) |
| `env_outerlab_mem_prop_blast_door_open_b.png` | 120×190 | walkable/collidable/interactive | Memory: blast door, open (variant) |
| `env_outerlab_mem_prop_door_panel_b.png` | 25×102 | walkable/collidable/interactive | Memory: door control panel (variant) |
| `env_outerlab_mem_prop_blast_door_closed_c.png` | 109×200 | walkable/collidable/interactive | Memory: blast door, closed (third version) |
| `env_outerlab_mem_prop_blast_door_open_c.png` | 109×200 | walkable/collidable/interactive | Memory: blast door, open (third version) |
| `env_outerlab_mem_prop_power_panel_a.png` | 143×125 | walkable/collidable/interactive | R5 landmark (Memory): intact distribution panel with the same shape marks on all four breakers |
| `env_outerlab_mem_prop_breaker_off_a.png` | 31×68 | walkable/collidable/interactive | Memory: breaker, off |
| `env_outerlab_mem_prop_breaker_on_a.png` | 31×68 | walkable/collidable/interactive | Memory: breaker, on |
| `env_outerlab_mem_prop_lever_up_a.png` | 33×81 | walkable/collidable/interactive | Memory: lever, unpulled |
| `env_outerlab_mem_prop_lever_down_a.png` | 31×78 | walkable/collidable/interactive | Memory: lever, pulled down |
| `env_outerlab_mem_prop_power_panel_b.png` | 149×117 | walkable/collidable/interactive | Memory: distribution panel (variant) |
| `env_outerlab_mem_prop_breaker_off_b.png` | 28×78 | walkable/collidable/interactive | Memory: breaker, off (variant) |
| `env_outerlab_mem_prop_breaker_on_b.png` | 30×82 | walkable/collidable/interactive | Memory: breaker, on (variant) |
| `env_outerlab_mem_prop_lever_up_b.png` | 41×99 | walkable/collidable/interactive | Memory: lever, unpulled (variant) |
| `env_outerlab_mem_prop_lever_down_b.png` | 41×101 | walkable/collidable/interactive | Memory: lever, pulled down (variant) |
| `env_outerlab_mem_floor_hatch_closed_a.png` | 226×73 | walkable/collidable/interactive | R6 landmark (Memory): closed maintenance hatch with gray and white safety stripes |
| `env_outerlab_mem_floor_hatch_open_a.png` | 226×73 | walkable/collidable/interactive | Memory: maintenance hatch, open |
| `env_outerlab_mem_floor_hatch_closed_b.png` | 247×73 | walkable/collidable/interactive | Memory: maintenance hatch, closed (variant) |
| `env_outerlab_mem_floor_hatch_open_b.png` | 248×73 | walkable/collidable/interactive | Memory: maintenance hatch, open (variant) |
| `env_outerlab_mem_gantry_frame_a.png` | 406×341 | background | R4 landmark (Memory): intact transfer gantry |
| `env_outerlab_mem_gantry_platform_a.png` | 299×144 | walkable/collidable/interactive | Memory: intact transfer platform (the final Present section collapses, but the Memory floor stays intact) |
| `env_outerlab_mem_landmark_column_a.png` | 88×343 | background | R4 landmark column (Memory) with the same colored band |
| `env_outerlab_mem_gantry_frame_b.png` | 430×306 | background | Memory: transfer gantry (variant, the left leg is still slightly bent. R4 primarily uses version a) |
| `env_outerlab_mem_gantry_platform_b.png` | 204×112 | walkable/collidable/interactive | Memory: transfer platform (variant) |
| `env_outerlab_mem_landmark_column_b.png` | 92×306 | background | Memory: landmark column (variant) |
| `env_outerlab_mem_tower_floor_a.png` | 132×181 | background | R7 landmark (Memory): one pressure bridge tower level, stackable three high |
| `env_outerlab_mem_bridge_deck_a.png` | 247×71 | walkable/collidable/interactive | Memory: hydraulic bridge deck |
| `env_outerlab_mem_tower_winch_a.png` | 184×88 | background | Memory: tower-top winch |
| `env_outerlab_mem_tower_pin_a.png` | 66×88 | walkable/collidable/interactive | Memory: locking pin mechanism with a cyan status line (P4 engineer demonstration) |
| `env_outerlab_mem_tower_floor_b.png` | 147×218 | background | Memory: one pressure bridge tower level (variant) |
| `env_outerlab_mem_tower_winch_b.png` | 200×121 | background | Memory: tower-top winch (variant) |
| `env_outerlab_mem_bridge_deck_b.png` | 327×94 | walkable/collidable/interactive | Memory: hydraulic bridge deck (variant) |
| `env_outerlab_mem_tower_pin_b.png` | 83×92 | walkable/collidable/interactive | Memory: locking pin mechanism (variant) |
| `env_outerlab_mem_prop_argus_cam_side_a.png` | 72×49 | walkable/collidable/interactive | Memory ARGUS camera in profile, lens dark |
| `env_outerlab_mem_prop_argus_cam_turned_a.png` | 53×49 | walkable/collidable/interactive | Memory ARGUS camera turning |
| `env_outerlab_mem_prop_vent_a.png` | 56×55 | walkable/collidable/interactive | Memory: vent grille |
| `env_outerlab_mem_prop_vent_burst_a.png` | 57×69 | walkable/collidable/interactive | Memory: intact vent where the vent was broken open by impact |
| `env_outerlab_mem_prop_vent_ceiling_a.png` | 89×41 | walkable/collidable/interactive | Memory: closed overhead vent |
| `env_outerlab_mem_prop_argus_cam_side_b.png` | 59×38 | walkable/collidable/interactive | Memory: camera in profile (variant) |
| `env_outerlab_mem_prop_argus_cam_turned_b.png` | 50×39 | walkable/collidable/interactive | Memory: camera turning (variant) |
| `env_outerlab_mem_prop_vent_b.png` | 55×51 | walkable/collidable/interactive | Memory: vent grille (variant) |
| `env_outerlab_mem_prop_vent_burst_b.png` | 59×56 | walkable/collidable/interactive | Memory: intact vent (variant) |
| `env_outerlab_mem_prop_vent_ceiling_b.png` | 70×39 | walkable/collidable/interactive | Memory: overhead vent (variant) |
| `env_outerlab_mem_far_overpass_b.png` | 330×143 | background | Memory: distant elevated railway (variant) |
| `env_outerlab_mem_far_settlement_b.png` | 164×133 | background | Memory: ordinary low building at the settlement site (variant) |
| `env_outerlab_mem_far_crane_b.png` | 159×151 | background | Memory: tower crane (variant) |
| `env_outerlab_mem_far_rubble_b.png` | 247×99 | background | Memory: row of low buildings (variant) |
| `env_outerlab_mem_prop_security_gate_closed_a.png` | 117×304 | walkable/collidable/interactive | Memory only: closed R4 security gate, 304 px tall, blocks the corridor (passive boundary) |
| `env_outerlab_mem_prop_security_gate_open_a.png` | 117×304 | walkable/collidable/interactive | Memory only: open security gate |
| `env_outerlab_mem_platform_side_a.png` | 267×86 | walkable/collidable/interactive | Memory only: upper R7 side platform (requires a double jump and a layer switch) |
| `env_outerlab_mem_platform_balcony_a.png` | 134×83 | walkable/collidable/interactive | Memory only: small wall-mounted maintenance platform |
| `env_outerlab_mem_sky_a.png` | 1280×720 | background, tiles horizontally | Memory: sky on an ordinary day with clear, cool gray-blue daylight and no fog, tiles horizontally (clouds match their Present positions through a shared seed) |
| `env_outerlab_mem_far_strip_a.png` | 1792×360 | background, tiles horizontally | Memory: distant skyline strip showing the intact city with the same layout as in the Present |
| `env_outerlab_mem_mid_strip_a.png` | 2304×420 | background, tiles horizontally | Memory: midground strip with the same layout as in the Present |
