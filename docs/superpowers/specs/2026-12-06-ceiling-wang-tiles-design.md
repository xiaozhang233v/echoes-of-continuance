# Wang-tiled ceiling redesign — Design (2026-12-06)

Continues `2026-12-03-r1-depth-design.md` §5.0, "Rework ceiling and foundation materials". Change only the ceiling (plenum, cut face and ceiling lights).
Floor, walls and props stay as they are. Uncommitted prototype: `.scratch/kit-ref/wang/` (`wang_spike.py`, `wang2.py` and four images).

## 1. Motivation

After seeing the R4 screenshot on 2026-12-06, the lead identified two issues:

- **Cracks repeat and look identical.** The ceiling uses two 1600-pixel strips (`ceiling_plenum_a`, 348 rows, and `ceiling_cut_a`,
  53 rows) tiled in world x. Present's drips, cracks, tears and sagging panels are baked into those strips. Rooms span 2300–3000 pixels,
  so the same opening appears twice in a single room.
- **Light fixtures are misplaced.** A bright line on the panel surface (the tube and two milky lamps in `_emit`) makes them appear embedded in the wall.

The lead referenced the Bilibili video "How Do Just 16 Tiles Make Pixel Grass Look So Varied?" Tiling one grass image exposes the grid.
Randomly assembling 16 Wang tiles with matching edges hides repetition. The lead requested "the same materials and palette as now", adding that "cracks can take
different forms, even holes".

## 2. Goals, exclusions and failure cases

**Goals**
- Present's ceiling cracks, holes and drips have no fixed repeat period across the slice. No two identical damage marks appear on one screen.
- Holes include tears and entire ripped-away panels exposing broken beams, frames, bent-down metal and wires.
- Mount downward-facing tube lights on the ceiling underside. Some are broken in Present.
- The past (Memory) has no damage, only varied panel arrangement.
- Match existing materials and tones: same panel drawing method, palette, `present_ramp` darkening and division by ambient light.

**Excluded**
- Floor, walkway, walls, props, collision, `locking_pin`, R6 offices, wipe/pause and layer switching.
- Keep stain decals (`ceiling_stain_*`), vine strips (`ceiling_vines_a`) and their placement rules.
- Keep existing hanging lights `KitLamp` / `prop_lamp_*` and blackout sequence.
- New tube lights do not join the blackout, flicker or add `PointLight2D`.

**Failure cases**
- Visible tile grid: a broken line, seam or brightness step every 160 / 224 pixels.
- Any line in the past layer reads as a crack (the first prototype had cables kink at joins and shadows break at tile boundaries).
- Holes resemble portholes or stars: regular ovals, symmetric spikes or a continuous bright rim.
- Lights appear inside panels again.

## 3. Constraints

- Godot 4.7.2. Use Python from `output/tools/sprite-gen/.venv` (numpy + Pillow) for the generator.
- Decide everything by world x. The same position is identical across builds. Adjacent rooms and both separated R4 ceiling spans remain continuous at interfaces.
- `roof_fill` is not always 348 high: R3 uses `corridor_ceiling - ceiling + 348` and R8 uses 400. Retain bottom alignment
  and upward repetition at a period of 348.
- The underside `DepthPlane`, `memory_block` and short R4 cut spans still require a 1600-wide cut-face texture.

## 4. Options

Three options were considered. The lead selected A:

- **A. Wang tiles (selected).** Split the ceiling into small tiles joined randomly by matching edges as in the video. This lets cracks follow panels and connect
  across tiles. It requires a generator rewrite and new tile assembly drawing in-game.
- B. Keep strips, move cracks to decals. Smallest change, but panels still repeat every 1600 pixels and cracks appear to float over them.
- C. Combine A and B. More complex than A for a similar result.

Prototyping refined A further (the lead approved documenting it after seeing prototype two): **separate panel and damage tiles, with different widths and independent random sequences**.
In the first prototype, damage was painted into 16 + 8 tiles and recognizable cracks repeated within three screens. Grass details are small and uniform, while cracks and holes stand out.
With two layers a damage tile lands over different panels each time, multiplying the number of combinations.

