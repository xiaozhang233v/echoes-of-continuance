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

{{TABLES}}