## 5. Agreed implementation

### 5.1 Row layout (same as current)

Both tile layers are **401 rows high**, numbered top to bottom:

| Rows | Content | World y (ceiling line at `y`) |
|---|---|---|
| 0–231 | Upper plenum: three rows of plain panels (86 high, top row cropped to 60) | `y-400` … `y-169` |
| 232–347 | Lower plenum: panel row (starts at 232+8, height 84, middle shadow at +42), recessed rail (232+94 … 232+113), cable | `y-168` … `y-53` |
| 348–399 | Cut face: panel row (height 52, double line at +30/+31) | `y-52` … `y-1` |
| 400 | Duplicate row 399 (as with row 53 of existing `ceiling_cut_a`) | `y` |

### 5.2 Panel layer (structure tiles) — both world layers

- **20 tiles, 160 pixels wide** per world. Present uses Memory pixels transformed by `present_ramp` and divided by ambient light as before.
- Panel seams occur only **inside tiles**. Each row (three upper rows, lower plenum row and cut row) has an independent chance of a seam at a random interior x
  (0.65 plenum, 0.6 cut, 0.6 each upper row), at least 26 pixels from tile edges. Follow `Canvas.panel()`: 2-pixel outlines,
  left shadow, right highlight, 3-pixel bevel and one pair of bolts on each side.
- Tile edges always show continuous panel surfaces, so **any two structure tiles can sit together** without edge rules.
- All elements crossing tiles must match exactly at edges: upper/lower panel rims, middle shadow line (leave 10 pixels clear beside each panel seam but do not break at tile edges),
  rails, double cut-face lines and cable.
- **Straighten the cable** at lower plenum row +72 (2 cable rows and 1 shadow below). Put 0–1 clips on each tile, clear of its edges.
  No sagging arcs: a sag kinks at a tile join and resembles a crack.
- Vents: where the lower plenum row has a seam, about 45% of such tiles place a vent 40 pixels to its right using the existing style. About 15% of cut-face tiles
  have a small status panel in the existing style, retaining the cyan point in Memory.
- Draw no lamp, tube or base. Use the `grad` from `Canvas.finish()` for the overall vertical gradient, only on lit surfaces. **Omit**
  the random dark vertical lines from `finish()`. They are drips and belong in the damage layer.

### 5.3 Damage layer (Wang tiles) — Present only

- **224 pixels wide**, 401 rows high.
- **Edge codes (colors):** Each left/right edge takes a value from 0–3. bit0 marks a crack crossing at plenum row 232+34.
  bit1 marks a crack crossing at cut-face row 348+20. Four choices per edge → **16 combinations, 2 variants each = 32 tiles**,
  plus **12 hole tiles** with random combinations, totaling **44 tiles**.
- Tile contents (prototype `wang2.py:draw_damage`):
  - Drips: 60–100 descending from horizontal ridges across all 401 rows (upper ridges at 0, 16, 60, 102, 146, 188, lower ones in 5.1).
  - If both edges have the crack bit, draw a jagged polyline across the tile. Return to the interface row only within 12% of the edges, with free bends in the middle (avoid one broad arc).
    Add 0–2 branches.
  - If only one edge has it, enter from that edge, taper and end intermittently within the tile. A branch occurs 50% of the time.
  - If neither edge has it, 60% chance of a short interior crack tapering at both ends.
  - 25% chance of an impact starburst (dent + 3–5 short polylines).
  - Crack drawing: black fissure (6,7,8) 1–4 pixels wide, one-row lower highlight (about 88,96,103), darkened upper edge and occasional chipped paint.
  - Choose one of five hole variants: plenum tear, cut-face tear, large tear across both, whole plenum panel torn away, whole cut-face panel torn away.
    - Tear: low-frequency irregular outline with one torn notch. Use a **broken** highlight, never a continuous ring. Dark dent around the outside.
      Dark interior gradient, 70% chance of broken beam, 1–3 triangular sheet-metal flaps bent down along the lower edge, 0–3 dangling wires.
    - Whole panel missing: straight top against a panel ridge, stepped uneven lower edge, irregular taper at both ends. Reveal a frame inside. Use the same metal flaps and wires.
  - 40% chance of a small vine clump over the rail (as in `draw_vines`).
- Output two damage images (5.7): **cover map** (replacement pixels with alpha) and **multiply shade map** (multipliers for drips, dents, darkening, etc.,
  white elsewhere). Prototype extraction: draw twice with the same random seed over solid bases of 100 and 200. Matching output pixels are replacements. Different pixels
  represent multipliers (factor = value on base 100 / 100).
- Divide cover colors by ambient light `(0.50, 0.55, 0.61)` as with current Present textures. The shade map contains pure factors, without ambient division.

### 5.4 Tile selection

- Both use **world x**: panel cell `i` covers `[160 i, 160 (i+1))`, damage cell `j` covers `[224 j, 224 (j+1))`,
  starting at world x = 0. Compute one statically cached sequence for the whole slice, long enough to cover its rightmost point. All rooms and ceiling spans draw from it
  so their interfaces continue naturally.
- Panel layer: select randomly with a fixed seed, excluding the left neighbor. Present and Memory use **the same sequence**, so every panel stays registered.
- Damage layer: perform a seeded Wang random walk. Cell `j`'s left edge must match cell `j-1`'s right edge. Candidate weight =
  (0.5 for holes, otherwise 1) × 0.55^(number of set bits in the right edge), shortening crack chains. Exclude tiles used in the last 6 cells, or the last
  14 cells for holes.
- Store these parameters (widths, counts, probabilities, weights, repeat exclusions and seeds for both layers) in `ceiling_tiles.json` and read them in the game.

### 5.5 In-game drawing

- **`RoofStructure`** (for `roof_fill`): draw panel rows 0–347 per 5.4. In Present draw the corresponding damage
  shade map (`decal_multiply` material shared with stains) and cover map on top in that order. For heights other than 348, retain bottom alignment,
  repeating the panel upward every 348 rows. **Apply damage only to the lowest 348-row block**. Leave upward repeats free of damage.
  Keep the base color `draw_rect`.
- **Cut face** (currently `tile_x("ceiling_cut_a.png", …)` in `ceiling_run`): replace with a node drawing panel rows 348–400
  and the same damage rows above them in Present. Keep existing `cut_z`.
- Shade and cover each require a child CanvasItem with their separate materials. Draw order: panel → shade → cover.
- Remove both ceiling calls to `add_ceiling_emit` and remove `ceiling_plenum_a_emit` / `ceiling_cut_a_emit`.
- **Remaining uses of `ceiling_cut_a.png` (1600×53):** underside `DepthPlane`, `memory_block` and both short R4 cut spans.
  Generate this texture by joining the first 10 panel tiles horizontally, clean, undamaged, unlit and seamless end to end.
- Stop generating `ceiling_plenum_a.png` and both ceiling `_emit` textures. Remove them and their `.import` files from both kit folders.
- Keep existing placement and rendering of stains, vines, `WallTopShadow` and underside.

### 5.6 Tube lights

- Mount fixtures on the lower edge of the underside (ceiling line `y` + 22, lower edge of the underside `DepthPlane`) and aim them down. Fixture widths: 88 and 104 pixels.
- Appearance (prototype `wang_spike.py:lamps`): two 4-pixel brackets extend into the underside. Housing is 9 rows high with dark outline, bright upper rim and dark lower rim.
  Tube occupies the bottom 2 rows. Warm white `(233,222,190)` in Present and cool white `(244,248,251)` in Memory.
- Light: the tube and small halo below use `_emit` (existing unlit, screen-color convention). Underneath, draw a soft-edged trapezoidal cone
  about 110 rows high, widening 0.7 pixels per side per row, with 12-pixel soft side edges. Use additive unlit material like the `KitLamp` light pool.
  Memory cone intensity is about half Present's.
- About 30% in Present are broken. Draw an `_off` housing with dark tube and a chipped gap, omitting halo and cone.
- Placement: seed each ceiling span (`ceiling_spans`) with `hash(Vector2i(int(x0), int(y))) + 1`. Place the first at
  `x0 + 120 + randf()·200`, then add `+ 360 + randf()·260` each time. Skip a fixture if its right end exceeds `x1 - 40`. Positions match both worlds.
  Determine broken status only in Present.
- Create in `ceiling_run`, which knows the spans. Set z = `maxi(cut_z, 0)`, level with vines and above the underside (z = -1).
  Cone uses the same z.
- No `PointLight2D`, membership in `slice_lamps` or flicker.

### 5.7 Generator and assets

Port the prototype into `game/tools/build_ceiling_floor_kit.py` and remove unused long ceiling strip code. Leave the floor section alone.
Write the following into each kit folder (`present` / `memory`, prefixes `env_outerlab_pre_` / `env_outerlab_mem_`):

| File | Content |
|---|---|
| `ceiling_tiles_a.png` | 20 panel tiles, 5 columns × 4 rows, each 160×401 |
| `ceiling_damage_cover_a.png` | Present only: 44 cover tiles, 8 columns × 6 rows, each 224×401, RGBA |
| `ceiling_damage_shade_a.png` | Present only: shade map, same layout, RGB with white for unchanged areas |
| `ceiling_cut_a.png` | 1600×53, rows 348–400 of the first 10 panel tiles side by side (undamaged, no lamps) |
| `ceiling_lamp_a.png` / `ceiling_lamp_b.png` | Housings (widths 88 / 104) |
| `ceiling_lamp_a_emit.png` / `ceiling_lamp_b_emit.png` | Tube + halo |
| `ceiling_lamp_a_off.png` / `ceiling_lamp_b_off.png` | Present only: broken lights |
| `light_ceiling_cone_a.png` | Light cone (additive) |

Also write `game/assets/environment/kit_v1/ceiling_tiles.json` with cell width/height, column counts and tile counts for both layers, `left` / `right` / `hole` for each of the 44 damage tiles,
and weights, repeat exclusion distances and seeds from 5.4.
`--preview DIR` continues producing R1 comparison images with the new ceiling.

## 6. Left to the implementer

- Node/function names and how to split files (as few as possible, no new "system").
- Per-tile random seeds in the generator.
- Housing pixel details within 5.6 and the existing panel style.

## 7. Acceptance

**Unit checks** (new `game/tests/ceiling_tiles_checks.gd`, following `ceiling_floor_kit_checks.gd` style):
- Assets exist with correct sizes. `ceiling_tiles.json` agrees with atlases. Present has damage atlases and `_off`, Memory has neither.
- Any pair of panel tiles: column 0 on the left edge and column 159 on the right edge match pixel-for-pixel (check both layers).
- Damage tiles: at edges with a crack bit, crack pixels appear on the specified row ±1. Without the bit, no crack pixels in the outermost 2 columns.
- Sequence across the slice: matching edge colors on every adjacent damage pair, different adjacent panel tiles, no repeats within 6 cells or holes within 14.
  Two builds produce identical results.
- Every room in each layer: ceiling draw nodes cover exactly `ceiling_spans`. Memory has no damage children and no broken lights.
- Lights match positions across layers, remain inside their spans and have spacing ≥ 360. Broken Present lights comprise 15%–45% across the slice.
- No remaining references to `ceiling_plenum_a*` or `ceiling_cut_a_emit`. The underside, `memory_block` and short R4 spans use the new clean
  `ceiling_cut_a`.

**Existing checks must pass** (if necessary change only assertions tied to old shapes, and identify those changes): `ceiling_floor_kit_checks`,
`r1_depth_checks`, `room_depth_all_checks`, `foundation_texture_checks`, `material_registration_checks`,
`background_seam_checks`, `scene_revision_checks`, `vertical_slice_checks`, `layer_state_checks`,
`room_transition_checks`, `room_return_visibility_checks`, `room_reset_checks`.

**Visual review** (reviewer runs `tests/capture_rooms_kit.gd` in a window): capture both layers of every room and compare with prototypes
`.scratch/kit-ref/wang/v2_compare_pre.png` / `compare_mem.png`. Check all four failure cases.
